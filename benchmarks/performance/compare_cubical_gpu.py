"""Compare 3D vertex lower-star persistence on CPU and via a TopoGPU adapter."""

import argparse
import json
import os
from hashlib import sha256
from importlib.metadata import version
from pathlib import Path
from statistics import median
import sqlite3
import subprocess
import sys
from tempfile import TemporaryDirectory
from time import perf_counter, sleep

import numpy as np


JULIA_WORKER = r"""
using TDARipserer

function run(input, output, side, repeats)
    grid = read!(input, Array{Float32}(undef, side, side, side))
    rows = Matrix{Float64}(undef, 3, 0)
    for _ in 0:repeats
        elapsed = @elapsed begin
            diagrams = ripserer(Cubical, grid; alg=:cubical_union_find, dim_max=2)
            rows = Matrix{Float64}(undef, 3, sum(length, diagrams))
            i = 0
            for (d, diagram) in enumerate(diagrams), bar in diagram
                i += 1
                rows[:, i] .= (d - 1, birth(bar), death(bar))
            end
        end
        println("sample ", elapsed)
    end
    write(output, rows)
    println("version ", VERSION)
    println("rss ", split(only(filter(l -> startswith(l, "VmHWM:"), readlines("/proc/self/status"))))[2])
end

run(ARGS[1], ARGS[2], parse.(Int, ARGS[3:4])...)
"""


def top_cell_lift(grid):
    """Use one top cube per vertex-construction cell on the doubled grid."""
    for axis in range(grid.ndim):
        moved = np.moveaxis(grid, axis, 0)
        expanded = np.empty((2 * len(moved) - 1, *moved.shape[1:]), dtype=grid.dtype)
        expanded[::2] = moved
        np.maximum(moved[1:], moved[:-1], out=expanded[1::2])
        grid = np.moveaxis(expanded, 0, axis)
    return np.ascontiguousarray(grid)


def python_worker(method, input_path, output_path, side, repeats, device, bufsize):
    import resource

    grid = np.fromfile(input_path, dtype="<f4").reshape((side,) * 3)
    dim = 2
    if method == "cripser":
        import cripser

        for _ in range(repeats + 1):
            started = perf_counter()
            rows = cripser.computePH(grid, maxdim=dim, top_dim=False,
                                     location="none", n_threads=1)[:, :3]
            print("sample", perf_counter() - started, flush=True)
    else:
        import topogpu

        start = perf_counter()
        # The configured side may be padded to the selected CUDA block dimensions.
        n = 2 * side - 1
        gpu = topogpu.create3D(n, n, n, "float", deviceID=device, bndmat_num=bufsize,
                               bx=4, by=4, bz=4)
        print("setup", perf_counter() - start, flush=True)
        for _ in range(repeats + 1):
            started = perf_counter()
            lifted = top_cell_lift(grid)
            after_lift = perf_counter()
            gpu.configure(n, n, n)
            gpu.compute_PH_from_array(lifted)
            rows = gpu.get_results()[:, :3].copy()
            gpu.reset()
            end = perf_counter()
            print("sample", end - started, flush=True)
            print("lift", after_lift - started, flush=True)
            del lifted
    rows.astype("<f8", copy=False).tofile(output_path)
    print("version", version(method))
    print("rss", resource.getrusage(resource.RUSAGE_SELF).ru_maxrss)


def run_worker(command, log, timeout, device=None, cpu=None):
    nvml = handle = None
    if device is not None:
        import pynvml as nvml

        nvml.nvmlInit()
        handle = nvml.nvmlDeviceGetHandleByIndex(device)
    env = {**os.environ, "OMP_NUM_THREADS": "1", "OPENBLAS_NUM_THREADS": "1"}
    env.pop("CUDA_VISIBLE_DEVICES", None)
    if cpu:
        command = ["taskset", "-c", cpu, *command]
    peak = None
    with log.open("w") as stream, subprocess.Popen(
        command, env=env, stdout=stream, stderr=subprocess.STDOUT,
    ) as process:
        started = perf_counter()
        while process.poll() is None:
            if perf_counter() - started > timeout:
                process.kill()
                raise TimeoutError(f"worker exceeded {timeout:g} s\n{log.read_text()[-4000:]}")
            if handle is not None:
                for item in nvml.nvmlDeviceGetComputeRunningProcesses(handle):
                    if item.pid == process.pid and item.usedGpuMemory is not None:
                        peak = max(peak or 0, item.usedGpuMemory)
            sleep(0.005)
        lines = log.read_text().splitlines()
        if process.returncode != 0:
            raise RuntimeError(f"worker exited {process.returncode}\n" + "\n".join(lines[-30:]))
    fields = {}
    for line in lines:
        key, _, value = line.partition(" ")
        if key in {"sample", "setup", "lift", "version", "rss"}:
            fields.setdefault(key, []).append(value)
    fields["gpu_peak_sampled_bytes"] = peak
    return fields


