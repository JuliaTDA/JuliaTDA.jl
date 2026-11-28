"""Compare ToMATo from Euclidean points through clustering."""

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


JULIA_WORKER = r'''
using ToMATo, SHA
using ToMATo.Graphs: ne, neighbors
using ToMATo.MetricSpaces: EuclideanSpace

const STAGES = ("graph", "density", "ranks", "clustering")

function pipeline(points, radius, k, timings, combined, cutoff)
    start = time_ns()
    if combined
        graph, density = ToMATo.proximity_graph_and_density(points, radius; k)
        graph_done = start # The driver reports the sum for the combined geometry stage.
    else
        graph = proximity_graph(points, radius; min_k_ball=0, max_k_ball=length(points))
        graph_done = time_ns()
        density = ToMATo.knn_density(points; k)
    end
    density_done = time_ns()
    ranks = Vector{Float64}(undef, length(points))
    for (rank, i) in enumerate(sortperm(density))
        ranks[i] = rank
    end
    ranks_done = time_ns()
    labels, modes = tomato(points, graph, ranks, cutoff)
    clustering_done = time_ns()
    ticks = (start, graph_done, density_done, ranks_done, clustering_done)
    for i in eachindex(STAGES)
        timings[i] += (ticks[i + 1] - ticks[i]) / 1e9
    end
    return graph, density, labels, modes
end

function run(path, dimensions, n, radius, k, batch, combined, cutoff)
    points = EuclideanSpace(read!(path, Matrix{Float64}(undef, dimensions, n)))
    timings = zeros(length(STAGES))
    pipeline(points, radius, k, timings, combined, cutoff)
    fill!(timings, 0)
    sample = @timed begin
        result = pipeline(points, radius, k, timings, combined, cutoff)
        for _ in 2:batch
            result = pipeline(points, radius, k, timings, combined, cutoff)
        end
        result
    end
    graph, density, labels, modes = sample.value
    peak_rss = only(split(line)[2] for line in eachline("/proc/self/status") if startswith(line, "VmHWM:"))
    checksum = SHA.SHA2_256_CTX()
    buffer = Int64[]
    for v in eachindex(density)
        empty!(buffer)
        append!(buffer, (w - 1 for w in neighbors(graph, v)))
        push!(buffer, -1)
        SHA.update!(checksum, reinterpret(UInt8, buffer))
    end
    graph_hash = bytes2hex(SHA.digest!(checksum))
    density_hash = bytes2hex(sha256(reinterpret(UInt8, density)))
    first = fill(n, n)
    for (i, label) in enumerate(labels)
        first[label] = min(first[label], i - 1)
    end
    partition_hash = bytes2hex(sha256(reinterpret(UInt8, first[labels])))
    pairs = sort!(NTuple{2,Float64}[(b, d) for (b, d) in values(modes)])
    diagram_hash = bytes2hex(sha256(reinterpret(UInt8, pairs)))
    println(join((sample.time, timings..., sample.bytes, peak_rss, ne(graph), length(pairs),
                  graph_hash, density_hash, partition_hash, diagram_hash, VERSION), '\t'))
end

run(ARGS[1], parse(Int, ARGS[2]), parse(Int, ARGS[3]), parse(Float64, ARGS[4]),
    parse(Int, ARGS[5]), parse(Int, ARGS[6]), ARGS[7] == "combined", parse(Float64, ARGS[8]))
'''

STAGES = ("graph", "density", "ranks", "clustering")


