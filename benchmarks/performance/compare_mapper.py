"""Compare Mapper pullbacks and nerve construction with identical lens bounds."""

import argparse
from contextlib import ExitStack
from hashlib import sha256
from importlib.metadata import version
from itertools import permutations
import json
import os
from pathlib import Path
import resource
from statistics import median
import subprocess
import sys
from time import perf_counter

import numpy as np


JULIA_WORKER = r'''
using TDAmapper, SHA
using TDAmapper.ImageCovers, TDAmapper.IntervalCovers
using TDAmapper.Refiners, TDAmapper.Nerves
using TDAmapper.Graphs: edges, src, dst

function signature(result, canonical)
    order = canonical ? sortperm(result.C) : eachindex(result.C)
    checksum = SHA.SHA2_256_CTX()
    for i in order
        node = result.C[i]
        SHA.update!(checksum, reinterpret(UInt8, Int64[length(node)]))
        SHA.update!(checksum, reinterpret(UInt8, node))
    end
    links = SHA.SHA2_256_CTX()
    ranks = canonical ? invperm(order) : order
    pairs = sort!([minmax(ranks[src(e)], ranks[dst(e)]) for e in edges(result.g)])
    for (a, b) in pairs
        SHA.update!(links, reinterpret(UInt8, Int64[a, b]))
    end
    return length(result.C), bytes2hex(SHA.digest!(checksum)), bytes2hex(SHA.digest!(links))
end

function signature(labels::Vector{Int}, canonical)
    ranks = zeros(Int, length(labels))
    groups = 0
    output = similar(labels)
    for (i, label) in enumerate(labels)
        if iszero(ranks[label])
            groups += 1
            ranks[label] = groups
        end
        output[i] = ranks[label]
    end
    return groups, bytes2hex(sha256(reinterpret(UInt8, output))), ""
end

function run(folder, n, dimensions, cells, batch, radius, min_samples, stage)
    lens = read!(joinpath(folder, "lens.bin"), Matrix{Float64}(undef, dimensions, n))
    points = EuclideanSpace(lens)
    refiner = iszero(radius) ? Trivial() : DBscan(; radius, min_neighbors=min_samples)
    stage == "dbscan" && return measure(() -> refiner(points), batch, true)
    bounds = read!(joinpath(folder, "bounds.bin"), Array{Float64}(undef, 2, cells, dimensions))
    intervals(axis) = [Interval(bounds[1, j, axis], bounds[2, j, axis]) for j in 1:cells]
    if dimensions == 1
        cover = R1Cover(f_X=vec(lens), U=intervals(1))
    else
        values = [(lens[1, i], lens[2, i]) for i in axes(lens, 2)]
        cover = R2Cover(values, ManualCover(intervals(1)), ManualCover(intervals(2)))
    end
    return measure(() -> mapper(points, cover, refiner, SimpleNerve()), batch, !iszero(radius))
end

function measure(fit, batch, canonical)
    fit()
    println("ready")
    flush(stdout)
    for request in eachline(stdin)
        request == "measure" || break
        sample = @timed begin
            result = fit()
            for _ in 2:batch
                result = fit()
            end
            result
        end
        peak = split(first(filter(line -> startswith(line, "VmHWM:"), readlines("/proc/self/status"))))[2]
        println(join((sample.time / batch, sample.bytes ÷ batch, peak, signature(sample.value, canonical)..., VERSION), '\t'))
        flush(stdout)
    end
end

run(ARGS[1], parse.(Int, ARGS[2:5])..., parse(Float64, ARGS[6]), parse(Int, ARGS[7]), ARGS[8])
'''


def peer_cover(lens, cells):
    from kmapper import Cover

    class FixedCover(Cover):
        def fit(self, data):
            return self.centers_

    cover = FixedCover(n_cubes=cells, perc_overlap=0.25)
    Cover.fit(cover, np.c_[np.arange(len(lens)), lens])
    return cover


