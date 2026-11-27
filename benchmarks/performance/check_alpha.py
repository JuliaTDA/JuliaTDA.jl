"""Compare 3D alpha barcodes with GUDHI's exact predicates and constructions."""

import argparse
from collections import Counter
from hashlib import sha256
from itertools import product
import json
from pathlib import Path
import subprocess

import gudhi
import numpy as np


def fixtures():
    rng = np.random.default_rng(84059)
    grid = np.asarray(list(product(range(5), repeat=3))) / 4
    yield "grid5", grid
    yield "grid5_shuffled", rng.permutation(grid)
    yield "grid5_shifted", grid + [16, -8, 64]
    yield "grid5_anisotropic", grid * [1, 2, 0.5]
    yield "grid5_weakly_perturbed", grid + rng.standard_normal(grid.shape) * 1e-8
    yield "grid5_thin", grid * [1, 1, 1e-6]
    box = np.array([(x, y, z) for x, y in product(range(6), repeat=2) for z in (0, 1, 3)])
    yield "box_stacked", box
    yield "box_stacked_offset", box + box[:, 2:3] * np.array([0.125, 0.25, 0])
    circle = [(3, 4), (4, 3), (-3, 4), (-4, 3), (3, -4), (4, -3), (-3, -4), (-4, -3)]
    yield "stacked_rings", [(x, y, z) for x, y in circle for z in (0, 1, 3)]
    pool = np.asarray(list(product(range(7), repeat=3)))
    for i, n in enumerate((5, 9, 14, 25, 29, 41, 50, 54, 62, 65, 69, 81, 90, 101, 110, 125,
                           141, 149, 150, 200)):
        yield f"int_{i}_{n}", pool[rng.choice(len(pool), size=n, replace=False)]
    for r2 in (3, 14, 17, 25, 41, 50, 65, 81, 89, 98, 101):
        m = int(np.sqrt(r2))
        yield f"sphere_{r2}", [(x, y, z) for x, y, z in product(range(-m, m + 1), repeat=3)
                                if x*x + y*y + z*z == r2]
    for n in (8, 17, 41, 81, 125):
        pts = rng.uniform(-1, 1, size=(n, 3))
        pts[:, 2] *= 2**-16
        yield f"thin_{n}", pts


JULIA = """
using DelimitedFiles, LinearAlgebra, TDARipserer
BLAS.set_num_threads(1)
function run_cases(work)
    for line in eachline(joinpath(work, "cases.tsv"))
        name, thresholds... = split(line, '\\t')
        points = Tuple.(eachrow(readdlm(joinpath(work, name * ".pts"))))
        for (i, threshold) in enumerate(thresholds)
            diagrams = ripserer(Alpha, points; threshold=parse(Float64, threshold), dim_max=2)
            open(joinpath(work, name * "-" * string(i) * ".tsv"), "w") do io
                for (d, diagram) in enumerate(diagrams), interval in diagram
                    println(io, d - 1, '\\t', birth(interval), '\\t', death(interval))
                end
            end
        end
    end
end
run_cases(only(ARGS))
"""


def reference(points):
    tree = gudhi.AlphaComplex(points=points, precision="exact").create_simplex_tree(
        output_squared_values=False,
    )
    tree.compute_persistence(homology_coeff_field=2)
    return [2 * tree.persistence_intervals_in_dimension(d) for d in range(3)]


def cutoffs(bars):
    grades = np.unique(np.concatenate([b[np.isfinite(b)] for b in bars]))
    # Use midpoints between grades so ties do not straddle the cutoff due to rounding.
    indices = {int((len(grades) - 1) * f) for f in (0.25, 0.75)}
    return [float("inf"), *[float((grades[i] + grades[i + 1]) / 2) for i in sorted(indices)]]


def compare(expected, actual, error):
    values = [np.unique(v[np.isfinite(v)]) for v in expected.T]
    deltas = []

    def snap(x, choices):
        if not np.isfinite(x) or not len(choices):
            return x
        i = np.searchsorted(choices, x)
        near = min(choices[max(0, i - 1):i + 1], key=lambda v: abs(v - x))
        delta = abs(near - x)
        if delta <= error + 2e-10 * abs(near):
            deltas.append(delta)
            return near
        return x

    observed = Counter((snap(a, values[0]), snap(b, values[1])) for a, b in actual)
    return observed == Counter(map(tuple, expected)), float(max(deltas, default=0))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("--project", default="JuliaTDA.jl")
    args = parser.parse_args()
    args.output.mkdir(parents=True, exist_ok=True)
    cases = []
    with (args.output / "cases.tsv").open("w") as listing:
        for name, points in sorted(fixtures()):
            points = np.asarray(points, dtype="<f8")
            np.savetxt(args.output / f"{name}.pts", points, fmt="%.17g")
            bars = reference(points)
            limits = cutoffs(bars)
            print(name, *limits, sep="\t", file=listing)
            cases.append((name, points, bars, limits))

    subprocess.run(["julia", "--startup-file=no", f"--project={args.project}", "-t1", "-e",
                    JULIA, str(args.output)], check=True)
    records = []
    for name, points, bars, limits in cases:
        error = float(1e-10 * np.max(np.ptp(points, axis=0)))
        for i, threshold in enumerate(limits, 1):
            observed = np.loadtxt(args.output / f"{name}-{i}.tsv", ndmin=2)
            counts, matches, deltas = [], [], []
            for d, intervals in enumerate(bars):
                expected = intervals[intervals[:, 0] <= threshold].copy()
                expected[expected[:, 1] > threshold, 1] = np.inf
                expected = expected[expected[:, 1] - expected[:, 0] > error]
                actual = observed[observed[:, 0] == d, 1:3]
                actual = actual[actual[:, 1] - actual[:, 0] > error]
                same, delta = compare(expected, actual, error)
                counts.append(len(actual))
                matches.append(same)
                deltas.append(delta)
            records.append({"case": name, "threshold": threshold if np.isfinite(threshold) else None,
                            "coordinate_sha256": sha256(points.tobytes()).hexdigest(),
                            "roundoff_duration_cutoff": error, "bars_per_dimension": counts,
                            "match_by_dimension": matches, "max_absolute_endpoint_error": max(deltas)})

    result = {"gudhi": gudhi.__version__, "numpy": np.__version__, "precision": "exact",
              "field": 2, "relative_endpoint_tolerance": 2e-10, "results": records}
    (args.output / "results.json").write_text(json.dumps(result, allow_nan=False) + "\n")
    failed = [r for r in records if not all(r["match_by_dimension"])]
    for record in failed:
        print(record)
    print(f"{len(records) - len(failed)} of {len(records)} alpha barcodes matched GUDHI")
    raise SystemExit(bool(failed))


if __name__ == "__main__":
    main()
