"""Compare direct ToMATo preparation with a materialized radius graph."""

import argparse
from hashlib import sha256
from itertools import permutations
import json
import os
from pathlib import Path
from statistics import median
import subprocess
import sys
from time import perf_counter

import numpy as np

import compare_tomato_cuts
from compare_tomato_pipeline import make_points


JULIA_WORKER = r'''
using ToMATo, SHA
using ToMATo.MetricSpaces: EuclideanSpace

function ranks!(density)
    for (rank, vertex) in enumerate(sortperm(density))
        density[vertex] = rank
    end
    return density
end

function prepare(points, radius, k, ::Val{false}, transform)
    graph, density = proximity_graph_and_density(points, radius; k)
    return prepare_tomato(graph, transform(density))
end

function prepare(points, radius, k, ::Val{true}, transform)
    return prepare_tomato(points, radius; k, density_transform=transform)
end

function cuts(prepared, cutoffs)
    labels = Int32[]
    for cutoff in cutoffs
        labels = tomato_labels(prepared, cutoff)
    end
    return labels
end

function warm(points, radius, k, arm, transform, cutoffs)
    cuts(prepare(points, radius, k, arm, transform), cutoffs)
    return nothing
end

function run(path, dimensions, n, radius, k, arm, transform, warmed, cutoffs)
    points = EuclideanSpace(read!(path, Matrix{Float64}(undef, dimensions, n)))
    warmed && warm(points, radius, k, arm, transform, cutoffs)
    started = time_ns()
    prepared = @timed prepare(points, radius, k, arm, transform)
    queries = @timed cuts(prepared.value, cutoffs)
    total = (time_ns() - started) / 1e9
    peak = only(split(line)[2] for line in eachline("/proc/self/status") if startswith(line, "VmHWM:"))
    hashes = map(cutoffs) do cutoff
        labels = tomato_labels(prepared.value, cutoff)
        first = fill(n, n)
        for (i, label) in enumerate(labels)
            first[label] = min(first[label], i - 1)
        end
        bytes2hex(sha256(reinterpret(UInt8, first[labels])))
    end
    println(join((total, prepared.time, queries.time, peak,
                  prepared.bytes + queries.bytes, join(hashes, ','), VERSION), '\t'))
end

warm_run = ARGS[7] == "warm"
run(ARGS[1], parse(Int, ARGS[2]), parse(Int, ARGS[3]), parse(Float64, ARGS[4]),
    parse(Int, ARGS[5]), Val(ARGS[6] == "compact"), warm_run ? ranks! : identity,
    warm_run, parse.(Float64, ARGS[8:end]))
'''


def compare(args):
    points = make_points(args.points, args.dimensions, args.seed, args.fixture)
    args.output.mkdir(parents=True, exist_ok=True)
    representation = args.output / "points.bin"
    points.tofile(representation)
    details = [str(representation.resolve()), str(args.dimensions), str(args.points),
               str(args.radius), str(args.k)]
    mode = "cold" if args.cold else "warm"
    cutoffs = [0.0, 1.0, 2.0, 4.0, 8.0, 16.0] if args.cold else [0.5, 5.5, 20.5, 100.5, 500.5, 5000.5]
    thresholds = list(map(str, cutoffs))
    env = {**os.environ, "OPENBLAS_NUM_THREADS": "1", "OMP_NUM_THREADS": "1"}

    def julia(project, arm):
        return ["julia", "--startup-file=no", "-t1", f"--project={project.resolve()}",
                "-e", JULIA_WORKER, *details, arm, mode, *thresholds]

    previous_mode = "compact" if args.previous_direct else "previous"
    commands = {
        "previous": julia(args.previous_project, previous_mode),
        "compact": julia(args.julia_project, "compact"),
    }
    if not args.cold:
        commands["scipy_gudhi"] = [sys.executable, str(Path(compare_tomato_cuts.__file__).resolve()),
                                  "--peer-worker", *details, "1", *thresholds]

    fixture = {"fixture": args.fixture, "points": args.points, "dimensions": args.dimensions,
               "input_sha256": sha256(points).hexdigest(), "seed": args.seed, "radius": args.radius,
               "k": args.k, "cutoffs": cutoffs, "cpu_affinity": args.cpu, "mode": mode,
               "numpy": np.__version__}
    orders = list(permutations(commands))
    if args.cold:
        orders *= 3
    expected = None
    observations = {arm: [] for arm in commands}
    for block, order in enumerate(orders, start=1):
        for arm in order:
            started = perf_counter()
            result = subprocess.check_output(["taskset", "-c", args.cpu, *commands[arm]], env=env, text=True)
            worker_seconds = perf_counter() - started
            fields = result.rstrip().split("\t")
            if arm == "scipy_gudhi":
                geometry, preparation, queries = map(float, fields[:3])
                prep, total = geometry + preparation, geometry + preparation + queries
                peak, hashes, version = fields[5], fields[9], fields[-1]
                allocated = None
            else:
                total, prep, queries = map(float, fields[:3])
                peak, allocated, hashes, version = fields[3:]
                allocated = int(allocated)
            partitions = hashes.split(",")
            if expected is None:
                expected = partitions
            if partitions != expected:
                raise RuntimeError(f"partition mismatch for {arm} in block {block}")
            row = {"kind": "tomato_preparation_block", **fixture, "block": block, "order": order,
                   "arm": arm, "version": version, "total_seconds": total, "preparation_seconds": prep,
                   "query_seconds": queries, "worker_seconds": worker_seconds, "peak_rss_kib": int(peak),
                   "allocated_bytes": allocated, "partitions_sha256": partitions}
            observations[arm].append(row)
            print(json.dumps(row), flush=True)

    metrics = ("total_seconds", "preparation_seconds", "query_seconds", "worker_seconds",
               "peak_rss_kib", "allocated_bytes")
    print(json.dumps({"kind": "tomato_preparation_summary", **fixture, "median": {
        arm: {key: median(row[key] for row in rows) for key in metrics if rows[0][key] is not None}
        for arm, rows in observations.items()
    }}))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("points", type=int)
    parser.add_argument("dimensions", type=int, choices=(2, 3))
    parser.add_argument("radius", type=float)
    parser.add_argument("output", type=Path)
    parser.add_argument("--previous-project", type=Path, required=True)
    parser.add_argument("--previous-direct", action="store_true",
                        help="use direct preparation in both Julia arms")
    parser.add_argument("--julia-project", type=Path, default=Path(__file__).resolve().parents[2])
    parser.add_argument("--fixture", choices=("uniform", "islands"), default="uniform")
    parser.add_argument("--seed", type=int, required=True)
    parser.add_argument("--cpu", default="10")
    parser.add_argument("--k", type=int, default=10)
    parser.add_argument("--cold", action="store_true", help="compare Julia first calls with raw densities")
    args = parser.parse_args()
    if not 1 <= args.k <= args.points or not np.isfinite(args.radius) or args.radius < 0:
        parser.error("require 1 <= k <= points and a finite nonnegative radius")
    compare(args)
