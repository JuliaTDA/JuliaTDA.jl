"""Run the GUDHI safe arm of the Dragon Alpha benchmark."""

from pathlib import Path
from statistics import median
import sys
from time import perf_counter

import gudhi
import numpy as np


def alpha_persistence(points):
    tree = gudhi.AlphaComplex(points=points, precision="safe").create_simplex_tree(
        output_squared_values=False,
    )
    tree.compute_persistence(
        homology_coeff_field=2, persistence_dim_max=tree.dimension() <= 2
    )
    return [2 * tree.persistence_intervals_in_dimension(dim) for dim in range(3)]


if __name__ == "__main__":
    if len(sys.argv) != 2:
        raise SystemExit("Pass the path to dragon2000.pts.")
    points = np.loadtxt(Path(sys.argv[1]), dtype=np.float64)
    if points.shape != (2000, 3):
        raise SystemExit("Expected the 2,000-point Dragon fixture.")
    diagrams = alpha_persistence(points)
    times = []
    for _ in range(7):
        started = perf_counter()
        alpha_persistence(points)
        times.append(1000 * (perf_counter() - started))
    print(f"GUDHI {gudhi.__version__} · NumPy {np.__version__}")
    print("Intervals by dimension:", [len(diagram) for diagram in diagrams])
    print("Warm repetitions (ms):", times)
    print("Median (ms):", median(times))
