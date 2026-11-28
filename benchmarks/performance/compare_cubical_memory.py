"""Compare cubical H0–H2 wall time and peak RSS in fresh processes."""

import argparse
from hashlib import file_digest, sha256
from importlib.metadata import version
from itertools import permutations
import json
import os
from pathlib import Path
from statistics import median
import subprocess
import sys
from tempfile import TemporaryDirectory
from time import perf_counter

import numpy as np


JULIA_WORKER = r'''
import_start = time_ns()
using TDARipserer, LinearAlgebra
BLAS.set_num_threads(1)
import_seconds = (time_ns() - import_start) * 1e-9

function memory()
    status = readlines("/proc/self/status")
    fields = ("VmRSS:", "VmHWM:", "RssAnon:")
    return join((split(first(line for line in status if startswith(line, f)))[2]
                 for f in fields), ',')
end

function run(path, side, repeats, expected, import_seconds)
    read_start = time_ns()
    data = read!(path, Array{Float64}(undef, side, side, side))
    println("input\t", memory(), '\t', import_seconds, '\t', (time_ns() - read_start) * 1e-9)
    for i in 1:repeats
        sample = @timed ripserer(Cubical, data; alg=:cubical_union_find, dim_max=2)
        sum(length, sample.value) == expected || error("unexpected interval count")
        compile = hasproperty(sample, :compile_time) ? sample.compile_time : ""
        println(join((i, sample.time, sample.bytes, sample.gctime, compile, memory()), '\t'))
        flush(stdout)
    end
    println("version\t", VERSION)
end
run(ARGS[1], parse.(Int, ARGS[2:4])..., import_seconds)
'''


JULIA_VERIFY = r'''
using TDARipserer, SHA

function verify(path, side, destination)
    data = read!(path, Array{Float64}(undef, side, side, side))
    diagrams = ripserer(Cubical, data; alg=:cubical_union_find, dim_max=2)
    intervals = sum(length, diagrams)
    endpoints = Matrix{Float64}(undef, 3, intervals)
    locations = Matrix{Int32}(undef, 6, intervals)
    i = 0
    for (d, diagram) in enumerate(diagrams), interval in diagram
        i += 1
        endpoints[1, i] = birth(interval)
        endpoints[2, i] = death(interval)
        endpoints[3, i] = d - 1
        first = birth_simplex(interval).root
        last = death_simplex(interval)
        last_root = isnothing(last) ? (Int32(0), Int32(0), Int32(0)) : last.root
        for j in 1:3
            locations[j, i] = first[j]
            locations[j + 3, i] = last_root[j]
        end
    end
    write(destination, endpoints)
    println(intervals, '\t', bytes2hex(sha256(reinterpret(UInt8, vec(locations)))))
end

verify(ARGS[1], parse(Int, ARGS[2]), ARGS[3])
'''


def memory():
    lines = Path("/proc/self/status").read_text().splitlines()
    fields = ("VmRSS:", "VmHWM:", "RssAnon:")
    return ",".join(next(line.split()[1] for line in lines if line.startswith(field))
                    for field in fields)


def flash_worker(path, side, repeats, expected):
    start = perf_counter()
    import flash_cubical
    import_seconds = perf_counter() - start

    start = perf_counter()
    data = np.fromfile(path, dtype=np.float64).reshape((side,) * 3, order="F")
    print("input", memory(), import_seconds, perf_counter() - start, sep="\t", flush=True)
    for i in range(1, repeats + 1):
        start = perf_counter()
        result = flash_cubical.compute(data)
        seconds = perf_counter() - start
        if len(result.values) != expected:
            raise RuntimeError("unexpected interval count")
        print(i, seconds, "", "", "", memory(), sep="\t", flush=True)
        del result
    print("version", version("flash-cubical"), sep="\t")


