"""Run cross-framework PH benchmarks and verify whole barcode multisets."""
import argparse
from collections import Counter
import hashlib
import json
import os
from pathlib import Path
import platform
from shutil import copyfile
import subprocess
import sys
from statistics import median
from time import perf_counter

import numpy as np

HERE = Path(__file__).resolve().parent
UMBRELLA = HERE.parents[1]
WORKSPACE = UMBRELLA.parent
DATA = WORKSPACE / "TDARipserer.jl" / "benchmark" / "data"
POINT_METHODS = {
    "indexed", "pointwise-pairwise", "giotto-indexed", "ripser-py-indexed", "perseus-indexed",
}
CASES = {
    "torus": ("rips", "torus10k.pts", 5000, 2, 0.15),
    "klein": ("rips", "klein500.pts", 500, 2, 1.5),
    "o3": ("rips", "o3_1024.pts", 1024, 3, 1.8),
    "lena": ("image", "lena1024.dipha", 256, 1, float("inf")),
    "volume": ("volume", "", 32, 2, float("inf")),
    "fractal": ("rips", "fract-r.dist", 512, 2, 0.10668999701738358),
}
SWEEP = {
    "torus": [(2500, 0.10), (2500, 0.20), (5000, 0.10)],
    "klein": [(250, 1.25), (250, 1.5), (500, 1.25)],
    "o3": [(512, 1.6), (512, 1.8), (1024, 1.6)],
    "lena": [(512, float("inf")), (1024, float("inf"))],
    "volume": [(64, float("inf"))],
}


def git_source(repo):
    def git(*args):
        return subprocess.check_output(["git", "-C", repo, *args])
    status = git("status", "--porcelain").decode().splitlines()
    digest = hashlib.sha256(git("diff", "--binary", "HEAD"))
    for filename in git("ls-files", "--others", "--exclude-standard", "-z").decode().split("\0"):
        if filename:
            digest.update(filename.encode())
            digest.update((repo / filename).read_bytes())
    return {"revision": git("rev-parse", "HEAD").decode().strip(),
            "working_tree_sha256": digest.hexdigest(), "working_tree_changes": status}


def timed_process(command, env, temp):
    rss_file = temp / "rss.txt"
    start = perf_counter()
    output = subprocess.check_output(
        ["/usr/bin/time", "-f", "%M", "-o", rss_file, *command], env=env, text=True
    )
    return output, perf_counter() - start, int(rss_file.read_text())


def run_process(command, env, temp):
    output, elapsed, rss = timed_process(command, env, temp)
    result = {"process_seconds": elapsed, "peak_rss_kib": rss, "stages": {}}
    for line in output.splitlines():
        fields = line.split("\t")
        if len(fields) < 2:
            continue
        tag, name, *values = fields
        if tag == "timing":
            cold, warm, allocations, runs = values
            result["stages"][name] = {
                "first_seconds": float(cold), "warm_median_seconds": float(warm),
                "warm_samples_seconds": list(map(float, runs.split(","))),
                "warm_median_allocated_bytes": float(allocations) if allocations else None,
            }
        elif tag == "count":
            result[name] = int(values[0])
        elif tag == "version":
            result.setdefault("versions", {})[name] = values[0]
    return result


def run_cpp(command, env, destination, output_path, repeats):
    times, processes, peaks = [], [], []
    for sample in range(repeats + 1):
        output, elapsed, rss = timed_process(command, env, destination)
        processes.append(elapsed)
        peaks.append(rss)
        bars = []
        dim = None
        timing = None
        for line in output.splitlines():
            if line.startswith("persistence intervals in dim "):
                dim = int(line.removesuffix(":").rsplit(maxsplit=1)[-1])
            elif line.startswith(" ["):
                birth, death = line.strip()[1:-1].split(",")
                # Nine significant digits round-trip the engine's Float32 grades.
                bars.append((dim, np.float32(birth), np.float32(death) if death.strip() else np.inf))
            elif line.startswith("elapsed\t"):
                timing = float(line.split("\t")[1])
        if dim is None or timing is None:
            raise ValueError("could not read native Ripser output")
        times.append(timing)
        path = output_path.with_suffix(f".sample-{sample}.tsv")
        with path.open("w") as file:
            for dim, birth, death in sorted(bars):
                print(dim, float(birth), float(death), sep="\t", file=file)
    copyfile(path, output_path)

    return {
        "process_seconds": median(processes[1:]),
        "process_samples_seconds": processes,
        "peak_rss_kib": max(peaks),
        "stages": {"end_to_end": {
            "first_seconds": times[0], "warm_median_seconds": median(times[1:]),
            "warm_samples_seconds": times[1:], "warm_median_allocated_bytes": None,
        }},
    }


def barcode(path, precision=np.float64):
    if path.stat().st_size == 0:
        return Counter()
    rows = np.loadtxt(path, ndmin=2, dtype=precision)
    return Counter(map(tuple, rows.tolist()))


