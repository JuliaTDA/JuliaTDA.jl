"""Compare repeated ToMATo cuts on matching graphs, densities and partitions."""

import argparse
from hashlib import sha256
from importlib.metadata import version
from itertools import permutations
import json
import os
from pathlib import Path
from resource import RUSAGE_SELF, getrusage
from statistics import median
import subprocess
import sys
from time import perf_counter

import numpy as np

from compare_tomato_pipeline import make_points


JULIA_WORKER = r'''
using ToMATo, SHA
using ToMATo.Graphs: neighbors
using ToMATo.MetricSpaces: EuclideanSpace

function setup(points, radius, k, prepared)
    start = time_ns()
    graph, density = proximity_graph_and_density(points, radius; k)
    ranks = Vector{Float64}(undef, length(density))
    for (rank, vertex) in enumerate(sortperm(density))
        ranks[vertex] = rank
    end
    graph_done = time_ns()
    state = prepared ? ToMATo.prepare_tomato(graph, ranks) : nothing
    prepare_done = time_ns()
    cut = prepared ? τ -> ToMATo.tomato_labels(state, τ) :
        τ -> first(tomato(points, graph, ranks, τ))
    return graph, density, state, cut, (graph_done - start) / 1e9, (prepare_done - graph_done) / 1e9
end

function cuts(cut::F, thresholds, repeats) where {F}
    labels = Int[]
    for _ in 1:repeats, threshold in thresholds
        labels = cut(threshold)
    end
    return labels
end

function warm(points, radius, k, prepared, thresholds)
    cuts(setup(points, radius, k, prepared)[4], thresholds, 1)
    return nothing
end

function run(path, dimensions, n, radius, k, prepared, repeats, thresholds)
    points = EuclideanSpace(read!(path, Matrix{Float64}(undef, dimensions, n)))
    warm(points, radius, k, prepared, thresholds)
    graph, density, state, cut, geometry, preparation = setup(points, radius, k, prepared)
    series = @timed cuts(cut, thresholds, 1)
    peak_rss = only(split(line)[2] for line in eachline("/proc/self/status") if startswith(line, "VmHWM:"))
    query = prepared ? (@timed cuts(cut, thresholds, repeats)) : series
    inplace_seconds, inplace_bytes = "", ""
    if prepared
        buffer = similar(series.value)
        inplace_cut = τ -> ToMATo.tomato_labels!(buffer, state, τ)
        cuts(inplace_cut, thresholds, 1)
        GC.gc()
        inplace = @timed cuts(inplace_cut, thresholds, repeats)
        inplace_seconds = inplace.time
        inplace_bytes = inplace.bytes / repeats
    end
    digest = SHA.SHA2_256_CTX()
    buffer = Int64[]
    for i in eachindex(density)
        empty!(buffer)
        append!(buffer, (j - 1 for j in neighbors(graph, i)))
        push!(buffer, -1)
        SHA.update!(digest, reinterpret(UInt8, buffer))
    end
    graph_hash = bytes2hex(SHA.digest!(digest))
    density_hash = bytes2hex(sha256(reinterpret(UInt8, density)))
    partitions = map(thresholds) do threshold
        labels = cut(threshold)
        first = fill(n, n)
        for (i, label) in enumerate(labels)
            first[label] = min(first[label], i - 1)
        end
        bytes2hex(sha256(reinterpret(UInt8, first[labels])))
    end
    println(join((geometry, preparation, series.time, query.time, repeats, peak_rss,
                  query.bytes / repeats, graph_hash, density_hash, join(partitions, ','),
                  inplace_seconds, inplace_bytes, VERSION), '\t'))
end

run(ARGS[1], parse(Int, ARGS[2]), parse(Int, ARGS[3]), parse(Float64, ARGS[4]),
    parse(Int, ARGS[5]), ARGS[6] == "prepared", parse(Int, ARGS[7]), parse.(Float64, ARGS[8:end]))
'''


def peer_worker(path, dimensions, n, radius, k, repeats, thresholds):
    from gudhi.clustering.tomato import Tomato
    from scipy.spatial import cKDTree

    points = np.fromfile(path, dtype="<f8").reshape(n, dimensions)

    def setup():
        start = perf_counter()
        tree = cKDTree(points)
        graph = tree.query_ball_tree(tree, radius)
        distance, _ = tree.query(points, k=[k])
        density = 1.0 / (distance[:, 0] + 1e-10)
        ranks = np.empty(n, dtype=np.float64)
        ranks[np.argsort(density, kind="stable")] = np.arange(1, n + 1)
        graph_done = perf_counter()
        model = Tomato(graph_type="manual", density_type="manual").fit(graph, weights=ranks)
        return graph, density, model, graph_done - start, perf_counter() - graph_done

    def cuts(model, repeats):
        for _ in range(repeats):
            for threshold in thresholds:
                model.merge_threshold_ = threshold

    cuts(setup()[2], 1)
    graph, density, model, geometry, preparation = setup()
    started = perf_counter()
    cuts(model, 1)
    series = perf_counter() - started
    peak_rss = getrusage(RUSAGE_SELF).ru_maxrss
    started = perf_counter()
    cuts(model, repeats)
    query = perf_counter() - started

    digest = sha256()
    for i, adjacent in enumerate(graph):
        digest.update(np.asarray([*sorted(j for j in adjacent if j != i), -1], dtype="<i8"))
    partitions = []
    for threshold in thresholds:
        model.merge_threshold_ = threshold
        first = np.full(n, n, dtype="<i8")
        np.minimum.at(first, model.labels_, np.arange(n))
        partitions.append(sha256(first[model.labels_]).hexdigest())

    print(geometry, preparation, series, query, repeats, peak_rss, "", digest.hexdigest(),
          sha256(density).hexdigest(), ",".join(partitions), "", "",
          f"SciPy {version('scipy')}, GUDHI {version('gudhi')}", sep="\t")


