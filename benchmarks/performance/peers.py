"""One peer benchmark per process so the runner can measure peak RSS."""
import argparse
from importlib.metadata import version
from pathlib import Path
from shutil import copyfile
from statistics import median
import sys
from time import perf_counter

import numpy as np


def measure(operation, endpoints, repeats, output_path):
    times = []
    for sample in range(repeats + 1):
        start = perf_counter()
        output = operation()
        times.append(perf_counter() - start)
        bars = np.asarray(sorted(map(tuple, endpoints(output))), dtype=np.float64).reshape(-1, 3)
        path = output_path.with_suffix(f".sample-{sample}.tsv")
        np.savetxt(path, bars, delimiter="\t", fmt=["%d", "%.17g", "%.17g"])
    copyfile(path, output_path)
    print("timing", "end_to_end", times[0], median(times[1:]), "",
          ",".join(map(str, times[1:])), sep="\t")
    return output


def measure_resident_rips(operation, output_path):
    def sample():
        start = perf_counter()
        result = operation()
        elapsed = perf_counter() - start
        bars = np.asarray(rips_bars(result), dtype=np.float32).reshape(-1, 3)
        return elapsed, bars[np.lexsort((bars[:, 2], bars[:, 1], bars[:, 0]))]

    signature = None
    print("ready", flush=True)
    for request in sys.stdin:
        cold = warmup = ""
        if signature is None:
            cold, signature = sample()
            warmup, bars = sample()
            if not np.array_equal(bars, signature):
                raise RuntimeError("barcode changed during resident warm-up")
        times = []
        for _ in range(int(request)):
            elapsed, bars = sample()
            times.append(elapsed)
            if not np.array_equal(bars, signature):
                raise RuntimeError("barcode changed between resident samples")
        np.savetxt(output_path, bars, delimiter="\t", fmt=["%d", "%.17g", "%.17g"])
        print("timing", "end_to_end", cold, warmup, ",".join(map(str, times)), sep="\t", flush=True)


def rips_bars(diagrams):
    return [(d, b, e) for d, diagram in enumerate(diagrams) for b, e in diagram]


def cubical_bars(result):
    bars = result[:, :3].copy()
    # CubicalRipser V-construction uses maximum Float64 for essential deaths.
    bars[bars[:, 2] == np.finfo(np.float64).max, 2] = np.inf
    return bars