def barcode_delta(reference, observed):
    result = {}
    for key, delta in (("missing", reference - observed), ("extra", observed - reference)):
        result[key] = [[int(dim), birth, None if np.isposinf(death) else death, count]
                       for (dim, birth, death), count in sorted(delta.items())]
    return result


def validate_barcodes(reference, files, precision):
    matches = []
    mismatches = []
    for i, file in enumerate(files):
        bars = barcode(file, precision)
        if reference is None:
            reference = bars
        # Equal dictionaries already match. Counter also treats an absent key as zero.
        match = dict.__eq__(bars, reference) or bars == reference
        matches.append(match)
        if not match:
            mismatches.append({"sample": i, **barcode_delta(reference, bars)})
    return reference, bars, matches, mismatches


def in_bounded_benchmark_scope():
    try:
        for line in Path("/proc/self/cgroup").read_text().splitlines():
            if not line.startswith("0::"):
                continue
            scope = Path(line.removeprefix("0::"))
            if not scope.match("juliatda-benchmark-*.scope"):
                return False
            cgroup = Path("/sys/fs/cgroup") / scope.relative_to("/")
            limit = (cgroup / "memory.max").read_text().strip()
            return (0 < int(limit) <= 4 * 1024**3
                    and (cgroup / "memory.swap.max").read_text().strip() == "0"
                    and (cgroup / "memory.oom.group").read_text().strip() == "1")
    except (OSError, ValueError):
        return False
    return False