def peer_worker(folder, n, dimensions, cells, batch, radius, min_samples, stage):
    from kmapper import GraphNerve, KeplerMapper
    from sklearn.cluster import DBSCAN

    class OneCluster:
        def get_params(self):
            return {"n_clusters": 1}

        def fit_predict(self, points):
            return np.zeros(len(points), dtype=int)

    class GroupedNoise:
        def get_params(self):
            return {"n_clusters": 1}

        def fit_predict(self, points):
            labels = clustering.fit_predict(points)
            labels[labels < 0] = labels.max() + 1
            return labels

    lens = np.fromfile(folder / "lens.bin", dtype="<f8").reshape(n, dimensions)
    if radius:
        clustering = DBSCAN(eps=radius, min_samples=min_samples, n_jobs=1)
    if stage == "dbscan":
        fit = lambda: GroupedNoise().fit_predict(lens)
        peer_version = version("scikit-learn")
    else:
        cover = peer_cover(lens, cells)
        mapper = KeplerMapper()
        clusterer = GroupedNoise() if radius else OneCluster()
        nerve = GraphNerve()
        fit = lambda: mapper.map(lens, clusterer=clusterer, cover=cover, nerve=nerve)
        peer_version = version("kmapper")

    fit()
    print("ready", flush=True)
    for request in sys.stdin:
        if request.strip() != "measure":
            break
        start = perf_counter()
        for _ in range(batch):
            result = fit()
        elapsed = (perf_counter() - start) / batch
        peak = resource.getrusage(resource.RUSAGE_SELF).ru_maxrss
        if stage == "dbscan":
            _, first, ranks = np.unique(result, return_index=True, return_inverse=True)
            ids = (first.argsort().argsort()[ranks] + 1).astype("<i8", copy=False)
            print(elapsed, "", peak, len(first), sha256(ids).hexdigest(), "", peer_version, sep="\t", flush=True)
            continue
        order = sorted(result["nodes"], key=result["nodes"].__getitem__) if radius else result["nodes"]
        index = {key: i for i, key in enumerate(order, start=1)}
        vertices = sha256()
        for key in order:
            members = result["nodes"][key]
            vertices.update(np.array([len(members)], dtype="<i8"))
            vertices.update(np.asarray(members, dtype="<i8") + 1)
        links = sorted(tuple(sorted((index[first], index[second])))
                       for first, others in result["links"].items() for second in others)
        print(elapsed, "", peak, len(index), vertices.hexdigest(),
              sha256(np.asarray(links, dtype="<i8")).hexdigest(), peer_version, sep="\t", flush=True)


