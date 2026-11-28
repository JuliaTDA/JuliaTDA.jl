"""Compare larger exact Rips workloads in counterbalanced process blocks."""

import argparse
from itertools import permutations
import hashlib
import json
import os
from pathlib import Path
from statistics import median
import sys

import numpy as np

from run import barcode, run_process


HERE = Path(__file__).resolve().parent
CASES = {
    "o3-heldout": (2048, 1.8, 6, "Int"),
    "o3-4096": (4096, 1.8, 6, "Int"),
    "o3-8192": (8192, 1.8, 6, "Int"),
    "o3-11264": (11264, 1.8, 10, "Int"),
    "o3-12288": (12288, 1.8, 10, "Int128"),
    "sphere-4096": (4096, 0.4, 3, "Int"),
    "sphere-4096-sparse": (4096, 0.12, 3, "Int"),
}
DEFAULT_CASES = ("o3-4096", "o3-8192", "sphere-4096")
ARMS = ("previous", "optimized", "perseus")
FIXTURE_SEED = 20261127


def prepare_fixtures(output, cases, seed):
    rng = np.random.default_rng(seed)
    quaternion = rng.standard_normal((8192, 4))
    sphere = rng.standard_normal((4096, 3))
    largest = max(CASES[case][0] for case in cases)
    if largest > len(quaternion):
        extra = rng.standard_normal((largest - len(quaternion), 4))
        quaternion = np.vstack((quaternion, extra))
    quaternion /= np.linalg.norm(quaternion, axis=1, keepdims=True)
    w, x, y, z = quaternion.T
    rotations = np.column_stack([
        1 - 2*(y*y + z*z), 2*(x*y - z*w), 2*(x*z + y*w),
        2*(x*y + z*w), 1 - 2*(x*x + z*z), 2*(y*z - x*w),
        2*(x*z - y*w), 2*(y*z + x*w), 1 - 2*(x*x + y*y),
    ])
    rotations[1::2, :3] *= -1
    sphere /= np.linalg.norm(sphere, axis=1, keepdims=True)
    for case in cases:
        matrix = output / f"{case}.bin"
        points = sphere if case.startswith("sphere-") else rotations[:CASES[case][0]]
        if matrix.exists():
            if matrix.stat().st_size != 4 * len(points)**2:
                raise ValueError(f"Invalid distance matrix size in {matrix}")
            continue
        with matrix.open("wb") as file:
            for start in range(0, len(points), 64):
                delta = points[start:start + 64, None, :] - points[None, :, :]
                np.sqrt(np.einsum("ijk,ijk->ij", delta, delta)).astype(np.float32).tofile(file)


def emit(record):
    print(json.dumps(record), flush=True)


def summarize(samples, case):
    per_arm = {}
    for arm, blocks in samples.items():
        values = [value for block in blocks for value in block]
        per_arm[arm] = {
            "median_seconds": median(values),
            "quartiles_seconds": np.quantile(values, (0.25, 0.75)).tolist(),
            "range_seconds": [min(values), max(values)],
        }
    rng = np.random.default_rng(418)
    indices = rng.integers(len(samples["optimized"]), size=(20000, len(samples["optimized"])))
    numerator = np.array([median(block) for block in samples["optimized"]])
    ratios = {}
    for arm in ("previous", "perseus"):
        denominator = np.array([median(block) for block in samples[arm]])
        paired = numerator / denominator
        bootstrapped = np.median(paired[indices], axis=1)
        ratios["optimized_over_" + arm] = {
            "median": float(np.median(paired)),
            "bootstrap_95_percentile_interval": np.quantile(bootstrapped, (0.025, 0.975)).tolist(),
            "block_ratios": paired.tolist(),
        }
    emit({"kind": "large_rips_summary", "case": case, "arms": per_arm, "paired_ratios": ratios})


