# Persistence performance benchmarks

See the [cross-framework audit](../../PERFORMANCE_ROADMAP.md#cross-framework-audit--26-november-2026)
for the matched timings and remaining bottlenecks. The [3D cubical comparison](cubical_gpu.md)
reports matched H₀–H₂ intervals, host and device memory, and transfer timings
for TDARipserer, CubicalRipser and TopoGPU.

On Linux with cgroup v2 and a systemd user session, use the `bench` function
below to launch fixture generation, package builds, and benchmark commands.
`run-bounded.sh` verifies a 1 GiB hard limit by default for the entire process
tree, disables swap for that tree, and requires 12 GiB of available RAM before
starting. A per-user lock allows one run at a time. Each run can take up to ten
minutes. `run.py` checks the limits of its current benchmark cgroup before
creating fixtures or launching peers. Use fresh processes and smaller fixtures
if a recipe exceeds these limits. Historical runs that used a larger memory
budget can set `JULIATDA_BENCHMARK_MEMORY_GIB` explicitly to `2`, `3`, or `4` on
a machine with enough RAM.

Use sibling checkouts of JuliaTDA and the dependency packages. From the workspace
root, resolve them with JuliaTDA's local source setup.

```sh
B=JuliaTDA.jl/benchmarks/performance
bench() { "$B/run-bounded.sh" "$@"; }
bench julia --project=JuliaTDA.jl JuliaTDA.jl/scripts/setup.jl --local
bench python3.11 -m venv /tmp/juliatda-bench-venv
. /tmp/juliatda-bench-venv/bin/activate
bench python -m pip install numpy==2.4.6 giotto-ph==0.2.4 cripser==0.0.38
OUT=/tmp/juliatda-bench
bench python "$B/run.py" "$OUT" --sweep --record-peer-mismatches
```

The runner uses one fresh process per implementation and fixture. Linux GNU
`time` measures peak RSS for that process. Cold operation time includes the
first call's JIT compilation, where applicable. Process wall time also includes
runtime startup, imports, fixture I/O, repeated calls and result serialization.
The raw samples and medians exclude fixture I/O. The runner compares every
peer sample and records mismatches with full endpoint deltas. An unexpected
mismatch returns a nonzero exit status by default. Use
`--record-peer-mismatches` to finish a comparison that includes a known
unstable peer. Julia also reports managed
allocation per timed call. Julia cubical processes gather stage measurements
after end-to-end measurements, so their peak RSS covers both probes. Hardware,
revisions, working-tree fingerprints, input hashes, observed package versions,
precisions, field, thread counts and output metadata are recorded in the output.

The Rips peers share symmetric Float32 distance matrices and cutoffs on
`torus10k`, `klein500` and `o3_1024`. The torus additionally measures Float64
point-cloud construction, including the cost of finding distances. The runner
rounds the torus point-cloud endpoints to the shared matrix precision for
comparison. The sparse Float64 paths can also be compared directly using the
saved output files. CubicalRipser and Julia use the same vertex-valued input
with a non-periodic boundary and compare every endpoint, including infinite
deaths. Their location metadata is available on the indicated arms. Tied
locations can differ between implementations. The volume fixture consists of
quantized periodic functions sampled in a box with a non-periodic boundary.

Use `--workload torus`, `--workload klein`, `--workload o3`, `--workload lena` or
`--workload volume` to select fixtures. Repeating the option selects multiple
fixtures. Set `--threads` to change the threaded arms or `--repeats` to change
the number of warm samples. Choose separate output directories for runs you
want to keep. Use repeatable `--method` options to time selected methods.
The first selected method that returns a barcode supplies the reference, so
include a Julia arm when verifying selected peers.

## Additional CPU peers

The extended run adds Ripser.py, GUDHI with edge collapse, and Perseus to the
shared-matrix Rips comparisons. It also adds GUDHI's vertex-valued
`CubicalComplex` to the cubical comparisons. On the torus, the added
point-cloud arms time giotto-ph's KD-tree pipeline, SciPy's KD-tree followed
by Ripser.py, and Perseus's point-cloud API. These timings include index and
graph construction.

```sh
bench python -m pip install ripser==0.6.15 gudhi==3.13.0 perseus-tda==6.1.0
bench python "$B/run.py" "$OUT/extended" --extended-peers --record-peer-mismatches
```

To include upstream C++ Ripser, build the benchmark adapter against an exact
source revision with the optional upstream robin-hood hash table.

```sh
RIPSER=/tmp/juliatda-upstream-ripser
git clone https://github.com/Ripser/ripser.git "$RIPSER"
git -C "$RIPSER" checkout 01add51ff64aaf40889483260cc5c3b7d0f2a1e7
git -C "$RIPSER" submodule update --init --recursive
bench c++ -std=c++11 -O3 -DNDEBUG -DUSE_ROBINHOOD_HASHMAP -I "$RIPSER" \
    "$B/ripser_native.cpp" -o "$RIPSER/ripser-native"
bench python "$B/run.py" "$OUT/native" --extended-peers \
    --ripser-cpp "$RIPSER/ripser-native" --record-peer-mismatches
```

C++ Ripser uses the same thresholded sparse engine as its CLI on a bounded
dense matrix. Its timer starts after reading the shared Float32 matrix and
includes matrix conversion, barcode computation and native text formatting.
Each C++ sample runs in a fresh process. The runner records its binary hash
and checks the round-tripped Float32 endpoints for every sample.

FlashCubical provides a second specialized vertex-valued cubical baseline.
This command builds the Python extension from the benchmarked revision.

```sh
bench python -m pip install 'git+https://github.com/T-prog123/FlashCubical.git@eaff91f54a126eed48170cdf1d92fef20537bec9'
bench python "$B/run.py" "$OUT/flash" --workload lena --workload volume \
    --flash-cubical --method cubical-union-find --method flash-cubical
```

Perseus 6.1.0's cubical API consumes top-cell values. The cubical fixture here
assigns values to vertices. A top-cell benchmark requires a separate
comparison with matching boundary conventions.

## Rips edge-collapse follow-up

The [Rips results](../../docs/maintenance/2026-11-26-rips-results.jsonl) record
five, seven, or nine warmed calls per arm, using one or two physical cores. The
Fractal fixture loads the supplied Float32 distance matrix and uses its
enclosing radius (the smallest row maximum). The Julia arms return simplex
locations along with the endpoints.

```sh
bench python "$B/run.py" "$OUT/rips-collapse" --extended-peers --threads 2 --repeats 7 \
    --workload klein --workload o3 --workload fractal \
    --method collapse --method backward-collapse --method iterated-collapse \
    --method parallel-iterated-collapse --method perseus
```

`backward-collapse` makes one descending pass and `iterated-collapse` makes
up to three. `parallel-iterated-collapse` adds component-wise cohomology when
the collapsed graph has multiple connected components with edges. Use the
public Julia API to reproduce the threaded arm.

```julia
ripserer(EdgeCollapsedRips, distances; threshold, dim_max,
    backend=:backward, passes=3, alg=:parallel_cohomology)
```

The rank-reuse comparison adds held-out O(3) and sphere distance matrices.
Generate both with the same seed and NumPy version as in the results.

```sh
mkdir -p "$OUT/rips-heldout"
export OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1
bench python - "$OUT/rips-heldout" <<'PY'
from pathlib import Path
import sys

import numpy as np

output = Path(sys.argv[1])
rng = np.random.default_rng(20261126)
quaternion = rng.normal(size=(2048, 4))
quaternion /= np.linalg.norm(quaternion, axis=1, keepdims=True)
w, x, y, z = quaternion.T
o3 = np.column_stack([
    1-2*(y*y+z*z), 2*(x*y-z*w), 2*(x*z+y*w),
    2*(x*y+z*w), 1-2*(x*x+z*z), 2*(y*z-x*w),
    2*(x*z-y*w), 2*(y*z+x*w), 1-2*(x*x+y*y),
])
o3[1::2, :3] *= -1
sphere = rng.normal(size=(900, 3))
sphere /= np.linalg.norm(sphere, axis=1, keepdims=True)
for name, points in (("o3-heldout", o3), ("sphere-heldout", sphere)):
    with (output / f"{name}.bin").open("wb") as file:
        for k in range(0, len(points), 128):
            delta = points[k:k + 128, None, :] - points[None, :, :]
            np.sqrt(np.einsum("ijk,ijk->ij", delta, delta)).astype(np.float32).tofile(file)
PY

for case in 'o3-heldout 2048 1.8' 'sphere-heldout 900 0.72'; do
    read -r name n radius <<EOF
$case
EOF
    prefix="$OUT/rips-heldout/$name"
    bench taskset -c 10,12 julia --project=JuliaTDA.jl -t 2 "$B/bench.jl" rips \
        parallel-iterated-collapse "$prefix.bin" - "$prefix-julia.tsv" "$n" 3 "$radius" 9
    bench taskset -c 10,12 python "$B/peers.py" rips perseus \
        "$prefix.bin" "$prefix-perseus.tsv" "$n" 3 "$radius" 2 9
done
```

The repeated O(3) 2,048 comparison pins both packages to CPUs 8 and 14.
The final optional positional argument to `bench.jl` sets the pass limit
for a collapse method. The six-pass comparison uses the following commands.

```sh
prefix="$OUT/rips-heldout/o3-heldout"
bench taskset -c 8,14 julia --startup-file=no --project=JuliaTDA.jl -t 2 "$B/bench.jl" rips \
    parallel-iterated-collapse "$prefix.bin" - "$prefix-julia-6.tsv" 2048 3 1.8 9 6
bench taskset -c 8,14 python "$B/peers.py" rips perseus \
    "$prefix.bin" "$prefix-perseus-2.tsv" 2048 3 1.8 2 9
```

The held-out Dragon comparison uses 2,000 points, 81,125 edges at cutoff
0.024, and homology through H₂. The following commands reproduce the one-core
comparison. For C++ Ripser, use the [native build above](#additional-cpu-peers).

```sh
mkdir -p "$OUT/rips-heldout"
prefix="$OUT/rips-heldout/dragon"
bench julia --startup-file=no --project=JuliaTDA.jl "$B/bench.jl" prepare rips \
    TDARipserer.jl/benchmark/data/dragon2000.pts "$prefix.bin" 2000
bench taskset -c 10 julia --startup-file=no --project=JuliaTDA.jl -t 1 "$B/bench.jl" rips \
    iterated-collapse "$prefix.bin" - "$prefix-julia.tsv" 2000 2 0.024 9 3
for peer in perseus giotto-collapse gudhi-collapse ripser-py; do
    bench taskset -c 10 python "$B/peers.py" rips "$peer" "$prefix.bin" \
        "$prefix-$peer.tsv" 2000 2 0.024 1 9
done
for sample in 0 1 2 3 4 5 6 7 8 9; do
    bench taskset -c 10 "$RIPSER/ripser-native" "$prefix.bin" 2000 2 0.024 >"$prefix-native-$sample.txt"
done
```

### Larger Rips fixtures and timing dispersion

`scale_rips.py` generates O(3) distance matrices of 4,096 and 8,192 points
and a spherical cloud of 4,096 points using NumPy and a fixed seed. Both
packages use the same Float32 distances, cutoff, and F₂ field through H₃.
The default O(3) calls use up to six backward passes. The sphere uses up to
three.

```sh
mkdir -p "$OUT"
BASELINE=/path/to/baseline/JuliaTDA.jl
bench python "$B/scale_rips.py" "$OUT/rips-scale" --baseline-project "$BASELINE" \
    --cpus 10,12 >"$OUT/rips-scale.jsonl"
```

Each fixture uses six blocks, one for each ordering of the baseline Julia,
current Julia, and Perseus arms. Each process gets a cold call and a warm-up
call before the timed calls. The default is three timed calls per block
and 18 per arm. The data include every timed call, the
quartiles, peak process RSS, and a paired percentile bootstrap interval
computed by resampling the six ratios of block medians. The comparison checks
interval multisets, including essential intervals and multiplicities.

Add `--resident` for faster warm comparisons. This mode starts one process
per arm and fixture, reads each matrix once, and makes one cold call and
one warm-up call in each process. It still runs all six orderings and
validates each timed call against that process's cold barcode. The runner
compares a saved Float32 barcode from each block across all arms. Use
`--samples-per-block` to keep batches long enough for the fixture.
Use `--threads` to give each implementation the same worker count. The
default is two workers.

Resident rows record the worker PID and the cumulative peak RSS at the
end of each block. All three workers may retain input or heap memory,
including while idle. Cold and warm-up times appear in the first block
only. Use the default fresh-process mode for startup comparisons and
per-block peak RSS measurements.

The dense edge-key comparison uses the same backward pass limit for both
Julia versions. Use a fresh output directory when changing the fixture
seed. The runner reuses any matrix already in that directory.
The worker-only rerun uses Julia 1.12's explicit `-t 2,0` setting.

```sh
bench python "$B/scale_rips.py" "$OUT/rips-keys-o3-2048" --baseline-project "$BASELINE" \
    --case o3-heldout --fixture-seed 20261126 --cpus 0,2 --samples-per-block 8 \
    >"$OUT/rips-keys-o3-2048.jsonl"
bench python "$B/scale_rips.py" "$OUT/rips-keys-sphere-4096" --baseline-project "$BASELINE" \
    --case sphere-4096 --cpus 10,12 --samples-per-block 5 \
    >"$OUT/rips-keys-sphere-4096.jsonl"
bench python "$B/scale_rips.py" "$OUT/rips-keys-o3-8192" --baseline-project "$BASELINE" \
    --case o3-8192 --fixture-seed 20261128 --passes 10 --cpus 8,14 \
    >"$OUT/rips-keys-o3-8192.jsonl"
bench python "$B/scale_rips.py" "$OUT/rips-keys-o3-8192-workers" --baseline-project "$BASELINE" \
    --case o3-8192 --fixture-seed 20261128 --passes 10 --cpus 10,12 \
    --no-interactive-thread >"$OUT/rips-keys-o3-8192-workers.jsonl"
bench python "$B/scale_rips.py" "$OUT/rips-keys-o3-11264" --baseline-project "$BASELINE" \
    --case o3-11264 --fixture-seed 20261129 --cpus 24,28 --samples-per-block 2 \
    >"$OUT/rips-keys-o3-11264.jsonl"
```

The later-neighbor scan uses the same matrix recipes with an updated
baseline checkout. The 12,288-point case selects Int128 simplex indices
and uses ten backward passes for both Julia arms.

```sh
bench python "$B/scale_rips.py" "$OUT/rips-later-o3-12288" --baseline-project "$BASELINE" \
    --case o3-12288 --fixture-seed 20261129 --cpus 0,2 --samples-per-block 2 \
    --no-interactive-thread >"$OUT/rips-later-o3-12288.jsonl"
```

The one-core peer comparison reuses the 4,096-point sphere matrix.

```sh
MATRIX="$OUT/rips-keys-sphere-4096/sphere-4096.bin"
export OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1
bench taskset -c 8 julia --startup-file=no -t1 --project=JuliaTDA.jl "$B/bench.jl" \
    rips iterated-collapse "$MATRIX" - "$OUT/sphere-julia.tsv" 4096 3 0.4 5 3
for peer in perseus giotto-collapse gudhi-collapse; do
    bench taskset -c 8 python "$B/peers.py" rips "$peer" "$MATRIX" \
        "$OUT/sphere-$peer.tsv" 4096 3 0.4 1 5
done
```

### Dense distance validation

Set `BEFORE_RIPS_VALIDATION` to the project resolved at TDARipserer `8c04d95`
and `AFTER_RIPS_VALIDATION` to the project resolved at `d3b142a`. Use NumPy
2.4.6, Perseus 6.1.0, and Julia 1.12.5. The sphere cases share a matrix and
use cutoffs of 0.4 and 0.12. The O(3) cases use 1.8.

```sh
for run in 'o3-heldout 12 10,12 6' 'sphere-4096 5 10,12 3' 'o3-8192 3 10,12 10' \
           'sphere-4096-sparse 24 4,6 3'; do
    read -r fixture samples cpus passes <<EOF
$run
EOF
    bench python "$B/scale_rips.py" "$OUT/validation-$fixture" --case "$fixture" \
        --fixture-seed 20261126 --samples-per-block "$samples" --passes "$passes" \
        --cpus "$cpus" --no-interactive-thread --baseline-project "$BEFORE_RIPS_VALIDATION" \
        --julia-project "$AFTER_RIPS_VALIDATION" >"$OUT/validation-$fixture.jsonl"
done
```

Average `samples_seconds` for each worker and take the median of the six
worker averages per arm. The stage probe times `_check_distance_matrix`
alone in alternating blocks on CPU 4 with already-loaded matrices. It uses
320 calls per block for Float32 at 2,048 points, 300 for the same matrix
converted to Float64, and 12 for Float32 at 8,192 points.

### Compact edge ranks for sparse components

Set `AFTER_RIPS_COMPACT` to the project resolved at TDARipserer `2157481`.
Use `AFTER_RIPS_VALIDATION` from the previous comparison as the reference.

```sh
for run in 'sphere-4096-sparse 24 8,14' 'sphere-4096 5 4,6'; do
    read -r fixture samples cpus <<EOF
$run
EOF
    bench python "$B/scale_rips.py" "$OUT/compact-$fixture" --case "$fixture" \
        --fixture-seed 20261126 --samples-per-block "$samples" \
        --cpus "$cpus" --no-interactive-thread --baseline-project "$AFTER_RIPS_VALIDATION" \
        --julia-project "$AFTER_RIPS_COMPACT" >"$OUT/compact-$fixture.jsonl"
done
```

For the stage comparison, use the same fixture seed for O(3) at 8,192
points. Use cutoff 0.65 and three passes in both Julia revisions. Prepare
the packed initial edge keys outside the timer and time `_backward_core_graph`
on CPUs 0 and 2. Compare the CSC column pointers, row indices, and weights
after each call. The recorded stage probe alternates the storage formats in
six blocks of ten calls per arm.

### Rank storage on larger components

Set `BEFORE_RIPS_RANK_SCALE` to the project resolved at TDARipserer `2157481`.
Set `AFTER_RIPS_RANK_SCALE` to the project resolved at `e83acc0`.

```sh
for run in 'sphere-4096 8 0,2 3' 'o3-4096 5 4,6 6' 'o3-8192 3 8,14 10' \
           'o3-12288 2 10,12 10'; do
    read -r fixture samples cpus passes <<EOF
$run
EOF
    bench python "$B/scale_rips.py" "$OUT/rank-scale-$fixture" --case "$fixture" \
        --fixture-seed 20261126 --samples-per-block "$samples" --passes "$passes" \
        --cpus "$cpus" --no-interactive-thread --baseline-project "$BEFORE_RIPS_RANK_SCALE" \
        --julia-project "$AFTER_RIPS_RANK_SCALE" >"$OUT/rank-scale-$fixture.jsonl"
done
```

For the stage probes, prepare sorted packed edge keys once, then force each
rank representation in `_backward_component`. Verify the weighted CSC
matrix after every call. The stage and end-to-end summaries report the
median of the six block averages. The recorded fixture runs overlapped on
disjoint core pairs during the earlier blocks.

### Parallel dense matrix preparation

Set `BEFORE_RIPS_PREP` to the project resolved at TDARipserer `e83acc0` and
`AFTER_RIPS_PREP` to the project resolved at `148e608`.
Use Julia 1.12.5, NumPy 2.4.6, and Perseus 6.1.0.

```sh
for run in 'sphere-4096 8 0,2 3' 'sphere-4096-sparse 24 4,6 3' \
           'o3-4096 5 0,2 6' 'o3-8192 3 8,14 10' \
           'o3-12288 2 10,12 10'; do
    read -r fixture samples cpus passes <<EOF
$run
EOF
    bench python "$B/scale_rips.py" "$OUT/preparation-$fixture" --case "$fixture" \
        --fixture-seed 20261126 --samples-per-block "$samples" --passes "$passes" \
        --cpus "$cpus" --no-interactive-thread --baseline-project "$BEFORE_RIPS_PREP" \
        --julia-project "$AFTER_RIPS_PREP" >"$OUT/preparation-$fixture.jsonl"
done
```

The recorded fixture runs overlapped on their assigned core pairs. The
summary reports the median of six averages
per arm. For the stage tests, load the matrix once and time
`_positive_symmetric_distances` and `_backward_dense_edge_keys` separately.
Compare the serial tile traversal and key collection with the automatic
two-worker methods. Verify the full key vectors after each call.

### Parallel backward edge-key merge

Set `BEFORE_RIPS_MERGE` to the project resolved at TDARipserer `148e608` and
`AFTER_RIPS_MERGE` to the project resolved at `98afb09`.

```sh
for run in 'o3-8192 3 0,2' 'o3-12288 2 10,12'; do
    read -r fixture samples cpus <<EOF
$run
EOF
    bench python "$B/scale_rips.py" "$OUT/merge-$fixture" --resident --case "$fixture" \
        --fixture-seed 20261126 --samples-per-block "$samples" --passes 10 \
        --cpus "$cpus" --no-interactive-thread --baseline-project "$BEFORE_RIPS_MERGE" \
        --julia-project "$AFTER_RIPS_MERGE" >"$OUT/merge-$fixture.jsonl"
done
```

Prepare the two sorted edge-key runs once for the isolated merge probe.
For the preparation probe, include validation and construction of both
runs in every timed call. Keep the input matrix resident and alternate the
two implementations over six blocks on CPU IDs 10 and 12.

### Rectangular distance validation

Use `prepare_fixtures` from `scale_rips.py` as above to generate the
`o3-8192`, `o3-12288`, and `sphere-4096` distance matrices. Load each
matrix as Float32 once, outside the timer. Also test the 8,192-point O(3)
matrix converted to Float64. Load the validation functions from
TDARipserer `148e608` under separate names alongside their equivalents
from `ee1b06a` in one Julia 1.12.5 process. Run both implementations of
`_check_distance_matrix` on the shared matrix before timing, with two
workers pinned to CPUs 4 and 6. Run eight paired blocks with alternating
arm order. Use 10 Float32 calls and 8 Float64 calls per arm at 8,192
points, 5 Float32 calls at 12,288, and 24 Float32 calls at 4,096. Check
that each call succeeds and take the median of the eight block means.
The samples include the prototype with a lower size gate and the final
gate at 8,192 vertices.

### Rips SIMD filtering and grade sort

Resolve `BEFORE_RIPS_GRADE_SORT` at TDARipserer `ee1b06a` and
`AFTER_RIPS_GRADE_SORT` at `f11af18`. Run the exact comparison with the
same 4,096-point Float32 sphere matrix and seed for both cutoffs.

```sh
bench python "$B/scale_rips.py" "$OUT/rips-grade-sort" --resident \
    --case sphere-4096-sparse --case sphere-4096 --fixture-seed 20261126 \
    --cpus 0,2 --samples-per-block 22 --passes 10 --no-interactive-thread \
    --baseline-project "$BEFORE_RIPS_GRADE_SORT" \
    --julia-project "$AFTER_RIPS_GRADE_SORT"
```

For the isolated preparation stage, load the old worker's
`_collect_backward_edge_keys` under a separate name in the current
package. Call `_check_distance_matrix`, split columns by upper-triangle
area at `isqrt(n^2 ÷ 2)`, and time the two collectors and the merge on
the retained matrix. Alternate the first arm across eight blocks and
require equality of every sorted key vector. Use 4, 6, and 18 calls per
arm on O(3) at 12,288, 8,192, and 4,096 points respectively, plus 28 and
22 calls on the sphere at cutoffs 0.12 and 0.4. The O(3) fixtures use
the same fixture generator and seed as the sphere.

### Four-worker Rips matrix preparation

Resolve `BEFORE_RIPS_QUARTERS` at TDARipserer `8f9520f` and
`AFTER_RIPS_QUARTERS` at `1251fd3`. Use the same four physical cores and
four Julia threads for both revisions. The earlier preparation uses two
of those workers.

```sh
bench python "$B/scale_rips.py" "$OUT/rips-quarters" --resident --case o3-8192 \
    --baseline-project "$BEFORE_RIPS_QUARTERS" --julia-project "$AFTER_RIPS_QUARTERS" \
    --cpus 0,2,10,14 --threads 4 --samples-per-block 3 --passes 10 \
    --fixture-seed 20261126 --no-interactive-thread
bench python "$B/scale_rips.py" "$OUT/rips-quarters-large" --resident --case o3-12288 \
    --baseline-project "$BEFORE_RIPS_QUARTERS" --julia-project "$AFTER_RIPS_QUARTERS" \
    --cpus 4,6,10,14 --threads 4 --samples-per-block 2 --passes 10 \
    --fixture-seed 20261126 --no-interactive-thread
```

For preparation alone, load the two-worker distance check and packed key
collector under separate names in a process with the current package.
Time validation, extraction, sorting, and merge together on the resident
matrix. Alternate arms in eight paired blocks. Use nine calls per arm at
8,192 vertices, six at 12,288, and 24 on the 4,096-point sphere control.
Compare the entire key vector after every call.

### Sparse Rips collapse frontier

Use TDARipserer `ee1b06a` and the isolated frontier change `6cd7fd1` to
measure the change on its own. Use `8f9520f` to exercise the integrated
version with SIMD collection and grade sorting. Generate the 4,096-point
sphere and 8,192-point O(3) matrices with `prepare_fixtures` and seed
20261126. The sparse cutoffs are 0.12 for the sphere and 0.65 for O(3).
The existing `o3-8192` fixture can use a second case with cutoff 0.65.

For the collapse stage, prepare the keys once and run the weighted graph
construction with ten passes. On CPUs 12 and 14, alternate the two arms
in six paired blocks. Compare the CSC pointers, row indices and weights
after each stage call. For the public path, also compare exact H₀–H₃
intervals and their ordered simplex locations. The sphere at cutoff 0.4
serves as a control for the sparse degree gate.

Run the combined comparison with `AFTER_RIPS_FRONTIER` resolved at
`8f9520f` and `BEFORE_RIPS_GRADE_SORT` resolved at `ee1b06a`.

```sh
bench env PYTHONPATH="$B" python -c '
import scale_rips
scale_rips.CASES["o3-8192-sparse"] = (8192, 0.65, 10, "Int")
scale_rips.main()
' "$OUT/rips-sparse-frontier" --resident --case sphere-4096-sparse \
    --case o3-8192-sparse --fixture-seed 20261126 --cpus 0,2 \
    --samples-per-block 16 --passes 10 --no-interactive-thread \
    --baseline-project "$BEFORE_RIPS_GRADE_SORT" --julia-project "$AFTER_RIPS_FRONTIER"
```

### Tiled ranks for large Rips components

Use TDARipserer `5e290f5` and `3867a61` to measure the rank change by itself.
Generate the O(3) matrices with seed `20261126`, using threshold 1.8 and ten
collapse passes. Pin the timed Julia workers to CPUs `4,6` and pass
`-t2,0`. For the same-process comparison, load the previous collapse
methods under separate names, alternate six paired blocks, and verify
the exact weighted CSC graphs and ordered H₀–H₃ intervals. Measure the
collapse stage with the same prepared keys in both arms. Measure the
public workflow from the resident matrix with `Int128` at 12,288 points.
Use two timed calls per block in the separate resident-worker comparison
and collect the worker's cumulative peak RSS.

For the integrated comparison use `5e290f5` as `BEFORE_TILED_RIPS`,
`2b0a131` as `AFTER_TILED_RIPS`, and Perseus 6.1.0.

```sh
bench python "$B/scale_rips.py" "$OUT/tiled-rips-integrated" --resident --case o3-12288 \
    --baseline-project "$BEFORE_TILED_RIPS" --julia-project "$AFTER_TILED_RIPS" \
    --cpus 0,2,10,14 --threads 4 --samples-per-block 2 --passes 10 \
    --fixture-seed 20261126 --no-interactive-thread
```

### Native simplex indices in Rips component reduction

Compare TDARipserer `2b0a131` and `910d662`. Use the seeded
`o3-12288` Float32 matrix from the
[resident Rips benchmark](#tiled-ranks-for-large-rips-components), field
two, and H₀ through H₃. Run two Julia workers on CPUs 12 and 14 with one
BLAS thread and `--threads=2,0`. The end-to-end measurement starts with
the resident distance matrix, includes backward edge collapse and
cohomology, and returns the diagrams through the public API with Int128
simplex indices. Alternate the revisions over eight paired blocks of
two calls at 12,288 points and three calls at 8,192 points, using native
public indices in the smaller control. Compare the ordered interval
endpoints and every birth and death simplex's index, grade, and sign
outside timing.

To measure reduction alone, retain the same collapsed weighted CSC graph
for each revision and send it through the public `ripserer` entry for
`EdgeCollapsedRips` with parallel cohomology. Use 40 calls per block for
the connected 4,096-point sphere control. Report the median of block
means and the bootstrap interval of the paired ratios. Separate
`@timed` allocation volume from the process lifetime high-water RSS.
[Raw samples and source revisions](../../docs/maintenance/2026-11-29-rips-local-indices-results.jsonl)

### Packed forward collapse and sparse terminal pairs

Compare TDARipserer `66c8bd2` and `6c2200f` with the fixtures and
cutoffs in the [raw results](../../docs/maintenance/2026-11-29-rips-structural-results.jsonl).
Use Julia 1.12.5 on CPUs 12 and 14. Time six paired blocks for
`EdgeCollapsedRips` with automatic backend selection. Check the
complete weighted CSC and ordered birth and death simplices.
For the timed sparse terminal-pair path, use the resident distance
matrix and `Rips` with `sparse=true` through H₂. The indexed-radius
and representative checks use separate calls. Keep the explicit
backward run as a control.

Perseus uses its 6.1.0 Python interface with the same preloaded
Float32 matrices and cutoffs. Compare the normalized H₀ through H₃
interval endpoints. The separate representative verification
compares the Julia revisions.

### Exact bottleneck distance

Run the distance-only comparison on the same 4,096 intervals per diagram.
The generator uses dyadic Float64 endpoints so both engines can return
the same exact distance. The raw record includes the seeds and generation
order for the smaller cases.

```sh
DATA="$OUT/bottleneck"
mkdir -p "$DATA"
export OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1
bench taskset -c 30 python - "$DATA" <<'PY'
from pathlib import Path
from time import perf_counter
import sys
import gudhi
import numpy as np

rng = np.random.default_rng(426610)
diagrams = []
for side in ("left", "right"):
    births = rng.integers(0, 2**23, 4096)
    lengths = rng.integers(2**17, 2**20, 4096)
    points = np.column_stack((births, births + lengths)).astype(np.float64) / 2**20
    points.tofile(Path(sys.argv[1]) / f"matching-4096-{side}.bin")
    diagrams.append(points)
expected = gudhi.bottleneck_distance(*diagrams, e=0)
for _ in range(5):
    start = perf_counter()
    value = gudhi.bottleneck_distance(*diagrams, e=0)
    print(perf_counter() - start, value)
    assert value == expected
PY
bench taskset -c 30 julia --startup-file=no -t1 --project=JuliaTDA.jl - "$DATA" <<'JL'
using TDAPersistenceDiagrams
function load_diagram(root, side)
    points = read!(joinpath(root, "matching-4096-$side.bin"), Matrix{Float64}(undef, 2, 4096))
    return PersistenceDiagram([(points[1, i], points[2, i]) for i in axes(points, 2)])
end
left, right = load_diagram(ARGS[1], "left"), load_diagram(ARGS[1], "right")
expected = Bottleneck()(left, right)
for _ in 1:5
    GC.gc()
    sample = @timed Bottleneck()(left, right)
    println(sample.time, " ", sample.bytes, " ", sample.value)
    @assert sample.value === expected
end
JL
```

### Exact bottleneck matching

The matching comparison uses Oineus with `delta=0.0` and includes essential
intervals. It starts with the same Float64 endpoints in memory and checks
the complete assignments and their exact maximum cost after each call.
Each of six alternating blocks discards its first timed call as warm-up.

```sh
bench python -m pip install oineus==0.9.31
bench python "$B/compare_bottleneck_matching.py" \
    "$OUT/bottleneck/matching-4096-left.bin" "$OUT/bottleneck/matching-4096-right.bin" \
    --cpu 8 >"$OUT/bottleneck-matching-4096.jsonl"
```

To reproduce the H₀ comparison, generate the 8,192-point worker-only and
12,288-point Rips fixtures above. Extract dimension zero from the first
optimized block for each, preserving its two essential intervals.

```sh
bench python - "$OUT" <<'PY'
from pathlib import Path
import sys
import numpy as np

root = Path(sys.argv[1])
rng = np.random.default_rng(20261130)
for n, side, folder in (
    (8192, "left", "rips-keys-o3-8192-workers"),
    (12288, "right", "rips-later-o3-12288"),
):
    table = np.loadtxt(root / folder / f"o3-{n}/block-1/optimized.tsv", ndmin=2)
    points = table[table[:, 0] == 0, 1:3]
    assert len(points) == n
    rng.shuffle(points)
    points.tofile(root / f"matching-o3-h0-{side}.bin")
PY
bench python "$B/compare_bottleneck_matching.py" \
    "$OUT/matching-o3-h0-left.bin" "$OUT/matching-o3-h0-right.bin" \
    --cpu 12 --samples 2 >"$OUT/bottleneck-matching-o3-h0.jsonl"
```

The Bonsai comparison uses dimension one from the 64³ and 128³ cubical
exports below, with all tied coordinates retained. Apply the same extraction
and shuffle to those exports using seed `2261130`, taking dimension one.

### Reusing matchings across bottleneck radii

Compare TDAPersistenceDiagrams `42867bc` and `b462163` on Julia 1.12.5
with one worker pinned to CPU 8. For each radius probe, retain valid
pairs and augment to cover all points whose diagonal cost exceeds the
radius. A failed augmenting path identifies the lowest radius at which
its obstruction could change. A complete matching gives an upper bound
from its actual cost.

Use the binary Float64 fixtures described in the
[raw results](../../docs/maintenance/2026-11-29-bottleneck-radius-reuse-results.jsonl).
Warm both workers, then alternate eight paired blocks. Validate the
matching indices and recompute its maximum ground cost outside the timer.
The independent dense oracle also verifies feasibility at the returned
radius and infeasibility one ULP below. Oineus 0.9.31 uses the same
4,096-point-per-diagram input and CPU in a separate eight-call series
with `delta=0`.

### Exact Wasserstein matching

Generate the dyadic diagrams from the exact bottleneck distance section.
Both engines return a full assignment for the same `p` and ground norm `q`.
Each case has six alternating blocks on one physical core, with two reported
samples per block. The runner verifies index coverage and reconstructs the
cost of each returned assignment. Each block and engine starts with one
untimed call and one discarded warm-up sample.

```sh
bench python -m pip install numpy==2.4.6 scipy==1.17.1 gudhi==3.13.0 POT==0.9.6.post1
DATA="$OUT/bottleneck"
for params in '1 inf' '2 2'; do
    read -r p q <<<"$params"
    bench python "$B/compare_bottleneck_matching.py" \
        "$DATA/matching-4096-left.bin" "$DATA/matching-4096-right.bin" \
        --cpu 8 --samples 2 --wasserstein "$p" "$q" >"$OUT/wasserstein-4096-w$p.jsonl"
done

bench python - "$DATA" <<'PY'
from pathlib import Path
import sys
import numpy as np

root = Path(sys.argv[1])
for side, n, essential in (
    ("left", 1024, [(-3, np.inf), (-1, np.inf), (2, np.inf)]),
    ("right", 4096, [(-2.875, np.inf), (-1.125, np.inf), (2.375, np.inf)]),
):
    points = np.fromfile(root / f"matching-4096-{side}.bin").reshape(-1, 2)
    np.concatenate((points[:n], essential)).tofile(root / f"matching-unbalanced-{side}.bin")
PY

for params in '1 inf 8' '2 2 4'; do
    read -r p q batch <<<"$params"
    bench python "$B/compare_bottleneck_matching.py" \
        "$DATA/matching-unbalanced-left.bin" "$DATA/matching-unbalanced-right.bin" \
        --cpu 8 --samples 2 --batch-size "$batch" --wasserstein "$p" "$q" \
        >"$OUT/wasserstein-unbalanced-w$p.jsonl"
done
```

For the Bonsai comparison, take the first 4,096 intervals on each side after
the seeded H₁ shuffle in the bottleneck matching section.

```sh
for side in left right; do
    dd if="$OUT/matching-bonsai-h1-$side.bin" \
        of="$DATA/matching-bonsai-4096-$side.bin" bs=65536 count=1 status=none
done
bench python "$B/compare_bottleneck_matching.py" \
    "$DATA/matching-bonsai-4096-left.bin" "$DATA/matching-bonsai-4096-right.bin" \
    --cpu 14 --samples 2 --wasserstein 1 inf >"$OUT/wasserstein-bonsai-w1.jsonl"
```

Batch results report the total elapsed time divided by the number of calls.
Use `--previous-project` with a local JuliaTDA environment that resolves the
previous diagram package to include a pre-change baseline in each block.

### Ordered Wasserstein matching on O(3) H₀

Generate the two O(3) H₀ diagrams from the bottleneck matching section.
For the GUDHI + POT comparison, move essential intervals to the end of both
inputs. GUDHI 3.13.0 returns finite indices relative to its filtered arrays
and essential indices relative to the supplied diagrams, which can overlap
when essential intervals are interleaved. The Julia-only scale test keeps
the original index order and replicates each diagram 32 times.

```sh
bench python - "$OUT" <<'PY'
from pathlib import Path
import sys
import numpy as np

root = Path(sys.argv[1])
for side in ("left", "right"):
    points = np.fromfile(root / f"matching-o3-h0-{side}.bin").reshape(-1, 2)
    finite = np.isfinite(points[:, 1])
    np.concatenate((points[finite], points[~finite])).tofile(root / f"o3-essentials-last-{side}.bin")
    np.tile(points, (32, 1)).tofile(root / f"o3-replicated-32-{side}.bin")

rng = np.random.default_rng(124125)
x = 1.25 + np.arange(200_000) * 2.0**-20
for side, deaths in (("left", x), ("right", x + 2.0**-22)):
    points = np.column_stack((np.zeros(len(x)), deaths))
    rng.shuffle(points)
    points.tofile(root / f"distinct-200k-{side}.bin")
PY
bench python "$B/compare_bottleneck_matching.py" \
    "$OUT/o3-essentials-last-left.bin" "$OUT/o3-essentials-last-right.bin" \
    --cpu 8 --samples 2 --julia-batch-size 64 --wasserstein 1 inf \
    >"$OUT/o3-w1-flow.jsonl"
bench python "$B/compare_bottleneck_matching.py" \
    "$OUT/o3-essentials-last-left.bin" "$OUT/o3-essentials-last-right.bin" \
    --cpu 14 --samples 2 --wasserstein 2 2 >"$OUT/o3-w2.jsonl"
bench taskset -c 12 julia --startup-file=no -t1 --project=JuliaTDA.jl \
    "$B/bench_bottleneck_matching.jl" \
    "$OUT/o3-replicated-32-left.bin" "$OUT/o3-replicated-32-right.bin" 7 1 Inf
bench taskset -c 12 julia --startup-file=no -t1 --project=JuliaTDA.jl \
    "$B/bench_bottleneck_matching.jl" \
    "$OUT/distinct-200k-left.bin" "$OUT/distinct-200k-right.bin" 5 1 Inf 4
```

### Sparse Wasserstein matching on general diagrams

Use the dyadic 4,096-point fixtures from the bottleneck section and the
entire 64³ and 128³ Bonsai H₁ diagrams. Set `PREVIOUS_PROJECT` to an umbrella
environment resolving TDAPersistenceDiagrams before the sparse solver.
The comparison below rotates the three engines through all positions for
the dyadic cases. The complete Bonsai run batches 24 calls in Julia.

```sh
for params in '1 inf 8' '2 2 10'; do
    read -r p q cpu <<<"$params"
    bench python "$B/compare_bottleneck_matching.py" \
        "$OUT/bottleneck/matching-4096-left.bin" "$OUT/bottleneck/matching-4096-right.bin" \
        --cpu "$cpu" --samples 2 --previous-project "$PREVIOUS_PROJECT" \
        --wasserstein "$p" "$q" >"$OUT/sparse-wasserstein-4096-w$p.jsonl"
done
bench python "$B/compare_bottleneck_matching.py" \
    "$OUT/matching-bonsai-h1-left.bin" "$OUT/matching-bonsai-h1-right.bin" \
    --cpu 12 --samples 1 --julia-batch-size 24 --wasserstein 1 inf \
    >"$OUT/sparse-wasserstein-bonsai-full.jsonl"
```

The large synthetic comparison permutes 512 separated groups of intervals.
The gap between groups exceeds the sum of both diagonal costs for every
pair across a group boundary. Sum the GUDHI optima in their powered units
to check the whole assignment. Julia receives the shuffled diagrams
without group labels.

```sh
bench python - "$OUT" "$B" <<'PY'
from pathlib import Path
import sys
import numpy as np

root = Path(sys.argv[1])
sys.path.insert(0, sys.argv[2])
from compare_bottleneck_matching import verify_pot
from gudhi.wasserstein import wasserstein_distance

rng = np.random.default_rng(664872)
diagrams = []
for side, n in (("left", 64), ("right", 80)):
    starts = (np.arange(512) * 32 * 2**20)[:, None]
    births = starts + rng.integers(0, 2**22, size=(512, n))
    widths = rng.integers(2**17, 2**20, size=(512, n))
    intervals = np.stack((births, births + widths), axis=-1).astype(np.float64) / 2**20
    diagrams.append(intervals)
    shuffled = intervals.reshape(-1, 2).copy()
    rng.shuffle(shuffled)
    shuffled.tofile(root / f"matching-clustered-{side}.bin")
for p, q in ((1, np.inf), (2, 2)):
    objective = 0.0
    for left, right in zip(*diagrams):
        result = wasserstein_distance(left, right, order=p, internal_p=q, matching=True)
        objective += verify_pot(result, left, right, p, q)**p
    print(p, q, objective**(1/p))
PY
for params in '1 inf 8' '2 2 4'; do
    read -r p q batch <<<"$params"
    bench taskset -c 12 julia --startup-file=no -t1 --project=JuliaTDA.jl \
        "$B/bench_bottleneck_matching.jl" \
        "$OUT/matching-clustered-left.bin" "$OUT/matching-clustered-right.bin" 7 "$p" "$q" "$batch"
done
```

### Weight bins for exact Wasserstein paths

Compare TDAPersistenceDiagrams `35449a8` and `42867bc` with
`matching(Wasserstein(p, q), left, right)`. The optimized sparse assignment
groups a row's edges into 16 bins when there are at least 1,024 rows and
64 edges per row on average. Each bin's minimum edge weight and the upper
bound on column potentials give a lower bound on every relaxation it
contains. Different assignments of equal cost can be returned on ties.

The dyadic fixtures use NumPy 2.4.6, seeds 426610 for 4,096 points and
9744601 for 8,192 points per side, and the generation order recorded in the
[raw results](../../docs/maintenance/2026-11-29-wasserstein-weight-bins-results.jsonl).
Run six alternating pairs of warmed workers on CPU 8 with one Julia
thread. Use six calls per arm at 4,096 points for `(p, q) = (1, Inf)`,
three for `(2, 2)`, and two at 8,192 points for `(2, 2)`. Check each
matching with the validation in `bench_bottleneck_matching.jl` outside
the timed region. The two GUDHI 3.13.0 + POT 0.9.6.post1 measurements use
the same 4,096-point inputs and CPU in a separate six-call series.

### Integral transport for repeated Wasserstein intervals

Use `matching(Wasserstein(2, 2), left, right)` in Julia and
`wasserstein_distance(left, right, order=2, internal_p=2, matching=True)`
in GUDHI 3.13.0 with POT 0.9.6.post1. Generate the two synthetic diagram
pairs from the `generate.py` recipe in the recorded provenance. For Bonsai,
use the two opposite 64 × 64 × 128 crops from `bonsai128.dipha`, quantize to
16 levels and extract finite H₁ intervals over F₂ with GUDHI. The `bonsai.py`
recipe records the crop coordinates, quantization and shuffle.

Run six warmed blocks on logical CPU 8 with one worker active at a time.
The block sizes for the previous Julia revision, grouped Julia revision
and GUDHI + POT are 68, 1,600 and 5 on the 3,072 × 3,584 synthetic pair
and 2,700, 23,000 and 65 on Bonsai. Check complete index coverage and
recalculate the cost of every matching outside the timed region. Use a
4 GiB memory limit and zero swap for the full process group. For the
100,000 × 120,000 test, time Julia in blocks of 120 calls and verify the
value with POT on weighted unique points. [Recipes, hashes and samples](../../docs/maintenance/2026-11-30-wasserstein-multiplicity-results.jsonl)

### Weighted Gaussian Gram matrices

Use TDAPersistenceDiagrams `35449a8`, Julia 1.12.5, and two workers pinned
to CPUs 12 and 14. Compare the existing generic pairwise traversal
`TDAPersistenceDiagrams._kernel_matrix(kernel, diagrams, true, true)` with
`kernel_matrix(kernel, diagrams; threaded=true)`. Check every computed
matrix with `isequal` against the first result.

```julia
using Random, TDAPersistenceDiagrams

function weighted_fixture(n, m, seed)
    rng = Xoshiro(seed)
    diagrams = [PersistenceDiagram([(b, b + rand(rng))
        for b in rand(rng, rand(rng, (m ÷ 2):(3m ÷ 2)))]) for _ in 1:n]
    diagrams[1] = PersistenceDiagram([(0.0, Inf)])
    diagrams[2] = PersistenceDiagram(Tuple{Float64,Float64}[])
    diagrams[3] = PersistenceDiagram([(0.1, 0.1), (-0.0, 0.0), (0.1, 0.2), (0.1, 0.2)])
    return diagrams
end
```

Use `(n, m, seed, bandwidth)` of `(64, 96, 7820481, 60.0)` and
`(96, 192, 187004, 100.0)`. Set `sigma=0.32`, `C=1.4`, and `power=2.5`.
Alternate arm order over eight blocks with four calls per arm for the
first fixture and two for the second. For GUDHI 3.13.0, compute the exact
inner Gram with weight `atan(1.4 * persistence^2.5)` and bandwidth 0.32,
excluding infinite deaths. Insert zero rows and columns for empty
diagrams, multiply by `sqrt(2π) * 0.32`, and apply the outer Gaussian to
`max(0, K[i,i] + K[j,j] - 2K[i,j])`. Time this equivalent calculation
in a separate series on the same cores with `n_jobs` of 1 and 2.

### Grid events for Betti curves and landscapes

Compare TDAPersistenceDiagrams `b462163` and `1c1ed79` on Julia 1.12.5
with one worker pinned to CPU 8. Generate the benchmark inputs using
the seeds in the [raw results](../../docs/maintenance/2026-11-29-diagram-curve-vectorization-results.jsonl).
Warm each worker, use six counterbalanced blocks, and compare every
sampled or integrated curve value. For the peer comparison, use
GUDHI 3.13.0 on the exact sampled grid and check the expected
sqrt(2) scaling of landscape amplitudes.

### HSIC permutations and confidence bands

Compare PersistenceInference `0bdb46a` and `6e95a76` for `independence_test`,
and `0bdb46a` and `2ce5849` for `confidence_band`. Use Julia 1.12.5,
one worker and one BLAS thread. Pin the Gram matrix cases to CPU 0,
the diagram cases to CPU 2, and the confidence bands to CPU 10.

Generate Gaussian feature matrices with Julia's Xoshiro from the
seeds and shapes in the [raw results](../../docs/maintenance/2026-11-29-inference-hsic-bands-results.jsonl).
The Gram matrix cases use a linear kernel or apply the Gaussian
transform with coefficient 0.12 to squared Euclidean distances.
For the diagram cases,
draw the births uniformly from [0, 2) and the persistences uniformly
from [0.001, 0.451), then insert the recorded empty and essential
fixtures. Alternate eight blocks on the warmed workers. Check the
observed statistic, complete null distributions, p-value, and RNG state.

For the bands, use Gaussian curve samples with a constant second
coordinate and pointwise studentization. Load the earlier method
under a different name in the same warmed process. Compare the
full band endpoints, all maxima, critical values, and RNG state
after each timed call across eight paired blocks.

## Gaussian persistence images on integer grids

Use the H₁ intervals from `bonsai128.dipha`, the seeded 65,536-interval
integer diagram, and the continuous 4,096-interval control. The Julia workers
use the same Gaussian, default persistence weight, and four-vertex pixel
average. They compare every output bit against the previous Julia kernel.

GUDHI 3.13.0 evaluates the same vertices with `PersistenceImage`. Its
adapter sums vertex images from chunks of 256 Bonsai intervals or 1,024
continuous intervals before applying the four-vertex average. The timed
operation includes each GUDHI transform and the sums. Six counterbalanced
blocks use logical CPU 8, one thread, and one process group capped at 1 GiB
with swap disabled. [GUDHI implementation](https://gudhi.inria.fr/python/latest/_modules/gudhi/representations/vector_methods.html#PersistenceImage) · [Fixtures, workers and raw samples](../../docs/maintenance/2026-11-30-persistence-image-integer-grid-results.jsonl)

## Cubical optimization follow-up

The [cubical results](../../docs/maintenance/2026-11-26-cubical-results.jsonl)
record five warmed one-thread calls for each arm. The 3D stage probes now
measure the accelerated primal pass, dual pass, and residual H₁ reduction.
The bit-tree follow-up also records whole-process peak RSS, including Julia
startup, compilation, and the stage probes.
For 2D, the lower-star follow-up records local preprocessing and event sorting.
The sweep probes copy their starting parent arrays between calls. The reverse
sweep also copies the masks, and the primal probe uses the pruned masks.
Use `--workload lena --workload volume --sweep` for the image sizes and the
64³ quantized volume. The added cases can be generated from the workspace root.

```sh
DATA="$OUT/cubical-follow-up"
mkdir -p "$DATA"
bench python - "$DATA" <<'PY'
from pathlib import Path
import sys

import numpy as np

output = Path(sys.argv[1])
for name, size in (("bonsai", 64), ("bonsai128", 128)):
    with open(f"TDARipserer.jl/benchmark/data/bonsai{size}.dipha", "rb") as source:
        np.fromfile(source, dtype=np.int64, count=7)
        np.fromfile(source, dtype=np.float64).tofile(output / f"{name}.bin")
np.random.default_rng(710392).random(46**3).tofile(output / "noise.bin")
np.random.default_rng(593873).standard_normal(64**3).tofile(output / "gaussian64.bin")
uniform128 = np.random.default_rng(710393).random(128**3)
uniform128.tofile(output / "uniform128.bin")
np.floor(uniform128 * 256).tofile(output / "uniform-byte128.bin")
np.random.default_rng(593874).standard_normal(96**3).tofile(output / "gaussian96.bin")
np.random.default_rng(710394).random(144**3).tofile(output / "uniform144.bin")
np.floor(np.random.default_rng(710397).random(160**3) * 256).tofile(output / "uniform-byte160.bin")
uniform192 = np.random.default_rng(710401).random(192**3)
uniform192.tofile(output / "uniform192.bin")
np.floor(uniform192 * 256).tofile(output / "uniform-byte192.bin")
PY

for case in 'bonsai 64' 'bonsai128 128' 'noise 46' 'gaussian64 64'; do
    read -r fixture size <<EOF
$case
EOF
    bench julia --startup-file=no --project=JuliaTDA.jl -t 1 "$B/bench.jl" \
        volume cubical-union-find "$DATA/$fixture.bin" unused "$DATA/$fixture-julia.tsv" \
        "$size" 2 inf 5
    for peer in flash-cubical cripser-locations; do
        bench python "$B/peers.py" volume "$peer" "$DATA/$fixture.bin" "$DATA/$fixture-$peer.tsv" \
            "$size" 2 inf 1 5
    done
done
```

The larger continuous-volume comparison adds `uniform128 128` and
`gaussian96 96` and repeats `bonsai128 128` as the byte-valued control with
Float64 input. All implementations start from the same resident Float64
arrays. Each implementation starts in a fresh process per block and runs a
cold call, one warm-up call, and three measured calls. The six orderings give 18
measured calls per implementation and fixture. The complete interval
multiset is checked on all calls, and the Julia arms also match interval
locations. The `uniform144 144` comparison across the former tree dispatch
limit uses two measured calls per block for 12 calls per implementation.
The packed-grade follow-up repeats the six-block design on `bonsai128 128`
and `uniform-byte128 128`, with `uniform128 128` as the continuous control.
The isolated Bonsai H₁ comparison reuses the same forests and runs garbage
collection before each timed call.
The wide-key comparison uses the same six-block procedure on
`uniform-byte160 160`, `bonsai128 128`, and the continuous control
`gaussian96 96`. The quantized 160³ fixture exceeds the 24-bit cell ID
range with 32,461,759 cells in the cubemap.
The primal-bucket follow-up repeats these cases. For 160³, the verifier
uses typed Julia cube metadata access and checks the same hashes.
The active-row comparison adds `uniform-byte192 192`. It uses the typed
verifier and two timed calls per block, for 12 measured calls per arm.
The input has 7,077,888 vertices and exceeds the tree limit before the
dual forest and apparent-pair projection.
The grouped-tail comparison repeats the same byte fixtures. The
continuous `uniform192 192` comparison alternates the two implementations
over six blocks and uses two measured calls per block.
The memory follow-up on the two 192³ volumes uses fresh processes in
six counterbalanced blocks. It records Linux peak RSS and checks the
interval count on every call. Separate runs verify the complete barcodes
and Julia cell locations so their verification buffers stay outside the
memory samples.

To measure the ranked cubemap workspace changes, point `BEFORE_CUBICAL`
at a JuliaTDA environment that resolves TDARipserer before this change.
The runner uses one cold call, one warm-up and one reported call in each
of six blocks. Linux peak RSS includes process startup and all three calls.

```sh
bench python "$B/compare_cubical_memory.py" "$DATA/uniform192.bin" 192 2589163 \
    --cpu 14 --previous-project "$BEFORE_CUBICAL" --julia-project JuliaTDA.jl \
    >"$OUT/cubical-workspace-uniform192.jsonl"
```

On 3D volumes of at least 524,288 vertices, the cubical backend overlaps
the H₀ and H₂ forests when Julia has multiple threads. The bitset H₁
backend also prepares row ranks alongside the columns. The combined
`H0_H2_forests` stage excludes allocation of the masks. Run the same
Bonsai 128³ workload with `-t 1` and `-t 2` to compare the two paths.

The end-to-end timer calls `ripserer(Cubical, volume; ...)` with the input
array. It can use the lossless byte encoding on floating-point volumes
with integer grades, or exact integer ranks on large continuous volumes.
The timed output contains barcodes and locations in the original grades.
Reading `diagram.filtration.cubemap` expands a packed map on demand. The
separate stage probes start from an explicitly constructed, fully expanded
`Cubical`.

```sh
bench julia --startup-file=no --project=JuliaTDA.jl -t 2 "$B/bench.jl" \
    volume cubical-union-find "$DATA/bonsai128.bin" unused "$DATA/bonsai128-julia-2t.tsv" \
    128 2 inf 5
```

The byte-valued benchmark uses the same Bonsai grades. Save the bytes before
timing so both arms start with the same in-memory UInt8 volume.

```sh
bench python - "$DATA" <<'PY'
from pathlib import Path
import sys

import numpy as np

directory = Path(sys.argv[1])
grades = np.fromfile(directory / "bonsai128.bin", dtype=np.float64)
byte_grades = grades.astype(np.uint8)
assert np.array_equal(grades, byte_grades)
byte_grades.tofile(directory / "bonsai128-byte.bin")
PY
bench julia --startup-file=no --project=JuliaTDA.jl -t 1 "$B/bench.jl" \
    volume-byte cubical-union-find "$DATA/bonsai128-byte.bin" unused "$DATA/bonsai128-byte-julia.tsv" \
    128 2 255 5
bench python "$B/peers.py" volume-byte flash-cubical "$DATA/bonsai128-byte.bin" \
    "$DATA/bonsai128-byte-flash.tsv" 128 2 255 1 5
```

The additional 2D fixtures use the full Lena 2048² image and seeded
Float64 uniform and Gaussian noise. Use the same commands with `image` as the workload and
`1` as the maximum homology dimension.

```sh
bench julia --startup-file=no --project=JuliaTDA.jl -t 1 "$B/bench.jl" \
    prepare image TDARipserer.jl/benchmark/data/lena2048.dipha "$DATA/lena2048.bin" 2048
bench python - "$DATA" <<'PY'
from pathlib import Path
import sys
import numpy as np

destination = Path(sys.argv[1])
np.random.default_rng(382066).random(512**2).tofile(destination / "noise512.bin")
np.random.default_rng(736985).standard_normal(1024**2).tofile(destination / "gaussian1024.bin")
PY
for case in 'lena2048 2048' 'noise512 512' 'gaussian1024 1024'; do
    read -r fixture size <<EOF
$case
EOF
    bench julia --startup-file=no --project=JuliaTDA.jl -t 1 "$B/bench.jl" \
        image cubical-union-find "$DATA/$fixture.bin" unused "$DATA/$fixture-julia.tsv" \
        "$size" 1 inf 5
    bench python "$B/peers.py" image flash-cubical "$DATA/$fixture.bin" "$DATA/$fixture-flash.tsv" \
        "$size" 1 inf 1 5
done
```

#### Measuring the first cubical call

Set `BEFORE_PRECOMPILE` to an environment with the same cubical kernels
and the previous TDARipserer package cache configuration. Run the
commands from the workspace root with FlashCubical installed in the
active Python environment. Load both Julia environments once so the
timed processes reuse the existing package caches.

```sh
bench julia --startup-file=no -t1 --project="$BEFORE_PRECOMPILE" -e 'using TDARipserer'
bench julia --startup-file=no -t1 --project=JuliaTDA.jl -e 'using TDARipserer'

bench python "$B/compare_cubical_memory.py" "$DATA/gaussian96.bin" 96 321629 \
    --cpu 8 --cold-only --previous-project "$BEFORE_PRECOMPILE" \
    --julia-project JuliaTDA.jl >"$OUT/cubical-gaussian96-first-call.jsonl"
bench python "$B/compare_cubical_memory.py" "$DATA/uniform192.bin" 192 2589163 \
    --cpu 14 --cold-only --previous-project "$BEFORE_PRECOMPILE" \
    --julia-project JuliaTDA.jl >"$OUT/cubical-uniform192-first-call.jsonl"
```

Choose an available physical core for each comparison. The runner starts
a fresh process for each arm in each of the six possible orders. Its
first-call timer includes Julia's remaining JIT work. It also records
wall time for the whole process, import and input loading times, Linux
peak RSS, and Julia's reported compilation time.

For the wider pivot tree comparison, set `BEFORE_WIDE_TREE` to the
environment with the four-level pivot tree. Load it and the current
environment once as above. Generate the held-out uniform fixture and
run the same six-block comparison.

```sh
bench python - "$DATA" <<'PY'
from pathlib import Path
import sys

import numpy as np

np.random.default_rng(526107).random(208**3).tofile(Path(sys.argv[1]) / "uniform208.bin")
PY
bench python "$B/compare_cubical_memory.py" "$DATA/uniform208.bin" 208 3293780 \
    --cpu 12 --cold-only --previous-project "$BEFORE_WIDE_TREE" \
    --julia-project JuliaTDA.jl >"$OUT/cubical-uniform208-first-call.jsonl"
```

For the shared-rank and package-load comparison, set `BEFORE_CUBICAL_MEMORY`
to an environment with the wider tree and independent copies of the
previous TDARipserer and TDAPersistenceDiagrams packages. Use the
same 208³ fixture and generate the 256³ uniform fixture below. Load both
environments once before timing.

```sh
bench python - "$DATA" <<'PY'
from pathlib import Path
import sys

import numpy as np

np.random.default_rng(621753).random(256**3).tofile(Path(sys.argv[1]) / "uniform256.bin")
PY
bench python "$B/compare_cubical_memory.py" "$DATA/uniform208.bin" 208 3293780 \
    --cpu 12 --cold-only --previous-project "$BEFORE_CUBICAL_MEMORY" \
    --julia-project JuliaTDA.jl >"$OUT/cubical-memory-uniform208.jsonl"
bench python "$B/compare_cubical_memory.py" "$DATA/uniform256.bin" 256 6145975 \
    --cpu 10 --cold-only --previous-project "$BEFORE_CUBICAL_MEMORY" \
    --julia-project JuliaTDA.jl >"$OUT/cubical-memory-uniform256.jsonl"
```

For the square-ID reuse follow-up, run the same 208³ and 256³ commands
with the baseline that already shares 26-bit ranks and cofacet links
and defers ScientificTypes. Both packages should resolve to independent
source copies in the baseline environment.

#### Compact cubical validation

Use TDARipserer `68d0e9d` in `BEFORE_COMPACT` and `059d159` in
`COMPACT_PROJECT`. Use the uniform fixtures above and read Bonsai
from its DIPHA volume. Install FlashCubical 0.1.0 in the active Python
environment and warm the Julia package caches before timing both source
revisions.

```sh
bench python - "$DATA" <<'PY'
from pathlib import Path
import sys

import numpy as np

source = Path("TDARipserer.jl/benchmark/data/bonsai128.dipha")
volume = np.fromfile(source, dtype="<f8", offset=7 * 8)
assert volume.size == 128**3
volume.tofile(Path(sys.argv[1]) / "bonsai128.bin")
PY
for case in 'uniform208 208 3293780' 'uniform256 256 6145975' 'bonsai128 128 48222'; do
    read -r fixture side intervals <<EOF
$case
EOF
    bench python "$B/compare_cubical_memory.py" "$DATA/$fixture.bin" "$side" "$intervals" \
        --cpu 10 --cold-only --previous-project "$BEFORE_COMPACT" --julia-project "$COMPACT_PROJECT" \
        >"$OUT/compact-$fixture.jsonl"
    bench python "$B/compare_cubical_memory.py" "$DATA/$fixture.bin" "$side" "$intervals" \
        --cpu 10 --verify-only --previous-project "$BEFORE_COMPACT" --julia-project "$COMPACT_PROJECT" \
        >>"$OUT/compact-$fixture.jsonl"
done
```

The verifier compares all sorted dimension, birth and death triples to
FlashCubical. It also compares the ordered birth and death cells from the
two Julia revisions. Verification runs in separate processes from timing.

For the byte-mask tail comparison, point `BEFORE_COMPACT` at `059d159`
and `COMPACT_PROJECT` at `2f67237` on the local
`experiment/cubical-packed-tails` branch. Repeat the commands on the two
uniform volumes.

#### Sort ranked pairs before constructing intervals

Set `BEFORE_SORTED_PAIRS` to a Julia environment that resolves TDARipserer
at `2f67237` on the local `experiment/cubical-packed-tails` branch and use
`10d26c0` for the optimized project. Build both Julia package caches as
above. Repeat the compact validation commands for `uniform208` and
`uniform256` with `BEFORE_SORTED_PAIRS` as the previous project and CPU 12.
Run the verifier separately from the timings.

#### Compact square ranks on byte-valued volumes

Use TDARipserer `10d26c0` in `BEFORE_CUBICAL_SPARSE_RANKS` and
`9a1fb8d` in the optimized project for the initial comparison.
Build both package caches first.
Use the same Bonsai and uniform inputs as the compact validation. For
the additional byte-valued control, generate integer grades in a
Float64 volume using NumPy 2.4.6.

```sh
bench python - "$DATA" <<'PY'
from pathlib import Path
import sys

import numpy as np

volume = np.random.default_rng(631215).integers(0, 256, 160**3, dtype=np.uint8)
volume.astype("<f8").tofile(Path(sys.argv[1]) / "quantized160.bin")
PY

for case in 'bonsai128 128 48222' 'quantized160 160 1485218' 'uniform208 208 3293780'; do
    read -r fixture side intervals <<EOF
$case
EOF
    bench python "$B/compare_cubical_memory.py" "$DATA/$fixture.bin" "$side" "$intervals" \
        --cpu 10 --previous-project "$BEFORE_CUBICAL_SPARSE_RANKS" --cold-only \
        >"$OUT/sparse-ranks-$fixture.jsonl"
done
```

Repeat the three cases with `--verify-only`. Include the `uniform256`
fixture with 6,145,975 intervals in the verification.
For Bonsai throughput, replace `--cold-only` with `--samples 2`; the
runner drops the two warmup calls in each worker. Run this command first
on CPU 10 and again with `--cpu 12,14 --julia-threads 2`.
Both Julia revisions use two workers in the latter run and the
FlashCubical process has the same two cores available. Repeat verification
with these settings to check the threaded Julia locations.

For the final dispatch, use `eeadb56` in the optimized project.
Repeat the two-core warm Bonsai run and the one-core first-call
runs on Bonsai and the quantized 160³ cube. Verify the outputs of
all four volumes again.

#### Smaller native cache and rank dispatch

Resolve the previous project at TDARipserer `eeadb56` and the
optimized project at `4e10448`. Build both package caches before
measuring first calls. Use the original
Bonsai 128³ and uniform 208³ fixtures, and generate two smaller
Float64 volumes with NumPy 2.4.6.

```sh
bench python - "$DATA" <<'PY'
from pathlib import Path
import sys

import numpy as np

folder = Path(sys.argv[1])
source = Path("TDARipserer.jl/benchmark/data/bonsai64.dipha")
normalized = np.fromfile(source, dtype="<f8", offset=56) / 255.0
assert normalized.size == 64**3
normalized.tofile(folder / "bonsai64-normalized.bin")
np.random.default_rng(941443).random(46**3).tofile(folder / "float46.bin")
PY

for case in 'bonsai128 128 48222' 'bonsai64-normalized 64 10912' 'float46 46 34857' 'uniform208 208 3293780'; do
    read -r fixture side intervals <<EOF
$case
EOF
    bench python "$B/compare_cubical_memory.py" "$DATA/$fixture.bin" "$side" "$intervals" \
        --cpu 10 --previous-project "$BEFORE_CUBICAL_STARTUP" --cold-only \
        >"$OUT/cubical-startup-$fixture.jsonl"
done
```

Run the same commands with `--verify-only` and include the uniform
256³ control. For Float32, generate `default_rng(941493).random(96**3,
dtype=np.float32)`. Load a Float32 array in both Julia workers and
convert the same grades to Float64 in the FlashCubical worker.

Use `--samples 8` on the uniform 46³ volume for the warmed
comparison. Sum the eight measured calls in each worker and divide
by eight for time per call. The first two calls in each worker
are warmups.

To measure package image size, compile TDARipserer in a fresh first
depot with the same dependency caches for both projects. Invoke
`Base.compilecache(Base.identify_package("TDARipserer"))` and read
the native image size in the fresh cache.

#### Reusing workspace on smaller ranked volumes

Resolve the previous project at TDARipserer `4e10448` and the
serial comparison at `a070b49`. Build both package caches.
Reuse the uniform 46³ and normalized Bonsai
64³ inputs above. Generate the uniform 128³ input with NumPy 2.4.6.

```sh
bench python - "$DATA" <<'PY'
from pathlib import Path
import sys

import numpy as np

np.random.default_rng(941525).random(128**3).tofile(Path(sys.argv[1]) / "float128.bin")
PY

for case in 'float46 46 34857 8' 'bonsai64-normalized 64 10912 8' 'float128 128 763380 2'; do
    read -r fixture side intervals samples <<EOF
$case
EOF
    bench python "$B/compare_cubical_memory.py" "$DATA/$fixture.bin" "$side" "$intervals" \
        --cpu 10 --previous-project "$BEFORE_CUBICAL_REUSE" --samples "$samples" \
        >"$OUT/cubical-reuse-$fixture.jsonl"
done
```

For each worker, sum the calls after the first two warmups.
Divide by the number of measured calls to obtain the per-call
time, allocated bytes and Julia garbage-collection time. Report
medians over the six blocks. Run the verifier for each input and
for the Bonsai 128³, uniform 208³ and uniform 256³ controls.
Use `--cold-only` on Bonsai 128³ to check package startup.

For the phase probe, time `_rank_cubical_volume` and the rank
`Cubical` constructor separately. Time `_cubical_forests!` and
`_cubical_middle_work` with `_CubicalRankKeys{false}` and
`_CubicalRankKeys{true}`. Include the conversion to located
intervals in both arms. Use `_CubicalForestPairs` for the two
forest buffers in the reuse arm.

For the two-core comparison, use revision `f2292e7`. Regenerate
the uniform 96³ input from the same Float32 samples and save them
as Float64.

```sh
bench python - "$DATA" <<'PY'
from pathlib import Path
import sys

import numpy as np

data = np.random.default_rng(941493).random(96**3, dtype=np.float32)
data.astype("<f8").tofile(Path(sys.argv[1]) / "float96-converted.bin")
PY

for case in 'float96-converted 96 321963' 'float128 128 763380'; do
    read -r fixture side intervals <<EOF
$case
EOF
    bench python "$B/compare_cubical_memory.py" "$DATA/$fixture.bin" "$side" "$intervals" \
        --cpu 12,14 --julia-threads 2 --previous-project "$BEFORE_CUBICAL_REUSE" \
        --samples 2 >"$OUT/cubical-reuse-$fixture-two-core.jsonl"
done
```

Run the verification with the same affinity and Julia thread count.
FlashCubical gets the same two cores under its default worker
configuration.

#### Reusing the packed cubemap between calls

Set `BEFORE_CUBICAL_SCRATCH` to the project resolved at TDARipserer `f2292e7`.
Set `AFTER_CUBICAL_SCRATCH` to the project resolved at `8c04d95`.
Reuse the same three Float64 inputs and build both package caches.

```sh
for case in 'float46 46 34857 8' 'bonsai64-normalized 64 10912 8' 'float128 128 763380 2'; do
    read -r fixture side intervals samples <<EOF
$case
EOF
    bench python "$B/compare_cubical_memory.py" "$DATA/$fixture.bin" "$side" "$intervals" \
        --previous-project "$BEFORE_CUBICAL_SCRATCH" --julia-project "$AFTER_CUBICAL_SCRATCH" \
        --cpu 10 --samples "$samples" >"$OUT/cubical-scratch-$fixture.jsonl"
    bench python "$B/compare_cubical_memory.py" "$DATA/$fixture.bin" "$side" "$intervals" \
        --previous-project "$BEFORE_CUBICAL_SCRATCH" --julia-project "$AFTER_CUBICAL_SCRATCH" \
        --cpu 10 --verify-only >"$OUT/cubical-scratch-$fixture-verified.jsonl"
done
```

For every worker, average the timed calls after the two warmups. Report the
median across the six blocks for time, allocated bytes and GC time. For the
paired time ratios, divide the optimized average by the comparison average in
each block and bootstrap their median by resampling the six paired blocks.

#### Reusing temporary cubical pivots and supports

Set `BEFORE_CUBICAL_PROJECTION` to the project resolved at TDARipserer
`148e608` and `AFTER_CUBICAL_PROJECTION` to the project resolved at
`07af45b`. Use the same Float64 fixtures and the pinned FlashCubical 0.1.0.

```sh
for run in 'float46 46 34857 16' 'bonsai64-normalized 64 10912 12'; do
    read -r fixture side intervals samples <<EOF
$run
EOF
    bench python "$B/compare_cubical_memory.py" "$DATA/$fixture.bin" "$side" "$intervals" \
        --previous-project "$BEFORE_CUBICAL_PROJECTION" --julia-project "$AFTER_CUBICAL_PROJECTION" \
        --cpu 8 --samples "$samples" >"$OUT/projection-$fixture.jsonl"
done
```

Run `--verify-only` on those two inputs. Also verify uniform 128³ with
763,380 intervals. Summarize the medians of the six worker means after
the two warm-up calls. The 128³ fixture checks the uncached reduction.

#### Deferred 2D cubemap

Use TDARipserer `ee1b06a` and `ab37f7e` for the previous and deferred
implementations and FlashCubical 0.1.0 for the peer. Read the Lena
1,024² and enlarged 2,048² DIPHA fixtures as Float64, skipping the first
48 bytes. Generate the uniform 1,024² fixture with NumPy
`default_rng(173002).random(1024**2)`. Use column-major shape when loading
all three images.

In each Julia worker, time `ripserer(Cubical, image; alg=:cubical_union_find,
dim_max=1)`. Time `flash_cubical.compute(image)` in the peer worker.
Start one worker per arm on CPU 8, export each first barcode, and run a
second untimed call. Compare sorted endpoints and dimensions for all
three workers and ordered root locations between the two Julia workers.
Run the six orders of the three arms. Check interval counts after each
timed call. Keep export and materializing the cubemap outside the timer.
The raw archive includes the call counts and the cumulative `VmHWM`
samples from the worker processes.

#### Parallel 2D preparation and compact intervals

Repeat the deferred 2D comparison on uniform 1,024² and enlarged Lena
2,048², with TDARipserer `8f9520f` and `5e290f5`. Use two Julia workers and
the same affinity for all arms. Use eight calls per block on the uniform
image and six on Lena. The performance-core affinity was `0,2`; a second
series used `16,18` on efficiency cores. Compare completed barcodes from
every worker before timing and verify the interval counts on each call.
The one-worker repeat used the uniform image and CPU 2, with the same
eight calls per arm and block.
The preparation-only and compact-output-only controls use `fc0e9fd` and
`d5251f3` respectively.

#### Primal budgets for deferred 2D lower-star sweeps

Generate the uniform Float64 images at 2,048² and 3,072² with NumPy seeds
621002 and 1102631. Use column-major layout to load the images and the
2,048² Lena data from `lena2048.dipha`, starting after the first 48 bytes.
The Julia worker runs `ripserer(Cubical, image; alg=:cubical_union_find,
dim_max=1)`. The FlashCubical 0.1.0 worker runs `flash_cubical.compute`.

Pin each worker to logical CPU 8. Use one Julia thread, warm each worker
twice, and alternate the order over six blocks. At 3,072² use one Julia
worker with FlashCubical for timing and verify the previous Julia revision
in a separate group. Check the ordered Julia intervals and locations and
the sorted endpoint multiset against FlashCubical. Run one process group
at a time under the recorded 4 GiB memory limit with swap disabled.
[Fixtures, workers and raw samples](../../docs/maintenance/2026-11-30-cubical-primal-budget-results.jsonl)

#### Compact dual links and radix ordering for 2D images

Reuse the uniform 3,072² and Lena 2,048² inputs from the primal-budget
comparison. Generate the independent 3,584² input with NumPy seed
2063747, in column-major order. Each worker computes the V-construction
over F₂ through H₁. The phlite-images 0.2.0 adapter requests `construction="V"`
and materializes both `pairings` and `essential` inside the timer.

Use one logical core with the images already loaded and verify the sorted
endpoint multisets. Check the ordered endpoint and location digests between
the Julia revisions. The harness records elapsed times, managed Julia
allocations, process peak RSS and cgroup peak memory. Use one active
benchmark at a time with a 4 GiB group limit and zero swap.
[Fixtures, adapters and raw samples](../../docs/maintenance/2026-11-30-cubical-compact-dual-results.jsonl)

#### Packed locations in 2D cubical diagrams

Reuse the uniform 3,072² and Lena 2,048² inputs. Generate the independent
4,096² image in column-major order with NumPy seed 8114907. Measure full
H₀ and H₁ diagram creation from resident Float64 data on logical CPU 8.
The separate location workload times Julia diagram creation and one read
of the birth and death cells of every interval through the public API.

Check the sorted endpoints against FlashCubical and the ordered endpoint
and location digests against the previous Julia revision. Load serialized
intervals and diagrams from the previous release in a separate worker.
The harness executes one group at a time with a 4 GiB memory limit and
zero swap. [Fixtures, workers and raw samples](../../docs/maintenance/2026-11-30-cubical-packed-location-results.jsonl)

#### Packed locations in 3D cubical diagrams

Reuse the uniform Float64 volume at 216³ from the free-pivot comparison.
Compute H₀ through H₂ on logical CPU 8 after two warmup calls per worker.
Julia uses `ripserer(Cubical, volume; alg=:cubical_union_find, dim_max=2)`.
FlashCubical 0.1.0 uses `flash_cubical.compute(volume)`.

The pilot measured the previous Julia revision in a separate group and
alternated the candidate and FlashCubical across two blocks. Verify the
same sorted endpoints across all arms and the same ordered cell locations
between Julia revisions. [Pilot code, fixture seed, and samples](../../docs/maintenance/2026-11-30-cubical-volume-locations-pilot.jsonl)

#### Radix ordering of 3D cubical interval durations

Capture the ranked cell pairs after reduction on uniform 96³ Float64 data
and a 78 × 94 × 82 Float32 volume with 1,025 grades. The expanded ordering
fixture repeats the uniform rank records across eight disjoint grade ranges.
Time the order of H₀ through H₂ from the captured records in six alternating
blocks on logical CPU 8. The second measurement on the two volume fixtures
also builds the located intervals from the sorted records.

Check each order against `sortperm` of the original Float64 durations.
Compare the endpoints and graded birth and death cells at every position
in the materialized diagrams. Each worker runs in a separate group with a
1 GiB memory limit. [Fixtures, verification code, and raw samples](../../docs/maintenance/2026-11-30-cubical-persistence-order-results.jsonl)

#### Streaming cubical columns and reusing serial forest buffers

Compare TDARipserer `910d662` and `66c8bd2` on Julia 1.12.5 with one
worker. Generate the uniform volume with NumPy 2.4.6 and
`default_rng(526107)`, using Float64 and a side length of 208. Pin
that comparison to CPU 6. For the Bonsai 128³ fixture, read the
Float64 values from byte offset 56 in `bonsai128.dipha` and pin all
workers to CPU 4. Use FlashCubical 0.1.0 for the Bonsai comparison.

Warm each resident worker twice. Run six counterbalanced blocks of
one call per arm on the continuous volume and four calls per arm
on Bonsai. Hash every ordered interval and its location between
Julia revisions and check the interval multiset against FlashCubical.
Measure Julia-managed bytes per call and report each process's
lifetime peak RSS, which includes warmup and compilation.
[Raw samples, fixture hashes, and source revisions](../../docs/maintenance/2026-11-29-cubical-forest-and-columns-results.jsonl)

#### Exact byte palettes for floating-point cubical volumes

Compare TDARipserer `66c8bd2` and the measured palette revision
`40f8afc`. The integrated commit `0278bc2` has the same cubical
and precompile source files. Use Julia 1.12.5 and FlashCubical 0.1.0
with one worker. The [raw results](../../docs/maintenance/2026-11-29-cubical-exact-palettes-results.jsonl)
identify the Float64 fixtures, CPU affinity and native cache sizes.

Warm the resident workers and rotate through six blocks of four
calls per arm for the palette inputs and three for the uniform
control. Compare all ordered intervals and locations between
Julia revisions, and matching barcode endpoints with FlashCubical.
In the cold series, record both the first persistence call after
import and the whole fresh process with the prebuilt native cache.
The uniform 96³ control exercises the continuous-grade path.

#### Bounded cubical image scratch

Use TDARipserer `5e290f5` and `f214f76` with the same resident 2D driver.
Pin each arm to CPUs `12,14` for the two-worker Julia comparison. Time
seven calls per arm and block on Lena 2,048² and eight on uniform 1,024².
Repeat the uniform comparison with one Julia worker and one physical
core. Run all six arm orders with FlashCubical 0.1.0 and compare sorted
intervals across programs and ordered roots across Julia revisions.
Record managed bytes per call and the maximum sampled `VmHWM` through
the end of each resident worker's run.

## Alpha complex follow-up

The [alpha results](../../docs/maintenance/2026-11-26-alpha-results.jsonl)
compare complete H₀–H₂ or H₀–H₁ barcodes over F₂ on the same Float64 point
clouds. The end-to-end timer includes Delaunay triangulation, grade propagation,
and persistence. The Julia runner records filtration and reduction timings
separately. The GUDHI arm uses `precision="safe"` and converts radii to the
circumdiameters returned by Julia. Compare sorted interval multisets by
dimension, including multiplicities and infinite deaths. The stored comparison
uses absolute tolerance `1e-8` and relative tolerance `1e-6` for finite endpoints.

```sh
DATA="$OUT/alpha-follow-up"
mkdir -p "$DATA"
bench python - "$DATA" <<'PY'
from pathlib import Path
import sys

import numpy as np

points = np.random.default_rng(719408).random((4096, 3))
np.savetxt(Path(sys.argv[1]) / 'uniform4096.pts', points, fmt='%.17g')
PY

for case in 'dragon500 dragon2000.pts 500 2' 'dragon2000 dragon2000.pts 2000 2' \
    'annulus2000 annulus10k.pts 2000 1' 'uniform4096 uniform4096.pts 4096 2'; do
    read -r fixture source n maxdim <<EOF
$case
EOF
    input="TDARipserer.jl/benchmark/data/$source"
    if [ "$fixture" = uniform4096 ]; then input="$DATA/$source"; fi
    bench julia --startup-file=no --project=JuliaTDA.jl -t 1 "$B/bench.jl" \
        alpha alpha "$input" unused "$DATA/$fixture-julia.tsv" "$n" "$maxdim" inf 7
    bench python "$B/peers.py" alpha gudhi-alpha "$input" "$DATA/$fixture-gudhi.tsv" \
        "$n" "$maxdim" inf 1 7
done
```

Run the degeneracy checks with the same pinned NumPy and GUDHI versions.
The checker generates 45 clouds, including regular, shuffled, translated,
and thin grids, integer samples, and cospherical clouds. It compares each
barcode through H₂ at an infinite cutoff and at two midpoints between
reference grades. Intervals at the stated roundoff scale are filtered, and
the comparison checks all other endpoints, multiplicities and infinite
deaths against GUDHI in exact mode. The results include each input hash.

```sh
bench python "$B/check_alpha.py" "$OUT/alpha-validation"
GRID="$OUT/alpha-validation/grid5.pts"
bench julia --startup-file=no --project=JuliaTDA.jl -t 1 "$B/bench.jl" \
    alpha alpha "$GRID" unused "$OUT/alpha-grid-julia.tsv" 125 2 inf 7
for peer in gudhi-alpha gudhi-alpha-exact; do
    bench python "$B/peers.py" alpha "$peer" "$GRID" "$OUT/alpha-grid-$peer.tsv" 125 2 inf 1 7
done
```

### Large Alpha complexes and simplex decoding

Use TDARipserer `5e290f5` and `8c78c45` with Julia 1.12.5. Generate each
uniform 3D cloud from `Xoshiro(seed)` with three successive `rand(rng)`
draws per point. The 16,384-point fixture uses seed `882271` and CPU 2,
with three calls per block. The 32,768-point fixture uses seed `7731721`
and CPU 12, with two calls per block. The grid control uses the Cartesian
product of axes `1:16` scaled by `0.25`, with x first in the nested loops,
and four calls per block on CPU 2.

Warm each resident worker twice. Time `ripserer(Alpha, points; dim_max=2,
threshold=Inf)` and verify endpoints and ordered birth and death indices at
every call. On the uniform clouds use the six three-arm orders, including
GUDHI 3.13.0 in safe mode with diameters and F₂. Compare its endpoints
with relative tolerance `1e-6` and absolute tolerance `1e-8`, including
essential classes. Alternate the two Julia arms for six blocks on the grid.

### Cartesian Alpha on nonuniform 3D grids

Use the shuffled 35 × 30 × 28 grid with fixed non-power-of-two spacings
and the independent 41 × 36 × 34 grid with varying decimal gaps. Compute
H₀ through H₂ in F₂ with `ripserer(Alpha, points; triangulation=:cartesian,
threshold=Inf, dim_max=2, cutoff=1e-10)`. The first grid also exercises
Julia's default Qhull path on the same points.

Use GUDHI 3.13.0 with `precision="safe"` and unsquared circumradii. Set
its persistence cutoff to `5e-11` before converting endpoints to Julia's
circumdiameter scale. Check the interval multiset in each dimension and
record the errors against the Cartesian grades. Run six blocks per arm
on CPU 8 with one computation worker per 1 GiB process group. Julia uses
one thread. The recorded Julia runs use `--heap-size-hint=700M` for the main
comparison and `480M` for the lower-memory series and the dyadic control.
The control checks all simplex grades, adjacency, and ordered intervals with
their locations between Julia revisions. [Fixture generation and raw samples](../../docs/maintenance/2026-11-30-alpha-rectilinear-results.jsonl)

### Allocation and garbage collection in Alpha H₀–H₂

Reuse the 50,184-point decimal grid and generate a uniform 40,960-point
cloud with NumPy `default_rng(62460081)` in the unit cube. Use `:cartesian`
for the grid and `:qhull` for the cloud. Time construction and H₀ through H₂
in F₂, with the same `1e-10` persistence cutoff on the diameter scale.

Use one computation worker per 1 GiB group and pin it to CPU 8. The layout
experiments use `--heap-size-hint=700M`. Run six blocks per arm in separate
workers and record the time spent in garbage collection along with managed
bytes and the group peak. Compare against the same baseline with
`--heap-size-hint=800M` to measure the collection threshold separately.
Run GUDHI `safe` on the uniform cloud, converting radii to diameters. Check
Julia's ordered intervals, locations, grades, and adjacency exactly.
[Recipes, experimental patches, and raw samples](../../docs/maintenance/2026-11-30-alpha-reduction-reuse-results.jsonl)

## Unrestricted ToMATo clustering

Use GUDHI 3.13.0 and ToMATo `0667953` with the same in-memory undirected
graph and density vector. The runner times complete unrestricted fits with
manual graphs and densities. It warms each arm, batches fits and checks
hashes of the complete merge diagram and the partition up to cluster labels.

```sh
git -C ToMATo.jl show '38ba0a6:src/tomato algorithm.jl' >"$OUT/tomato-before.jl"
bench python "$B/compare_tomato.py" path 1048576 "$OUT" --cpu 28 --batch 2 \
    --previous-source "$OUT/tomato-before.jl" >"$OUT/tomato-path1048576.jsonl"
bench python "$B/compare_tomato.py" grid 512 "$OUT" --cpu 28 --batch 3 \
    --seed 917261 --density continuous --previous-source "$OUT/tomato-before.jl" \
    >"$OUT/tomato-grid512.jsonl"
```

## ToMATo from point clouds

Use separate Julia projects with ToMATo at `0667953` and MetricSpaces at
`d4bcefa` for `BEFORE_TOMATO_PIPELINE`, and ToMATo at `2e45ea9` and
MetricSpaces at `c05a2fd` for the optimized project. Both resolve
NearestNeighbors 0.4.29. Use Python 3.12 with NumPy 2.5.5, SciPy 1.18.1,
and GUDHI 3.13.0.

The runner measures from in-memory coordinates through the full
unrestricted fit on an uncapped radius graph. SciPy shares one tree
between `query_ball_tree` and the tenth-neighbor query. Both pipelines use
the inverse tenth-neighbor distance with the same stabilizer. Before
clustering, both replace densities with stable ordinal ranks to agree on
how to order equal weights. The runner hashes the raw densities, the
complete adjacency, the partition up to labels, and the complete merge
diagram in ranks. Worker peak RSS includes loading and warming the
implementation and excludes the verification step.
[SciPy radius search](https://docs.scipy.org/doc/scipy/reference/generated/scipy.spatial.cKDTree.query_ball_tree.html) ·
[GUDHI manual graphs and weights](https://gudhi.inria.fr/python/latest/clustering.html)

```sh
for spec in \
    'uniform2d 262144 2 .00475 uniform 312911' \
    'uniform3d 262144 3 .024 uniform 198653' \
    'islands2d 131072 2 .0017 islands 411937' \
    'large2d 524288 2 .00338 uniform 707089'; do
    read -r name points dimensions radius fixture seed <<EOF
$spec
EOF
    bench python "$B/compare_tomato_pipeline.py" "$points" "$dimensions" "$radius" "$OUT/$name" \
        --previous-project "$BEFORE_TOMATO_PIPELINE" --cpu 10 --fixture "$fixture" --seed "$seed" \
        >"$OUT/$name.jsonl"
done
```

### ToMATo radius-grid memory comparison

Reuse the same runner, Python packages, and pinned core. Prepare
`BEFORE_TOMATO_GRID` with ToMATo `2e45ea9` and MetricSpaces `c05a2fd`.
The optimized project resolves ToMATo `071bcb5` and MetricSpaces `230f599`.

```sh
for spec in \
    'large2d 524288 2 .00338 uniform 707089' \
    'uniform3d 262144 3 .024 uniform 198653' \
    'islands2d 131072 2 .0017 islands 411937' \
    'million2d 1048576 2 .00239 uniform 963211'; do
    read -r name points dimensions radius fixture seed <<EOF
$spec
EOF
    bench python "$B/compare_tomato_pipeline.py" "$points" "$dimensions" "$radius" "$OUT/grid-$name" \
        --previous-project "$BEFORE_TOMATO_GRID" --cpu 10 --fixture "$fixture" --seed "$seed" \
        >"$OUT/grid-$name.jsonl"
done
```

For the separate matrix constructor benchmark, use
`reshape(Float64.(1:1048576), 2, 524288)`. In each Julia project and
fresh process pinned to CPU 14, warm three calls to `EuclideanSpace`,
collect garbage once, then use `@timed` on a loop of 96 calls. Return the
last point vector and divide elapsed time and allocated bytes by 96.
Alternate the two Julia project orders over six blocks. The point-cloud
runner times the already materialized points. Its process RSS includes the
earlier coordinate conversion.

### ToMATo shared radius neighborhoods

Prepare `BEFORE_TOMATO_SHARED` with ToMATo `071bcb5` and MetricSpaces
`230f599`. The optimized project uses ToMATo `07f316a` and MetricSpaces
`735bab7`. Use the same versions of NearestNeighbors, SciPy, NumPy and
GUDHI as in the preceding point-cloud benchmarks.

The `--combined` flag uses `proximity_graph_and_density` in the optimized
Julia project. It reports one geometry duration for graph construction
and density estimation in each implementation. The sparse cloud checks
the case where too few radius neighbors justify sharing. The other four
clouds match the radius-grid fixtures.

```sh
for spec in \
    'million2d 1048576 2 .00239 uniform 963211' \
    'uniform3d 262144 3 .024 uniform 198653' \
    'islands2d 131072 2 .0017 islands 411937' \
    'sparse2d 262144 2 .0018 uniform 295701' \
    'large2d 524288 2 .00338 uniform 707089'; do
    read -r name points dimensions radius fixture seed <<EOF
$spec
EOF
    bench python "$B/compare_tomato_pipeline.py" "$points" "$dimensions" "$radius" "$OUT/shared-$name" \
        --previous-project "$BEFORE_TOMATO_SHARED" --cpu 10 --fixture "$fixture" \
        --seed "$seed" --combined >"$OUT/shared-$name.jsonl"
done
```

For the finite-cutoff check, use the prepared `islands2d` and `uniform3d`
fixtures, the same radius adjacency and the same stable density ranks.
Compare `tomato(points, graph, ranks, cutoff)` to labels from the fitted
GUDHI `Tomato` after setting `merge_threshold_` to each cutoff. Use
0.5, 5.5, 20.5, 100.5, 500.5, 5000.5, 50000.5 and Inf. Canonicalize
labels by the smallest vertex ID per group before comparing partitions.

### ToMATo finite prominence cuts

Use ToMATo `07f316a` in `BEFORE_TOMATO_BASINS` and ToMATo `2f2373d`
in the optimized project. Both environments use MetricSpaces `735bab7`
and the same versions of Julia packages and Python peers as the preceding
comparison. The flag `--combined both` uses the same graph-and-density
workflow in both Julia environments.

```sh
for spec in \
    'million2d 1048576 2 .00239 uniform 963211 0.5 1' \
    'uniform3d 262144 3 .024 uniform 198653 5000.5 1' \
    'islands2d 131072 2 .0017 islands 411937 5000.5 3' \
    'large2d 524288 2 .00338 uniform 707089 inf 1'; do
    read -r name points dimensions radius fixture seed cutoff batch <<EOF
$spec
EOF
    bench python "$B/compare_tomato_pipeline.py" "$points" "$dimensions" "$radius" "$OUT/basins-$name" \
        --previous-project "$BEFORE_TOMATO_BASINS" --cpu 10 --batch "$batch" \
        --fixture "$fixture" --seed "$seed" --combined both --cutoff "$cutoff" \
        >"$OUT/basins-$name.jsonl"
done
```

At finite cutoffs the runner checks complete partitions across all
implementations and compares the accepted-merge diagrams between the
Julia versions. GUDHI keeps its unrestricted diagram when cutting a
hierarchy. At Inf the diagrams must also match across packages.

For the clustering-stage probe, build the `large2d` graph and stable
density ranks before starting the timer. Evaluate `tomato` on the same
input under each source revision at cutoffs 0.5, 5000.5 and Inf. Pin to
CPU 14 and alternate the Julia revision order over six two-call batches
per cutoff. Warm up both functions and collect garbage before each batch.
The recorded allocation is Julia-managed bytes per clustering call.

The separate garbage-collection probe uses `islands2d` at cutoff 5000.5.
Run four alternating pairs of fresh Julia workers pinned to CPU 14. Warm
one call before timing batches of three complete workflows. Sample
`Base.gc_num().total_time` at the graph-and-density, density-ranking and
clustering boundaries to measure collector time per stage.

### Repeated ToMATo prominence cuts

Prepare `BEFORE_TOMATO_REPLAY` with ToMATo `2f2373d`. The optimized
project uses ToMATo `c306493`. Both resolve MetricSpaces `735bab7`.
Use the same Julia version and Python packages as the preceding
point-cloud comparisons.

```sh
for spec in \
    'million2d 1048576 2 .00239 uniform 963211 128' \
    'uniform3d 262144 3 .024 uniform 198653 256' \
    'large2d 524288 2 .00338 uniform 707089 128' \
    'islands2d 131072 2 .0017 islands 411937 384'; do
    read -r name points dimensions radius fixture seed repeats <<EOF
$spec
EOF
    bench python "$B/compare_tomato_cuts.py" "$points" "$dimensions" "$radius" "$OUT/repeated-$name" \
        --previous-project "$BEFORE_TOMATO_REPLAY" --cpu 10 --fixture "$fixture" --seed "$seed" \
        --query-repeats "$repeats" >"$OUT/repeated-$name.jsonl"
done
```

Each workflow runs six cutoffs from 0.5 through 5000.5 on the same density
ranks. The previous Julia arm calls `tomato` at every cutoff. The
prepared Julia arm calls `prepare_tomato` once and uses `tomato_labels`.
The GUDHI arm fits once and changes `merge_threshold_` for each cutoff.
The runner compares every partition up to label numbering and checks
the raw densities and the entire graph. It measures the first six-cut
workflow and the queries on an existing graph or prepared model. A
separate Julia measurement reuses the same label vector with
`tomato_labels!` after a garbage collection. The process peak is sampled
after the first workflow.

For the retained-size probe, prepare the `million2d` and `uniform3d`
fixtures and measure the graph and prepared result separately with
`Base.summarysize`.

For the full-output Julia comparison, use `repeated-large2d/points.bin`
with the same graph, density ranks and six cutoffs. Load the original
`src/tomato algorithm.jl` from ToMATo `2f2373d` in a separate module with
`MetricSpace`, `Graph` and `neighbors` imported from ToMATo. Compare the
complete return values with `isequal` at each cutoff. On CPU 14, time
four blocks with alternating order and a garbage collection before
each arm. Use one series of six original calls and 32 series of six
prepared calls per block. Build the graph and prepare the model
before timing.

### Direct ToMATo preparation from coordinates

Use a reference project at ToMATo `c306493` and an optimized project
at `c5c7398`. Both resolve MetricSpaces `735bab7`. Build both Julia
package caches by loading ToMATo before starting the measurements.

```sh
for spec in \
    'uniform3d 262144 3 .024 uniform 198653' \
    'islands2d 131072 2 .0017 islands 411937' \
    'large2d 524288 2 .00338 uniform 707089' \
    'million2d 1048576 2 .00239 uniform 963211'; do
    read -r name points dimensions radius fixture seed <<EOF
$spec
EOF
    bench python "$B/compare_tomato_preparation.py" "$points" "$dimensions" "$radius" "$OUT/direct-$name" \
        --previous-project "$BEFORE_TOMATO_DIRECT" --cpu 10 --fixture "$fixture" --seed "$seed" \
        >"$OUT/direct-$name-warm.jsonl"
    if [ "$name" != large2d ]; then
        bench python "$B/compare_tomato_preparation.py" "$points" "$dimensions" "$radius" "$OUT/direct-$name" \
            --previous-project "$BEFORE_TOMATO_DIRECT" --cpu 10 --fixture "$fixture" --seed "$seed" \
            --cold >"$OUT/direct-$name-cold.jsonl"
    fi
done
```

The warmed comparison uses the same clouds, ranks and six cutoffs as
the repeated-cut benchmark. Each worker runs one workflow before
timing. Both Julia arms use the same rank conversion. The previous
arm constructs and consumes a `SimpleGraph`; the compact arm prepares
directly from coordinates. The Julia-only cold run measures the first
workflow after importing the package, with raw densities and cutoffs
of 0, 1, 2, 4, 8 and 16. Each arm runs in a new process in both modes.
Peak RSS includes package loading and any warmup. Each elapsed workflow
starts from the coordinates in memory and ends after the six cuts.

For the adjacency probe, load the generated `points.bin` into
`EuclideanSpace`. Compare `proximity_graph_and_density(X, radius)`
with `ToMATo._proximity_graph_and_density(X, radius, 10,
ToMATo._proximity_compact_grid_graph)`. Check every neighbor list
and the complete density vector, then record `Base.summarysize` for
each graph. The recorded probe used four Julia threads.

For the package-cache probe, time
`Base.compilecache(Base.identify_package("ToMATo"))` for each
project on CPU 24 with a fresh first depot and a shared depot
containing the dependency caches. Sum the sizes of the `.ji`
and `.so` files in each fresh ToMATo cache.

### Grid density and spatial adjacency in ToMATo

Resolve ToMATo `a52d410`, `a14b35f`, and `4be3fe9` with the same
MetricSpaces `b8de5a2` and NearestNeighbors 0.4.27. Use one resident
Julia 1.12.5 worker per revision on CPU 12 and run all six arm orders.
Generate coordinate matrices with `rand(Xoshiro(seed), Float64, D, n)`.
The uniform runs used `(n, D, radius, seed)` of `(1048576, 2, .00239,
963211)`, `(524288, 2, .00338, 707089)`, and `(262144, 3, .024, 198653)`.
For the 131,072-point islands, use radius .0068 and seed 411937. Scale the
points by 0.2 and add `(i % 4, (i ÷ 4) % 4)` to column `i`.

Time `prepare_tomato(X, radius; k=10)` and `tomato_labels` at cutoffs
0, 1, 2, 4, 8, and 16. Check the raw density vector and every ordered
adjacency list, and compare both labels and merge diagrams at each cutoff
outside the timer. The archive records repetition counts per fixture.

For the separate SciPy and GUDHI comparison, set both Julia projects to
use direct preparation. The runner uses the NumPy fixture and converts the
raw densities to ranks before the six cuts.

```sh
bench python "$B/compare_tomato_preparation.py" 1048576 2 .00239 "$OUT/tomato-grid-peer" \
    --previous-project "$BEFORE_TOMATO_GRID" --julia-project "$AFTER_TOMATO_GRID" \
    --previous-direct --cpu 8 --fixture uniform --seed 963211
```

### Orienting spatial adjacency for ToMATo basins

Compare ToMATo `4be3fe9`, `5edc418`, and `a7e2f80` with MetricSpaces
`02300ee` and NearestNeighbors 0.4.27 on Julia 1.12.5. Generate
`rand(Xoshiro(seed), Float64, 2, n)` with seed 641883, 1,048,576 points,
and radius 0.0024 for the main fixture. The independent 2D control uses
seed 219921, 262,144 points, and radius 0.0048. Use one warmed worker per
revision on CPU 0, run all six arm orders, and request one main workflow
or two control workflows each time. A workflow calls `prepare_tomato`
with `k=10` and takes six cuts at 0, 1, 2, 4, 8, and 16.

Verify the ordered adjacency, raw density vectors, prepared contacts,
partitions, and merge diagrams. The separate peer benchmark compares
`4be3fe9` and `a7e2f80` with SciPy 1.17.1 and GUDHI 3.13.0 on the
NumPy million-point fixture with rank-transformed densities.

```sh
bench python "$B/compare_tomato_preparation.py" 1048576 2 .00239 "$OUT/oriented-tomato" \
    --previous-project "$BEFORE_ORIENTED_TOMATO" --julia-project "$AFTER_ORIENTED_TOMATO" \
    --previous-direct --cpu 10 --fixture uniform --seed 963211
```

[Raw samples and prototype comparisons](../../docs/maintenance/2026-11-29-tomato-oriented-rows-results.jsonl)

## Mapper with fixed lens intervals

Use a baseline Julia environment that resolves TDAmapper at `33320ec`
and use `fcf0014` for the optimized environment.
Install KeplerMapper 2.1.0 and NumPy 2.4.6 in the active Python environment.
The runner saves the in-memory lens and KeplerMapper interval endpoints
before timing. Each arm performs one-group refinement and builds the
nerve with minimum intersection one. The runner compares every node's
membership list and all edges within each block.

```sh
bench python "$B/compare_mapper.py" 262144 2 32 "$OUT/mapper-2d" \
    --previous-project "$BEFORE_MAPPER" --cpu 10 --seed 217403 --batch 4 \
    >"$OUT/mapper-2d.jsonl"
bench python "$B/compare_mapper.py" 1048576 1 128 "$OUT/mapper-1d" \
    --previous-project "$BEFORE_MAPPER" --cpu 10 --seed 912831 --batch 2 \
    >"$OUT/mapper-1d.jsonl"
bench python "$B/compare_mapper.py" 131072 2 24 "$OUT/mapper-annulus" \
    --previous-project "$BEFORE_MAPPER" --cpu 10 --seed 605433 --lens annulus --batch 8 \
    >"$OUT/mapper-annulus.jsonl"
```

## DBSCAN and density-refined Mapper

Point `BEFORE_DBSCAN` at a Julia environment with TDAmapper `ebc950b` on
the local `experiment/mapper-indexed-pullbacks` branch and use `fcf0014` for
the optimized environment. Use scikit-learn 1.9.1, KeplerMapper 2.1.0,
and NumPy 2.4.6. For DBSCAN alone the runner
checks partitions up to label order. For full Mapper it also sets the
same lens bounds and checks the graph. All arms group outliers together.
The RSS values are worker high-water marks, including the runtime and
fixture setup. Allocated bytes are Julia-managed bytes per timed call.

```sh
for spec in \
    '262144 1 1 dbscan uniform 0 0.00003 1 4 608371' \
    '1048576 1 1 dbscan uniform 0 0.000012 1 1 351429' \
    '65536 2 1 dbscan islands 4096 0.002 5 8 208387' \
    '262144 2 1 dbscan islands 1024 0.004 5 2 771203' \
    '262144 2 1 dbscan uniform 0 0.0035 1 1 809533' \
    '65536 2 6 mapper islands 256 0.007 5 4 914736' \
    '131072 2 16 mapper annulus 0 0.0035 1 2 906261'; do
    read -r points dimensions cells stage lens groups radius samples batch seed <<EOF
$spec
EOF
    dest="$OUT/density-$stage-$points-$dimensions-$lens-$groups"
    bench python "$B/compare_mapper.py" "$points" "$dimensions" "$cells" "$dest" \
        --previous-project "$BEFORE_DBSCAN" --stage "$stage" --lens "$lens" --groups "$groups" \
        --dbscan-radius "$radius" --min-samples "$samples" --batch "$batch" --seed "$seed" --cpu 10 \
        >"$dest.jsonl"
done
```

### Grid DBSCAN and single-pass Mapper nerve

Compare TDAmapper `9434937` and `6f883a5` with both environments using
MetricSpaces `02300ee` and Julia 1.12.5. Generate 1,048,576 uniform 2D
points with NumPy's `default_rng(809533)` as in `compare_mapper.py`. For
the complete Mapper call, use a fixed lens with 32 intervals per axis,
25% overlap, DBSCAN radius 0.00175, and one point as both the neighborhood
and cluster minimum. Run six alternating paired blocks on CPU 4 with
four Julia calls per arm. Compare ordered node membership lists and edges.

Use the same coordinates, radius, and minimum sizes on CPU 6 for the
standalone DBSCAN comparison with scikit-learn 1.8.0. Rotate the three
arms through all six orders. Time four calls per Julia arm and one per
scikit-learn arm in each block. Verify the Julia label vectors and the
canonical partition shared by both packages. The optimized grid is
limited to large Float64 2D inputs with both minima equal to one.
Rounded boundary cases or spent witness budgets use the tree path.

For the 262,144-point annulus, keep the same seed, use 16 intervals per
axis and radius 0.0019, and compare 12 Julia calls with one KeplerMapper
call per arm and block on CPU 4. For the isolated SimpleNerve comparison,
construct the unrefined 32 × 32 pullback once on the uniform million-point
fixture. Time 24 calls per arm and block on CPU 6.
[Raw samples and source revisions](../../docs/maintenance/2026-11-29-mapper-grid-nerve-results.jsonl)

## MetricSpaces memory locality

Compare MetricSpaces `b8de5a2` and `02300ee` on Julia 1.12.5 with Distances
0.10.12, NearestNeighbors 0.4.27, and StaticArrays 1.9.18. Load the previous
method bodies under distinct names in the same Julia process and keep one
reference result per case. Verify every measured value with `isequal`
outside the timer. Alternate arm order in eight paired blocks and run GC
before each block.

Generate coordinates with `rand(Xoshiro(seed), T, dim, n)`, wrap them in
`EuclideanSpace`, and reuse the same points on both sides for square cases.
For the rectangular case, generate the second array with the same RNG
after the first. Pin the two Julia workers to CPUs 0 and 2 for
`pairwise_distance(X, Y, dist_euclidean)`. Use seed 823467 for all three
cases and time nine calls per block at 4,096 × 4,096 in 3D Float64, four
at 8,192 × 8,192 in 9D Float64, and six at 8,192 × 4,096 in 3D Float32.

For `distance_to_measure(X, X; k=11, backend=:indexed)`, use one Julia
worker on CPU 10. Use Float64, seed 491583 for 1,048,576 points in 2D
with one call per block, and seed 591741 for 262,144 points in 3D with
two calls per block. [Raw samples and source revisions](../../docs/maintenance/2026-11-29-metricspaces-locality-results.jsonl)

## Julia sweeps

These commands compare a serial pairwise nerve with point memberships, sweep
radius graph construction, and compare ToMATo to a whole-vector relabeling
reference using the same merge rule.

```sh
export OPENBLAS_NUM_THREADS=1
bench julia --project=JuliaTDA.jl -t 8 "$B/sweeps.jl" nerves
bench julia --project=JuliaTDA.jl -t 1 "$B/sweeps.jl" radius
bench julia --project=JuliaTDA.jl -t 1 "$B/sweeps.jl" tomato
bench julia --project=JuliaTDA.jl -t 1 "$B/sweeps.jl" multiparameter
for t in 1 2 4 8; do
    bench /usr/bin/time -f 'peak_rss_kib=%M' julia --project=JuliaTDA.jl -t "$t" \
        "$B/sweeps.jl" permutation 112 "$t"
    bench julia --project=JuliaTDA.jl -t "$t" "$B/sweeps.jl" kernel "$OUT/grams"
done
bench julia --project=JuliaTDA.jl -t 1 "$B/collapse_profile.jl" "$OUT/klein-500-1.5/input.bin" 500 1.5
bench julia --project=JuliaTDA.jl -t 1 "$B/collapse_profile.jl" "$OUT/o3-1024-1.8/input.bin" 1024 1.8
```

Permutation output fields are points per sample, workers, p-value, warm
milliseconds and Julia-allocated MiB. Every worker count is checked against the
complete seeded serial null distribution.

## Optional CUDA experiments

Use a CUDA-capable device and an appropriate CuPy installation. The recorded
GPU run used CuPy CUDA 12 version 14.2.0 with CUDA runtime 12.9.

```sh
bench python -m pip install cupy-cuda12x==14.2.0
bench python "$B/device.py" gram "$OUT/grams"
bench julia --project=JuliaTDA.jl -t 8 "$B/apparent_input.jl" \
    "$OUT/klein-500-1.5/input.bin" "$OUT/apparent-klein" 500 2 1.5 300000
bench python "$B/device.py" apparent "$OUT/apparent-klein"
bench julia --project=JuliaTDA.jl -t 8 "$B/apparent_input.jl" \
    "$OUT/o3-1024-1.8/input.bin" "$OUT/apparent-o3" 1024 3 1.8 300000
bench python "$B/device.py" apparent "$OUT/apparent-o3"
```

The scale-space prototype removes essential intervals and packs finite intervals
with offsets, including zero-length slices for empty diagrams. It compares the
Float64 Gram matrix with Julia. The separate apparent-pair experiment checks
every selected cofacet on supplied, already assembled dense Rips columns. It
measures discovery only. CUDA timings synchronize upload, compute, and download.
VRAM is reported as a high-water mark for CuPy's device array pool. The separate
device free-memory delta includes driver overhead and can reflect activity by
other users of the device.


## 26 November production sweeps

The production sweeps cover packed edge collapse, Euler curves on CPU and CUDA,
the full Mapper nerve, weak witness grades, neighbor density, function-Rips
cliques, and sliced Wasserstein projection caching. Commands, backend choices,
and raw CSVs are in the [verification report](../../docs/maintenance/2026-11-26-roadmap.md).
