# 3D cubical persistence on CPU and GPU

[compare_cubical_gpu.py](compare_cubical_gpu.py) compares TDARipserer
(`alg=:cubical_union_find`), CubicalRipser's Python interface (`cripser`) and
TopoGPU 2.0.0. All compute sublevel persistence in dimensions zero through
two with coefficients in `F₂`. The benchmark checks exact equality of the
sorted positive-length bars and the essential bar, including multiplicities.
There is a diagonal-contact fixture to distinguish vertex-valued filtration
from the union of closed voxels at a given grade.

## Matching the filtrations

TDARipserer and CubicalRipser take grades at vertices and assign each cell the
maximum of its corner grades. TopoGPU takes grades on closed voxels. To use
TopoGPU on the same filtration, the benchmark expands each axis from `n` to
`2n-1`. At even indices it copies a vertex grade. At odd indices it uses the
maximum of the two neighboring grades. Across all three axes this yields one
voxel per original grid cell, graded by the maximum of that cell's vertices.

At each threshold, cover the original sublevel complex by its active closed
cells. Cover the lifted voxel union by boxes indexed by those same cells.
The box for a cell is the union of the voxel for that cell and the voxels
for all its faces. Each box is one voxel wide along a fixed coordinate and
three voxels wide along an edge coordinate. All its voxels are active
because the grade of a face is at most the grade of its cell.

In each coordinate, if the original cell intervals intersect, intersecting
the lifted intervals gives the lifted interval for their common face. If
the original intervals are disjoint, their lifted intervals are disjoint as
well. Thus the intersection of any family of boxes is the box for the common
face, or empty when the original cells have empty intersection. Both covers
have convex nonempty intersections and the same nerve. Raising the threshold
adds the same indexed cells and boxes to both covers, so the nerve theorem's
homology isomorphisms commute with sublevel inclusions. The filtrations have
isomorphic persistence modules. The expansion increases the number of input
samples by up to a factor of eight. The TopoGPU results include its measured
cost.

## Reproduce

Use the instantiated JuliaTDA project, Python 3.12 with NumPy, `cripser`,
`nvidia-ml-py`, and the [TopoGPU 2.0.0 release wheel](https://github.com/seravee08/GPU-Computation-of-Persistent-Homology-for-Image-Data/releases/tag/v2.0.0).
For CUDA copy tracing, use a current `nsys`. The optional real-data fixture
comes from the [TopoGPU repository](https://github.com/seravee08/GPU-Computation-of-Persistent-Homology-for-Image-Data/blob/cafab0f1376d5a8a714fca021edd85e286bf24e9/data/aneurism_256x256x256_uint8.raw)
and has SHA-256 `2826a66db406f19bdd9e38cfe42a80b861fbce34a947c24ce511f07f1c160b83`.

```sh
python benchmarks/performance/compare_cubical_gpu.py \
  --aneurism /path/to/aneurism_256x256x256_uint8.raw \
  --sides 32 64 --samples 5 --cpu 14-17 \
  --nsys nsys --trace-dir /path/to/traces > cubical-gpu.jsonl
```

The synthetic input is seeded 8-bit noise. The real-data inputs are central
crops of the aneurism volume. Every backend receives the same Float32
grades. Use an available CPU affinity mask or omit `--cpu`. The GPU block
shape is 4×4×4 and the tested input sides are even, so no trailing CUDA block
has a side length of one. Each backend and case runs in a fresh process,
with one first call and five measured repetitions by default. The warm
times omit imports and TopoGPU object creation. They include obtaining the
barcode, and the TopoGPU times also include the lift, per-call configuration,
CUDA transfers and reset. The JSONL reports first-call and setup times
separately. Host memory is process peak RSS, including runtime startup and
warmup. GPU memory is the peak observed per worker PID by NVML every 5 ms,
including its CUDA context. Shorter-lived peaks may be missed.

Nsight traces a separate call to avoid perturbing the timings above. The
copy durations are sums over CUDA copy events, which may overlap. Wall time already includes
those transfers. The trace includes setup and both copies of
volume chunks and intermediate arrays. Ubuntu's Nsight Systems 2022.4 did
not report CUDA copy events with this driver. The NVIDIA 2026.5.2 build did.

## Measurements

Intel Core i9-13980HX and GeForce RTX 4070 Laptop (8,188 MiB VRAM), NVIDIA
driver 580.178.04, Julia 1.12.5, TDARipserer at `36c288a` for the cubical
implementation, CubicalRipser 0.0.38, TopoGPU 2.0.0, NumPy 2.5.4, Nsight
Systems 2026.5.2. Full measurements with input and barcode hashes are in
[cubical_gpu_2026_12_01.jsonl](cubical_gpu_2026_12_01.jsonl).

| Input | Side | TDARipserer median / peak RSS | CubicalRipser median / peak RSS | TopoGPU median / peak RSS / peak VRAM |
| --- | ---: | ---: | ---: | ---: |
| Diagonal contact | 6 | 0.028 ms / 420 MiB | 0.051 ms / 221 MiB | 4.257 ms / 189 MiB / 144 MiB |
| Noise | 32 | 14.18 ms / 435 MiB | 21.69 ms / 230 MiB | 56.84 ms / 266 MiB / 264 MiB |
| Aneurism | 32 | 4.06 ms / 427 MiB | 10.53 ms / 226 MiB | 32.91 ms / 247 MiB / 262 MiB |
| Noise | 64 | 195.49 ms / 472 MiB | 335.30 ms / 301 MiB | 639.80 ms / 553 MiB / 274 MiB |
| Aneurism | 64 | 32.10 ms / 455 MiB | 110.84 ms / 264 MiB | 249.82 ms / 389 MiB / 268 MiB |

| Input | Side | Host → device or array | Device → host | Median lift |
| --- | ---: | ---: | ---: | ---: |
| Diagonal contact | 6 | 0.032 MiB / 0.024 ms | 1.341 MiB / 0.125 ms | 0.075 ms |
| Noise | 32 | 3.07 MiB / 0.473 ms | 204.03 MiB / 19.33 ms | 0.49 ms |
| Aneurism | 32 | 2.20 MiB / 0.431 ms | 203.45 MiB / 19.79 ms | 0.53 ms |
| Noise | 64 | 29.21 MiB / 4.63 ms | 1,632.38 MiB / 155.99 ms | 9.83 ms |
| Aneurism | 64 | 21.98 MiB / 4.14 ms | 1,627.56 MiB / 159.13 ms | 9.78 ms |

All five cases matched exactly across the three backends. TDARipserer had the
lowest warm median in the four larger cases, where TopoGPU with the adapter
took 3.3–8.1 times as long. Device-to-host intermediate buffers dominated the
profiled transfer volume. These measurements cover one GPU and two sizes
using the vertex-convention adapter. TopoGPU's performance on native
top-cell inputs or larger volumes requires separate measurements.