def benchmark(args, case):
    n, cutoff, default_passes, julia_index = CASES[case]
    passes = args.passes if args.passes is not None else default_passes
    matrix = args.output / f"{case}.bin"
    with matrix.open("rb") as file:
        matrix_sha = hashlib.file_digest(file, "sha256").hexdigest()
    base = args.output / case
    base.mkdir(exist_ok=True)
    prefix = ["taskset", "-c", args.cpus]
    env = {**os.environ, "OPENBLAS_NUM_THREADS": "1", "OMP_NUM_THREADS": "1"}
    julia_threads = "2,0" if args.no_interactive_thread else "2"
    # One cold call and an additional warm-up call precede the timed samples.
    repeats = args.samples_per_block + 1
    common = [str(n), "3", str(cutoff)]
    collapse_options = [str(repeats), str(passes)]
    if julia_index == "Int128":
        collapse_options.append(julia_index)
    projects = {"previous": args.baseline_project, "optimized": args.julia_project}
    reference = None
    samples = {arm: [] for arm in ARMS}
    for block, order in enumerate(permutations(ARMS), start=1):
        run_dir = base / f"block-{block}"
        run_dir.mkdir(exist_ok=True)
        for arm in order:
            output = run_dir / f"{arm}.tsv"
            if arm == "perseus":
                command = prefix + [sys.executable, HERE / "peers.py", "rips", "perseus",
                                    matrix, output, *common, "2", str(repeats)]
            else:
                command = prefix + [
                    "julia", "--startup-file=no", "-t", julia_threads, f"--project={projects[arm]}",
                    HERE / "bench.jl", "rips", "parallel-iterated-collapse",
                    matrix, "-", output, *common, *collapse_options,
                ]
            metrics = run_process(command, env, run_dir)
            observed = barcode(output, np.float32)
            if reference is None:
                reference = observed
            exports = [output] if arm != "perseus" else [
                output.with_suffix(f".sample-{sample}.tsv") for sample in range(repeats + 1)
            ]
            if any(barcode(path, np.float32) != reference for path in exports):
                raise RuntimeError(f"Barcode difference for {case} in {arm}, block {block}")
            timing = metrics["stages"]["end_to_end"]
            measured = timing["warm_samples_seconds"][1:]
            samples[arm].append(measured)
            emit({
                "kind": "large_rips_block",
                "case": case,
                "arm": arm,
                "block": block,
                "order": order,
                "cpu_affinity": args.cpus,
                "threads": 2,
                "julia_threads_argument": julia_threads if arm != "perseus" else None,
                "julia_index_type": julia_index if arm != "perseus" else None,
                "vertices": n,
                "threshold": cutoff,
                "pass_limit": passes,
                "max_homology_dimension": 3,
                "field": 2,
                "fixture_seed": args.fixture_seed,
                "input_sha256": matrix_sha,
                "intervals": reference.total(),
                "essential_intervals": sum(count for bar, count in reference.items() if np.isinf(bar[2])),
                "matching_exports": len(exports),
                "julia_checks_every_call_against_cold_result": arm != "perseus",
                "cold_seconds": timing["first_seconds"],
                "warmup_seconds": timing["warm_samples_seconds"][0],
                "samples_seconds": measured,
                "peak_rss_kib": metrics["peak_rss_kib"],
                "versions": metrics["versions"],
            })
    summarize(samples, case)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("--baseline-project", type=Path, required=True)
    parser.add_argument("--julia-project", type=Path, default=HERE.parents[1])
    parser.add_argument("--cpus", default="10,12")
    parser.add_argument("--case", action="append", choices=CASES)
    parser.add_argument("--samples-per-block", type=int, default=3)
    parser.add_argument("--fixture-seed", type=int, default=FIXTURE_SEED)
    parser.add_argument("--passes", type=int)
    parser.add_argument("--no-interactive-thread", action="store_true",
                        help="use explicit two-worker, zero-interactive mode on Julia 1.12+")
    args = parser.parse_args()
    if args.samples_per_block < 1:
        parser.error("at least one timed sample per block is required")
    if args.passes is not None and args.passes < 1:
        parser.error("at least one backward collapse pass is required")
    args.output = args.output.resolve()
    args.baseline_project = args.baseline_project.resolve()
    args.julia_project = args.julia_project.resolve()
    args.output.mkdir(parents=True, exist_ok=True)
    cases = args.case or DEFAULT_CASES
    prepare_fixtures(args.output, cases, args.fixture_seed)
    for case in cases:
        benchmark(args, case)


if __name__ == "__main__":
    main()