def methods(workload, name, many_threads, sweep, extended, native, flash):
    if workload != "rips":
        arms = [("cohomology", 1), ("cubical-union-find", 1),
                ("cripser", 1), ("cripser-locations", 1)]
        if extended:
            arms.append(("gudhi-cubical", 1))
        if flash:
            arms.append(("flash-cubical", 1))
        return arms
    if name == "torus":
        arms = [("sparse", 1), ("pointwise-pairwise", 1), ("indexed", 1),
                ("giotto", many_threads)]
        if extended:
            arms += [("giotto", 1), ("giotto-indexed", 1), ("giotto-indexed", many_threads),
                     ("ripser-py-indexed", 1), ("perseus-indexed", 1),
                     ("perseus-indexed", many_threads)]
    else:
        arms = [("cohomology", 1), ("sparse", 1), ("collapse", 1), ("redzed", 1),
                ("parallel", many_threads), ("giotto", 1), ("giotto-collapse", many_threads)]
        if not sweep:
            arms += [("stages", 1), ("parallel-stages", many_threads), ("giotto-collapse", 1)]
        if extended:
            arms += [("backward-collapse", 1), ("iterated-collapse", 1),
                     ("parallel-iterated-collapse", many_threads)]
    if extended:
        arms += [("ripser-py", 1), ("gudhi-collapse", 1), ("perseus", 1),
                 ("perseus", many_threads)]
    if native:
        arms.append(("ripser-cpp", 1))
    return list(dict.fromkeys(arms))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path, help="directory for JSONL, shared fixtures and barcodes")
    parser.add_argument("--workload", choices=CASES, action="append")
    parser.add_argument("--method", action="append", help="only run this method (repeatable)")
    parser.add_argument("--sweep", action="store_true")
    parser.add_argument("--extended-peers", action="store_true", help="also run Ripser.py, GUDHI and Perseus")
    parser.add_argument("--ripser-cpp", type=Path, help="path to compiled ripser_native.cpp")
    parser.add_argument("--flash-cubical", action="store_true", help="also run FlashCubical")
    parser.add_argument("--record-peer-mismatches", action="store_true",
                        help="retain peer timings with mismatches clearly marked")
    parser.add_argument("--julia", default="julia")
    parser.add_argument("--project", type=Path, default=UMBRELLA)
    parser.add_argument("--threads", type=int, default=8)
    parser.add_argument("--repeats", type=int, default=5)
    args = parser.parse_args()
    if min(args.threads, args.repeats) < 1:
        parser.error("threads and repeats must be positive")
    workloads = args.workload or [name for name in CASES if name != "fractal"]
    selected_methods = set(args.method or ())
    available_methods = {
        method for name in workloads
        for method, _ in methods(CASES[name][0], name, args.threads, False,
                                 args.extended_peers, args.ripser_cpp is not None, args.flash_cubical)
    }
    unknown = selected_methods - available_methods
    if unknown:
        parser.error(f"methods unavailable for the selected options: {', '.join(sorted(unknown))}")
    if not in_bounded_benchmark_scope():
        parser.error(f"launch through {HERE / 'run-bounded.sh'} to enforce memory limits")
    args.output.mkdir(parents=True, exist_ok=True)
    env = dict(os.environ, OPENBLAS_NUM_THREADS="1", OMP_NUM_THREADS="1")
    julia = [args.julia, "--startup-file=no", f"--project={args.project.resolve()}"]
    cpu_info = Path("/proc/cpuinfo").read_text()
    machine = {"platform": platform.platform(), "logical_cpus": os.cpu_count(),
               "cpu": next(line.split(":", 1)[1].strip() for line in cpu_info.splitlines()
                           if line.startswith("model name"))}
    source = {repo.name: git_source(repo) for repo in
              [UMBRELLA, WORKSPACE / "TDARipserer.jl", WORKSPACE / "TDAPersistenceDiagrams.jl"]}
    manifest = args.project / "Manifest.toml"
    if manifest.is_file():
        source["manifest_sha256"] = hashlib.sha256(manifest.read_bytes()).hexdigest()
    if args.ripser_cpp:
        args.ripser_cpp = args.ripser_cpp.resolve()
        source["ripser_cpp_sha256"] = hashlib.sha256(args.ripser_cpp.read_bytes()).hexdigest()
    (args.output / "environment.json").write_text(json.dumps(
        {"machine": machine, "source": source, "python": platform.python_version()},
        indent=2) + "\n")
    rejected = []
    with (args.output / "results.jsonl").open("w") as log:
        for name in workloads:
            workload, filename, size, dim, threshold = CASES[name]
            for n, radius in [(size, threshold), *(SWEEP[name] if args.sweep else [])]:
                destination = args.output / f"{name}-{n}-{radius:g}"
                destination.mkdir(exist_ok=True)
                input_file = DATA / filename
                shared = destination / "input.bin"
                if name == "fractal":
                    distances = np.loadtxt(input_file, dtype=np.float32)
                    if distances.shape != (n, n):
                        raise ValueError(f"unexpected shape for {input_file}: {distances.shape}")
                    distances.tofile(shared)
                else:
                    subprocess.run([*julia, HERE / "bench.jl", "prepare", workload, input_file, shared,
                                    str(n)], env=env, check=True)
                with shared.open("rb") as data:
                    input_hash = hashlib.file_digest(data, "sha256").hexdigest()
                reference = None
                arms = methods(workload, name, args.threads, (n, radius) != (size, threshold),
                               args.extended_peers, args.ripser_cpp is not None, args.flash_cubical)
                for method, threads in arms:
                    if selected_methods and method not in selected_methods:
                        continue
                    bars_file = destination / f"{method}-{threads}.tsv"
                    args_common = [str(n), str(dim), str(radius), str(args.repeats)]
                    peer = method.startswith(("giotto", "cripser", "gudhi", "ripser-", "perseus", "flash"))
                    if method == "ripser-cpp":
                        command = [args.ripser_cpp, shared, *args_common[:3]]
                        record = run_cpp(command, env, destination, bars_file, args.repeats)
                    elif peer:
                        peer_input = input_file if method in POINT_METHODS else shared
                        command = [sys.executable, HERE / "peers.py", workload, method, peer_input,
                                   bars_file, *args_common[:3], str(threads), args_common[-1]]
                        record = run_process(command, env, destination)
                    else:
                        command = [*julia, "-t", str(threads), HERE / "bench.jl", workload, method,
                                   shared, input_file, bars_file, *args_common]
                        record = run_process(command, env, destination)
                    record.update(workload=name, size=n, threshold=None if np.isinf(radius) else radius,
                                  max_dimension=dim, method=method, field=2, input_sha256=input_hash,
                                  input_precision="Float32" if workload == "rips" and
                                  method not in POINT_METHODS else "Float64",
                                  output_metadata="endpoints" if peer and method != "cripser-locations"
                                  else "endpoints and locations",
                                  timing_scope="in-memory with native text output" if method == "ripser-cpp"
                                  else "in-memory API",
                                  threads=threads, blas_threads=1)
                    if method in POINT_METHODS:
                        record["point_source_sha256"] = hashlib.sha256(input_file.read_bytes()).hexdigest()
                    if not method.endswith("stages"):
                        files = ([bars_file.with_suffix(f".sample-{i}.tsv")
                                  for i in range(args.repeats + 1)] if peer else [bars_file])
                        precision = (np.float32 if name == "torus" and
                                     method in POINT_METHODS else np.float64)
                        reference, bars, matches, differences = validate_barcodes(reference, files, precision)
                        record["barcode_matches_reference"] = all(matches)
                        record["barcode_checks"] = len(matches)
                        record["barcode_mismatches"] = differences
                        record["counts_by_dimension"] = [
                            sum(count for (dim_of_bar, _, _), count in bars.items() if dim_of_bar == d)
                            for d in range(dim + 1)
                        ]
                        if differences:
                            print(f"Barcode mismatch in {bars_file}: {len(differences)}/{len(matches)} samples",
                                  file=sys.stderr, flush=True)
                            if not peer or not args.record_peer_mismatches:
                                rejected.append(bars_file)
                    log.write(json.dumps(record, allow_nan=False) + "\n")
                    log.flush()
                    ms = record["stages"].get("end_to_end", {}).get("warm_median_seconds")
                    print(name, n, radius, method, threads, f"{ms * 1000:.2f} ms" if ms else "", flush=True)
    if rejected:
        raise SystemExit(f"Barcode parity failed in {len(rejected)} benchmark arms. See results.jsonl.")


if __name__ == "__main__":
    main()