def profile_copies(nsys, command, trace, log, timeout, cpu):
    # Profile a separate, single invocation to keep the timings uninstrumented.
    profile = [nsys, "profile", "--trace=cuda", "--sample=none", "--cpuctxsw=none",
               "--export=sqlite", "--force-overwrite=true", f"--output={trace}", *command]
    run_worker(profile, log, timeout, cpu=cpu)
    database = trace.with_suffix(".sqlite")
    if not database.exists():
        raise RuntimeError(f"Nsight did not export a database\n{log.read_text()[-3000:]}")
    query = """
        SELECT type.label, COUNT(*), SUM(copy.bytes), SUM(copy.end - copy.start)
        FROM CUPTI_ACTIVITY_KIND_MEMCPY AS copy
        JOIN ENUM_CUDA_MEMCPY_OPER AS type ON copy.copyKind = type.id
        GROUP BY type.label
    """
    try:
        with sqlite3.connect(database) as connection:
            copies = {
                kind: {"calls": count, "bytes": size, "summed_seconds": nanoseconds * 1e-9}
                for kind, count, size, nanoseconds in connection.execute(query)
            }
    except sqlite3.Error as failure:
        raise RuntimeError(f"Nsight export lacks CUDA memcpy events: {failure}") from failure
    if not copies:
        raise RuntimeError("Nsight export contains no CUDA memcpy events")
    return copies


def barcode(path, max_grade):
    rows = np.fromfile(path, dtype="<f8").reshape(-1, 3)
    if not np.all(np.isfinite(rows[:, :2])):
        raise ValueError("invalid dimensions or births")
    # CubicalRipser represents essential deaths as max Float64.
    rows[rows[:, 2] == np.finfo(np.float64).max, 2] = np.inf
    if (np.any(rows[:, 2] < rows[:, 1]) or np.any(np.isnan(rows[:, 2]))
            or np.any(rows[np.isfinite(rows[:, 2]), 2] > max_grade)
            or not np.all(np.isin(rows[:, 0], [0, 1, 2]))):
        raise ValueError("invalid interval")
    rows = rows[rows[:, 1] < rows[:, 2]]
    ordered = rows[np.lexsort((rows[:, 2], rows[:, 1], rows[:, 0]))]
    return sha256(ordered.tobytes()).hexdigest(), np.bincount(ordered[:, 0].astype(int), minlength=3).tolist()