def compare(args):
    fixture = args.input.resolve()
    if fixture.stat().st_size != 8 * args.side**3:
        raise ValueError("expected exactly side³ Float64 values")
    with fixture.open("rb") as stream:
        checksum = file_digest(stream, "sha256").hexdigest()
    repeats = 1 if args.cold_only else args.samples + 2
    first_measured = 0 if args.cold_only else 2
    worker = JULIA_WORKER
    if args.cold_only:
        # Invokelatest keeps compilation inside the timed first call.
        worker = worker.replace("ripserer(Cubical, data;", "Base.invokelatest(ripserer, Cubical, data;")
    fixture_args = [fixture, str(args.side), str(repeats), str(args.intervals)]
    pin = ["taskset", "-c", args.cpu]
    env = {**os.environ, "OPENBLAS_NUM_THREADS": "1", "OMP_NUM_THREADS": "1"}

    def julia_command(project):
        return ["julia", "--startup-file=no", f"-t{args.julia_threads}", f"--project={project.resolve()}",
                "-e", worker, *fixture_args]

    commands = {
        "previous": julia_command(args.previous_project),
        "optimized": julia_command(args.julia_project),
        "flash": [sys.executable, __file__, "--flash-worker", *fixture_args],
    }
    block_medians = {arm: [] for arm in commands}
    block_peaks = {arm: [] for arm in commands}
    process_times = {arm: [] for arm in commands}
    for block, order in enumerate(permutations(commands), start=1):
        for arm in order:
            started = perf_counter()
            result = subprocess.check_output(pin + commands[arm], env=env, text=True)
            process_seconds = perf_counter() - started
            lines = [line.split("\t") for line in result.splitlines()]
            rows = lines[1:-1]
            if (lines[0][0] != "input" or lines[-1][0] != "version"
                    or [int(row[0]) for row in rows] != list(range(1, repeats + 1))):
                raise RuntimeError(f"incomplete measurements for {arm} in block {block}")
            seconds = [float(row[1]) for row in rows]
            measurements = [list(map(int, row[-1].split(","))) for row in rows]
            peak = max(row[1] for row in measurements)
            block_medians[arm].append(median(seconds[first_measured:]))
            block_peaks[arm].append(peak)
            process_times[arm].append(process_seconds)
            print(json.dumps({
                "kind": "cubical_memory_block", "case": fixture.stem, "arm": arm,
                "version": lines[-1][1], "block": block, "order": order,
                "cold_only": args.cold_only, "process_seconds": process_seconds,
                "cpu_affinity": args.cpu, "threads": 1 if arm == "flash" else args.julia_threads,
                "side": args.side, "dim_max": 2,
                "input_sha256": checksum, "intervals_checked": args.intervals,
                "input_loaded_memory_kib": list(map(int, lines[0][1].split(","))),
                "import_seconds": float(lines[0][2]), "input_read_seconds": float(lines[0][3]),
                "memory_fields": ["VmRSS", "VmHWM", "RssAnon"], "seconds": seconds,
                "managed_bytes": [int(row[2]) if row[2] else None for row in rows],
                "gc_seconds": [float(row[3]) if row[3] else None for row in rows],
                "compile_seconds": [float(row[4]) if row[4] else None for row in rows],
                "memory_kib": measurements, "peak_rss_kib": peak,
            }), flush=True)
    print(json.dumps({
        "kind": "cubical_memory_summary", "case": fixture.stem,
        "cold_only": args.cold_only,
        "medians_seconds": {arm: median(values) for arm, values in block_medians.items()},
        "median_peak_rss_kib": {arm: median(values) for arm, values in block_peaks.items()},
        "median_process_seconds": {arm: median(values) for arm, values in process_times.items()},
    }))


def barcode_checksum(endpoints):
    order = np.lexsort((endpoints[:, 1], endpoints[:, 0], endpoints[:, 2]))
    return sha256(endpoints[order].astype("<f8", copy=False)).hexdigest()


def verify(args):
    import flash_cubical

    if args.input.stat().st_size != 8 * args.side**3:
        raise ValueError("expected exactly side³ Float64 values")
    fixture = args.input.resolve()
    data = np.fromfile(fixture, dtype="<f8").reshape((args.side,) * 3, order="F")
    endpoints = flash_cubical.compute(data).values
    if len(endpoints) != args.intervals:
        raise RuntimeError("unexpected FlashCubical interval count")
    reference = barcode_checksum(endpoints)
    del endpoints, data

    locations = {}
    env = {**os.environ, "OPENBLAS_NUM_THREADS": "1", "OMP_NUM_THREADS": "1"}
    with TemporaryDirectory() as folder:
        intervals = Path(folder) / "intervals.bin"
        for arm, project in (("previous", args.previous_project), ("optimized", args.julia_project)):
            result = subprocess.check_output([
                "taskset", "-c", args.cpu, "julia", "--startup-file=no",
                f"-t{args.julia_threads}", f"--project={project.resolve()}",
                "-e", JULIA_VERIFY, fixture, str(args.side), intervals,
            ], env=env, text=True)
            count, locations[arm] = result.strip().split("\t")
            endpoints = np.fromfile(intervals, dtype="<f8").reshape((-1, 3))
            if int(count) != args.intervals or barcode_checksum(endpoints) != reference:
                raise RuntimeError(f"barcode differs from FlashCubical for {arm}")
            del endpoints
    if locations["previous"] != locations["optimized"]:
        raise RuntimeError("Julia ordered cell locations differ")
    print(json.dumps({
        "kind": "cubical_exact_check", "case": fixture.stem, "intervals": args.intervals,
        "barcode_sha256": reference, "ordered_locations_sha256": locations["optimized"],
        "peer": f"FlashCubical {version('flash-cubical')}",
    }))


if __name__ == "__main__":
    if sys.argv[1:2] == ["--flash-worker"]:
        flash_worker(sys.argv[2], *map(int, sys.argv[3:6]))
    else:
        parser = argparse.ArgumentParser(description=__doc__)
        parser.add_argument("input", type=Path)
        parser.add_argument("side", type=int)
        parser.add_argument("intervals", type=int)
        parser.add_argument("--previous-project", type=Path, required=True)
        parser.add_argument("--julia-project", type=Path, default=Path(__file__).resolve().parents[2])
        parser.add_argument("--cpu", default="14")
        parser.add_argument("--julia-threads", type=int, default=1)
        parser.add_argument("--samples", type=int, default=1)
        parser.add_argument("--cold-only", action="store_true", help="time one call including compilation")
        parser.add_argument("--verify-only", action="store_true", help="compare full barcodes and ordered Julia locations")
        opts = parser.parse_args()
        if opts.samples < 1 or opts.julia_threads < 1:
            parser.error("request at least one measured call per block and one Julia thread")
        if opts.verify_only:
            verify(opts)
        else:
            compare(opts)