def compare(args):
    folder = args.output.resolve()
    folder.mkdir(parents=True, exist_ok=True)
    rng = np.random.default_rng(args.seed)
    if args.lens == "annulus":
        angle = rng.uniform(0.0, 2 * np.pi, args.points)
        radius = rng.uniform(0.42, 0.5, args.points)
        lens = radius[:, None] * np.column_stack((np.cos(angle), np.sin(angle)))
    elif args.lens == "islands":
        width = int(np.ceil(np.sqrt(args.groups)))
        groups = np.arange(args.points) % args.groups
        centers = np.column_stack((groups % width, groups // width))
        lens = (centers + rng.uniform(-0.035, 0.035, centers.shape)) / width
    else:
        lens = rng.random((args.points, args.dimensions))
    lens = lens.astype("<f8", copy=False)
    lens.tofile(folder / "lens.bin")
    input_hash, bounds_hash = sha256(lens).hexdigest(), None
    if args.stage == "mapper":
        cover = peer_cover(lens, args.cells)
        centers = np.asarray(cover.centers_)
        bounds = np.empty((args.dimensions, args.cells, 2), dtype="<f8")
        for axis in range(args.dimensions):
            axis_centers = np.unique(centers[:, axis])
            bounds[axis, :, 0] = axis_centers - cover.radius_[axis]
            bounds[axis, :, 1] = axis_centers + cover.radius_[axis]
        bounds.tofile(folder / "bounds.bin")
        bounds_hash = sha256(bounds).hexdigest()
    del lens

    worker_args = [folder, *map(str, (args.points, args.dimensions, args.cells, args.batch,
                                     args.dbscan_radius, args.min_samples)), args.stage]

    def julia(project):
        return ["julia", "--startup-file=no", "-t1", f"--project={project.resolve()}",
                "-e", JULIA_WORKER, *worker_args]

    commands = {
        "previous": julia(args.previous_project),
        "optimized": julia(args.julia_project),
        "sklearn" if args.stage == "dbscan" else "kepler": [sys.executable, __file__, "--peer-worker", *worker_args],
    }
    env = {**os.environ, "OPENBLAS_NUM_THREADS": "1", "OMP_NUM_THREADS": "1"}
    times = {arm: [] for arm in commands}
    signature = None
    with ExitStack() as stack:
        workers = {}
        for arm, command in commands.items():
            worker = stack.enter_context(subprocess.Popen(
                ["taskset", "-c", args.cpu, *command], env=env, text=True,
                stdin=subprocess.PIPE, stdout=subprocess.PIPE,
            ))
            if worker.stdout.readline().strip() != "ready":
                raise RuntimeError(f"{arm} failed during warm-up")
            workers[arm] = worker
        for block, order in enumerate(permutations(commands), start=1):
            for arm in order:
                worker = workers[arm]
                worker.stdin.write("measure\n")
                worker.stdin.flush()
                fields = worker.stdout.readline().rstrip().split("\t")
                if len(fields) != 7:
                    raise RuntimeError(f"{arm} failed in block {block}")
                seconds, allocated, peak, nodes, members, edges, package_version = fields
                observed = (nodes, members, edges)
                if signature is None:
                    signature = observed
                if signature != observed:
                    raise RuntimeError(f"cover memberships or nerve edges changed for {arm} in block {block}")
                times[arm].append(float(seconds))
                print(json.dumps({
                    "kind": "mapper_block", "points": args.points, "dimensions": args.dimensions,
                    "cells_per_axis": args.cells, "lens": args.lens, "seed": args.seed, "overlap": 0.25,
                    "stage": args.stage, "dbscan_radius": args.dbscan_radius, "min_samples": args.min_samples,
                    "fixture_groups": args.groups if args.lens == "islands" else None,
                    "block": block, "order": order, "arm": arm, "version": package_version,
                    "cpu_affinity": args.cpu, "batch": args.batch, "input_sha256": input_hash,
                    "bounds_sha256": bounds_hash, "nodes": int(nodes), "members_sha256": members,
                    "edges_sha256": edges, "seconds_per_call": float(seconds),
                    "peak_rss_kib": int(peak),
                    "allocated_bytes_per_call": int(allocated) if allocated else None,
                }), flush=True)
    print(json.dumps({"kind": "mapper_summary", "points": args.points, "dimensions": args.dimensions,
                      "cells_per_axis": args.cells, "lens": args.lens, "stage": args.stage,
                      "median_seconds": {arm: median(values) for arm, values in times.items()}}))


if __name__ == "__main__":
    if sys.argv[1:2] == ["--peer-worker"]:
        peer_worker(Path(sys.argv[2]), *map(int, sys.argv[3:7]), float(sys.argv[7]), int(sys.argv[8]), sys.argv[9])
    else:
        parser = argparse.ArgumentParser(description=__doc__)
        parser.add_argument("points", type=int)
        parser.add_argument("dimensions", type=int, choices=(1, 2))
        parser.add_argument("cells", type=int, help="number of intervals per axis")
        parser.add_argument("output", type=Path)
        parser.add_argument("--previous-project", type=Path, required=True)
        parser.add_argument("--julia-project", type=Path, default=Path(__file__).resolve().parents[2])
        parser.add_argument("--cpu", default="10")
        parser.add_argument("--seed", type=int, default=217403)
        parser.add_argument("--lens", choices=("uniform", "annulus", "islands"), default="uniform")
        parser.add_argument("--groups", type=int, default=256, help="number of islands in the islands fixture")
        parser.add_argument("--stage", choices=("mapper", "dbscan"), default="mapper")
        parser.add_argument("--dbscan-radius", type=float, default=0.0)
        parser.add_argument("--min-samples", type=int, default=1)
        parser.add_argument("--batch", type=int, default=1)
        opts = parser.parse_args()
        if opts.points < 2 or opts.cells < 1 or opts.batch < 1:
            parser.error("need at least two points and a positive cover and batch size")
        if opts.lens in ("annulus", "islands") and opts.dimensions != 2:
            parser.error(f"{opts.lens} uses two coordinates")
        if (opts.min_samples < 1 or not np.isfinite(opts.dbscan_radius) or opts.dbscan_radius < 0
                or (opts.stage == "dbscan" and opts.dbscan_radius == 0)):
            parser.error("DBSCAN requires a positive radius and minimum neighborhood size")
        if opts.lens == "islands" and not 1 <= opts.groups <= opts.points:
            parser.error("the number of islands must be between one and the point count")
        compare(opts)