def cases(args):
    diagonal = np.full((6, 6, 6), 2, dtype="<f4")
    diagonal[1, 1, 1] = diagonal[2, 2, 2] = 0
    diagonal[2, 1, 1] = diagonal[2, 2, 1] = 1
    yield "diagonal", diagonal
    rng = np.random.default_rng(20261201)
    for side in args.sides:
        yield "noise", rng.integers(0, 256, size=(side,) * 3, dtype=np.uint8).astype("<f4")
        if args.aneurism:
            source = np.memmap(args.aneurism, dtype=np.uint8, mode="r", shape=(256,) * 3)
            offset = (256 - side) // 2
            roi = slice(offset, offset + side)
            yield "aneurism_center", source[roi, roi, roi].astype("<f4")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--julia-project", type=Path, default=Path(__file__).resolve().parents[2])
    parser.add_argument("--sides", nargs="+", type=int, default=[32, 64])
    parser.add_argument("--samples", type=int, default=5)
    parser.add_argument("--aneurism", type=Path, help="TopoGPU's 256³ aneurism uint8 fixture")
    parser.add_argument("--device", type=int, default=0, help="CUDA device index in PCI bus order")
    parser.add_argument("--bufsize", type=int, default=2000)
    parser.add_argument("--timeout", type=float, default=120)
    parser.add_argument("--cpu", help="Linux CPU affinity in taskset format")
    parser.add_argument("--nsys", help="Nsight Systems executable for a separate CUDA copy trace")
    parser.add_argument("--trace-dir", type=Path, help="keep .sqlite and .nsys-rep outputs here")
    args = parser.parse_args()
    if any(side < 2 or side % 2 for side in args.sides):
        parser.error("even sides avoid one-voxel trailing CUDA blocks in TopoGPU")
    if (args.aneurism and max(args.sides) > 256) or args.samples < 1:
        parser.error("request at least one sample and sides up to 256 for aneurism")
    os.environ["CUDA_DEVICE_ORDER"] = "PCI_BUS_ID"
    if args.trace_dir:
        args.trace_dir.mkdir(parents=True, exist_ok=True)

    failures = []
    with TemporaryDirectory() as folder:
        root = Path(folder)
        path, out, log = (root / name for name in ("grid.bin", "bars.bin", "worker.log"))
        for case, grid in cases(args):
            side = len(grid)
            grid.tofile(path)
            common = [str(path), str(out), str(side), str(args.samples)]
            julia = ["julia", "--startup-file=no", "--compiled-modules=existing", "-t1",
                     f"--project={args.julia_project.resolve()}",
                     "-e", JULIA_WORKER, *common]
            hashes = {}
            for method in ("julia", "cripser", "topogpu"):
                device = args.device if method == "topogpu" else None
                python = [sys.executable, __file__, "--worker", method, *common,
                          str(args.device), str(args.bufsize)]
                try:
                    out.unlink(missing_ok=True)
                    result = run_worker(julia if method == "julia" else python, log,
                                        args.timeout, device, args.cpu)
                    barcode_hash, counts = barcode(out, grid.max())
                    if case == "diagonal" and counts != [2, 0, 0]:
                        raise RuntimeError("diagonal fixture failed the vertex-convention check")
                    hashes[method] = barcode_hash
                    samples = list(map(float, result["sample"]))
                    if len(samples) != args.samples + 1:
                        raise RuntimeError("incomplete timing record")
                    print(json.dumps({
                        "case": case, "side": side, "method": method,
                        "input_sha256": sha256(grid.tobytes()).hexdigest(),
                        "barcode_sha256": barcode_hash, "intervals_h0_h1_h2": counts,
                        "cold_call_seconds": samples[0], "warm_seconds": samples[1:],
                        "warm_median_seconds": median(samples[1:]),
                        "lift_seconds": list(map(float, result.get("lift", []))),
                        "setup_seconds": next(map(float, result.get("setup", [])), None),
                        "backend_volume_bytes": (2 * side - 1)**3 * 4 if device is not None else grid.nbytes,
                        "host_peak_rss_kib": int(result["rss"][0]),
                        "gpu_peak_sampled_bytes": result["gpu_peak_sampled_bytes"],
                        "version": result["version"][0], "cpu_affinity": args.cpu,
                    }), flush=True)
                except (OSError, RuntimeError, TimeoutError, ValueError, KeyError) as failure:
                    failures.append(f"{case}/{side}/{method}: {failure}")
                if device is not None and args.nsys and method in hashes:
                    trace = (args.trace_dir or root) / f"{case}-{side}"
                    single = [*python[:-3], "0", *python[-2:]]
                    try:
                        out.unlink(missing_ok=True)
                        copies = profile_copies(args.nsys, single, trace, log, args.timeout, args.cpu)
                        if barcode(out, grid.max())[0] != hashes[method]:
                            raise RuntimeError("profiled barcode differs from timed barcode")
                        print(json.dumps({"kind": "cuda_copy_profile", "case": case, "side": side,
                                          "cuda_copies": copies}), flush=True)
                    except (OSError, RuntimeError, TimeoutError, ValueError) as failure:
                        failures.append(f"{case}/{side}/CUDA trace: {failure}")
            if len(set(hashes.values())) > 1:
                failures.append(f"barcode mismatch in {case}/{side}: {hashes}")
    if failures:
        raise SystemExit("\n".join(failures))


if __name__ == "__main__":
    if sys.argv[1:2] == ["--worker"]:
        python_worker(*sys.argv[2:5], *map(int, sys.argv[5:]))
    else:
        main()
