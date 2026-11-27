"""Compare complete exact bottleneck or Wasserstein matchings on shared Float64 diagrams."""

import argparse
from hashlib import file_digest
from importlib.metadata import version
import json
from math import isclose
import os
from pathlib import Path
from statistics import median
import sys
from tempfile import TemporaryDirectory
from time import perf_counter

import numpy as np

from run import timed_process


HERE = Path(__file__).resolve().parent


def read_diagram(path):
    return np.fromfile(path, dtype=np.float64).reshape(-1, 2)


def verify_oineus(result, left, right):
    seen = [np.zeros(len(points), dtype=bool) for points in (left, right)]
    distance = 0.0

    def visit(side, ids, essential=False):
        points = (left, right)[side]
        if np.any(ids < 0) or np.any(ids >= len(points)) or np.any(seen[side][ids]):
            raise ValueError("invalid matching indices")
        if len(np.unique(ids)) != len(ids) or np.any(np.isinf(points[ids, 1]) != essential):
            raise ValueError("duplicate indices or invalid essential pair")
        seen[side][ids] = True
        return points[ids]

    pairs = result.finite_to_finite
    a, b = visit(0, pairs[:, 0]), visit(1, pairs[:, 1])
    distance = max(distance, np.max(np.abs(a - b), initial=0.0))
    for side, ids in enumerate((result.a_to_diagonal, result.b_to_diagonal)):
        points = visit(side, ids)
        projection = np.mean(points, axis=1, keepdims=True)
        distance = max(distance, np.max(np.abs(points - projection), initial=0.0))

    pairs = np.asarray(result.essential.inf_death, dtype=np.int64).reshape(-1, 2)
    a, b = visit(0, pairs[:, 0], True), visit(1, pairs[:, 1], True)
    distance = max(distance, np.max(np.abs(a[:, 0] - b[:, 0]), initial=0.0))
    if not all(np.all(mask) for mask in seen) or distance != result.distance:
        raise ValueError("assignment is incomplete or its weight differs")
    return distance


def oineus_worker(left_path, right_path, repeats, batch_size=1):
    import oineus

    left, right = read_diagram(left_path), read_diagram(right_path)
    initial = oineus.bottleneck_matching(left, right, delta=0.0, ignore_inf_points=False)
    optimum = verify_oineus(initial, left, right)
    for _ in range(repeats):
        start = perf_counter()
        results = [oineus.bottleneck_matching(left, right, delta=0.0, ignore_inf_points=False)
                   for _ in range(batch_size)]
        elapsed = perf_counter() - start
        if any(verify_oineus(result, left, right) != optimum for result in results):
            raise ValueError("distance changed between calls")
        print("sample", elapsed / batch_size, "", optimum, sep="\t", flush=True)
    print("version", version("oineus"), sep="\t")


def verify_pot(result, left, right, p, q):
    distance, pairs = result
    if pairs is None or (pairs.size and (
        pairs.ndim != 2 or pairs.shape[1] != 2
        or not np.issubdtype(pairs.dtype, np.integer) or np.any(pairs < -1)
    )):
        raise ValueError("invalid matching indices")
    pairs = pairs.reshape(-1, 2).astype(np.intp, copy=False)
    for side, points in enumerate((left, right)):
        ids = pairs[:, side]
        covered = np.sort(ids[ids != -1])
        if not np.array_equal(covered, np.arange(len(points))):
            raise ValueError("matching does not cover every point exactly once")
    paired = np.all(pairs >= 0, axis=1)
    if np.any(np.all(pairs == -1, axis=1)):
        raise ValueError("unexpected diagonal-to-diagonal pair")
    a, b = left[pairs[paired, 0]], right[pairs[paired, 1]]
    essential = np.isposinf(a[:, 1])
    if not np.array_equal(essential, np.isposinf(b[:, 1])):
        raise ValueError("invalid essential pair")
    ground = np.linalg.norm(a[~essential] - b[~essential], ord=q, axis=1)
    total = np.sum(ground**p) + np.sum(np.abs(a[essential, 0] - b[essential, 0])**p)
    for side, points in enumerate((left, right)):
        diagonal = points[pairs[pairs[:, 1 - side] == -1, side]]
        if np.any(~np.isfinite(diagonal)):
            raise ValueError("essential point matched to diagonal")
        width = diagonal[:, 1] - diagonal[:, 0]
        total += np.sum((width * 0.5 * 2**(1 / q))**p)
    if not isclose(total**(1 / p), distance, rel_tol=5e-13):
        raise ValueError("assignment weight differs from its stated distance")
    return distance


def pot_worker(left_path, right_path, repeats, p, q, batch_size=1):
    from gudhi.wasserstein import wasserstein_distance

    left, right = read_diagram(left_path), read_diagram(right_path)
    options = dict(order=p, internal_p=q, matching=True, keep_essential_parts=True)
    optimum = verify_pot(wasserstein_distance(left, right, **options), left, right, p, q)
    for _ in range(repeats):
        start = perf_counter()
        results = [wasserstein_distance(left, right, **options) for _ in range(batch_size)]
        elapsed = perf_counter() - start
        if any(verify_pot(result, left, right, p, q) != optimum for result in results):
            raise ValueError("distance changed between calls")
        print("sample", elapsed / batch_size, "", optimum, sep="\t", flush=True)
    print("version", f"GUDHI {version('gudhi')}, POT {version('POT')}", sep="\t")


def digest(path):
    with path.open("rb") as fd:
        return file_digest(fd, "sha256").hexdigest()