def peer_worker(path, dimensions, n, radius, k, batch, cutoff):
    from gudhi.clustering.tomato import Tomato
    from scipy.spatial import cKDTree

    points = np.fromfile(path, dtype="<f8").reshape(n, dimensions)

    def pipeline(timings):
        start = perf_counter()
        tree = cKDTree(points)
        graph = tree.query_ball_tree(tree, radius)
        graph_done = perf_counter()
        distances, _ = tree.query(points, k=[k])
        density = 1.0 / (distances[:, 0] + 1e-10)
        density_done = perf_counter()
        ranks = np.empty(n, dtype=np.float64)
        ranks[np.argsort(density, kind="stable")] = np.arange(1, n + 1)
        ranks_done = perf_counter()
        result = Tomato(graph_type="manual", density_type="manual", merge_threshold=cutoff).fit(
            graph, weights=ranks
        )
        clustering_done = perf_counter()
        ticks = (start, graph_done, density_done, ranks_done, clustering_done)
        for i in range(len(STAGES)):
            timings[i] += ticks[i + 1] - ticks[i]
        return graph, density, result

    pipeline([0.0] * len(STAGES))
    timings = [0.0] * len(STAGES)
    start = perf_counter()
    for _ in range(batch):
        graph, density, result = pipeline(timings)
    seconds = perf_counter() - start
    peak_rss = getrusage(RUSAGE_SELF).ru_maxrss

    checksum = sha256()
    for v, neighbors in enumerate(graph):
        neighbors = sorted(w for w in neighbors if w != v)
        checksum.update(np.asarray([*neighbors, -1], dtype="<i8"))
    graph_hash = checksum.hexdigest()
    density_hash = sha256(density.astype("<f8", copy=False)).hexdigest()
    first = np.full(n, n, dtype="<i8")
    np.minimum.at(first, result.labels_, np.arange(n))
    partition_hash = sha256(first[result.labels_]).hexdigest()
    peaks = result.max_weight_per_cc_
    pairs = np.vstack((result.diagram_, np.column_stack((peaks, np.full(len(peaks), np.inf)))))
    order = np.lexsort((pairs[:, 1], pairs[:, 0]))
    diagram_hash = sha256(pairs[order].astype("<f8", copy=False)).hexdigest()
    edges = (sum(map(len, graph)) - n) // 2
    versions = f"SciPy {version('scipy')}, GUDHI {version('gudhi')}"
    print(seconds, *timings, "", peak_rss, edges, len(pairs), graph_hash, density_hash,
          partition_hash, diagram_hash, versions, sep="\t")


