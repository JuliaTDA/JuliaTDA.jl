"""Compare unrestricted ToMATo clustering on the same graphs and densities."""

import argparse
from hashlib import sha256
from importlib.metadata import version
from itertools import permutations
import json
import os
from pathlib import Path
from statistics import median
import subprocess
import sys
from time import perf_counter

import numpy as np


JULIA_WORKER = r'''
using ToMATo, SHA
using ToMATo.Graphs: SimpleGraph, add_edge!
using ToMATo.MetricSpaces: EuclideanSpace

function run(layout, size, path, batch, previous_source)
    width = layout == "grid" ? size : 0
    n = iszero(width) ? size : width^2
    densities = read!(path, Vector{Float64}(undef, n))
    points = EuclideanSpace([Float64[i] for i in 1:n])
    graph = SimpleGraph(n)
    for i in 1:(n - 1)
        (iszero(width) || i % width != 0) && add_edge!(graph, i, i + 1)
        !iszero(width) && i + width <= n && add_edge!(graph, i, i + width)
    end
    if isempty(previous_source)
        fit = tomato
    else
        reference = Module(:TomatoReference)
        Core.eval(reference, :(using ToMATo: MetricSpace, Graph, neighbors))
        Base.include(reference, previous_source)
        fit = Base.invokelatest(getproperty, reference, :tomato)
    end
    return Base.invokelatest(measure, fit, points, graph, densities, batch)
end

function measure(fit, points, graph, densities, batch)
    fit(points, graph, densities)
    sample = @timed begin
        result = fit(points, graph, densities)
        for _ in 2:batch
            result = fit(points, graph, densities)
        end
        result
    end
    labels, modes = sample.value
    first = fill(length(labels), length(labels))
    for (i, label) in enumerate(labels)
        first[label] = min(first[label], i - 1)
    end
    partition = bytes2hex(sha256(reinterpret(UInt8, first[labels])))
    pairs = sort!(NTuple{2,Float64}[(b, d) for (b, d) in values(modes)])
    barcode = bytes2hex(sha256(reinterpret(UInt8, pairs)))
    println(join((sample.time, sample.bytes, length(pairs), partition, barcode, VERSION), '\t'))
end

run(ARGS[1], parse(Int, ARGS[2]), ARGS[3], parse(Int, ARGS[4]), ARGS[5])
'''


def graph_neighbors(layout, size):
    if layout == "path":
        return [tuple(j for j in (i - 1, i + 1) if 0 <= j < size) for i in range(size)]
    graph = []
    for i in range(size**2):
        row, col = divmod(i, size)
        neighbors = []
        if row:
            neighbors.append(i - size)
        if col:
            neighbors.append(i - 1)
        if col + 1 < size:
            neighbors.append(i + 1)
        if row + 1 < size:
            neighbors.append(i + size)
        graph.append(neighbors)
    return graph


def gudhi_worker(layout, size, path, batch):
    from gudhi.clustering.tomato import Tomato

    graph = graph_neighbors(layout, size)
    weights = np.fromfile(path, dtype="<f8")

    def fit():
        return Tomato(graph_type="manual", density_type="manual", merge_threshold=np.inf).fit(
            graph, weights=weights
        )

    fit()
    start = perf_counter()
    for _ in range(batch):
        result = fit()
    seconds = perf_counter() - start
    first = np.full(len(weights), len(weights), dtype="<i8")
    np.minimum.at(first, result.labels_, np.arange(len(weights)))
    partition = sha256(first[result.labels_]).hexdigest()
    peaks = result.max_weight_per_cc_
    pairs = np.vstack((result.diagram_, np.column_stack((peaks, np.full(len(peaks), np.inf)))))
    order = np.lexsort((pairs[:, 1], pairs[:, 0]))
    barcode = sha256(pairs[order].astype("<f8", copy=False)).hexdigest()
    print(seconds, "", len(pairs), partition, barcode, version("gudhi"), sep="\t")


def compare(args):
    n = args.size**2 if args.layout == "grid" else args.size
    rng = np.random.default_rng(args.seed)
    grades = rng.random(n) if args.density == "continuous" else (rng.permutation(n) + 1) / n
    density = (1 + grades).astype("<f8", copy=False)
    args.output.mkdir(parents=True, exist_ok=True)
    fixture = args.output / f"{args.layout}-{args.size}-{args.seed}-{args.density}.bin"
    density.tofile(fixture)
    checksum = sha256(density).hexdigest()
    worker_args = [args.layout, str(args.size), fixture.resolve(), str(args.batch)]
    julia = ["julia", "--startup-file=no", "-t1", f"--project={args.julia_project.resolve()}",
             "-e", JULIA_WORKER, *worker_args]
    commands = {
        "previous": [*julia, str(args.previous_source.resolve())],
        "optimized": [*julia, ""],
        "gudhi": [sys.executable, __file__, "--gudhi-worker", *worker_args],
    }
    env = {**os.environ, "OPENBLAS_NUM_THREADS": "1", "OMP_NUM_THREADS": "1"}
    observations = {arm: [] for arm in commands}
    signature = None
    for block, order in enumerate(permutations(commands), start=1):
        for arm in order:
            stdout = subprocess.check_output(["taskset", "-c", args.cpu, *commands[arm]], env=env, text=True)
            seconds, allocation, modes, partition, barcode, package_version = stdout.rstrip().split("\t")
            observed = (modes, partition, barcode)
            if signature is None:
                signature = observed
            if observed != signature:
                raise RuntimeError(f"partition or merge diagram changed for {arm} in block {block}")
            seconds_per_call = float(seconds) / args.batch
            observations[arm].append(seconds_per_call)
            print(json.dumps({
                "kind": "tomato_block", "layout": args.layout, "size": args.size, "vertices": n,
                "seed": args.seed, "density": args.density, "density_sha256": checksum,
                "block": block, "order": order,
                "arm": arm, "version": package_version, "cpu_affinity": args.cpu,
                "batch": args.batch, "seconds_per_call": seconds_per_call,
                "allocated_bytes_per_call": int(allocation) / args.batch if allocation else None,
                "modes": int(modes), "partition_sha256": partition, "merge_diagram_sha256": barcode,
            }), flush=True)
    print(json.dumps({
        "kind": "tomato_summary", "layout": args.layout, "size": args.size, "vertices": n,
        "density": args.density,
        "median_seconds": {arm: median(times) for arm, times in observations.items()},
    }))


if __name__ == "__main__":
    if sys.argv[1:2] == ["--gudhi-worker"]:
        layout, size, path, batch = sys.argv[2:]
        gudhi_worker(layout, int(size), path, int(batch))
    else:
        parser = argparse.ArgumentParser(description=__doc__)
        parser.add_argument("layout", choices=("path", "grid"))
        parser.add_argument("size", type=int, help="vertex count for a path or side length for a square grid")
        parser.add_argument("output", type=Path)
        parser.add_argument("--previous-source", type=Path, required=True)
        parser.add_argument("--julia-project", type=Path, default=Path(__file__).resolve().parents[2])
        parser.add_argument("--seed", type=int, default=20261127)
        parser.add_argument("--density", choices=("permuted", "continuous"), default="permuted")
        parser.add_argument("--cpu", default="10")
        parser.add_argument("--batch", type=int, default=3)
        opts = parser.parse_args()
        if opts.size < 2 or opts.batch < 1:
            parser.error("size must be at least two and batch must be positive")
        compare(opts)