def rips_operation(args, data):
    threshold = np.float32(args.threshold)
    if args.method in ("ripser-py", "ripser-py-indexed"):
        from ripser import ripser

        def barcodes(matrix):
            return ripser(matrix, distance_matrix=True, maxdim=args.dim, coeff=2,
                          thresh=threshold)["dgms"]

        if args.method == "ripser-py-indexed":
            from scipy.sparse import triu
            from scipy.spatial import cKDTree

            def indexed_rips():
                index = cKDTree(data)
                matrix = index.sparse_distance_matrix(index, args.threshold, output_type="coo_matrix")
                return barcodes(triu(matrix, k=1, format="csr"))

            return "ripser", indexed_rips
        return "ripser", lambda: barcodes(data)
    if args.method == "gudhi-collapse":
        import gudhi

        def collapsed_rips():
            rips = gudhi.RipsComplex(distance_matrix=data, max_edge_length=threshold)
            tree = rips.create_simplex_tree(max_dimension=1)
            tree.collapse_edges()
            tree.expansion(args.dim + 1)
            tree.compute_persistence(homology_coeff_field=2,
                                     persistence_dim_max=tree.dimension() <= args.dim)
            return [tree.persistence_intervals_in_dimension(d) for d in range(args.dim + 1)]

        return "gudhi", collapsed_rips
    if args.method in ("perseus", "perseus-indexed"):
        import perseus

        input_kwargs = ({"points": data, "threshold": args.threshold}
                        if args.method == "perseus-indexed"
                        else {"distances": data, "threshold": float(threshold)})

        def perseus_rips():
            return perseus.rips(**input_kwargs, maxdim=args.dim, coeff=2,
                                threads=args.threads)["barcode"]

        return "perseus-tda", perseus_rips

    from gph import ripser_parallel

    if args.method == "giotto-indexed":
        return "giotto-ph", lambda: ripser_parallel(
            data, metric="euclidean", maxdim=args.dim, coeff=2, thresh=args.threshold,
            n_threads=args.threads, nearest_neighbors_params={"algorithm": "kd_tree"},
        )["dgms"]
    return "giotto-ph", lambda: ripser_parallel(
        data, metric="precomputed", maxdim=args.dim, coeff=2, thresh=threshold,
        n_threads=args.threads, collapse_edges=args.method == "giotto-collapse",
    )["dgms"]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("workload")
    parser.add_argument("method")
    parser.add_argument("data")
    parser.add_argument("output", type=Path)
    parser.add_argument("n", type=int)
    parser.add_argument("dim", type=int)
    parser.add_argument("threshold", type=float)
    parser.add_argument("threads", type=int)
    parser.add_argument("repeats", type=int)
    parser.add_argument("--resident", action="store_true")
    args = parser.parse_args()
    if args.resident and args.workload != "rips":
        parser.error("resident mode requires Rips")

    print("version", "NumPy", np.__version__, sep="\t")
    print("count", "threads", args.threads, sep="\t")
    if args.workload == "rips":
        if args.method.endswith("-indexed"):
            data = np.loadtxt(args.data, max_rows=args.n)
        else:
            data = np.fromfile(args.data, np.float32).reshape((args.n, args.n))
        package, operation = rips_operation(args, data)
        print("version", package, version(package), sep="\t")
        if args.resident:
            measure_resident_rips(operation, args.output)
        else:
            measure(operation, rips_bars, args.repeats, args.output)
    elif args.workload == "alpha":
        import gudhi

        points = np.loadtxt(args.data, dtype=np.float64, max_rows=args.n)
        if len(points) != args.n:
            raise ValueError("requested more points than the fixture contains")
        precision = "exact" if args.method == "gudhi-alpha-exact" else "safe"

        def alpha():
            tree = gudhi.AlphaComplex(points=points, precision=precision).create_simplex_tree(
                max_alpha_square=(args.threshold / 2) ** 2, output_squared_values=False,
            )
            tree.compute_persistence(homology_coeff_field=2,
                                     persistence_dim_max=tree.dimension() <= args.dim)
            return [2 * tree.persistence_intervals_in_dimension(d) for d in range(args.dim + 1)]

        print("version", "gudhi", version("gudhi"), sep="\t")
        print("option", "precision", precision, sep="\t")
        measure(alpha, rips_bars, args.repeats, args.output)
    else:
        shape = (args.n,) * (2 if args.workload == "image" else 3)
        dtype = np.uint8 if args.workload == "volume-byte" else np.float64
        grid = np.fromfile(args.data, dtype).reshape(shape, order="F")
        if args.method == "flash-cubical":
            import flash_cubical

            print("version", "flash-cubical", version("flash-cubical"), sep="\t")
            measure(lambda: flash_cubical.compute(grid), lambda ph: ph.values[:, [2, 0, 1]],
                    args.repeats, args.output)
            return
        if args.method == "gudhi-cubical":
            import gudhi

            def cubical():
                grid_complex = gudhi.CubicalComplex(vertices=grid)
                grid_complex.compute_persistence(homology_coeff_field=2)
                return [grid_complex.persistence_intervals_in_dimension(d)
                        for d in range(args.dim + 1)]

            print("version", "gudhi", version("gudhi"), sep="\t")
            measure(cubical, rips_bars, args.repeats, args.output)
            return

        import cripser

        print("version", "cripser", version("cripser"), sep="\t")
        locations = args.method == "cripser-locations"
        result = measure(lambda: cripser.computePH(
            grid, maxdim=args.dim, top_dim=False, location="yes" if locations else "none",
            n_threads=args.threads,
        ), cubical_bars, args.repeats, args.output)
        if locations:
            bars = cubical_bars(result)
            print("count", "birth_locations", len(bars), sep="\t")
            print("count", "death_locations", np.isfinite(bars[:, 2]).sum(), sep="\t")


if __name__ == "__main__":
    main()