def make_points(n, dimensions, seed, fixture):
    rng = np.random.default_rng(seed)
    # Dyadic coordinates keep squared Euclidean distances exact in Float64
    # in all three supported dimensions.
    scale = 1 << 24
    if fixture == "islands":
        grid = 16
        centers = rng.integers(0, grid, size=(n, dimensions)) * (scale // grid)
        coordinates = centers + rng.integers(0, scale // (4 * grid), size=centers.shape)
    else:
        coordinates = rng.integers(0, scale, size=(n, dimensions))
    return (coordinates / scale).astype("<f8", copy=False)


def compare(args):
    points = make_points(args.points, args.dimensions, args.seed, args.fixture)
    args.output.mkdir(parents=True, exist_ok=True)
    data = args.output / "points.bin"
    points.tofile(data)
    worker_args = [str(data.resolve()), str(args.dimensions), str(args.points),
                   str(args.radius), str(args.k), str(args.batch)]
    env = {**os.environ, "OPENBLAS_NUM_THREADS": "1", "OMP_NUM_THREADS": "1"}

    def julia(project, combined=False):
        return ["julia", "--startup-file=no", "-t1", f"--project={project.resolve()}",
                "-e", JULIA_WORKER, *worker_args, "combined" if combined else "separate", str(args.cutoff)]

    commands = {
        "previous": julia(args.previous_project, args.combined == "both"),
        "optimized": julia(args.julia_project, args.combined is not None),
        "scipy_gudhi": [sys.executable, __file__, "--peer-worker", *worker_args, str(args.cutoff)],
    }
    stages = ("graph_and_density", "ranks", "clustering") if args.combined else STAGES
    observations = {arm: {stage: [] for stage in ("total", *stages)} for arm in commands}
    checksums = ("graph_sha256", "density_sha256", "partition_sha256", "merge_diagram_sha256")
    expected = None
    expected_diagrams = {}
    fixture = {"fixture": args.fixture, "points": args.points, "dimensions": args.dimensions,
               "seed": args.seed, "input_sha256": sha256(points).hexdigest(),
               "radius": args.radius, "k": args.k, "batch": args.batch,
               "cpu_affinity": args.cpu, "numpy": version("numpy")}
    if args.combined:
        fixture["optimized_geometry"] = "combined"
    if args.combined == "both":
        fixture["previous_geometry"] = "combined"
    finite = np.isfinite(args.cutoff)
    if finite:
        fixture["cutoff"] = args.cutoff
    for block, order in enumerate(permutations(commands), start=1):
        for arm in order:
            stdout = subprocess.check_output(["taskset", "-c", args.cpu, *commands[arm]], env=env, text=True)
            total, *fields = stdout.rstrip().split("\t")
            graph, density, ranks, clustering, allocation, peak_rss, edges, modes, *tail = fields
            signatures = dict(zip(checksums, tail[:-1], strict=True))
            signature = (edges, *(signatures[name] for name in checksums[:3]))
            if expected is None:
                expected = signature
            elif signature != expected:
                raise RuntimeError(f"output differs for {arm} in block {block}: {signature} vs {expected}")
            # Julia records accepted merges. GUDHI retains its full diagram
            # when cutting the hierarchy, so only their partitions are common.
            diagram_kind = "full" if not finite else "gudhi" if arm == "scipy_gudhi" else "julia"
            diagram = (modes, signatures["merge_diagram_sha256"])
            if expected_diagrams.setdefault(diagram_kind, diagram) != diagram:
                raise RuntimeError(f"merge diagram differs for {arm} in block {block}")
            durations = (float(graph) + float(density), ranks, clustering) if args.combined else (
                graph, density, ranks, clustering
            )
            timings = {stage: float(seconds) / args.batch for stage, seconds in
                       zip(("total", *stages), (total, *durations), strict=True)}
            for stage, seconds in timings.items():
                observations[arm][stage].append(seconds)
            print(json.dumps({
                "kind": "tomato_pipeline_block", **fixture,
                "block": block, "order": order, "arm": arm, "version": tail[-1],
                "seconds_per_call": timings, "peak_rss_kib": int(peak_rss),
                "allocated_bytes_per_call": int(allocation) / args.batch if allocation else None,
                "edges": int(edges), "modes": int(modes), **signatures,
            }), flush=True)
    print(json.dumps({
        "kind": "tomato_pipeline_summary", **fixture,
        "median_seconds_per_call": {arm: {stage: median(samples) for stage, samples in stages.items()}
                                    for arm, stages in observations.items()},
    }))


if __name__ == "__main__":
    if sys.argv[1:2] == ["--peer-worker"]:
        path, dimensions, n, radius, k, batch, cutoff = sys.argv[2:]
        peer_worker(path, int(dimensions), int(n), float(radius), int(k), int(batch), float(cutoff))
    else:
        parser = argparse.ArgumentParser(description=__doc__)
        parser.add_argument("points", type=int)
        parser.add_argument("dimensions", type=int, choices=(2, 3))
        parser.add_argument("radius", type=float)
        parser.add_argument("output", type=Path)
        parser.add_argument("--fixture", choices=("uniform", "islands"), default="uniform")
        parser.add_argument("--previous-project", type=Path, required=True)
        parser.add_argument("--julia-project", type=Path, default=Path(__file__).resolve().parents[2])
        parser.add_argument("--k", type=int, default=10)
        parser.add_argument("--seed", type=int, default=20261127)
        parser.add_argument("--cpu", default="10")
        parser.add_argument("--batch", type=int, default=1)
        parser.add_argument("--combined", nargs="?", const="optimized", choices=("optimized", "both"),
                            help="benchmark joint graph and density in one or both Julia projects")
        parser.add_argument("--cutoff", type=float, default=np.inf,
                            help="prominence cutoff in density ranks")
        args = parser.parse_args()
        if not 1 <= args.k <= args.points or args.batch < 1 or not np.isfinite(args.radius) or args.radius < 0:
            parser.error("require 1 <= k <= points, a positive batch size and a finite nonnegative radius")
        if not args.cutoff >= 0:
            parser.error("require a nonnegative cutoff")
        compare(args)