def compare(args):
    points = make_points(args.points, args.dimensions, args.seed, args.fixture)
    args.output.mkdir(parents=True, exist_ok=True)
    representation = args.output / "points.bin"
    points.tofile(representation)
    worker_args = [str(representation.resolve()), str(args.dimensions), str(args.points),
                   str(args.radius), str(args.k)]
    thresholds = list(map(str, args.cutoffs))
    env = {**os.environ, "OPENBLAS_NUM_THREADS": "1", "OMP_NUM_THREADS": "1"}

    def julia(project, mode, repeats):
        return ["julia", "--startup-file=no", "-t1", f"--project={project.resolve()}",
                "-e", JULIA_WORKER, *worker_args, mode, str(repeats), *thresholds]

    commands = {
        "previous": julia(args.previous_project, "separate", 1),
        "prepared": julia(args.julia_project, "prepared", args.query_repeats),
        "scipy_gudhi": [sys.executable, __file__, "--peer-worker", *worker_args,
                        str(args.query_repeats), *thresholds],
    }
    fixture = {"fixture": args.fixture, "points": args.points, "dimensions": args.dimensions,
               "seed": args.seed, "input_sha256": sha256(points).hexdigest(), "radius": args.radius,
               "k": args.k, "cutoffs": args.cutoffs, "cpu_affinity": args.cpu,
               "numpy": version("numpy")}
    expected = None
    observations = {arm: [] for arm in commands}
    for block, order in enumerate(permutations(commands), start=1):
        for arm in order:
            result = subprocess.check_output(["taskset", "-c", args.cpu, *commands[arm]], env=env, text=True)
            fields = result.rstrip().split("\t")
            geometry, preparation, series, query, repeats, peak, allocated = fields[:7]
            graph, density, partitions, inplace, inplace_allocated, peer = fields[7:]
            signature = (graph, density, tuple(partitions.split(",")))
            if expected is None:
                expected = signature
            if signature != expected:
                raise RuntimeError(f"graph, density or cutoff partition differs for {arm} in block {block}")
            geometry, preparation, series, query = map(float, (geometry, preparation, series, query))
            timings = {"geometry": geometry, "preparation": preparation, "first_series": series,
                       "total": geometry + preparation + series, "repeated_series": query / int(repeats)}
            if inplace:
                timings["inplace_series"] = float(inplace) / int(repeats)
            observations[arm].append(timings)
            print(json.dumps({
                "kind": "tomato_cuts_block", **fixture, "block": block, "order": order,
                "arm": arm, "version": peer, "seconds": timings, "query_seconds": query,
                "query_repeats": int(repeats), "peak_rss_kib": int(peak),
                "allocated_bytes_per_series": float(allocated) if allocated else None,
                "inplace_query_seconds": float(inplace) if inplace else None,
                "inplace_allocated_bytes_per_series": float(inplace_allocated) if inplace_allocated else None,
                "graph_sha256": graph, "density_sha256": density, "partitions_sha256": signature[2],
            }), flush=True)
    print(json.dumps({"kind": "tomato_cuts_summary", **fixture,
                      "median_seconds": {arm: {key: median(x[key] for x in samples)
                                               for key in samples[0]}
                                         for arm, samples in observations.items()}}))


if __name__ == "__main__":
    if sys.argv[1:2] == ["--peer-worker"]:
        path, dimensions, n, radius, k, repeats, *thresholds = sys.argv[2:]
        peer_worker(path, int(dimensions), int(n), float(radius), int(k), int(repeats), list(map(float, thresholds)))
    else:
        parser = argparse.ArgumentParser(description=__doc__)
        parser.add_argument("points", type=int)
        parser.add_argument("dimensions", type=int, choices=(2, 3))
        parser.add_argument("radius", type=float)
        parser.add_argument("output", type=Path)
        parser.add_argument("--fixture", choices=("uniform", "islands"), default="uniform")
        parser.add_argument("--previous-project", type=Path, required=True)
        parser.add_argument("--julia-project", type=Path, default=Path(__file__).resolve().parents[2])
        parser.add_argument("--cutoffs", type=float, nargs="+", default=[0.5, 5.5, 20.5, 100.5, 500.5, 5000.5])
        parser.add_argument("--query-repeats", type=int, default=128)
        parser.add_argument("--k", type=int, default=10)
        parser.add_argument("--seed", type=int, default=20261127)
        parser.add_argument("--cpu", default="10")
        args = parser.parse_args()
        if not 1 <= args.k <= args.points or not np.isfinite(args.radius) or args.radius < 0:
            parser.error("require 1 <= k <= points and a finite nonnegative radius")
        if (args.query_repeats < 1 or len(args.cutoffs) < 2 or
                not all(np.isfinite(t) and t >= 0 for t in args.cutoffs) or
                sorted(set(args.cutoffs)) != args.cutoffs):
            parser.error("require distinct, increasing nonnegative finite cutoffs and positive repeats")
        compare(args)