def arm_order(commands, block):
    arms = tuple(commands)
    offset = (block // 2) % len(arms) if len(arms) > 2 else 0
    order = arms[offset:] + arms[:offset]
    return order if block % 2 == 0 else order[::-1]


def compare(args):
    left, right = args.left.resolve(), args.right.resolve()
    sizes = [len(read_diagram(path)) for path in (left, right)]
    hashes = [digest(path) for path in (left, right)]
    pin = ["taskset", "-c", args.cpu]
    env = {**os.environ, "OPENBLAS_NUM_THREADS": "1", "OMP_NUM_THREADS": "1"}
    repeats = str(args.samples + 1)
    wasserstein = args.wasserstein is not None
    parameters = list(map(str, args.wasserstein)) if wasserstein else []
    batch = [str(args.batch_size)] if args.batch_size != 1 else []
    julia_batch_size = args.julia_batch_size or args.batch_size
    julia_batch = [str(julia_batch_size)] if julia_batch_size != 1 else []
    metric = {"metric": "wasserstein", "p": parameters[0], "q": parameters[1]} if wasserstein else {}
    peer = "gudhi-pot" if wasserstein else "oineus"
    worker = "--pot-worker" if wasserstein else "--worker"

    def julia_command(project):
        return pin + ["julia", "--startup-file=no", "-t1", f"--project={project.resolve()}",
                      HERE / "bench_bottleneck_matching.jl", left, right, repeats, *parameters, *julia_batch]

    commands = {"julia": julia_command(args.julia_project),
                peer: pin + [sys.executable, __file__, worker, left, right, repeats, *parameters, *batch]}
    if args.previous_project:
        commands["previous-julia"] = julia_command(args.previous_project)
    samples = {arm: [] for arm in commands}
    reference = None
    with TemporaryDirectory() as temp:
        for block in range(args.blocks):
            order = arm_order(commands, block)
            for arm in order:
                batch_size = args.batch_size if arm == peer else julia_batch_size
                output, _, rss = timed_process(commands[arm], env, Path(temp))
                measurements, allocations, distances = [], [], []
                engine_version = None
                for row in output.splitlines():
                    fields = row.split("\t")
                    if fields[0] == "version":
                        engine_version = fields[1]
                    elif fields[0] == "sample":
                        measurements.append(float(fields[1]))
                        allocations.append(int(fields[2]) if fields[2] else None)
                        distances.append(float(fields[3]))
                if len(measurements) != args.samples + 1 or engine_version is None:
                    raise RuntimeError(f"{arm} returned incomplete measurements in block {block + 1}")
                if reference is None:
                    reference = distances[0]
                if any(not isclose(value, reference, rel_tol=5e-13 if wasserstein else 0)
                       for value in distances):
                    raise RuntimeError(f"{arm} returned a different optimum in block {block + 1}")
                samples[arm].append(median(measurements[1:]))
                print(json.dumps({
                    "kind": "block", **metric, "block": block + 1, "order": order, "arm": arm,
                    "version": engine_version, "cpu": args.cpu, "sizes": sizes, "sha256": hashes,
                    "distance": reference, "warmup_seconds": measurements[0],
                    "samples_seconds": measurements[1:], "julia_managed_bytes": allocations[1:],
                    "peak_process_rss_kib": rss, "calls_per_sample": batch_size,
                    "full_assignments_checked": len(distances) * batch_size,
                }), flush=True)
    ratios = np.array(samples["julia"]) / samples[peer]
    rng = np.random.default_rng(86761)
    blocks = rng.integers(len(ratios), size=(20000, len(ratios)))
    interval = np.quantile(np.median(ratios[blocks], axis=1), [0.025, 0.975]).tolist()
    print(json.dumps({"kind": "summary", **metric, "sizes": sizes, "distance": reference,
                      "medians_of_block_medians_seconds": {arm: median(t) for arm, t in samples.items()},
                      **({"paired_previous_over_julia": (
                          np.array(samples["previous-julia"]) / samples["julia"]).tolist()}
                         if args.previous_project else {}),
                      f"paired_julia_over_{peer}": ratios.tolist(), "paired_95_percentile_interval": interval}))


if __name__ == "__main__":
    if sys.argv[1:2] == ["--worker"]:
        oineus_worker(sys.argv[2], sys.argv[3], *map(int, sys.argv[4:]))
    elif sys.argv[1:2] == ["--pot-worker"]:
        pot_worker(sys.argv[2], sys.argv[3], int(sys.argv[4]), *map(float, sys.argv[5:7]),
                   *map(int, sys.argv[7:]))
    else:
        parser = argparse.ArgumentParser(description=__doc__)
        parser.add_argument("left", type=Path)
        parser.add_argument("right", type=Path)
        parser.add_argument("--julia-project", type=Path, default=HERE.parents[1])
        parser.add_argument("--previous-project", type=Path)
        parser.add_argument("--wasserstein", nargs=2, type=float, metavar=("P", "Q"))
        parser.add_argument("--cpu", default="8")
        parser.add_argument("--blocks", type=int, default=6)
        parser.add_argument("--samples", type=int, default=3)
        parser.add_argument("--batch-size", type=int, default=1)
        parser.add_argument("--julia-batch-size", type=int)
        args = parser.parse_args()
        if (args.blocks < 2 or args.blocks % 2 or min(args.samples, args.batch_size) < 1
                or (args.julia_batch_size is not None and args.julia_batch_size < 1)):
            parser.error("use an even number of blocks and positive sample and batch counts")
        compare(args)
