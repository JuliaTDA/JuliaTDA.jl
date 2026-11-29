# JuliaTDA performance roadmap

The first competitive target is exact Vietoris–Rips barcodes over F₂ on sparse Euclidean clouds and on dense inputs through H₂ and H₃. The 16 items in the performance checklist are complete.

[November optimization summary and prototype benchmark archive](docs/maintenance/2026-11-27-performance-notes.md)

## Cross-framework audit · 26 November 2026

The initial audit put TDARipserer ahead on the indexed torus and close to Perseus on Klein. The follow-ups below measure changes to Rips edge collapse and cubical persistence. The table uses one thread and medians of five warmed computations on an i9-13980HX with Julia 1.12.5. It includes construction from the stated in-memory input. [Runner and pinned peer versions](benchmarks/performance/README.md) · [Raw measurements, source changes, and prototype scripts](docs/maintenance/2026-11-26-cross-framework-evidence.zip)

| Workload | JuliaTDA | Peers on the same input |
|---|---:|---|
| Torus, 5,000 points, radius 0.15, H₀–H₂ | **10.59 ms** indexed | Perseus 16.46 ms, SciPy KD-tree + Ripser.py 17.19 ms, giotto-ph KD-tree 32.27 ms |
| Klein, 500 × 500 Float32 distances, radius 1.5, H₀–H₂ | **7.01 ms** packed collapse | Perseus 7.98 ms, giotto-ph collapse 57.47 ms, GUDHI collapse 67.12 ms, C++ Ripser 558.48 ms, Ripser.py 932.86 ms |
| O(3), 1,024 × 1,024 Float32 distances, radius 1.8, H₀–H₃ | 105.83 ms packed collapse | **Perseus 33.08 ms**, GUDHI collapse 134.43 ms, giotto-ph collapse 208.13 ms, C++ Ripser 1,574.64 ms, Ripser.py 1,988.67 ms |
| Lena crop, 256² vertex values, H₀–H₁ | 10.00 ms cubical union-find | **FlashCubical 2.74 ms**, CubicalRipser 7.44 ms with locations, GUDHI 49.27 ms |
| Quantized volume, 64³ vertex values, H₀–H₂ | 221.87 ms cubical union-find | **FlashCubical 41.81 ms**, CubicalRipser 63.34 ms with locations, GUDHI 721.75 ms |
| Dragon, 2,000 3D points, alpha H₀–H₂ | 76.75 ms | **GUDHI 66.62 ms** |

The exact comparisons check complete interval multisets, including essential intervals and multiplicity. The torus uses a Float64 radius search, with endpoints compared at Float32 precision. For alpha, GUDHI's radii were converted to diameters and the maximum absolute endpoint difference was 6.3 × 10⁻¹⁵ at 2,000 points. Julia and the indicated CubicalRipser arm return simplex or cell locations. C++ Ripser includes native text formatting. The eight-thread giotto-ph collapse arm changed two H₁ intervals and added an essential H₂ interval in one of six O(3) calls. That arm is excluded from the table. The timings describe a working-tree snapshot on one machine. Cold-call times and whole-process RSS, including the runtime and JIT, are in the evidence.

### Vietoris–Rips follow-up

The optional backward backend shifts or deletes edges in descending filtration
order and processes connected components independently. Three passes on O(3)
retained 7,741 edges compared with 12,457 after one pass. The two-thread
cohomology path uses the two connected components and maps birth, death, and
representative simplices back to the input vertex IDs. [Swap, Shift and Trim](https://arxiv.org/abs/2203.07022)

All arms used the same Float32 distances, cutoff and F₂ field. All full interval
multisets matched. Julia also returned birth and death simplex locations.
Times are medians of five warmed calls on the same i9-13980HX, with one or two
physical cores as indicated. [Raw timings and input hashes](docs/maintenance/2026-11-26-rips-results.jsonl) · [Run commands](benchmarks/performance/README.md#rips-edge-collapse-follow-up)

| Workload | Packed, 1 thread | Backward, 1 pass, 1 thread | Backward, 3 passes, 1 thread | Backward, 3 passes, 2 threads | Perseus, 1 / 2 threads |
|---|---:|---:|---:|---:|---:|
| Klein, 500 points, cutoff 1.5, H₀–H₂ | 6.65 ms | 12.72 ms | 13.62 ms | 13.17 ms | **6.53 / 6.64 ms** |
| O(3), 1,024 points, cutoff 1.8, H₀–H₃ | 103.63 ms | 77.81 ms | 47.29 ms | 37.22 ms | **32.67 / 33.51 ms** |
| Fractal, 512 points, enclosing radius, H₀–H₂ | 5,820.98 ms | 1,803.65 ms | 1,127.87 ms | 1,191.40 ms | **654.75 / 650.71 ms** |

The three-pass backend was 2.78× faster than the packed path on O(3) at two
threads and 5.16× faster on Fractal at one thread. Perseus remains 1.11×
faster at the same thread count on O(3), and 1.72× faster at one thread on
Fractal. Packed collapse remains the fastest Julia arm on Klein.

#### Packed terminal reduction and direct grade jumps

The backward collapser now jumps to the first grade at which its current
dominator fails. Dense-enough sparse graphs reuse packed cofacet enumeration
and implicit apparent pairs in the terminal F₂ dimension. The earlier
dimensions use the original sparse filtration and the result retains its
simplex locations.

| Workload | Threads | Previous Julia | Optimized Julia | Perseus 6.1.0 |
|---|---:|---:|---:|---:|
| Fractal, three backward passes | 1 | 1,214.04 ms | **516.75 ms** | 715.42 ms |
| O(3), three backward passes | 2 | 35.82 ms | 35.85 ms | **34.94 ms** |
| Klein, packed collapse | 1 | 6.56 ms | **6.37 ms** | 6.44 ms |

These are medians of seven warmed calls per arm on the same inputs as the
first Rips follow-up. The full interval multisets matched on every call.
Fractal used 81% fewer Julia-managed allocation bytes per timed call and
finished in 28% less time than Perseus. [Raw timings and input hashes](docs/maintenance/2026-11-26-rips-results.jsonl)

#### Reused ranks across backward passes

The backward collapser keeps its component ranks and neighborhoods between
passes, assembles the sparse output once, and sorts large Float32 edge lists
with packed grade and simplex keys. The previous Julia arm uses the same
working tree before these two changes.

| Workload | Cores | Previous Julia | Optimized Julia | Perseus 6.1.0 |
|---|---:|---:|---:|---:|
| O(3), 1,024 points, H₀–H₃ | 1 | 37.11 ms | 35.02 ms | **30.96 ms** |
| O(3), 1,024 points, H₀–H₃ | 2 | 36.05 ms | **32.81 ms** | 33.52 ms |
| O(3), held-out 2,048 points, H₀–H₃ | 1 | 222.33 ms | 214.43 ms | **130.38 ms** |
| O(3), held-out 2,048 points, H₀–H₃ | 2 | 151.10 ms | 138.40 ms | **73.20 ms** |
| Sphere, held-out 900 points, H₀–H₃ | 1 | 21.89 ms | 18.34 ms | **12.77 ms** |
| Fractal, 512 points, H₀–H₂ | 1 | 480.47 ms | **479.17 ms** | 712.59 ms |

The table reports nine warmed calls per arm from the same in-memory Float32
distances, over F₂. Every barcode matched, including essential intervals and
multiplicity. Previous and optimized Julia also produced identical collapsed
graphs and birth and death simplex locations. The two-core O(3) 1,024 call
allocated 34% fewer Julia-managed bytes. Its first timed call rose from 3.77 s
to 4.23 s, including compilation. The Klein packed control took 5.88 ms
against 6.38 ms for Perseus on one core.

The two-core 2,048-point row uses a repeat on CPU IDs 8 and 14, on separate
physical cores. On CPU IDs 10 and 12 the two Julia medians were 218.24 and 227.49 ms,
with wider sample variation. On CPUs 8 and 14, explicitly increasing the
collapse limit from three to six reduced the final graph from 22,708 to 15,683
edges and brought the optimized median to 109.01 ms. The six-pass profile puts
about 75 ms in collapse and 27 ms in the subsequent persistence computation.
The pass sweep supports tuning by the work left in the graph before selecting
a default limit. [Raw timings, RSS, and hashes](docs/maintenance/2026-11-26-rips-results.jsonl#L90) · [Held-out fixture recipes](benchmarks/performance/README.md#rips-edge-collapse-follow-up)

#### Packed neighborhoods at the current grade

The backward sweep maintains a packed copy of the graph at the starting grade
of the edge being processed. A bitset subset test finds its initial dominator.
If one exists, the sweep reads ranks for neighbors that join later and resumes
the existing shift algorithm at the first grade that invalidates the witness.
The sweep removes a shifted or deleted edge from the active grade immediately,
including when the next edge starts at the same grade.

| Workload | Cores | Pass limit | Previous Julia | Optimized Julia | Perseus 6.1.0 |
|---|---:|---:|---:|---:|---:|
| O(3), 1,024 points, H₀–H₃ | 1 | 3 | 37.23 ms | **31.82 ms** | 32.45 ms |
| O(3), 1,024 points, H₀–H₃ | 2 | 3 | 31.34 ms | **30.28 ms** | 33.04 ms |
| O(3), 2,048 points, H₀–H₃ | 1 | 6 | 173.67 ms | 153.49 ms | **131.19 ms** |
| O(3), 2,048 points, H₀–H₃ | 2 | 6 | 102.76 ms | 96.20 ms | **67.31 ms** |
| Sphere, 900 points, H₀–H₃ | 1 | 3 | 19.26 ms | **11.78 ms** | 13.28 ms |
| Fractal, 512 points, H₀–H₂ | 1 | 3 | 472.66 ms | **358.35 ms** | 695.40 ms |

Each row uses nine warmed calls pinned to CPU ID 8 or IDs 8 and 14, on
separate physical cores. All barcode multisets matched, including essential
intervals and multiplicities. The two Julia versions gave identical weighted
collapsed graphs and simplex locations on all four inputs. A separate sweep
matched every collapsed graph across 378 seeded inputs with dense and sparse
storage and six pass limits per input.

The packed active graph adds about 256 KiB of Julia-managed allocations per
O(3) 2,048 call. With the input filtration already constructed, its first
pass fell from 45.26 to 40.46 ms and six passes fell from 68.94 to 54.89 ms.
Computing persistence on the six-pass output took another 22.45 ms.

In an independent collapse-only sweep of 23 seeded graphs, 20 medians
decreased. The 256-vertex graph with target mean degree 192 went from 29.36
to 7.09 ms. The 96-vertex graph with target mean degree four went from 44 to
49 μs. [Raw timings, RSS, and hashes](docs/maintenance/2026-11-26-rips-results.jsonl#L112) · [Benchmark commands](benchmarks/performance/README.md#rips-edge-collapse-follow-up)

#### Dense distance matrices and held-out Dragon

Validation of dense Float32 and Float64 matrices now visits both halves of
each symmetric tile while they fit in cache. In the O(3) 2,048 stage probe,
validation fell from 17.47 to 3.70 ms. Column-order scanning brought edge
collection from 13.64 to 5.62 ms in its isolated comparison. Direct
construction of a collapsed filtration reads the caller's dense matrix and
returns its own sparse graph, saving 16 MiB of managed allocations per O(3)
2,048 call.

| Workload | Cores | Pass limit | Previous Julia | Optimized Julia | Perseus 6.1.0 |
|---|---:|---:|---:|---:|---:|
| O(3), 2,048 points, H₀–H₃ | 1 | 6 | 150.98 ms | **127.62 ms** | 146.37 ms |
| O(3), 2,048 points, H₀–H₃ | 2 | 6 | 146.63 ms | 124.28 ms | **71.19 ms** |
| Dragon, 2,000 points, H₀–H₂ | 1 | 3 | 46.33 ms | **37.55 ms** | 52.41 ms |
| Dragon, 2,000 points, H₀–H₂ | 2 | 3 | 53.26 ms | **40.68 ms** | 50.31 ms |
| O(3), 1,024 points, H₀–H₃ | 2 | 3 | 28.28 ms | **27.16 ms** | 34.09 ms |
| Sphere, 900 points, H₀–H₃ | 1 | 3 | 11.43 ms | **9.39 ms** | 12.87 ms |
| Fractal, 512 points, H₀–H₂ | 1 | 3 | 367.68 ms | 367.75 ms | 710.86 ms |
| Klein, 500 points, H₀–H₂, packed | 1 | 1 | 6.30 ms | 6.43 ms | 6.90 ms |

The medians use nine warmed calls on CPU ID 8 or IDs 8 and 14. All barcode
multisets matched. The two Julia versions gave identical weighted collapsed
graphs and simplex locations on the six fixtures. The validation sweep
matched 1,200 acceptance or error outcomes and 288 collapsed graphs, including
negative grades, nonfinite entries, and sizes around tile boundaries.

In a separate one-core Dragon comparison on CPU ID 10, Julia took 33.68 ms,
Perseus 50.18 ms, giotto-ph collapse 185.98 ms, GUDHI collapse 220.92 ms,
C++ Ripser 680.51 ms, and Ripser.py 1,114.36 ms. All used the same matrix at
cutoff 0.024 and returned the same 2,619 intervals over F₂. The C++ Ripser
timer includes native text formatting. [Raw timings, RSS, and hashes](docs/maintenance/2026-11-26-rips-results.jsonl#L148) · [Fixture and commands](benchmarks/performance/README.md#rips-edge-collapse-follow-up)

Two-core O(3) 2,048 samples remained variable. A separate interleaved series
on CPU IDs 10 and 12 gave medians of 150.27 ms before the changes, 129.15 ms
afterward, and 78.29 ms for Perseus. The diagnostic recorded no garbage
collection inside the timed calls in a forced-GC series. In a separate series
of consecutive Julia calls with automatic GC on IDs 8 and 14, the median fell
from 116.26 to 80.65 ms. [Samples](docs/maintenance/2026-11-26-rips-results.jsonl#L168)

#### Vectorized component collapse

The two O(3) 2,048 components each contained 1,024 vertices. Their median
collapse times were 37.74 and 36.64 ms. Assembling and partitioning the global
collapsed graph took about 1 ms in the stage probe. The backward sweep now
uses a SIMD reduction for its initial neighborhood subset check. Later
sweeps sort 64-bit keys containing the grade, reverse simplex order, and
original edge slot when the three quantities fit.

In a same-process probe with 24 runs per variant, the component work for
O(3) 2,048 fell from 33.57 to 26.12 ms. The version with just the vectorized
subset check took 29.79 ms. The combination reduced the measured component
time from 18.66 to 16.79 ms on Dragon, 118.58 to 99.45 ms on Fractal, and
4.55 to 4.38 ms on the sphere. Each timed call returned the same weighted
graph. The two Julia versions also returned the same simplex locations on
five end-to-end fixtures and matched all 2,268 graphs in the seeded parity
sweep.

End-to-end, the two-core O(3) 2,048 median fell from 129.97 to 115.17 ms in
the same nine-call harness. Perseus took 72.22 ms in that series. One-core
Fractal fell from 383.58 to 332.96 ms, compared with Perseus at 696.30 ms.
The 1,024-point O(3) control measured 26.31 ms before and 26.68 ms afterward.
[Raw timings and parity checks](docs/maintenance/2026-11-26-rips-results.jsonl#L174)

#### Counterbalanced runs at 4,096 and 8,192 points

The larger distance matrices use seed 20261127, with cutoffs of 1.8 on O(3)
and 0.4 on the sphere. Every arm computes H₀–H₃ over F₂ on the same Float32
distances and uses CPU IDs 10 and 12, which are separate physical cores.
Each of the six orderings runs once, with three timed calls per arm and
ordering. The range in parentheses is the interquartile range.

| Workload | Previous Julia median | Optimized Julia median (IQR) | Perseus 6.1.0 median (IQR) | Paired Julia / Perseus 95% interval |
|---|---:|---:|---:|---:|
| O(3), 4,096 points | 360.1 ms | **320.1 ms** (298.3–332.4) | 418.9 ms (393.1–429.4) | 0.696–0.814 |
| O(3), 8,192 points | 1.732 s | **1.620 s** (1.602–1.650) | 2.009 s (1.979–2.014) | 0.798–0.832 |
| Sphere, 4,096 points | 156.2 ms | **143.2 ms** (141.9–143.8) | 213.3 ms (211.7–217.5) | 0.647–0.676 |

The optimized Julia median was lower than both comparison arms in every
block on all three fixtures. The 8,192-point Julia times ranged from 1.562 to
1.750 s, and Perseus ranged from 1.956 to 2.179 s. Peak whole-process RSS at
that size reached 1.54 GiB for the optimized Julia arm and 1.12 GiB for
Perseus. All interval multisets matched, including the 14,651 intervals on
the largest matrix.
[Raw samples and intervals](docs/maintenance/2026-11-26-rips-results.jsonl#L192) · [Reproduction commands](benchmarks/performance/README.md#larger-rips-fixtures-and-timing-dispersion)

#### Sparse cofacet enumeration

Each search advances one scalar cursor to the next candidate before updating
the tuple of cursors. Restricted enumeration stops as soon as the common
row would be at or below the largest vertex of the simplex. The same loop
handles a sparse coboundary with a single initial column.

| Collapsed input | Cores | Previous reduction | Optimized reduction |
|---|---:|---:|---:|
| O(3), 2,048 points, H₀–H₃ | 2 | 30.10 ms | 27.69 ms |
| O(3), 8,192 points, H₀–H₃ | 2 | 337.28 ms | 280.47 ms |
| Sphere, 4,096 points, H₀–H₃ | 2 | 9.08 ms | 8.13 ms |
| Fractal, 512 points, H₀–H₂ | 1 | 234.71 ms | 236.75 ms |

These medians time reduction of existing collapsed graphs. The trials
alternate versions in one Julia process. Each version produced the same
intervals and simplex locations. A dense-filtration oracle also matched
103,866 sparse cofacet enumerations in order, grade, and orientation,
including unrestricted and restricted enumeration and partially stored
diagonals. [Stage timings and parity checks](docs/maintenance/2026-11-26-rips-results.jsonl#L249)

| End-to-end input | Previous Julia | Optimized Julia | Perseus 6.1.0 | Paired Julia / Perseus 95% interval |
|---|---:|---:|---:|---:|
| O(3), 2,048 points | 71.35 ms | 73.41 ms | 78.58 ms | 0.815–1.056 |
| O(3), 8,192 points | 1.878 s | 1.843 s | 2.265 s | 0.798–0.821 |
| Sphere, 4,096 points | 162.41 ms | 161.42 ms | 239.19 ms | 0.662–0.691 |

Every configuration used 18 timed calls and two separate physical cores.
The O(3) 2,048 rerun used CPU IDs 2 and 14. The two larger reruns used IDs
10 and 12. Complete barcodes matched in every block. The paired intervals
for optimized Julia versus previous Julia include 1 on all three inputs.
The large cases retained a lead over Perseus, and the O(3) 2,048 comparison
was inconclusive at this sample size.
[End-to-end samples](docs/maintenance/2026-11-26-rips-results.jsonl#L277)

#### Packed endpoint keys for large backward components

Each later-pass key stores a 32-bit grade rank and two 16-bit endpoint IDs.
The endpoints identify the edge and encode its reverse simplex order at a
tied grade. Each O(3) 8,192 component has 4,096 vertices and more than one
million starting edges. The old format needed 65 bits at that size and used
comparison sorting.

Packed storage begins after the first pass detects a change. Later sweeps
emit surviving edges and their updated ranks into a reusable second buffer.
The two buffers alternate between supplying the current order and collecting
the survivors. This keeps the component state compact across passes.

| Input | Previous component work | Optimized component work |
|---|---:|---:|
| O(3), 8,192 points | 1,407.10 ms | 1,235.05 ms |
| O(3), 4,096 points | 251.54 ms | 217.64 ms |
| O(3), 2,048 points | 34.89 ms | 32.58 ms |
| Sphere, 4,096 points | 105.26 ms | 103.87 ms |
| Fractal, 512 points | 121.80 ms | 120.23 ms |

Each row alternates implementations in one Julia process and checks the
weighted graph after each call. On O(3) 8,192, component allocations fell
by 13.6 MiB. On the unchanged 1,024-vertex bipartite control, gathering
keys during the first pass took 12.05 ms and allocated 10.54 MiB. Deferring
that work gave 10.76 ms and 5.28 MiB, near the previous 10.66 ms and
5.28 MiB. [Paired samples and graph validation](docs/maintenance/2026-11-26-rips-results.jsonl#L334)

The same-process end-to-end comparison alternated the two Julia versions
on 10 pairs of O(3) 8,192 calls. The median fell from 2.041 to 1.891 s, and
the paired optimized-to-previous ratio had a 95% bootstrap interval of
0.850–0.993. All 14,651 intervals and their simplex locations matched.

| End-to-end input | Previous Julia | Optimized Julia | Perseus 6.1.0 | Paired Julia / Perseus 95% interval |
|---|---:|---:|---:|---:|
| O(3), 8,192 points | 1.764 s | 1.760 s | 2.238 s | 0.746–0.861 |
| O(3), 4,096 points | 328.2 ms | 323.5 ms | 423.9 ms | 0.734–0.821 |
| Sphere, 4,096 points | 142.5 ms | 143.9 ms | 212.3 ms | 0.660–0.682 |

The separate-process comparison used the same six-order, 18-call protocol
on CPU IDs 10 and 12. The paired confidence intervals for optimized Julia
versus previous Julia include 1 on all three inputs. Optimized Julia had
the lower median than Perseus in every block. All full barcodes matched.
The weighted graph and simplex locations matched the previous Julia version
on five fixtures, and the seeded graph-parity sweep passed all 2,268 cases.
[End-to-end samples](docs/maintenance/2026-11-26-rips-results.jsonl#L369)

#### Direct CSC assembly after backward collapse

Each component writes its surviving edges from the neighborhood bitsets
into sorted sparse columns. The global assembly maps the local row IDs
back to the original vertices in column order. Relabeled endpoints use one
`UInt32` per edge when the component has at least 256 edges and both IDs
fit in 16 bits. On O(3) with 8,192 points, 92,856 of 2,122,548 input edges
survived. In seven instrumented runs per version, the first component's
median output time went from 7.34 to 2.14 ms, and global assembly went
from 12.46 to 0.30 ms.

Ten pairs of end-to-end calls interleaved within one Julia process measured
medians of 1.989 s before the change and 1.931 s after it. The paired 95%
bootstrap interval for the optimized-to-previous ratio was 0.947–1.024.
Julia-managed allocation fell by 53.9 MiB per call. The CSC arrays matched
on all 2,268 generated graph and pass-limit combinations. The weighted
graph and simplex locations matched on five additional fixtures.
[Instrumented stages, paired timings, and exact checks](docs/maintenance/2026-11-26-rips-results.jsonl#L426)

| End-to-end input | Previous Julia | Optimized Julia | Perseus 6.1.0 | Paired Julia / Perseus 95% interval |
|---|---:|---:|---:|---:|
| O(3), 8,192 points | 1.694 s | 1.672 s | 2.265 s | 0.729–0.815 |
| O(3), 4,096 points | 316.7 ms | 305.6 ms | 404.4 ms | 0.726–0.819 |
| Sphere, 4,096 points | 145.0 ms | 143.1 ms | 214.6 ms | 0.655–0.685 |

Each row uses 18 warmed calls per arm in six counterbalanced blocks on
CPU IDs 10 and 12. Every barcode matched, including essential intervals
and multiplicity. All three paired intervals between Julia versions
include 1. Median peak process RSS on O(3) 8,192 was 1.58 GiB for the
optimized Julia arm and 1.12 GiB for the Perseus arm.
[End-to-end samples and RSS](docs/maintenance/2026-11-26-rips-results.jsonl#L451)

Sampling eight warm collapse calls on O(3) 8,192 put more snapshots in
the first backward sweep than in the subsequent sweeps combined. The
largest call site within those sweeps was the jump to a later grade and
the search for a new dominator there. That path reads the ranks of common
neighbors again after finding the grade at which the frontier witness fails.
Full TDARipserer tests passed on Julia 1.12.5, and the fast backend suite
passed on Julia 1.10.10.

#### Reused neighbor arrival ranks in backward collapse

Dense backward components cache common-neighbor arrival ranks in a reusable
buffer. When the starting dominator fails, the next grade admits all tied
arrivals from the buffer into the frontier intersection. This avoids another
scan of the endpoint rank columns. Later sweeps also read the starting rank
directly from the packed edge keys, and unchanged edges keep their rank
entries in place. The cache is enabled when a component with `n` vertices
has at least `n * cld(n, 32)` edges.

On O(3) with 8,192 points, the initial variant with an unconditional cache
cut the collapse median from 1.316 to 1.246 s in the 12-pair pilot.
In a separate same-process repeat with 24 pairs of
public API calls, the end-to-end median fell from 1.874 to 1.776 s. The
paired 95% bootstrap interval for the optimized-to-previous ratio was
0.916–0.978. The optimized call allocated about 61 KiB more on that input.
The smaller O(3) same-process interval included 1. A 32-pair repeat on
the sphere measured a slowdown from 153.7 to 167.2 ms, with a paired
95% interval of 1.031–1.104. All 2,268 generated graph and pass-limit
checks matched for both variants. The weighted graphs and simplex locations
matched on five fixtures with the initial variant, and on the sphere and
the larger O(3) with the density-gated source.
[Paired timings, allocations, and exact checks](docs/maintenance/2026-11-26-rips-results.jsonl#L508)

An instrumented six-pass run on O(3) 8,192 counted 35.4 million avoided
endpoint-rank reads when initializing the shifted edges and 1.13 million
avoided writes to unchanged rank entries. The sphere avoided 119,000
endpoint-rank reads under unconditional caching.
[Instrumented counts](docs/maintenance/2026-11-26-rips-results.jsonl#L527)

| O(3) input | Six passes | Eight passes | Ten passes | Edges at six / ten passes |
|---|---:|---:|---:|---:|
| 8,192 points, seed 20261127 | 1.809 s | 1.640 s | 1.631 s | 92,856 / 69,214 |
| 8,192 points, seed 20261128 | 1.705 s | 1.572 s | 1.523 s | 91,154 / 67,972 |
| 2,048 points, seed 20261126 | 73.20 ms | 72.65 ms | 71.72 ms | 15,683 / 14,958 |

The trial interleaves limits and times construction followed by persistence
on two cores. Each limit has eight warm samples on the larger inputs and
18 on the 2,048-point input. Every barcode matched the six-pass reference.
The paired ten-to-six-pass 95% intervals were 0.834–0.956 and 0.761–0.986 on
the larger inputs and 0.823–1.119 on the smaller input. The pass counts
are explicit settings in the trials. [Phase samples and retained edges](docs/maintenance/2026-11-26-rips-results.jsonl#L528)

| End-to-end input | Previous Julia | Density-gated Julia | Perseus 6.1.0 | Paired Julia / Perseus 95% interval |
|---|---:|---:|---:|---:|
| O(3), 8,192 points, seed 20261128 | 1.678 s, six passes | 1.438 s, ten passes | 2.197 s | 0.620–0.679 |
| Sphere, 4,096 points | 169.3 ms, three passes | 166.6 ms, three passes | 245.8 ms | 0.643–0.707 |

Each arm has 18 warm samples in six counterbalanced process blocks. The
O(3) run used CPU IDs 8 and 14, and the sphere used IDs 10 and 12. Exact
H₀–H₃ barcodes matched across all arms, including essential intervals and
multiplicity. The paired 95% interval against the previous Julia version
was 0.843–0.887 for the combined O(3) change in source and pass count.
Median peak process RSS on that input was 1.51 GiB in optimized Julia and
1.14 GiB in Perseus. On the sphere, a 36-pair same-process repeat measured
167.7 ms for both Julia versions, with a paired interval of 0.962–1.045.
The full TDARipserer suite passed on Julia 1.12.5 and the fast backend suite
passed on Julia 1.10.10.
[Density selection and test results](docs/maintenance/2026-11-26-rips-results.jsonl#L628) · [Final peer samples and RSS](docs/maintenance/2026-11-26-rips-results.jsonl#L637) · [Initial peer samples](docs/maintenance/2026-11-26-rips-results.jsonl#L533)

#### Packed edges directly from Float32 distance matrices

Backward collapse sorts a single 64-bit key per eligible edge. The key stores
the Float32 grade and both endpoints, so the first sweep can read the endpoint
view directly. For a disconnected graph, the collapser counts each component's
edges and fills its sorted edge list once. The grouping pass stops as soon as
the input graph is connected.

On O(3) with 8,192 points and 2,125,354 eligible edges, the paired
same-process trial measured 1.478 s before the change and 1.341 s after it.
The median Julia-managed allocation fell from 475 MB to 367 MB in that
trial. All 12 timed calls per arm reproduced the same barcodes and birth
and death simplex locations. An independent sweep matched the weighted
collapsed graph exactly on 576 combinations of input, index type, threshold,
and pass count. The full TDARipserer suite passed on Julia 1.12.5, and the
fast backend suite passed on Julia 1.10.10.

| End-to-end input | Calls per arm | Previous Julia | Optimized Julia | Perseus 6.1.0 | Paired Julia / Perseus 95% interval |
|---|---:|---:|---:|---:|---:|
| O(3), 2,048 points | 48 | 74.0 ms | **66.9 ms** | 79.7 ms | 0.798–0.884 |
| Sphere, 4,096 points | 30 | 169.3 ms | **153.0 ms** | 258.6 ms | 0.544–0.622 |
| O(3), 8,192 points, two workers and zero interactive threads | 18 | 1.454 s | **1.263 s** | 2.151 s | 0.548–0.602 |
| O(3), 11,264 points, two E-cores | 12 | 4.481 s | **4.036 s** | 5.661 s | 0.681–0.743 |

Each row uses six counterbalanced process blocks and two physical cores.
Both Julia versions used the same pass limit for a given matrix. Every
complete H₀–H₃ barcode over F₂ matched. The largest benchmark matched
20,198 intervals. Its interquartile ranges were 3.936–4.140 s for optimized
Julia and 5.565–5.940 s for Perseus. The paired interval for optimized
versus previous Julia at 2,048 points was 0.853–1.004. Median process
peak RSS at 11,264 points fell from 2.03 to 1.92 GiB. Perseus used
1.95 GiB.

The first 8,192-point series on CPU IDs 8 and 14 used Julia 1.12's default
interactive thread. The optimized median was 1.808 s with an interquartile
range of 1.416–2.431 s, versus a previous median of 1.518 s. The worker-only
rerun on CPU IDs 10 and 12 measured an optimized interquartile range of
1.228–1.305 s. These runs change both affinity and thread-pool configuration.
The separate stage probe observed slow collapse calls with negligible
measured garbage collection time.
[Julia thread-pool defaults](https://docs.julialang.org/en/v1.12-dev/NEWS/#Multi-threading-changes)

The 12,288-point O(3) fixture reaches the Int64 simplex-index overflow check
through H₃. With `EdgeCollapsedRips{Int128}`, Julia reproduced all 22,037
intervals from Perseus. In a six-pair same-process trial, extending packed
ingestion to Int128 reduced the median from 4.264 to 3.822 s and managed
allocations from 1.93 to 1.37 GB. Each pair returned identical simplex locations.

On the sphere with one core, the medians of five warm calls were 137.1 ms
for optimized Julia, 237.4 ms for Perseus, 560.4 ms for giotto-ph with edge
collapse, and 939.7 ms for GUDHI with edge collapse. Every barcode matched.
Upstream C++ Ripser also reproduced the barcode. Its single recorded
timing was 105.46 s, including text formatting. The separate Ripser.py
run was stopped before completion after reaching 13.14 GiB of process RSS.

[Raw samples, hashes, and exact checks](docs/maintenance/2026-11-26-rips-results.jsonl#L675) · [Reproduction commands](benchmarks/performance/README.md#larger-rips-fixtures-and-timing-dispersion)

#### Vectorized scan of later common neighbors

Backward collapse first intersects the endpoint neighborhoods in packed words.
A vectorized OR detects empty intersections before the rank tests. On O(3)
with 8,192 points, 2,485,823 initial witnesses led to 8,040,895 later
neighbor checks. In the ten-pair stage trial, collapse went from 1.083 to
0.995 s with an identical weighted graph. The 12,288-point prototype
matched every interval and simplex location in the six-pair end-to-end
trial. An independent sweep matched 1,536 weighted graphs over dense and
sparse storage, tied grades, and sizes around 64-bit word boundaries.

| Exact H₀–H₃ over F₂ | Calls per arm | Previous Julia | Current Julia | Perseus 6.1.0 | Paired Julia / Perseus 95% interval |
|---|---:|---:|---:|---:|---:|
| Sphere, 4,096 points | 30 | 156.2 ms | **144.4 ms** | 267.0 ms | 0.521–0.565 |
| O(3), 8,192 points | 18 | 1.461 s | **1.329 s** | 2.407 s | 0.519–0.585 |
| O(3), 12,288 points, Int128 | 12 | 3.706 s | **3.589 s** | 5.642 s | 0.595–0.678 |

Each case uses six counterbalanced blocks on two physical cores. Julia
uses two worker threads with zero interactive threads. Every barcode
matched. The largest input returned 22,037 intervals, including eight
essential classes. All intervals for the ratio between Julia versions
include 1 in the fresh-process runs. The full package suite passed on
Julia 1.12.5 and the fast backend tests passed on 1.10.10.
[Raw phase samples, peer comparisons, and exact checks](docs/maintenance/2026-11-26-rips-results.jsonl#L796) ·
[Reproduction commands](benchmarks/performance/README.md#larger-rips-fixtures-and-timing-dispersion)

#### Vectorized validation of zero-diagonal distance matrices

Dense Float32 and Float64 distance matrices with zero vertex births use a
16×16 tiled check for positivity and symmetry. The inner loop accumulates
the result across the tile. The original pair order determines which error
to report on invalid input. Matrices with nonzero vertex births use the
general validation path.

| Validation alone | Previous | Vectorized |
|---|---:|---:|
| O(3), 2,048 points, Float32 | 4.44 ms | 1.69 ms |
| O(3), 2,048 points, same values in Float64 | 5.09 ms | 2.56 ms |
| O(3), 8,192 points, Float32 | 91.00 ms | 48.23 ms |

| Exact H₀–H₃ over F₂ | Calls per arm | Previous Julia | Optimized Julia | Perseus 6.1.0 |
|---|---:|---:|---:|---:|
| O(3), 2,048 points | 72 | 53.8 ms | 53.0 ms | 74.9 ms |
| Sphere, 4,096 points, cutoff 0.4 | 30 | 115.6 ms | 111.6 ms | 234.1 ms |
| Sphere, 4,096 points, cutoff 0.12 | 144 | 53.7 ms | **47.1 ms** | 129.9 ms |
| O(3), 8,192 points | 18 | 1.298 s | **1.251 s** | 2.408 s |

The shortest end-to-end batch took 506 ms. Julia ran first in wall time in
all six sparse-sphere blocks. The optimized-to-previous time ratio on that
case had a paired bootstrap 95% interval of 0.840–0.912. The corresponding
Julia-to-Perseus interval was 0.340–0.378. The paired intervals for the two
Julia versions on the other three inputs included 1. All 24 blocks matched
the complete barcodes against Perseus. The two Julia revisions also yielded
the same weighted collapsed graphs and ordered simplex locations for all
28,925 intervals across the four workloads.

The witness-search alternatives were slower in the collapse stage. Fusing
the matrix validation with edge ingestion saved about 11 ms in that stage
at 8,192 points in a separate prototype.

[Raw samples, output checks and allocation probes](docs/maintenance/2026-11-28-rips-dense-validation-results.jsonl) ·
[Reproduction commands](benchmarks/performance/README.md#dense-distance-validation)

#### Compact edge ranks for sparse components

Backward edge collapse uses compact rank storage on connected components
with at least 1,024 vertices and mean degree at most 32. Each neighborhood
word stores an offset into the ranks of edges present in the original
graph. A population count locates an edge within that word. Retained edges
keep their positions as the sweep changes their filtration grades.

| Exact H₀–H₃ over F₂ | Calls per arm | Previous Julia | Compact ranks | Perseus 6.1.0 |
|---|---:|---:|---:|---:|
| Sphere, 4,096 points, cutoff 0.12 | 144 | 50.8 ms | **31.6 ms** | 148.6 ms |
| Sphere, 4,096 points, cutoff 0.4 | 30 | 126.9 ms | **127.0 ms** | 261.4 ms |

On the sparse sphere, the paired 95% bootstrap interval for Julia's time
ratio to the previous revision was 0.610–0.648. For the ratio to Perseus,
it was 0.204–0.237.
Julia finished first in every block, with 24 timed calls per worker. The
shortest batch on that input took 739 ms. Median peak RSS was 1,040 MiB
before and 970 MiB afterward, with 330 MiB in Perseus. The paired interval
between Julia revisions for the denser control was 0.904–1.172.

In a separate same-process trial on O(3) with 8,192 points and cutoff 0.65,
collapse alone fell from 80.8 to 30.2 ms per call, and allocated bytes
fell from 148.3 to 21.1 MB. The six ten-call blocks per arm reproduced the
same weighted sparse graph. The released dispatch reproduced all 39,117
intervals, including ordered simplex locations, across the two spheres
and both O(3) cutoffs. All 44 fast backend test sets passed on Julia
1.12.5 and 1.10.10.

[End-to-end timings and exact output checks](docs/maintenance/2026-11-28-rips-compact-ranks-results.jsonl) ·
[Stage timings and managed allocations](docs/maintenance/2026-11-28-rips-dense-validation-results.jsonl) ·
[Reproduction commands](benchmarks/performance/README.md#compact-edge-ranks-for-sparse-components)

#### Rank storage on larger components

Compact storage also covers components with at least 2,048 vertices when
their rank table fits in 16 MiB. The estimate includes the 64-bit masks,
32-bit offsets, edge ranks in both directions, and the diagonal. The
mean-degree limit is one sixteenth of the vertex count for isolated
work. It rises to one seventh when the sweep can process at least two
large components concurrently. The original mean-degree-32 rule still
covers sparse components with at least 1,024 vertices.

With sorted edges already available, forcing compact ranks took the
8,192-point O(3) collapse from 873 to 809 ms and reduced Julia-managed
allocations from 183.3 to 72.4 MB. At 12,288 points the forced version
used 147.3 MB instead of 396.8 MB and took 2.441 s instead of 2.183 s.
The automatic rule selects dense ranks there. At cutoff 0.65 on the
4,096-point sphere, the compact stage won on CPU IDs 0 and 2 and lost
on IDs 16 and 18. The low-density branch selects compact ranks for lower
cutoffs such as 0.4.

| Exact H₀–H₃ over F₂ | Calls per arm | Previous Julia | Current Julia | Perseus 6.1.0 |
|---|---:|---:|---:|---:|
| Sphere, 4,096 points, cutoff 0.4 | 48 | 135.1 ms | **113.2 ms** | 288.9 ms |
| O(3), 4,096 points | 30 | 329.2 ms | 329.6 ms | 557.0 ms |
| O(3), 8,192 points | 18 | 1.337 s | 1.408 s | 2.685 s |
| O(3), 12,288 points, Int128 | 12 | 3.738 s | 3.788 s | 5.479 s |

The shortest measured batch on the sphere took 845 ms. The paired 95%
bootstrap interval for current over previous Julia was 0.798–0.871.
The 8,192-point run reduced median peak RSS from 1,382 to 1,275 MiB.
Its paired 95% interval for the Julia time ratio was 0.955–1.097. A
same-process trial forcing each storage mode on the full pipeline took
1.432 s with dense ranks and 1.402 s with compact ranks. Its paired
interval was 0.964–1.062. In all three O(3) comparisons, the paired 95%
time interval between Julia revisions included 1. Julia finished before
Perseus in all 24 blocks, and the complete barcodes matched, including
21,965 intervals on the largest input. Verification between Julia
revisions matched the weighted collapsed
graphs and the locations and endpoints of 65,036 intervals across seven
configurations. All 44 fast backend test sets passed on Julia 1.12.5 and
1.10.10.

In separate two-core probes at 12,288 points, split validation took 74 ms
versus 121 ms, and sorting local edge-key lists and merging them took
145 ms versus 252 ms. The key lists matched exactly. These two algorithms
were measured in the preparation stage.

[Raw timings, exact checks and exploratory probes](docs/maintenance/2026-11-28-rips-rank-scale-results.jsonl) ·
[Reproduction commands](benchmarks/performance/README.md#rank-storage-on-larger-components)

#### Parallel preparation of dense distance matrices

With at least 4,096 vertices and two available Julia workers, dense
Float32 and Float64 matrices with zero vertex births split the symmetry
and positivity check into two tile ranges of comparable triangular area.
An invalid matrix uses the original traversal to report the first error.
The backward collapse buffers the Float32 edge keys in two ranges. Each
worker counts the retained edges, reserves space, and sorts its own keys.
A single merge preserves the order by grade and simplex index.

| O(3) matrix | Serial validation | Parallel validation | Serial edge keys | Parallel edge keys | Edge-key allocations before / after |
|---|---:|---:|---:|---:|---:|
| 4,096 points | 9.17 ms | 4.98 ms | 26.00 ms | 15.61 ms | 21.89 / 12.74 MB |
| 8,192 points | 43.87 ms | 23.80 ms | 89.89 ms | 54.74 ms | 66.49 / 50.96 MB |
| 12,288 points | 94.31 ms | 51.95 ms | 227.13 ms | 133.19 ms | 187.05 / 114.69 MB |

The stage comparisons preserve every key. On the sphere with 4,096 points,
key preparation took 10.62 ms at cutoff 0.4 and 4.83 ms at cutoff 0.12,
from 16.19 and 6.20 ms respectively. In an alternating trial comparing
both preparation stages together, the integrated changes took 236.14 ms
at 12,288 points versus 405.73 ms in the previous revision. The full edge
key vector was equal after every measured call. A separate prototype that
counts edges during the validation traversal measured both stages at
197.72 ms with 12,288 points. The two separate parallel stages took 218.01
ms in that trial.

| Exact H₀–H₃ over F₂ | Calls per arm | Previous Julia | Current Julia | Perseus 6.1.0 |
|---|---:|---:|---:|---:|
| Sphere, 4,096 points, cutoff 0.4 | 48 | 110.1 ms | 101.2 ms | 254.3 ms |
| Sphere, 4,096 points, cutoff 0.12 | 144 | 38.5 ms | 45.1 ms | 192.9 ms |
| O(3), 4,096 points | 30 | 366.4 ms | 448.3 ms | 772.0 ms |
| O(3), 8,192 points | 18 | 1.401 s | 1.313 s | 2.552 s |
| O(3), 12,288 points, Int128 | 12 | 3.781 s | 4.454 s | 6.236 s |

The shortest end-to-end batch took 645 ms. Julia beat Perseus in all 30
counterbalanced blocks. The paired 95% bootstrap intervals for the two
Julia revisions included 1 on all five fixtures. In separate alternating
trials within one process, the sparse sphere went from 30.81 to 27.59 ms,
with a paired interval of 0.798–0.968. O(3) at 12,288 points went from
6.171 to 6.034 s, with a paired interval of 0.870–1.044. The complete
barcodes matched Perseus. The two Julia revisions also returned the same
weighted collapsed graphs and ordered simplex locations for all 54,490
intervals. All 45 fast backend test sets passed on Julia 1.10.10 and 1.12.5.

[Raw samples, key probes, and barcode checks](docs/maintenance/2026-11-29-rips-parallel-preparation-results.jsonl) ·
[Reproduction commands](benchmarks/performance/README.md#parallel-dense-matrix-preparation)

#### Parallel merge of large backward edge-key runs

When two workers are available and the two sorted runs contain at least
1,048,576 keys in total, a binary search finds the same partition key in
both runs. Each worker merges one pair of subranges into a disjoint part
of a single output vector. The probes checked the full sorted key vector
after every call.

| O(3) matrix | Serial merge | Parallel merge | Managed allocations |
|---|---:|---:|---:|
| 8,192 points | 5.56 ms | 3.32 ms | 16.98 MB in each arm |
| 12,288 points | 16.37 ms | 9.75 ms | 38.22 MB in each arm |

At 12,288 points, the same-process preparation probe including validation,
key collection, sorting, and merge took 172.73 ms with a serial merge and
167.02 ms with a parallel merge. The paired bootstrap interval for the time
ratio was 0.954–0.995. The shortest full preparation batch took 491 ms.

The benchmark runner's resident mode starts three workers per fixture and
reuses them across all six arm orders. Each worker verifies every warm-up
and timed barcode against its first result. The driver then compares each
block's barcode across arms. Memory samples track the cumulative peak of
the corresponding worker process.

| Exact H₀–H₃ over F₂, resident workers | Previous Julia | Parallel merge | Perseus 6.1.0 |
|---|---:|---:|---:|
| O(3), 8,192 points | 1.441 s | 1.330 s | 2.599 s |
| O(3), 12,288 points | 3.733 s | 3.599 s | 6.328 s |

The shortest timed batch took 3.136 s. Julia finished first in all 12
blocks against Perseus. The paired intervals between Julia revisions
included 1 in both workloads. The two Julia versions agreed on all
36,694 intervals, their ordered locations, and their weighted collapsed
graphs. All 46 fast backend test sets passed on Julia 1.10.10 and 1.12.5.

Fusing the check with a count across the entire worker range preserved
the keys. In production-style preparation probes at 12,288 points, the
median went from 189.07 to 184.11 ms, with a paired interval of
0.965–1.014. A separate tile-emission probe improved the sparse 4,096-point
sphere from 13.33 to 10.64 ms while increasing its managed allocations.
At 12,288 points that alternative took 225.99 ms against 221.66 ms for
the separate stages in the repeat.

[Raw timings and exact checks](docs/maintenance/2026-11-29-rips-parallel-merge-results.jsonl) ·
[Reproduction commands](benchmarks/performance/README.md#parallel-backward-edge-key-merge)

#### Rectangular tiles for parallel distance validation

On matrices with at least 8,192 vertices and two Julia workers, the
positivity and symmetry check uses 16×32 tiles to reuse more of each row
block. Smaller matrices and serial validation use 16×16 tiles. Invalid
inputs still report the first error in the established order.

| Resident distance matrix | Previous validation | Rectangular tiles | Paired 95% interval |
|---|---:|---:|---:|
| O(3), 8,192, Float32 | 22.42 ms | 19.41 ms | 0.857–0.900 |
| O(3), 8,192, Float64 | 27.53 ms | 23.33 ms | 0.816–0.898 |
| O(3), 12,288, Float32 | 51.20 ms | 43.04 ms | 0.833–0.867 |
| Sphere, 4,096, Float32 | 4.92 ms | 4.95 ms | 0.936–1.092 |

The validation stage finished sooner in all eight paired blocks for each
O(3) input. The shortest of those blocks took 181 ms. The smaller sphere
serves as a control for the 8,192-vertex gate. Tests cover a partial
rectangular tile and invalid entries on both sides of the split.

With rectangular validation, parallel key merging, and cubical workspace
reuse integrated, all 46 fast backend test sets passed on Julia 1.12.5.
The three targeted test sets passed on Julia 1.10.10. The integrated
revision again matched the weighted collapsed graphs and all 36,694
ordered Rips intervals and locations at 8,192 and 12,288 points.

[Raw validation samples and source revisions](docs/maintenance/2026-11-29-rips-rectangular-validation-results.jsonl) ·
[Reproduction protocol](benchmarks/performance/README.md#rectangular-distance-validation)

#### SIMD filtering and stable grade sorting for Rips keys

Each worker counts the eligible entries in its part of the upper triangle
and allocates the exact number of keys. It then filters eight distances at
a time and visits the retained endpoints in descending order. This puts
the reversed endpoint bits in ascending order, so a stable radix sort on
the four grade bytes preserves the original order of ties. Runs with at
least 65,536 keys use the grade sort.

| Resident Float32 distance matrix | Previous preparation | SIMD and grade sort | Paired 95% time ratio |
|---|---:|---:|---:|
| Sphere, 4,096, cutoff 0.12 | 11.21 ms | 9.37 ms | 0.805–0.859 |
| Sphere, 4,096, cutoff 0.4 | 16.69 ms | 13.55 ms | 0.798–0.843 |
| O(3), 4,096 | 18.79 ms | 15.07 ms | 0.776–0.818 |
| O(3), 8,192 | 90.62 ms | 70.76 ms | 0.715–0.839 |
| O(3), 12,288 | 184.37 ms | 143.47 ms | 0.728–0.812 |

The timer includes matrix validation, counting, extraction, sorting, and
merge. The new preparation finished first in all 40 paired blocks and
produced the same sorted keys after each call. The shortest batch took
249 ms. The six end-to-end blocks used 22 timed calls per worker. The
large O(3) verification reproduced 36,694 ordered intervals and locations
and the exact weighted graphs.

| Exact H₀–H₃ over F₂, 4,096-point sphere | Previous Julia | SIMD and grade sort | Perseus 6.1.0 |
|---|---:|---:|---:|
| Cutoff 0.12 | 30.74 ms | **27.98 ms** | 137.82 ms |
| Cutoff 0.4 | 99.10 ms | **92.75 ms** | 261.98 ms |

Separate probes tried three radix widths, a branchless writer, and a
Julia scalar mask for the eight distances. On O(3) at 12,288 points, a
single-pass growable collector used 167–175 MB per call, compared with
115 MB with exact reservation. [Raw timings and exact checks](docs/maintenance/2026-11-29-rips-grade-sort-results.jsonl) ·
[Reproduction protocol](benchmarks/performance/README.md#rips-simd-filtering-and-grade-sort)

#### Four-worker preparation for large Rips matrices

With at least four Julia workers and 8,192 vertices, validation and
packed-key extraction split the upper triangle by area into four column
ranges. Each packed run is sorted locally. The merge finds three ranks
across all four runs and lets each worker write a disjoint slice of one
output vector. The pairwise merge tree tested in the pilot used about
38 MB more per call at 12,288 points.

| Resident Float32 input | Two-worker preparation | Four-worker preparation | Paired 95% time ratio |
|---|---:|---:|---:|
| O(3), 8,192 points | 66.93 ms | **41.68 ms** | 0.590–0.684 |
| O(3), 12,288 points | 148.98 ms | **104.05 ms** | 0.637–0.714 |
| Sphere, 4,096 points, unchanged worker count | 12.25 ms | 12.37 ms | 0.977–1.030 |

Each O(3) case won all eight paired blocks on the same four physical
cores, with shortest batches of 350 and 547 ms. Each call produced the
same sorted keys. At 12,288 points, managed allocation stayed near 115 MB
per call. Exact public-path checks covered 36,694 ordered Rips intervals
and locations and their weighted collapsed graphs across both O(3) inputs.

| Complete exact H₀–H₃, four Julia and peer workers | Previous Julia | Current Julia | Perseus 6.1.0 |
|---|---:|---:|---:|
| O(3), 8,192 points | 1.167 s | 1.092 s | 2.233 s |
| O(3), 12,288 points | 2.858 s | 2.800 s | 4.738 s |

The paired intervals between Julia revisions included 1 on both
complete workloads. Julia finished first in all 12 blocks against
Perseus. The shortest batches took 3.19 s and 5.24 s respectively.
[Samples and exact checks](docs/maintenance/2026-11-29-rips-four-worker-results.jsonl) ·
[Reproduction protocol](benchmarks/performance/README.md#four-worker-rips-matrix-preparation)

#### Skipping empty neighborhood words in sparse Rips collapse

A connected component with 2,048–4,096 vertices and mean degree at most
32 uses one UInt64 summary per vertex. The summary identifies the
nonempty words in each vertex's current neighborhood. The sweep visits
shared words and candidate witnesses in their original order, and clears
a summary bit whenever it empties the corresponding word.

| Sparse matrix | Previous collapse stage | Word summaries | Paired 95% time ratio |
|---|---:|---:|---:|
| Sphere, 4,096, cutoff 0.12 | 13.25 ms | 10.95 ms | 0.751–0.926 |
| O(3), 8,192, cutoff 0.65 | 35.40 ms | 28.91 ms | 0.792–0.856 |

The shortest stage batches took 308 and 420 ms respectively. Allocation
increased by 32,840 bytes on the sphere and 65,680 bytes on O(3). The
dense control kept the previous traversal and had a paired ratio interval
of 0.831–1.187. Both sparse cases preserved the weighted graph and ordered
intervals and locations.

| Exact H₀–H₃, SIMD keys and sparse frontier integrated | Previous Julia | Integrated Julia | Perseus 6.1.0 |
|---|---:|---:|---:|
| Sphere, 4,096, cutoff 0.12 | 25.48 ms | **20.70 ms** | 130.58 ms |
| O(3), 8,192, cutoff 0.65 | 107.07 ms | **92.80 ms** | 372.36 ms |

The integrated revision finished first in all six blocks on both inputs.
The shortest batches took 329 ms and 1.474 s. The 95% intervals for the
integrated-to-previous time ratios were 0.797–0.834 and 0.858–0.877.
All 49 fast backend test
sets passed on Julia 1.12.5. [Samples and exact checks](docs/maintenance/2026-11-29-rips-sparse-frontier-results.jsonl) ·
[Reproduction protocol](benchmarks/performance/README.md#sparse-rips-collapse-frontier)

#### Tiled symmetric ranks in large Rips components

Above 4,096 vertices per dense component, 32×32 triangular tiles store
each symmetric rank once while keeping nearby ranks close in memory. On
components with at least 1,048,576 edges, the first sweep reads grade
boundaries directly from the original sorted run. Later sweeps still use
the updated ranks.

On O(3) with 12,288 points, the collapse stage's managed allocation fell
from 396.82 to 246.61 MB per call. In the same-process full comparison,
Vietoris–Rips through H₃ took 3.231 s in the baseline and 3.071 s with the
change. The optimized arm finished first in all six blocks, with a paired
time ratio interval of 0.925–0.965. The shortest batch took 3.026 s. On
8,192 points, the collapse stage went from 951 to 907 ms and finished
first in all six blocks.

A separate comparison using resident workers measured 3.156 and 3.163 s
on the 12,288-point input. Its paired time ratio interval of 0.997–1.032
included 1. The cumulative peak RSS fell by 104 MiB. Weighted CSC graphs,
barcodes, and the ordered simplex locations matched for all 36,694
intervals across the two inputs.

The integrated rank and simplex-decoding changes, measured separately with
four workers on 12,288 points, took 2.530 s versus 2.743 s in the baseline
and 4.766 s in Perseus 6.1.0. The integrated Julia arm finished first
in all six blocks, with batches of at least 4.997 s. Its paired time ratio
interval against the baseline was 0.890–0.945. The maximum sampled worker
RSS fell from 2,167 to 1,975 MiB. [Samples and exact checks](docs/maintenance/2026-11-29-rips-tiled-rank-results.jsonl) ·
[Reproduction protocol](benchmarks/performance/README.md#tiled-ranks-for-large-rips-components)

### Cubical follow-up

TDARipserer now constructs the cubemap with separable maxima and contracts local zero pairs before sorting the primal and dual forests. In 2D, the primal forest excludes shared edges from the dual pass. In 3D, both forests clear the middle matrix. The remaining H₁ reduction uses linear cell IDs, compact cofacet masks, and cached reduced columns. Caching the reduced columns brought the Bonsai H₁ stage down from about 841 ms with source-edge reconstruction to 105 ms.

The comparison below uses medians of five warmed calls pinned to one logical CPU on the i9-13980HX. The Julia baseline is TDARipserer at `c95be32`. Each call starts with the same in-memory Float64 vertex array and returns the complete F₂ barcode. The interval multisets matched in all dimensions, including essential classes. TDARipserer and the CubicalRipser arm also returned locations. [Raw timings, revisions, and input recipes](docs/maintenance/2026-11-26-cubical-results.jsonl)

| Workload | Previous Julia | Optimized Julia | FlashCubical | CubicalRipser with locations |
|---|---:|---:|---:|---:|
| Lena 256² | 10.94 ms | 5.38 ms | **2.69 ms** | 8.23 ms |
| Lena 1024² | 235.48 ms | 99.89 ms | **58.68 ms** | 192.80 ms |
| Quantized volume 64³ | 204.20 ms | 44.48 ms | **42.43 ms** | 67.84 ms |
| Bonsai 64³ | 1,007.51 ms | 147.73 ms | **59.23 ms** | 145.26 ms |
| Uniform noise 46³ | 703.53 ms | 83.09 ms | **54.29 ms** | 67.62 ms |

#### Packed cubical pivot keys

On volumes with byte-valued intensities, the H₁ reducer packs each cell's
grade and reverse ID into a UInt32 key. The heap can compare two keys
directly, and the cached reduced columns store four bytes per row.

| Workload | Previous Julia | Packed keys | FlashCubical |
|---|---:|---:|---:|
| Bonsai 64³ | 130.89 ms | 106.78 ms | **52.03 ms** |
| Bonsai 128³ | 2,304.59 ms | 1,530.44 ms | **403.95 ms** |

The one-thread comparison uses five warm samples and the same Float64
vertex arrays. All interval multisets matched, including the 48,222
intervals at 128³. The H₁ stage at that resolution dropped from
1,776.38 ms to 1,150.78 ms and still dominates the Julia runtime.
[Raw timings](docs/maintenance/2026-11-26-cubical-results.jsonl) · [FlashCubical paper](https://arxiv.org/html/2606.04801v1)

#### Projected apparent pairs and bit-tree pivots

The H₁ reducer substitutes apparent pairs whose remaining column is empty or
has one row over F₂. On Bonsai 128³, a stage probe resolved 3,438,175 of
3,688,302 apparent pivots this way. A hierarchical bitset cancels repeated
rows as they are added. The primal and dual forests sort 32-bit cell keys
when the integer grade span fits in one byte, including signed grades.
[PHAT bit trees](https://doi.org/10.1016/j.jsc.2016.03.008)

| Workload | Previous Julia | Optimized Julia | FlashCubical |
|---|---:|---:|---:|
| Bonsai 128³ | 1,678.56 ms | 741.77 ms | **474.29 ms** |
| Bonsai 64³ | 123.27 ms | 63.17 ms | **59.38 ms** |
| Uniform noise 46³ | 88.33 ms | 58.84 ms | **49.31 ms** |
| Quantized volume 64³ | 44.02 ms | 42.80 ms | **39.17 ms** |
| Lena 1024² | 98.51 ms | 95.96 ms | **54.84 ms** |

Each row uses matched inputs and medians of five warmed calls pinned to one
physical core. All barcodes matched. Birth and death locations also matched
for all 94,245 intervals in the four 3D cases. On Bonsai 128³, the H₁
stage went from 1,210.52 ms to 443.83 ms and Julia-managed allocation per
end-to-end call fell by 43%. Probes with low cutoffs show that assembling
the bit tree can cost more than the heap when few cells enter the filtration.
[Raw timings, sizes, and process RSS](docs/maintenance/2026-11-26-cubical-results.jsonl)

#### Local lower-star sweeps in 2D

A 256-entry table contracts the local zero pairs for the primal and dual
forests. A connected lower link can fill a hole but cannot merge older
primal components or create a hole, so its event needs no global sorting.
Only 122,293 of 1,048,576 vertices at Lena 1024² enter the sorted event list.
The grade keys encode normalized 8-bit intensities when they round-trip
exactly. Arbitrary grades are ordered directly.
[FlashCubical lower-star tables](https://arxiv.org/html/2606.04801v1)

| Workload | Previous Julia | Optimized Julia | FlashCubical |
|---|---:|---:|---:|
| Lena 256² | 5.30 ms | **2.55 ms** | 2.71 ms |
| Lena 1024² | 105.31 ms | **42.44 ms** | 56.24 ms |
| Lena 2048² | 277.03 ms | **141.21 ms** | 187.24 ms |
| Uniform noise 512² | 43.74 ms | 29.49 ms | **21.10 ms** |

Each comparison uses five warmed calls with one thread and identical Float64
vertex inputs. The 2048² fixture repeats the 1024² values in 2×2 blocks.
All barcodes matched. The vertex-based tie-break can select different birth
and death cells at the same grade. The reported locations were checked
against the input filtration. Managed allocation on Lena 1024² declined
from 167 MB to 63 MB. [Raw timings and location checks](docs/maintenance/2026-11-26-cubical-results.jsonl)

#### Cached apparent supports in 3D

The middle-dimensional reducer sorts precomputed integer keys and keeps
the projected two- and three-row supports of apparent pairs in the pivot
table. Cubemap construction writes complete lines in memory order. On Bonsai
128³, the H₁ stage fell from 431.90 ms to 321.67 ms. Caching uses about 8.3 MB
more Julia-managed allocation per end-to-end call on that input.

| Workload | Previous Julia | Optimized Julia | FlashCubical |
|---|---:|---:|---:|
| Bonsai 128³ | 728.21 ms | 590.47 ms | **481.68 ms** |
| Bonsai 64³ | 62.08 ms | **59.58 ms** | 60.71 ms |
| Uniform noise 46³ | 58.84 ms | 56.75 ms | **49.31 ms** |
| Quantized volume 64³ | 42.26 ms | 41.27 ms | **39.31 ms** |
| Lena 2048² | 134.42 ms | **128.38 ms** | 180.01 ms |

Each comparison uses five warmed calls and matched Float64 inputs on one
physical core. All barcodes matched. Birth and death locations matched
between Julia versions for all 94,245 intervals across the four volumes.
Independent cubemap probes checked nonfinite values, signed zeros, and
singleton axes against the separable builder. [Raw measurements and parity checks](docs/maintenance/2026-11-26-cubical-results.jsonl)

#### Padded dual sweep and scalar sorting

The 2D dual forest stores adjacent squares at fixed strides in a padded
array. The reverse sweep counts its successful unions. For a disconnected
lower link with `c` connected components, the change in Euler characteristic
gives `c − 1` unions across the two sweeps. When the dual sweep accounts for
all of them, the primal sweep skips that vertex. Perseus uses the same
counting principle for top-cell filtrations. [Perseus techniques, section 4.7](https://github.com/viditnanda/perseus/blob/main/docs/TECHNIQUES.md)

For continuous images, the event sort packs the high bits of each grade
with its vertex ID and resolves collisions using the full grade and vertex
order. Interval construction uses concrete metadata types, and the final
diagram sort uses scalar persistence values. On uniform noise at 512²,
the measured H₁ sweep fell from 12.34 ms to 4.26 ms, and the event sort fell
from 2.68 ms to 1.16 ms. Managed allocation fell from 33.30 MB to 27.85 MB.

| Workload | Previous Julia | Optimized Julia | FlashCubical |
|---|---:|---:|---:|
| Uniform noise 512² | 26.00 ms | **15.51 ms** | 20.12 ms |
| Gaussian noise 1024² | 118.58 ms | **71.59 ms** | 95.58 ms |
| Lena 256² | 2.66 ms | **2.19 ms** | 2.94 ms |
| Lena 1024² | 36.80 ms | **30.13 ms** | 59.90 ms |
| Lena 2048² | 133.39 ms | **108.01 ms** | 182.40 ms |

Each arm used five warmed calls on one core, including filtration
construction from the same in-memory Float64 vertex values. The complete
H₀ and H₁ interval multisets matched FlashCubical on every run, and the
birth and death locations matched between Julia versions for all 491,245 intervals. The
optimized path also matched generic cohomology on 59,049 exhaustive
comparisons of small tied and truncated grids. [Raw measurements and parity checks](docs/maintenance/2026-11-26-cubical-results.jsonl) · [Input recipes](benchmarks/performance/README.md)

#### Linear strides and parallel preparation in 3D

The packed dual forest now uses linear strides and `Int32` parents. The
H₁ builder specializes cofacet assembly by axis and sorts continuous
grades using integer prefixes with exact collision resolution. On large
volumes with multiple Julia threads, the H₀ and H₂ forests run together,
followed by concurrent H₁ row ranking and column assembly. Reduction of
the assembled matrix runs serially.

| Workload | Previous Julia, 1 core | Optimized Julia, 1 core | Optimized Julia, 2 cores | FlashCubical, 1 core |
|---|---:|---:|---:|---:|
| Bonsai 128³ | 581.66 ms | 518.18 ms | **411.64 ms** | 481.60 ms |
| Uniform noise 46³ | 64.28 ms | **49.90 ms** | — | 59.38 ms |
| Gaussian noise 64³ | 207.94 ms | **153.19 ms** | — | 170.31 ms |
| Bonsai 64³ | 60.78 ms | **49.76 ms** | — | 53.21 ms |

Times are medians of five warmed calls on the same in-memory Float64
vertex values, including cubemap construction. On Bonsai 128³, the
single-core H₂ sweep fell from 111.05 to 80.90 ms. On Gaussian noise 64³,
H₁ clearing and reduction fell from 132.70 to 84.63 ms. The standalone
Bonsai 128³ processes peaked at 1.18 GiB with one Julia thread and
1.41 GiB with two, including startup and JIT. The FlashCubical process
in the timing comparison peaked at 0.27 GiB.

Complete barcodes matched FlashCubical in all four cases. Order, endpoints
and cell locations matched between Julia versions for 414,762 intervals
across 72 cases, including truncated and rectangular volumes. An
exhaustive check compared the direct and generic dual forests on 24,576
tied and truncated small grids. [Raw timings and parity checks](docs/maintenance/2026-11-26-cubical-results.jsonl) · [Reproduction commands](benchmarks/performance/README.md#cubical-optimization-follow-up)

#### Compact ranks and packed primal sweep in 3D

Consecutive cubemap IDs cannot both represent squares, so the H₁ rank
table uses one slot per pair of IDs. Edge cofacet masks and apparent-square
directions share a byte array. The packed H₀ forest now uses linear strides
and `Int32` parent IDs. On Float64 Bonsai 128³, these changes reduced H₁
allocation from 193.44 MB to 143.70 MB and total Julia allocation from
425.65 MB to 367.52 MB per warmed call.

| Input | Previous Julia, 1 core | Optimized Julia, 1 core | Optimized Julia, 2 cores | FlashCubical, 1 core |
|---|---:|---:|---:|---:|
| Bonsai 128³, Float64 | 520.42 ms | 486.55 ms | **380.73 ms** | 445.43 ms |
| Uniform noise 46³, Float64 | 50.59 ms | 50.71 ms | — | **49.44 ms** |
| Gaussian noise 64³, Float64 | 146.89 ms | **150.86 ms** | — | 166.43 ms |
| Bonsai 64³, Float64 | 54.94 ms | **46.47 ms** | — | 53.88 ms |
| Bonsai 128³, UInt8 | 374.61 ms | 346.63 ms | **281.44 ms** | 403.31 ms |

Each arm used five warmed calls from in-memory input, including the public
API's type conversions and cubemap construction. The UInt8 Bonsai volume
round-trips exactly to the Float64 fixture. Julia uses a byte-valued
cubemap for this input and FlashCubical converts it to contiguous Float64
inside `compute`. The standalone one-core Julia process peaked at
1.13 GiB before the changes and 1.09 GiB after them on the Float64 volume.
With the same grades in UInt8, the optimized process peaked at 0.82 GiB.

All five input configurations produced the same complete barcodes as
FlashCubical. Float64 and UInt8 Bonsai also had identical order and cell
locations for all 48,222 intervals. The broader cross-version comparison
checked 414,762 intervals with locations across 72 rectangular, tied,
truncated, and full-volume cases. [Raw timings and memory checks](docs/maintenance/2026-11-26-cubical-results.jsonl) · [Reproduction commands](benchmarks/performance/README.md#cubical-optimization-follow-up)

#### Automatic byte encoding for floating-point volumes

The `ripserer(Cubical, volume; alg=:cubical_union_find)` entry point can
encode integer grades as bytes after subtracting the minimum grade. The
encoding preserves the filtration order and exact interval lengths. The
returned diagrams keep the original grade type, threshold, and cell
locations. The filtration retains the input array and expands the
cubemap to its original element type on first access.

| Float64 input | Previous Julia, 1 core | Optimized Julia, 1 core | Optimized Julia, 2 cores | FlashCubical, 1 core |
|---|---:|---:|---:|---:|
| Bonsai 128³ | 437.19 ms | 374.30 ms | **328.59 ms** | 411.70 ms |
| Uniform noise 46³ | 49.03 ms | 48.48 ms | — | **48.12 ms** |
| Gaussian noise 64³ | 131.45 ms | **137.73 ms** | — | 147.36 ms |
| Bonsai 64³ | 46.06 ms | **44.15 ms** | — | 54.99 ms |

The medians use five warmed calls on matching in-memory volumes. The timer
includes detecting and encoding the grades. Julia returned the barcodes
and interval locations with the cube grades still packed. Bonsai 128³
allocated 244.60 MB per call, down from 367.52 MB, and the standalone
one-core process peaked at 0.90 GiB, down from 1.15 GiB. Reading
`.cubemap` for the first time allocated the 132.65 MB Float64 map.

The complete barcodes matched FlashCubical on all four inputs. The typed
parity sweep checked 1,135,591 intervals across 964 cases with shifted
grades, fractional thresholds, and rectangular or singleton axes. It also
checked that concurrent readers share the expanded array. A filtration
serialized by the previous version loaded and reproduced its barcode.
[Raw timings and parity checks](docs/maintenance/2026-11-26-cubical-results.jsonl)

#### Linear forests on continuous 3D volumes

The 3D H₀ and H₂ forests now use linear strides on large Float32 and
Float64 volumes. The primal forest sorts 32-bit edge IDs. The dual forest
stores face ordinals and grades separately and orders ties by visitation
order. Stable comparison sorting preserves the signed-zero order when
negative zero is present. Byte-valued volumes use the same linear scans
with their existing packed keys.

On Float64 uniform noise at 128³, H₀ and H₂ allocated 579 MiB less in the
stage probes. These probes measured the previous and optimized stages on
CPU IDs 10 and 14, respectively. In ten same-process pairs on CPU IDs 8
and 14, the two-thread end-to-end median fell from 2.080 to 1.817 s, with
a paired 95% bootstrap interval of 0.835–0.916. A parity sweep checked
56,601 intervals and both forest masks across 72 configurations, including
Float32, fractional thresholds, signed zeros, and singleton axes.
[Stage probes, paired samples, and parity checks](docs/maintenance/2026-11-26-cubical-results.jsonl#L175)

| Float64 input | Previous Julia | Optimized Julia | FlashCubical 0.1.0 | Paired Julia / FlashCubical 95% interval |
|---|---:|---:|---:|---:|
| Uniform noise 128³ | 2.578 s | 2.168 s | 2.008 s | 1.021–1.129 |
| Gaussian noise 96³ | 1.004 s | 0.863 s | 0.757 s | 1.134–1.179 |
| Bonsai 128³ | 504.9 ms | 505.9 ms | 442.1 ms | 1.114–1.177 |

Each row uses 18 measured calls per implementation in six counterbalanced
blocks on one physical core. Complete F₂ barcodes matched in H₀–H₂, including
multiplicity and essential intervals. Both Julia arms also produced identical
birth and death cell locations. Median Julia-managed allocation on uniform
128³ fell from 1,498 to 919 MiB per call. Median peak process RSS was 1.48 GiB
before and 1.33 GiB afterward, compared with 0.37 GiB in FlashCubical. Residual
H₁ reduction took 861 ms in the optimized stage probe. The full TDARipserer
suite passed on Julia 1.12.5, and the fast backend suite passed on 1.10.10.
[End-to-end samples, memory, and pinned FlashCubical revision](docs/maintenance/2026-11-26-cubical-results.jsonl#L190)

#### Compact reduction tails and larger pivot trees

The H₁ bit tree stores an empty or singleton reduced tail in the pivot
entry itself. Longer tails use the shared row vector and offsets. On
uniform 128³, 548,039 of 1,544,533 cached-column applications had empty or
singleton tails.
In 18 same-process pairs starting from completed forests, the H₁ median
fell from 1.549 to 1.459 s and allocated 42.2 MiB less. The paired 95%
interval for the optimized-to-previous ratio was 0.927–0.981. The 46³
control had a paired interval of 0.951–1.059.
[Instrumentation and paired H₁ timings](docs/maintenance/2026-11-26-cubical-results.jsonl#L247)

Twenty same-process calls per version on uniform 128³ measured 2.193 s
before and 2.138 s after the cache change, with a paired 95% interval of
0.937–0.990. The separate-process comparison had a wider interval of
0.967–1.217. The end-to-end allocation medians were 918.8 and 876.6 MiB
per call, respectively. [Paired API calls and separate-process samples](docs/maintenance/2026-11-26-cubical-results.jsonl#L269)

The tree dispatch now tests the number of squares against its rank capacity.
The full cubemap positions have a separate `Int32` bound. The uniform 144³
case has 23,639,903 cubemap cells and 8,833,968 squares. In eight same-process
pairs, the tree reduced the end-to-end median from 7.772 s with the heap to
3.423 s and preserved all 1,089,218 interval locations. With a grade cutoff
of 0.35, the medians were 1.639 and 1.357 s, with 440,145 matching intervals
and locations. [Larger-volume paired samples](docs/maintenance/2026-11-26-cubical-results.jsonl#L264)

| Float64 input | Previous Julia | Optimized Julia | FlashCubical 0.1.0 | Paired Julia / FlashCubical 95% interval |
|---|---:|---:|---:|---:|
| Uniform noise 128³ | 2.484 s | 2.762 s | 2.233 s | 1.077–1.402 |
| Gaussian noise 96³ | 1.027 s | 0.933 s | 0.868 s | 0.975–1.140 |
| Bonsai 128³ | 617.0 ms | 588.3 ms | 535.5 ms | 0.859–1.201 |
| Uniform noise 144³ | 6.825 s | 3.212 s | 2.736 s | 1.0005–1.2036 |

The first three rows isolate the tail storage change, with 18 measured
calls per implementation. The 144³ row isolates the tree dispatch change,
with 12 measured calls per implementation. Each row uses six counterbalanced
blocks on one physical core. Every complete barcode matched, and the two
Julia arms returned identical birth and death locations. At 144³, median
peak process RSS went from 1.75 to 1.54 GiB, compared with 0.51 GiB in
FlashCubical. The paired optimized-to-previous interval was 0.385–0.472.

The H₁ tree matched the heap on 27,695 intervals across 54 generated
configurations with thin shapes, several thresholds, and signed zeros.
The full suite passed on Julia 1.12.5 and the fast backend suite passed
on Julia 1.10.10 for the installed source.
[Complete benchmarks and test evidence](docs/maintenance/2026-11-26-cubical-results.jsonl#L266)

#### Exact grade ranks for large continuous volumes

The implicit F₂ cubical backend can sort the vertex grades once and retain
their order as `UInt32` ranks. The forests sort packed grade and cell keys,
and H₁ counts square rows by rank. Persistence cutoffs and returned endpoints
use the original scalar values. The returned filtration retains its original
type and reconstructs the full cubemap on first access. Volumes with negative
zero use ordinary grades to preserve the dual forest's signed-zero order.

On Float64 uniform 144³, the retained cubemap and grade table total 113 MiB,
compared with 180 MiB for the expanded cubemap. A separate process that skips
the full comparison buffers reached 1.40 GiB peak RSS, down from 1.69 GiB.
Managed allocation per timed call fell by about 210 MiB. On Float32 Gaussian
96³, the retained representation adds 3.4 MiB for the grade table, while
peak process RSS in the same measurement fell from 1.03 to 0.91 GiB.
[Retained sizes and process RSS](docs/maintenance/2026-11-26-cubical-results.jsonl#L357)

The parity sweep checked 2,098,248 intervals across 24 configurations,
including fractional cutoffs, extreme finite endpoints, repeated grades,
and a negative-zero threshold. Interval order, grades, and cell locations
matched. The expanded and byte-backed serialized filtrations from the
previous source loaded successfully. The ranked filtration also round-tripped
with lazy expansion. [Profiles, parity, and serialization](docs/maintenance/2026-11-26-cubical-results.jsonl#L346)

| Float64 input | Previous Julia | Ranked Julia | FlashCubical 0.1.0 | Paired Julia / FlashCubical 95% interval |
|---|---:|---:|---:|---:|
| Uniform noise 144³ | 3.137 s | 2.725 s | 2.939 s | 0.836–0.949 |
| Uniform noise 128³ | 2.274 s | 1.920 s | 1.999 s | 0.880–0.988 |
| Gaussian noise 96³ | 896.4 ms | 728.5 ms | 763.3 ms | 0.918–0.968 |
| Bonsai 128³, byte path | 509.9 ms | 518.2 ms | 448.9 ms | 1.128–1.233 |

Each comparison runs on one physical core in six counterbalanced blocks.
There were 12 timed calls per implementation on 144³ and 18 on the other
volumes. All H₀–H₂ interval multisets matched, and the two Julia arms also
matched the returned order and simplex locations. The 144³ benchmark with
full verification buffers recorded median peak RSS of 1.51 GiB before,
1.41 GiB afterward, and 0.51 GiB for FlashCubical. The Bonsai comparison
uses the byte path, with equal Julia-managed allocation and a paired
Julia-to-previous interval of 0.995–1.090. The full suite passed on Julia
1.12.5 and the fast backend suite passed on 1.10.10.
[End-to-end samples, memory, and pinned versions](docs/maintenance/2026-11-26-cubical-results.jsonl#L362)

#### Compact projected rows for packed 3D grades

The H₁ reducer enumerates surviving edges in linear cell order and counts
columns into grade buckets, preserving the cell order within ties. It
assigns pivot slots only to square rows that remain after substituting
apparent pairs with empty or singleton supports.

On Bonsai 128³, the pivot tree went from 4,145,153 to 706,978 indexed
rows. In 18 paired H₁ calls on one core, the median fell from 227.6 to
206.1 ms and managed allocation fell by 14.2 MiB. The 95% paired
bootstrap interval for the new-to-previous ratio was 0.887–0.921.
These calls reused the forests and ran garbage collection before timing.
[Stage timings and row counts](docs/maintenance/2026-11-26-cubical-results.jsonl#L438)

| Float64 input | Previous Julia | Compact Julia | FlashCubical 0.1.0 | Paired Julia / FlashCubical 95% interval |
|---|---:|---:|---:|---:|
| Bonsai 128³ | 531 ms | 527 ms | 472 ms | 1.076–1.147 |
| Uniform noise 128³, 256 grades | 1.550 s | 1.442 s | 1.801 s | 0.689–0.848 |
| Uniform noise 128³, continuous control | 1.732 s | 1.793 s | 1.956 s | 0.886–0.952 |

Each row uses six counterbalanced blocks and 18 measured calls per
implementation. The paired intervals for the comparison between Julia
versions include 1 on all three volumes. On Bonsai, peak process RSS
was 958 MiB before, 914 MiB afterward, and 279 MiB for FlashCubical.
Julia-managed allocation fell from 220 to 206 MiB per call. All H₀–H₂
interval multisets matched, and the Julia arms also matched interval
order and cell locations. The full suite passed on Julia 1.12.5 and the
fast backend suite passed on 1.10.10.
[End-to-end samples, memory, and pinned versions](docs/maintenance/2026-11-26-cubical-results.jsonl#L444)

A separate Bonsai H₂ probe reduced the stage median from 85.0 to 79.1 ms
by counting dual forest faces by grade. This was measured in 24 paired
calls and is a candidate for end-to-end validation.
[H₂ probe samples](docs/maintenance/2026-11-26-cubical-results.jsonl#L441)

#### Grade buckets for the dual forest and wide byte keys

The 3D dual sweep resolves the local union-find roots before enumerating
candidate faces. It appends candidates to grade buckets in the original
tie order and decodes face coordinates only when a union succeeds.
On Bonsai 128³, a paired stage probe reduced median H₂ time from
70.2 to 54.5 ms and allocation by 10.5 MiB. All 18 paired calls
produced the same forest masks and intervals.

Byte volumes whose cell IDs exceed 24 bits use `UInt64` keys where
grades and IDs share a key. The compact H₁ tree still indexes rows by
`Int32`. The seeded 160³ volume has 4,096,000 voxels and 32,461,759
cells in the cubemap.
[Stage probes, profiles, and coverage](docs/maintenance/2026-11-26-cubical-results.jsonl#L501)

| Float64 input | Previous Julia | Julia with wide keys and dual buckets | FlashCubical 0.1.0 | Paired Julia / FlashCubical 95% interval |
|---|---:|---:|---:|---:|
| Uniform noise 160³, 256 grades | 6.523 s | **3.465 s** | 4.028 s | 0.825–0.882 |
| Bonsai 128³ | 532 ms | 512 ms | **477 ms** | 1.057–1.113 |
| Gaussian noise 96³, continuous control | 777 ms | 763 ms | 817 ms | 0.835–1.009 |

Six counterbalanced blocks provide 18 timed calls per arm. The 160³
workload produced 1,486,244 intervals, with identical endpoints across
the three arms and identical order and cell locations across the Julia
arms. Managed allocation on that volume fell from 2.74 to 1.21 GB per
call. Peak process RSS with verification buffers was 1.63 GiB before,
1.57 GiB afterward, and 0.67 GiB for FlashCubical.
[End-to-end samples and pinned versions](docs/maintenance/2026-11-26-cubical-results.jsonl#L516)

#### Grade buckets for the primal forest

The primal sweep resolves the local roots once and scans edges in
descending cell order. Each grade bucket preserves that order, and a
32-bit candidate stores the vertex and axis. Only successful unions
decode the edge location. On the 160³ volume, isolated H₀ went from
501 to 299 ms in 12 paired calls, with identical masks and intervals.
[Primal and reduction probes](docs/maintenance/2026-11-26-cubical-results.jsonl#L508)

| Float64 input | Julia with only dual buckets | Julia with both bucketed forests | FlashCubical 0.1.0 | Paired Julia / FlashCubical 95% interval |
|---|---:|---:|---:|---:|
| Uniform noise 160³, 256 grades | 3.447 s | **3.249 s** | 3.868 s | 0.779–0.861 |
| Bonsai 128³ | 487 ms | 488 ms | 482 ms | 0.983–1.075 |
| Gaussian noise 96³, continuous control | 724 ms | 755 ms | 781 ms | 0.917–1.078 |

The 160³ median improved by another 0.20 s after adding primal buckets.
The paired 95% interval versus the dual-only Julia version was 0.897–0.972.
Managed allocation fell from 1.21 to 1.09 GB per call. Median peak process
RSS with verification buffers fell from 1.54 to 1.44 GiB, compared with
0.67 GiB in FlashCubical. On Bonsai, Julia is within 6 ms of the
FlashCubical median. Both paired comparisons on the continuous control
include 1. In 24 isolated H₀ calls on ranked Gaussian input the median
was 80.2 ms before and 79.1 ms afterward.
[End-to-end samples and correctness checks](docs/maintenance/2026-11-26-cubical-results.jsonl#L578)

The installed source passed the full TDARipserer suite on Julia 1.12.5 and
the fast backend suite on 1.10.10. A separate prototype on the 160³ volume
creates intervals directly in the caller's scalar type. It went from
3.22 to 3.02 s and saved 166 MB of managed allocation in 12 matched calls
per arm. [Prototype samples and test coverage](docs/maintenance/2026-11-26-cubical-results.jsonl#L573)

#### Direct byte intervals and active tree capacity

The byte backend decodes grades when it constructs each interval and
attaches the original filtration at that point. This removes the second
allocation of interval metadata while retaining the lazy cubemap.
Packed H₁ checks tree capacity against the rows left by projection.
The heap remains available for larger active matrices.

The seeded 192³ volume starts with 21,013,056 squares. The dual forest
leaves 14,045,185 and apparent-pair projection leaves 6,722,908 active
rows. A separate two-thread sweep checked 3,585,060 intervals across 24
configurations with Float32 and Float64 inputs, including shifted grades,
finite thresholds, fractional cutoffs, and requests through H₄. The
interval order, original grade types, cell locations, and decoded
cubemaps matched.
[Row counts and two-thread parity](docs/maintenance/2026-11-26-cubical-results.jsonl#L635)

| Float64 input | Previous Julia | Julia with direct byte intervals and active tree selection | FlashCubical 0.1.0 | Paired Julia / FlashCubical 95% interval |
|---|---:|---:|---:|---:|
| Uniform noise 192³, 256 grades | 13.432 s | **5.796 s** | 7.714 s | 0.725–0.760 |
| Uniform noise 160³, 256 grades | 3.309 s | **3.205 s** | 4.073 s | 0.739–0.842 |
| Bonsai 128³ | 491 ms | 468 ms | 493 ms | 0.962–1.072 |

The 192³ fixture used 12 timed calls per implementation. The other
fixtures used 18. Every barcode matched, and the Julia versions also
matched order and cell locations. On 192³, managed allocation fell from
2.82 to 1.58 GB per call. Peak process RSS with verification buffers
was 2.43 GiB before, 1.99 GiB afterward, and 1.13 GiB for FlashCubical.
On 160³, managed allocation fell by 166 MB per call, and the paired
interval for warm time versus the previous Julia version includes 1.
[End-to-end samples and pinned versions](docs/maintenance/2026-11-26-cubical-results.jsonl#L640)

#### Packed reduction tails and interval ordering

The reducer stores up to eight adjacent tail rows in a four-byte entry.
It applies the mask with one XOR and updates the tree summary only when
the leaf changes occupancy. Empty and singleton tails keep their inline
pivot representation. For byte data, counting intervals by exact
persistence length also preserves their order within ties.

| Float64 input | Julia with direct intervals | Julia with packed tails and interval ordering | FlashCubical 0.1.0 | Paired Julia / FlashCubical 95% interval |
|---|---:|---:|---:|---:|
| Uniform noise 192³, 256 grades | 5.928 s | **5.866 s** | 7.651 s | 0.704–0.776 |
| Uniform noise 160³, 256 grades | 3.265 s | **3.234 s** | 4.242 s | 0.717–0.786 |
| Bonsai 128³ | 527 ms | 509 ms | 510 ms | 0.978–1.045 |

The paired timing intervals against the previous Julia version include
1 on all three volumes. Managed allocation fell by 31 MB on 192³ and
67 MB on 160³. All barcodes matched, and the Julia arms also matched
interval order and cell locations.
[Matched comparisons and tests](docs/maintenance/2026-11-26-cubical-results.jsonl#L697)

#### Continuous ranks after dual clearing

The dual forest removes one distinct square for each top cell. The
tree capacity check can therefore subtract the top-cell count from the
geometric square count. This extends exact rank encoding to the 192³
continuous fixture. In six paired calls, the median went from 22.53
to 7.98 s with identical intervals and locations. A two-thread check
with threshold 0.72 and cutoff 0.01 matched all 2,170,204 intervals.
[Continuous rank probe and finite-threshold check](docs/maintenance/2026-11-26-cubical-results.jsonl#L756)

In 12 timed calls per implementation spread across six alternating
blocks, Julia and FlashCubical returned the same 2,589,163 intervals.
The medians were 8.350 s and 8.270 s, and the 95% paired interval for
Julia over FlashCubical was 0.987–1.065. The median peak process RSS
with verification buffers was 2.25 GiB and 1.13 GiB, respectively. The
final source passed the full TDARipserer suite on Julia 1.12.5 and the
fast backend suite on 1.10.10.
[Alternating blocks and test evidence](docs/maintenance/2026-11-26-cubical-results.jsonl#L760)

#### Retained vertices and memory without verification buffers

The result retains the encoded vertices and the grade decoder. Reading
the cubemap builds it once from this snapshot. The existing lock lets
concurrent readers share the rebuilt array, and old serialized maps with
encoded cells remain readable.

| Float64 volume | Previous retained encoding | Vertex snapshot | Previous complete result | New complete result |
|---|---:|---:|---:|---:|
| Continuous 192³ | 281.35 MB | 84.93 MB | 537.07 MB | 340.66 MB |
| Quantized 192³ | 56.18 MB | 7.08 MB | 297.83 MB | 248.72 MB |

Encoding sizes count array payloads, including the continuous grade
table. Complete result sizes use `Base.summarysize`. Both legacy and new
serialized forms passed reconstruction after mutating the caller's data,
with all concurrent readers receiving the same array.

Reconstructing the 192³ Float64 cubemap from the vertices uses a temporary
56.63 MB array. In four warmed expansion pairs the continuous median went
from 221 to 208 ms and the quantized median went from 108 to 154 ms. Later
reads reuse the expanded array.
[Retained sizes, expansion trials, and serialization checks](docs/maintenance/2026-11-26-cubical-results.jsonl#L774)

#### Counted candidates for continuous grades

The 3D forests count candidates by rank, then write their 32-bit IDs into
the resulting ranges in the original tie order. The H₁ column assembler
uses the same grade ordering by counting. On continuous 192³, the staged
profile reduced allocation from 694 to 263 MB in H₀, from 412 to 155 MB in
H₂, and from 1,076 to 1,014 MB in H₁.

| Float64 volume, verifier omitted | Julia before | Julia after | FlashCubical 0.1.0 | Julia / FlashCubical paired 95% interval |
|---|---:|---:|---:|---:|
| Continuous 192³, snapshot and counted candidates | 7.555 s | **7.241 s** | 7.552 s | 0.858–0.979 |
| Quantized 192³, snapshot only | 5.355 s | 5.437 s | 7.231 s | 0.721–0.782 |

Each row uses 12 measured calls per arm in six counterbalanced blocks
on one core. The driver checks the interval count on every call.
Separate runs confirmed the full barcodes and interval locations on the
installed source. Continuous managed allocation dropped from 2.68 to
1.93 GB per call. The median peak process RSS was 2.32 GiB before,
2.30 GiB afterward, and 0.95 GiB in FlashCubical. The paired peak RSS
interval versus the previous Julia version was 0.979–1.003. On the
quantized fixture the corresponding medians were 1.71, 1.73, and
0.95 GiB, with a paired Julia-to-previous interval of 0.985–1.071.
[Memory samples and settings](docs/maintenance/2026-11-26-cubical-results.jsonl#L792)

On Gaussian 96³, the medians were 763 ms before, 651 ms after, and 784 ms
for FlashCubical. The paired 95% interval for Julia over FlashCubical was
0.702–0.987. The 321,629 intervals matched, and both Julia versions
returned the same order and cell locations. The final source passed
the full TDARipserer suite on Julia 1.12.5 and the fast backend suite on
1.10.10. [Gaussian samples](docs/maintenance/2026-11-26-cubical-results.jsonl#L831) ·
[Correctness and test coverage](docs/maintenance/2026-11-26-cubical-results.jsonl#L788)

#### Reusing the ranked cubical workspace

On continuous volumes with at least 2²² vertices, H₁ reuses the square
slots of the private ranked cubemap for reduced row ranks. The square's
grade is recovered as the maximum of two opposite edges. On one worker,
links fit in the high byte and the four counting sorts share a positions
array. Two workers keep links separate during parallel assembly. The
returned filtration still holds the original ranked vertex snapshot.

| Continuous 192³, one pinned core | Time | Peak process RSS | Julia allocation per call |
|---|---:|---:|---:|
| Previous Julia | 6.61 s | 2.29 GiB | 1.93 GB |
| Reused workspace Julia | **6.71 s** | **1.76 GiB** | **1.67 GB** |
| FlashCubical 0.1.0 | 7.64 s | 0.95 GiB | |

The paired 95% interval for optimized Julia over previous Julia was
0.956–1.138 for wall time and 0.756–0.833 for peak RSS. The wall-time
interval over FlashCubical was 0.851–0.969. All six blocks checked interval
counts after a cold call, a warm-up call, and a reported call. The memory
samples include startup and runtime allocation. Median RSS growth above
the loaded-input measurement was about 0.86 GiB for both optimized Julia
and FlashCubical. Separate checks matched all 2,589,163 barcode intervals
and preserved the order and cell locations between the two Julia versions.
[FlashCubical](https://arxiv.org/abs/2606.04801)

In the phase probe, managed H₁ allocation dropped from 1,014 MB to 789 MB.
On the held-out 145 × 171 × 179 Gaussian volume with threshold 0.5 and cutoff
0.025, allocation fell from 842 MB to 684 MB on one worker. Both new routes
matched all 1,338,899 intervals and cell locations, including the two-worker
run. The Bonsai 128³ byte-encoded control also matched exact locations.
The package suite passed on Julia 1.12.5 and the fast backends passed on
1.10.10. [Samples and hashes](docs/maintenance/2026-11-27-cubical-reused-workspace-results.jsonl) ·
[Reproduction commands](benchmarks/performance/README.md#cubical-optimization-follow-up)

#### Caching the first 3D cubical call

On Julia 1.9 and later, TDARipserer precompiles Float32 and Float64 3D
cubical persistence through H₂. A 21³ grid exercises the continuous,
losslessly byte-encoded, and ranked kernels, including both workspace
strategies used by the ranked path.

| Float64 volume | Implementation | First call | Whole process | Peak RSS |
|---|---|---:|---:|---:|
| Gaussian 96³ | Previous Julia | 16.50 s | 17.97 s | 1,010 MiB |
| | Julia with the workload | **0.81 s** | **2.60 s** | **601 MiB** |
| | FlashCubical 0.1.0 | 0.78 s | 0.88 s | 159 MiB |
| Uniform 192³ | Previous Julia | 22.34 s | 23.96 s | 1,721 MiB |
| | Julia with the workload | **6.88 s** | **8.63 s** | **1,495 MiB** |
| | FlashCubical 0.1.0 | 7.37 s | 7.46 s | 960 MiB |

Each cell is the median of six fresh processes on one pinned core, using
all six execution orders. The first call includes residual compilation
and the whole-process measurement also includes startup, import and
input loading. On 192³ the first call was faster than FlashCubical in
five blocks, with paired time ratios of 0.807–1.008 across the six.
Separate checks matched every barcode interval against FlashCubical and
verified the ordered cell locations between the two Julia versions.
Generating the workload's native cache once took 54 s on this machine.
The package's native cache grew from 3.1 to 40.9 MiB.

With the Julia process already warm, the median on 192³ changed from
6.01 s to 5.73 s, and the median on 96³ changed from 0.64 s to 0.68 s.
The observed ranges overlapped on both fixtures, with eight measured
calls per version and fixture.

The indexed Rips experiment on the first 5,000 torus points reduced its
first call from 7.09 s to 17 ms. The same experiment increased warm
runtime per call by 31% and 34% on the two cores tested, with 64 calls
per measured batch. The installed workload covers cubical persistence.
With that workload, the median warm Rips time per call changed from
12.22 ms to 12.34 ms across eight measured batches per version.
[Samples and hashes](docs/maintenance/2026-11-27-precompile-cold-results.jsonl) ·
[Reproduction commands](benchmarks/performance/README.md#measuring-the-first-cubical-call)

#### Bucketed continuous vertex grades

The ranked 3D backend partitions vertices into monotone grade buckets and
reuses one sorting buffer. Comparisons of original grades resolve every
packed-key collision. The global sort handles extreme ranges and heavily
skewed buckets.

| Float64 volume | Rank preparation before | Rank preparation after | Julia allocation before | Julia allocation after |
|---|---:|---:|---:|---:|
| Gaussian 96³ | 52.7 ms | 37.6 ms | 28.3 MB | 18.7 MB |
| Uniform 192³ | 401.2 ms | 278.4 ms | 226.5 MB | 143.7 MB |
| Gaussian 145 × 171 × 179 | 268.7 ms | 208.2 ms | 142.0 MB | 93.5 MB |

There were six warm batches per version on one physical core. Each
192³ batch timed four calls and each 96³ batch timed 24 calls. Every
batch verified reconstruction from the ranks. Separate checks matched
all interval endpoints and ordered cell locations on both cubes, the
anisotropic Gaussian volume with a threshold and cutoff on two threads,
and the byte-encoded Bonsai 128³ control.

The 192³ first-call medians were 7.11 s before, 7.22 s after, and 7.71 s
for FlashCubical 0.1.0 across six fresh processes per arm. End-to-end
runtime and peak RSS remained close to the previous Julia version on
this fixture. The backend tests passed on Julia 1.10.10.
[Individual batches, process timings, and hashes](docs/maintenance/2026-11-27-cubical-rank-buckets-results.jsonl)

#### Wider cubical pivot tree

The H₁ reducer uses a fifth summary level when the square ranks exceed the
four-level capacity. Smaller trees keep their existing storage and tail
encoding. The ranked volume backend reuses the sorted square list if the
ranks outgrow the packed grade words.

| Uniform Float64 208³ | First call | Whole process | Peak RSS |
|---|---:|---:|---:|
| Previous Julia | 27.95 s | 29.67 s | 2.86 GiB |
| Julia with the wider tree and grade buckets | **8.91 s** | **10.63 s** | **1.83 GiB** |
| FlashCubical 0.1.0 | 9.21 s | 9.31 s | 1.20 GiB |

Medians use six fresh processes per implementation, one pinned core,
and all six execution orders. The Julia first call was faster than
FlashCubical in five blocks. The paired Julia to FlashCubical first-call
ratios ranged from 0.903 to 1.020. Separate checks matched all 3,293,780
intervals against FlashCubical and the previous Julia version. The
one-thread and two-thread Julia runs preserved all ordered birth and death
cell locations. On the warmed 192³ control, medians were 6.83 s with the
four-level implementation and 6.93 s with the wider implementation, with
overlapping observed ranges. Fast backend tests passed on Julia 1.12.5
and 1.10.10.
[Individual trials, hashes, and test coverage](docs/maintenance/2026-11-27-cubical-wide-tree-results.jsonl) ·
[Reproduction commands](benchmarks/performance/README.md#measuring-the-first-cubical-call)

#### Shared cubical links and package startup

The ranked solver reserves six bits for cofacet directions and uses the
remaining 26 bits for grades and row ranks. This lets the 208³ and 256³
cases reuse the private cubemap on one thread. Packing alone saved
71.4 MB of managed allocation at 208³ and lowered median peak RSS by
57 MiB in a separate six-block comparison.

TDAPersistenceDiagrams loads its ScientificTypes methods through a
package extension on Julia 1.9 and later. Four independent imports per
version put the median import at 0.66 s before and 0.27 s after. Both
import orders produced the same types on Julia 1.12.5. Julia 1.6.7
preserved the scientific-type methods through the legacy dependency.
[Julia package extensions](https://pkgdocs.julialang.org/v1/creating-packages/#Transition-from-normal-dependency-to-extension)

| Uniform Float64 volume | Implementation | First call | Whole process | Peak RSS |
|---|---|---:|---:|---:|
| 208³ | Previous Julia | 9.20 s | 10.92 s | 1.84 GiB |
| 208³ | Julia with both changes | **9.01 s** | **10.37 s** | **1.66 GiB** |
| 208³ | FlashCubical 0.1.0 | 9.80 s | 9.91 s | 1.20 GiB |
| 256³ | Previous Julia | 19.31 s | 21.29 s | 3.10 GiB |
| 256³ | Julia with both changes | **18.26 s** | **19.66 s** | **2.86 GiB** |
| 256³ | FlashCubical 0.1.0 | 20.12 s | 20.23 s | 2.20 GiB |

Each row is the median of six fresh processes on a pinned core. The
256³ Julia process finished ahead of FlashCubical in five of six
blocks, with paired process time ratios of 0.936–1.180. Julia's launch
and package load account for the remaining time gap on 208³.
Separate checks matched all 6,145,975 intervals at 256³ and preserved
every ordered Julia birth and death cell location. The full
TDAPersistenceDiagrams suite and the fast TDARipserer backends passed
on Julia 1.12.5. The fast backends also passed on Julia 1.10.10.
[Samples and hashes](docs/maintenance/2026-11-27-cubical-memory-and-startup-results.jsonl) ·
[Reproduction commands](benchmarks/performance/README.md#measuring-the-first-cubical-call)

#### Reusing cubemap slots for ordered squares

After the two forest sweeps, a large ranked reduction on one thread uses
the vertex and top-cell slots of its working cubemap for ordered square
IDs. The dual mask is scanned by word in descending cell-ID order to
preserve ties. Apparent-pair projection walks the shared slots line by
line.

| Uniform Float64 volume | Implementation | First call | Whole process | Peak RSS |
|---|---|---:|---:|---:|
| 208³ | Previous Julia | 9.01 s | 10.36 s | 1.66 GiB |
| 208³ | Julia with shared square IDs | 9.08 s | 10.38 s | **1.62 GiB** |
| 208³ | FlashCubical 0.1.0 | 9.79 s | 9.90 s | 1.20 GiB |
| 256³ | Previous Julia | 17.81 s | 19.14 s | 2.83 GiB |
| 256³ | Julia with shared square IDs | 17.81 s | 19.18 s | **2.75 GiB** |
| 256³ | FlashCubical 0.1.0 | 19.54 s | 19.64 s | 2.20 GiB |

Six counterbalanced fresh-process blocks on one pinned core per fixture
produced these medians. On 256³, the Julia process finished ahead of FlashCubical
in all six blocks. The paired whole-process time ratios were 0.962–0.989.
Median managed allocation in Julia dropped by 133.3 MB and median peak
RSS by 89 MiB on that fixture. Each block reduced peak RSS relative to
the previous Julia version.

Complete barcode and ordered cell-location checks passed on both cubes,
on Bonsai 128³, and on the 145 × 171 × 179 volume at threshold 0.5 and
cutoff 0.025. The 208³ check also passed with two threads. The fast
backends passed on Julia 1.10.10 and 1.12.5.
[Individual trials and exact checks](docs/maintenance/2026-11-27-cubical-shared-rows-results.jsonl) ·
[Reproduction commands](benchmarks/performance/README.md#measuring-the-first-cubical-call)

#### Compact pivots and deferred interval records

Large ranked volumes allocate pivot slots only for rows that survive
apparent-pair projection. The 256³ test uses 15,902,226 slots for
33,357,825 candidate square rows. The forests store cell IDs and grade
ranks until the middle-dimensional reduction finishes. At zero cutoff,
H₁ also defers interval construction and keeps only the cell IDs.

| Volume | Previous Julia, process and RSS | Compact Julia, process and RSS | FlashCubical 0.1.0, process and RSS |
|---|---:|---:|---:|
| Uniform 208³ | 9.82 s, 1.62 GiB | 9.53 s, 1.51 GiB | 9.27 s, 1.20 GiB |
| Uniform 256³ | 18.42 s, 2.72 GiB | **17.42 s**, 2.43 GiB | 18.69 s, 2.20 GiB |
| Bonsai 128³ | 1.65 s, 0.54 GiB | 1.65 s, 0.54 GiB | 0.52 s, 0.26 GiB |

Each row uses all six execution orders on one pinned physical core. On
256³, the optimized Julia process finished ahead of both comparison arms
in every block. Its peak RSS ranged from 2.11 to 2.43 GiB, with about
3.71 GB total managed allocation in every call. On 208³, the optimized
first call took 8.28 s against 9.18 s for FlashCubical. The complete
barcodes matched for all three volumes, and both Julia versions returned
the same ordered cell locations for all 9,487,977 intervals.
[Timing samples and exact checks](docs/maintenance/2026-11-27-cubical-compact-validation-results.jsonl) ·
[Reproduction commands](benchmarks/performance/README.md#compact-cubical-validation)

The compact tree on 256³ fits in four levels, so reduction can encode up
to eight nearby rows in each tail entry. Six new blocks compared byte
masks to individual row IDs on the compact tree. Median total Julia
allocations fell from 3.71 to 3.49 GB. The median process time was 17.88 s
with masks, 17.84 s with individual rows and 19.18 s in FlashCubical. The
corresponding peak RSS medians were 2.12, 2.13 and 2.20 GiB. Across the
six mask runs, peak RSS ranged from 2.12 to 2.43 GiB. On 208³, the full
process medians for the three arms were 9.19, 9.26 and 9.18 s, respectively.
The full barcodes and ordered Julia cell locations matched on both volumes.
The fast backend tests passed on Julia 1.10.10 and 1.12.5.
[Tail measurements and output checks](docs/maintenance/2026-11-27-cubical-compact-validation-results.jsonl)

#### Sort ranked pairs before constructing intervals

At zero cutoff, H₁ now keeps cell IDs and original grade ranks. These
records let the reduction release the working cubemap before constructing
the located intervals. All three ranked dimensions sort scalar durations
and construct the intervals directly in output order.

| Float64 volume | Previous Julia, process and RSS | Sorted pairs, process and RSS | FlashCubical 0.1.0, process and RSS |
|---|---:|---:|---:|
| Uniform 208³ | 8.94 s, 1.51 GiB | **8.61 s**, 1.34 GiB | 8.98 s, 1.20 GiB |
| Uniform 256³ | 17.76 s, 2.13 GiB | **17.30 s**, 2.14 GiB | 19.78 s, 2.20 GiB |

The medians use all six fresh-process execution orders after building
both Julia package caches. At 208³ the median RSS fell by 175 MiB. A
separate run sorting just H₁ lowered median RSS by 82 MiB and took
9.04 s against 8.89 s for the previous Julia backend. Sorting the forest
records as well lowered the whole-process median in the next trial.
The complete barcodes and ordered Julia cell locations matched on both
cubes, and the two-worker anisotropic tests matched on Float32 at zero
cutoff and Float64 at cutoff 0.025.
The fast backend tests passed on Julia 1.10.10 and 1.12.5.
[Timing samples and exact checks](docs/maintenance/2026-11-27-cubical-sorted-pairs-results.jsonl) ·
[Reproduction commands](benchmarks/performance/README.md#sort-ranked-pairs-before-constructing-intervals)

#### Compact square ranks on byte-valued volumes

The packed H₁ backend now gives each eligible square one Int32 rank
slot. A bitset and a prefix count map cubemap positions into those
slots. The square order stays the same. The packed projection also
reserves pivot capacity from the number of columns. The primal and
dual forests test each axis directly and preserve the same local
pairing order and tie rules.

On Bonsai, the rank-preparation probe ordered 4,145,153 squares.
Projection retained 706,978 pivots for 456,851 columns. Measured
allocation in rank preparation fell from 49.74 MB to 34.72 MB
in the isolated bitset experiment. In the complete first call,
managed allocation fell from 190.28 MB to 171.11 MB.

| Volume | Previous first call and peak RSS | Compact first call and peak RSS | FlashCubical first call and peak RSS |
|---|---:|---:|---:|
| Bonsai 128³ | 0.529 s, 549 MiB | 0.517 s, 536 MiB | 0.424 s, 271 MiB |
| Quantized 160³ | 2.885 s, 919 MiB | 2.927 s, 891 MiB | 3.533 s, 573 MiB |
| Uniform 208³ | 7.628 s, 1,423 MiB | 7.611 s, 1,422 MiB | 8.906 s, 1,226 MiB |

These medians use six fresh-process blocks pinned to one core with
the Julia package caches already built. They compare `10d26c0` with
`9a1fb8d`. The 160³ control takes
42 ms longer than the previous Julia revision and saves
28 MiB of peak RSS. Its whole process took 4.140 s compared with
3.621 s in FlashCubical. On uniform 208³ the complete processes took
8.831 s and 9.000 s, respectively. On Bonsai the Julia import
took about 0.81 s and the whole process took 1.692 s versus
0.510 s in FlashCubical.

The first implementation also used the compact rank table with two
Julia workers. On warmed Bonsai it added about 5% to the call time.
Revision `eeadb56` uses direct rank indexing when row assembly runs
in parallel and retains the compact table for serial execution.
With CPUs 12 and 14 available to every process, the new six-block
Bonsai medians were 340 ms before, 341 ms after, and 413 ms for
FlashCubical. Julia was faster than FlashCubical in all six blocks.
The 48,222 intervals and the ordered Julia cell locations matched
with both thread counts.

In the one-core rerun with `eeadb56`, the Bonsai first call fell
from 0.544 s to 0.523 s and peak RSS fell from 546 MiB to 537 MiB.
FlashCubical took 0.436 s for the first call and 0.525 s for the
process compared with Julia's 1.714 s process. On the quantized
160³ volume the first-call medians were 2.964 s before, 2.980 s
after, and 3.600 s in FlashCubical. The Julia peak fell from 919 to
909 MiB. The paired time interval for the two Julia revisions
included equality. Exact checks on all four volumes covered
10,973,195 intervals. The fast backend tests passed on Julia
1.10.10 and 1.12.5.

[Timing, memory and exact output checks](docs/maintenance/2026-11-27-cubical-sparse-ranks-results.jsonl) ·
[Reproduction commands](benchmarks/performance/README.md#compact-square-ranks-on-byte-valued-volumes) ·
[FlashCubical paper](https://arxiv.org/html/2606.04801v1)

#### Smaller native cache and exact ranks for smaller volumes

The cubical entry point resolves generic fallbacks when selected.
The precompile workload exercises the public byte and ranked volume
paths and the overload that takes an existing `Cubical`. The latter
also keeps the H₀ path available on the first call. All eligible
Float32 and Float64 volume arrays can use exact grade ranks for
H₀–H₁ or H₀–H₂, including shapes that previously fell below the
524,288-vertex limit.

The native image fell from 43.69 MiB to 36.48 MiB. A leaf-only
prototype produced a 16.23 MiB image, with a 7.43 s first call on
Bonsai in the diagnostic run. The selected workload caches the
public wrappers and their reduction kernels.
[Julia package images](https://docs.julialang.org/en/v1.12/devdocs/pkgimg/) ·
[PrecompileTools workloads](https://julialang.github.io/PrecompileTools.jl/stable/explanations/)

| Float64 input | Previous process | Optimized process | FlashCubical process | Previous Julia first call | Optimized Julia first call | FlashCubical first call |
|---|---:|---:|---:|---:|---:|---:|
| Bonsai 128³ | 1.672 s | 1.511 s | 0.506 s | 514 ms | 419 ms | 421 ms |
| Normalized Bonsai 64³ | 1.343 s | 1.167 s | 0.138 s | 178 ms | 74 ms | 55 ms |
| Uniform 46³ | 1.220 s | 1.134 s | 0.132 s | 64 ms | 40 ms | 50 ms |
| Uniform 208³ | 8.750 s | 8.764 s | 9.001 s | 7.532 s | 7.593 s | 8.908 s |

The first-call and process comparisons each use six fresh-worker
blocks with caches built and workers pinned to one physical core.
On Bonsai 128³ the median Julia import fell from 804 to 727 ms.
The paired first-call interval against FlashCubical included
equality. The FlashCubical process retained its lead on both Bonsai
volumes. On 208³ Julia's whole process was faster than FlashCubical
in five of six blocks. The paired 95% interval for their time ratio
was 0.947–1.047.

For repeated 46³ calls, the eight-call batches averaged 100 ms per
call in the previous Julia version, 65 ms after the change, and
48 ms in FlashCubical, reported by the median across blocks. The
shortest measured batch lasted 375 ms. The complete barcodes
and ordered Julia locations matched on six inputs, including a
Float32 control and the 256³ volume, for 9,855,709 intervals.
The fast backend tests passed on Julia 1.10.10 and 1.12.5.

[Process timings, output checks and cache sizes](docs/maintenance/2026-11-27-cubical-startup-and-rank-dispatch-results.jsonl) ·
[Reproduction commands](benchmarks/performance/README.md#smaller-native-cache-and-rank-dispatch)

#### Reusing workspace on smaller ranked volumes

Ranked cubical volumes with at least 8,192 vertices can reuse their
cubemap workspace. In serial, ordered square IDs occupy vertex and
top-cell slots after the forest sweeps. Cofacet links share the
unused high bits of grade words. The reducer then uses square-grade
slots for ranks. The forest and middle-dimensional reducers store
compact pair records and build located intervals afterward.

For data exactly on the normalized byte grid, a 256-entry table
records the grades present and assigns their ranks directly. The
stored levels reproduce the original Float32 or Float64 grades.

| Float64 input | Previous Julia per call | Reuse per call | FlashCubical per call | Previous Julia allocation | Reuse allocation |
|---|---:|---:|---:|---:|---:|
| Uniform 46³ | 62.2 ms | 49.5 ms | 46.3 ms | 23.65 MB | 18.84 MB |
| Normalized Bonsai 64³ | 92.5 ms | 72.4 ms | 53.7 ms | 38.63 MB | 21.62 MB |
| Uniform 128³ | 1.470 s | 1.372 s | 1.761 s | 527.87 MB | 420.57 MB |

The serial measurements compare `4e10448` with `a070b49`.
Every block uses the same volume in fresh workers on one core.
The 46³ and 64³ batches contain eight measured calls each. The
128³ batches contain two. The shortest measured batch took
365 ms. The 46³ median garbage-collection time
per call fell from 34.9 to 22.0 ms. The blockwise time interval
against the previous Julia revision included equality because of
one slower block. In a phase probe, H₁ workspace allocation fell
from 12.21 to 5.92 MB.

Julia finished first in all six 128³ blocks against FlashCubical.
Its median peak process RSS fell from 837 to 741 MiB, with
FlashCubical at 321 MiB. The cold Bonsai 128³ control took 1.543 s
before and 1.551 s after in Julia, with 0.511 s in FlashCubical.

Revision `f2292e7` also reuses the rank workspace when the
forests run in parallel. Parallel sorts have independent counters.
CPUs 12 and 14 were available to all processes in the six-block
parallel run, and each worker made two measured calls after warmup.

| Uniform input | Previous Julia per call | Reuse per call | FlashCubical per call | Previous Julia peak RSS | Reuse peak RSS |
|---|---:|---:|---:|---:|---:|
| 96³, Float32 samples stored as Float64 | 0.460 s | 0.416 s | 0.629 s | 679 MiB | 605 MiB |
| 128³, Float64 | 1.350 s | 1.192 s | 1.795 s | 1,065 MiB | 876 MiB |

The optimized Julia calls finished ahead of both reference arms in
all 12 parallel blocks. The 128³ process including warmups and import
took 6.099 s in Julia and 7.276 s in FlashCubical. At 96³,
the FlashCubical process took 2.616 s compared with 2.903 s in
Julia. The serial verification covered 10,619,089 intervals with exact
barcodes and ordered Julia locations. Both parallel inputs matched
their serial signatures. The fast backend suites passed on Julia
1.10.10 and 1.12.5.

[Timing, memory and exact output checks](docs/maintenance/2026-11-28-cubical-workspace-reuse-results.jsonl) ·
[Reproduction commands](benchmarks/performance/README.md#reusing-workspace-on-smaller-ranked-volumes)

#### Reusing the packed cubemap between calls

Ranked computations with at least 8,192 vertices and at most 2²¹ cubemap cells
can reuse a temporary `UInt32` cubemap across calls of the same shape. The
process retains one buffer of up to 8 MiB. A task removes the buffer from the
slot while it is in use and overwrites every grade before reduction. Returned
filtrations own their rank maps separately.

| Float64 input | `f2292e7` per call | Reused cubemap per call | FlashCubical per call | Previous Julia allocation | Reused cubemap allocation |
|---|---:|---:|---:|---:|---:|
| Uniform 46³ | 64.2 ms | 51.8 ms | 50.0 ms | 18.84 MB | 15.83 MB |
| Normalized Bonsai 64³ | 77.5 ms | **52.1 ms** | 56.5 ms | 21.62 MB | 13.42 MB |
| Uniform 128³ | 1.448 s | **1.448 s** | 1.858 s | 420.57 MB | 420.57 MB |

Every comparison ran on one core in six fresh processes per arm, one block
per execution order. The shortest timed batch took 394 ms. Julia finished
first in all six Bonsai 64³ blocks. The paired bootstrap 95% interval for the
Julia-to-FlashCubical time ratio was 0.916 to 0.943. Per-call Julia GC time
on that input fell from 34.8 to 10.9 ms. Peak RSS was 459 MiB for Julia and
72 MiB for FlashCubical. On uniform 46³, FlashCubical finished first in all
six blocks. On uniform 128³, which exceeds the buffer cap, the paired
bootstrap 95% interval between the two Julia revisions was 0.983 to 1.014.

The two Julia revisions matched FlashCubical on all 809,149 intervals from
the three fixtures and yielded identical ordered birth and death cell locations.
All 42 fast backend test sets passed on Julia 1.12.5 and 1.10.10, including
sequential and concurrent calls on different inputs of the same shape.

[Timing, allocations, RSS and output verification](docs/maintenance/2026-11-28-cubical-packed-scratch-results.jsonl) ·
[Reproduction commands](benchmarks/performance/README.md#reusing-the-packed-cubemap-between-calls)

#### Reusing temporary cubical pivots and supports

Ranked reductions can borrow the temporary pivot and support vectors from
a single slot. Taking them removes them from the slot until reduction
finishes. The workspace is eligible on ranked inputs with at most 524,288
row candidates. The slot retains vectors whose live entries account for
at most 1.5 MiB. Julia can reserve additional vector capacity. The returned
intervals and their filtrations have independent storage.

| Float64 volume | Previous Julia | Reused vectors | FlashCubical 0.1.0 | Managed allocation before / after |
|---|---:|---:|---:|---:|
| Uniform 46³ | 54.8 ms | **47.8 ms** | 65.6 ms | 15.83 / 13.87 MB |
| Normalized Bonsai 64³ | 72.8 ms | 71.8 ms | 81.6 ms | 13.42 / 11.31 MB |

The 46³ comparison used 16 timed calls per worker. The shortest measured
batch took 759 ms. Julia finished first in all six paired blocks against
both reference arms, with a Julia-to-previous 95% ratio interval of
0.845–0.916. The median peak RSS on 46³ increased from 438 to 448 MiB.
FlashCubical used 56 MiB. The paired interval between Julia revisions
included 1 for Bonsai. Exact checks covered 809,149 intervals on 46³,
normalized Bonsai 64³, and uniform 128³. All barcodes matched FlashCubical,
and the ordered locations matched between Julia versions. The test suite
exercises concurrent calls with different shapes and numeric types.

[Raw timings and exact checks](docs/maintenance/2026-11-29-cubical-projection-workspace-results.jsonl) ·
[Reproduction commands](benchmarks/performance/README.md#reusing-temporary-cubical-pivots-and-supports)

#### Deferred cubemap for 2D lower-star persistence

`ripserer(Cubical, image; alg=:cubical_union_find)` on eligible matrices
computes each required square grade directly from its four vertices. It
stores a snapshot of the input for the returned filtration and expands
the cubemap on first access. The returned diagrams still contain ordered
birth and death cells.

| 2D Float64 image | Previous Julia | Deferred map | FlashCubical 0.1.0 |
|---|---:|---:|---:|
| Lena 1,024² | 48.94 ms | **37.24 ms** | 55.23 ms |
| Enlarged Lena 2,048² | 188.50 ms | **132.34 ms** | 210.74 ms |
| Uniform 1,024² | 124.81 ms | 117.09 ms | **97.54 ms** |

The six resident-worker blocks at Lena 2,048² had batches of at least
763 ms. All 40,615 endpoints agreed with FlashCubical. The two Julia
revisions also agreed on the ordered locations. Julia's managed allocation
per call fell from 214.48 to 113.88 MB, and the median cumulative worker
RSS fell from 1,107 to 833 MiB. The timer covers calls from the resident
image to barcodes with locations. Cubemap access and verification are
outside the timer. A separate Bonsai 128³ control matched all 48,222
ordered intervals and locations, with a paired time ratio interval of
0.928–1.053.

On uniform 1,024², an instrumented run spent 27.3 ms in lower-star
preparation and 17.9 ms in building and ordering diagrams, compared with
5.4 ms in event sorting. The shortest batch of summed stages took 703 ms.
[Timings, exact checks, and controls](docs/maintenance/2026-11-29-cubical-deferred-image-results.jsonl) ·
[Reproduction protocol](benchmarks/performance/README.md#deferred-2d-cubemap)

#### Parallel lower stars and compact 2D interval records

The deferred-image path vectorizes the mask comparisons across interior
rows and writes the lower-star projection in two strips on large inputs.
Each square's latest vertex writes its parent and grade. On large floating
images with uncompressed grades, the sweeps keep typed cell pairs and
sort the durations before constructing the located intervals.

| Public 2D path, two performance cores | Previous Julia | Both changes | FlashCubical 0.1.0 |
|---|---:|---:|---:|
| Uniform 1,024² | 101.72 ms | **89.76 ms** | 101.71 ms |
| Enlarged Lena 2,048² | 117.86 ms | **102.68 ms** | 203.71 ms |

Julia finished first in all six blocks on both inputs, with shortest
batches of 668 and 531 ms. The Julia-to-FlashCubical paired intervals
were 0.839–0.893 and 0.428–0.526. Verification matched all 366,529 interval
endpoints against FlashCubical and preserved the ordered Julia locations.
A second series on two efficiency cores confirmed both comparisons.
With one Julia worker on CPU 2, the uniform image took 100.15 ms in the
baseline and 82.67 ms after both changes, against 90.29 ms in FlashCubical.
The combined revision finished first in all six blocks in that repeat.
On the uniform image, managed allocations fell from 90.85 to 80.58 MB per
call and the cumulative worker peak RSS rose from 740 to 810 MiB on the
two performance cores. The
51 fast backend test sets passed on Julia 1.12.5. [Component and integrated measurements](docs/maintenance/2026-11-29-cubical-strips-and-records-results.jsonl) ·
[Reproduction protocol](benchmarks/performance/README.md#parallel-2d-preparation-and-compact-intervals)

#### Bounded work buffers for deferred cubical images

The deferred-image sweeps share one idle slot for provisional parents,
square grades, and masks. An eligible call takes exclusive ownership until
the sweeps finish. The slot retains at most 72 MiB and matches the element
type and vector lengths on reuse. The returned filtration and cell records
contain their own data.

| Public 2D path | Previous Julia | Reused buffers | FlashCubical 0.1.0 | Julia managed allocation before / after |
|---|---:|---:|---:|---:|
| Enlarged Lena 2,048², two cores available | 87.84 ms | **79.16 ms** | 187.97 ms | 112.79 / 41.46 MB |
| Uniform 1,024², two cores available | 103.74 ms | **99.86 ms** | 113.18 ms | 80.58 / 62.74 MB |
| Uniform 1,024², one core | 91.15 ms | **81.86 ms** | 93.06 ms | 80.58 / 62.74 MB |

The shortest batch took 508 ms. All endpoint multisets matched
FlashCubical on the two images, and the two Julia versions had identical
ordered birth and death locations. The cumulative peak of the Lena Julia
worker fell from 1,084 to 775 MiB and the two-core uniform peak fell from
799 to 734 MiB. On one core the uniform peak was effectively unchanged.
The alternative that recomputes square grades also reduced allocation.
The combined experiment in the archive measures its time and memory
trade-off separately. [Samples and concurrency checks](docs/maintenance/2026-11-29-cubical-image-scratch-results.jsonl) ·
[Reproduction protocol](benchmarks/performance/README.md#bounded-cubical-image-scratch)

#### Short-support reductions in 3D volumes

A prototype reduces a column of up to two ranks directly until it needs
the pivot tree. The first Bonsai 128³ series went from 404.6 to 387.3 ms
and all six paired blocks finished sooner. The final resident repeat
measured 430.9 and 429.4 ms with a paired interval of 0.908–1.037.
FlashCubical took 498.5 ms. On uniform 128³, Julia measured 1.547 and
1.540 s, compared with 2.021 s in FlashCubical. The Julia time ratio
interval was 0.895–1.078. These final runs matched 811,949 interval
endpoints, plus their ordered locations between the Julia revisions.
[Prototype samples and validation](docs/maintenance/2026-11-29-cubical-short-support-results.jsonl)

### Alpha complex follow-up

For Float64 clouds in 2D and 3D, `Alpha` computes triangle and tetrahedron
circumcenters with fixed-size formulas in coordinates relative to the first
vertex. The pivoted solve handles poorly conditioned simplices. Grade
propagation uses the existing simplex IDs, and computing the default cutoff
can stop searching a candidate center when a single distance rules it out.

| Workload | Previous Julia | Optimized Julia | GUDHI 3.13.0 |
|---|---:|---:|---:|
| Dragon, 500 points, H₀–H₂ | 17.71 ms | **9.70 ms** | 12.87 ms |
| Dragon, 2,000 points, H₀–H₂ | 76.99 ms | **44.78 ms** | 64.74 ms |
| Annulus, 2,000 points, H₀–H₁ | 8.84 ms | **6.68 ms** | 9.90 ms |
| Uniform 3D cloud, 4,096 points, H₀–H₂ | 194.51 ms | **113.33 ms** | 138.50 ms |

Each arm used seven warmed calls with one core and an infinite cutoff. The
timer includes triangulation, grade propagation, and persistence from the
same in-memory coordinates. All four interval multisets matched GUDHI in
dimensions, multiplicities, and essential classes after conversion to
diameters. The largest absolute endpoint difference was 1.6 × 10⁻¹².
On Dragon 2,000, filtration construction fell from 62.37 ms to 30.42 ms
and Julia-managed allocation for the whole call fell from 115 MB to 16 MB.
[Raw timings and parity checks](docs/maintenance/2026-11-26-alpha-results.jsonl) · [Benchmark commands](benchmarks/performance/README.md#alpha-complex-follow-up) · [GUDHI alpha documentation](https://gudhi.inria.fr/python/latest/delaunay_complex_ref.html)

A separate check used a regular grid with coordinates spaced by 0.25. On the
5×5×5 grid, both Julia versions reported 29 essential H₂ classes where
GUDHI in exact mode reported zero. The optimized path reduced the number
of positive intervals shorter than 10⁻¹² from 119 to 15 on that grid.
Qhull returned 29 coplanar tetrahedra that `Alpha` discarded. In a probe,
reinserting them with the maximum grade of their faces removed all 29
essential classes and preserved the 64 finite H₂ intervals above the
roundoff threshold. Shuffled and translated grids showed that reinsertion
alone could leave incorrect intervals.
[Grid validation](docs/maintenance/2026-11-26-alpha-results.jsonl#L14)

#### Degenerate 3D alpha complexes

When the floating-point test is inconclusive, `Alpha` uses exact dyadic
predicates to distinguish thin tetrahedra from planar, cocircular ones. It
shares the grade across the triangular faces of each planar group and
checks the corresponding edge grades against Delaunay neighbors. The common
integer path uses `Int128` for the exact comparisons. If Qhull omits distinct
sites, a second attempt scales the lifted coordinates before triangulation.
The thin 5×5×5 grid recovered all 18 previously omitted sites. [Qhull scaling and triangulation options](https://www.qhull.org/html/qh-optq.htm)

| Workload | Previous Julia | Corrected Julia | GUDHI 3.13.0 |
|---|---:|---:|---:|
| Grid 5×5×5 | 2.55 ms with 31 extra essential H₂ classes | 2.59 ms | **1.71 ms safe**, 8.54 ms exact |
| Dragon, 2,000 points | 48.59 ms | **44.15 ms** | 58.65 ms safe |
| Uniform 3D cloud, 4,096 points | 112.47 ms | **112.78 ms** | 134.41 ms safe |

Each arm used seven warmed calls pinned to the same core. Both GUDHI modes
and corrected Julia returned 64 finite H₂ intervals and zero essential H₂
classes on the grid in the comparison above. A sweep of 45 grids, integer
clouds, cospherical clouds, and thin geometries checked H₀–H₂ over F₂ at an
infinite cutoff and two finite cutoffs per case. All 135 interval multisets
matched GUDHI's exact mode after filtering roundoff-length intervals. A
separate check compared the complete, unfiltered Dragon and uniform barcodes.
[Raw results and hashes](docs/maintenance/2026-11-26-alpha-results.jsonl#L19) · [Reproduction commands](benchmarks/performance/README.md#alpha-complex-follow-up)

#### Checked roots for decoding triangle and tetrahedron indices

The decoder estimates the first vertex of a triangle or tetrahedron and
corrects that estimate with exact binomial comparisons. The checked root
path covers Int64 and Int128 indices through the supported fast range.
The generic search handles larger indices. This reduces the work in
Alpha grade propagation and the persistence reduction.

| Complete Alpha H₀–H₂ on one core | Previous Julia | Checked roots | GUDHI 3.13.0 safe |
|---|---:|---:|---:|
| Uniform 3D, 16,384 points | 794.05 ms | **751.36 ms** | 871.95 ms |
| Independent uniform 3D, 32,768 points | 1.782 s | **1.705 s** | 1.962 s |
| Regular grid, 4,096 points | 156.34 ms | **151.82 ms** | |

The 16,384-point and regular-grid cases finished first in all six paired
blocks against the previous Julia. The 32,768-point Julia comparison had
a paired ratio interval of 0.875–1.021. Julia finished first against
GUDHI in all 12 uniform-cloud blocks. The shortest batches took 2.121 s
and 3.260 s on the two uniform clouds. The endpoints of all 268,143
uniform-cloud intervals agreed with GUDHI within 1.03 × 10⁻¹¹. All ordered
endpoints and simplex IDs were exact between the Julia revisions, including
on the grid. The base simplex suite passed 1,240 assertions on Julia 1.10.10 and
1.12.5. [Samples and alternate estimates](docs/maintenance/2026-11-29-alpha-checked-roots-results.jsonl) ·
[Reproduction protocol](benchmarks/performance/README.md#large-alpha-complexes-and-simplex-decoding) ·
[GUDHI AlphaComplex reference](https://gudhi.inria.fr/python/3.13.0/delaunay_complex_ref.html#alpha-complex-reference-manual)

### Exact bottleneck distance follow-up

At a candidate radius, the geometric search only requires matches for
points farther from the diagonal than that radius. It scans feasible
coordinate ranges and reuses buffers for alternating paths. Searching
ordered Float64 bit patterns finds the smallest feasible radius exactly.
Equal counts of essential intervals contribute the maximum difference
between their sorted birth grades.

| Intervals per diagram | Previous Julia | Geometric Julia | GUDHI 3.13.0 exact |
|---:|---:|---:|---:|
| 512 | 734.3 ms | **1.30 ms** | 101.6 ms |
| 1,024 | 7.543 s | **6.35 ms** | 376.8 ms |
| 2,048 | — | **35.6 ms** | 1.417 s |
| 4,096 | — | **186.8 ms** | 6.289 s |

Each comparison starts with the same in-memory diagrams and uses one
core. The smaller Julia rows include ten and eight alternating pairs.
The larger geometric and GUDHI rows use five warm samples per arm.
At 2,048 intervals the previous implementation returned the reference
distance on its cold call before the overall 220 s probe reached its
time limit. At 4,096 intervals the geometric call allocated 788 KB.
The 1,024-interval paired median allocation fell from 935 MB to 198 KB.

Every exact distance matched GUDHI. The independent exhaustive assignment
oracle matched 2,000 small pairs, including ties, subnormal endpoints,
and essential intervals. The full TDAPersistenceDiagrams suite passed on
Julia 1.12.5 and the matching suite passed on 1.10.10.
[Raw samples and exact values](docs/maintenance/2026-11-26-bottleneck-results.jsonl) ·
[Reproduction commands](benchmarks/performance/README.md#exact-bottleneck-distance) ·
[GUDHI bottleneck options](https://gudhi.inria.fr/python/latest/bottleneck_distance_user.html)

#### Complete matchings and ordered one-dimensional sweeps

Geometric bottleneck matching preserves original interval indices, assigns
unmatched intervals to the diagonal, and joins the freed diagonal copies.
When the diagrams share one coordinate and diagonal costs are monotone
along the other, the feasibility search sweeps the sorted intervals from
the largest diagonal costs. This covers the O(3) H₀ diagrams, whose births
are all zero. The paired stage test went from 5.014 s to 5.996 ms with the
same optimum and a complete assignment on every call.

| Complete exact assignment | Calls per arm | Julia | Oineus 0.9.31 |
|---|---:|---:|---:|
| Dyadic diagrams, 2,048 each | 18 | **27.7 ms** | 599 ms |
| Dyadic diagrams, 4,096 each | 18 | **131.7 ms** | 1.886 s |
| O(3) H₀, 8,192 and 12,288 | 12 | **3.73 ms** | 6.644 s |
| Bonsai H₁, 5,871 and 25,117 | 12 | **10.8 ms** | 11.330 s |

Each peer comparison uses six alternating blocks pinned to one physical
core. Oineus uses `delta=0.0` with essential intervals enabled. Every call
returned a complete assignment at the same exact cost. In eight separate
32-call batches of O(3) H₀, the median elapsed time was 116 ms per batch,
or 3.62 ms per assignment. The Bonsai throughput check used eight
12-call batches and measured 10.38 ms per assignment.

On 1,024 dyadic intervals, eight paired Julia trials reduced complete
matching time from 7.242 s to 6.98 ms and managed allocations from
935 MB to 512 KB. Distance-only timings on the 2,048- and 4,096-point
controls were stable. The exhaustive assignment oracle matched the
complete geometric assignments on 5,000 small diagrams and checked
another 10,000 pairs after adding the ordered sweep.
[Raw matching samples and exact checks](docs/maintenance/2026-11-26-bottleneck-results.jsonl#L25) ·
[Reproduction commands](benchmarks/performance/README.md#exact-bottleneck-matching) ·
[Oineus matching options](https://oineus.readthedocs.io/en/stable/topics/diagrams_distances.html)

### Exact Wasserstein matching follow-up · 27 November 2026

TDAPersistenceDiagrams now solves a rectangular assignment by shortest
augmenting paths and matches essential intervals in sorted birth order.
For 4,096 finite intervals per side, the cost matrix is 128 MiB, down from
512 MiB for the previous augmented matrix. With 1,024 and 4,096 finite
intervals, it is 32 MiB. The full matching retains the original interval
indices. [Rectangular assignment algorithms](https://doi.org/10.1109/TAES.2016.140952)

| Diagrams | Metric | Julia 1.12.5 | GUDHI 3.13.0 + POT 0.9.6.post1 |
|---|---|---:|---:|
| Dyadic, 4,096 each | W₁, L∞ | **0.618 s** | 2.494 s |
| Dyadic, 4,096 each | W₂, L₂ | **1.080 s** | 1.907 s |
| Bonsai H₁, sampled to 4,096 each | W₁, L∞ | **0.541 s** | 4.168 s |
| Dyadic, 1,027 × 4,099 with essential intervals, batches of eight | W₁, L∞ | **22.1 ms** | 229.2 ms |
| Dyadic, 1,027 × 4,099 with essential intervals, batches of four | W₂, L₂ | **100.0 ms** | 282.8 ms |

Times are medians of block medians, normalized per call for batches. Each
case uses six alternating blocks with two warmed samples per arm and block,
on one pinned i9-13980HX core. Each call returns a complete assignment, and
the runner checks interval coverage and recomputes its cost. W₁ costs agree
exactly for these inputs. The comparison allows a relative floating-point
tolerance of 5 × 10⁻¹³ for W₂. On the smaller 512-interval control, the old
Julia implementation took 1.69 s for W₁ and 1.82 s for W₂, compared with
3.03 ms and 6.31 ms after the change. The new solver also passed 5,000 small
exhaustive checks and 300 checks against the previous dense Hungarian solver.
[Raw samples, input hashes, and validation results](docs/maintenance/2026-11-27-wasserstein-results.jsonl) ·
[Reproduction commands](benchmarks/performance/README.md#exact-wasserstein-matching) ·
[GUDHI Wasserstein matching](https://gudhi.inria.fr/python/latest/wasserstein_distance_user.html)

On the balanced dyadic control, shortest-path assignment accounts for 93%
to 96% of the measured time in matrix construction and assignment. Pairing
costs less than using both diagonal projections for 9% to 10% of all pairs
in the dyadic control and 12% to 14% in Bonsai. These counts motivate a
sparse exact assignment benchmark. For large diagrams with shared birth
coordinates, a two-row ordered dynamic program is another candidate. On
the O(3) H₀ diagrams with 8,192 and 12,288
intervals, a distance-only prototype took 0.687 s for W₁ and 0.874 s for W₂.
The production matcher hit a 60 s limit before returning its first W₁
assignment on that fixture. The follow-up below measures full assignments
from the ordered solvers.

### Full Wasserstein assignments on O(3) H₀

For W₁ and W₂ on a common axis, convex pair costs admit an ordered optimum
with each diagonal penalty preserved. The dynamic program uses one row of
scores and stores two bits per cell when recovering a matching. For W₁ with
L∞ ground distance on a zero-anchored axis, the diagonal cost is half the
lifetime. When coordinates fit a common binary grid, an exact integer
convex-flow solver reduces time to O((n + m) log(n + m)) and memory to
O(n + m), including the full assignment. [Ordered partial transport](https://openaccess.thecvf.com/content/CVPR2023/html/Bai_Sliced_Optimal_Partial_Transport_CVPR_2023_paper.html)

| Exact full matching, 8,192 × 12,288 intervals | Julia | GUDHI + POT | Speedup |
|---|---:|---:|---:|
| W₁, L∞, convex flow | **4.332 ms** | 8.016 s | 1,850× |
| W₂, L₂, ordered assignment | **0.348 s** | 12.530 s | 36.0× |

Each metric used six alternating blocks pinned to one physical core. For
W₁, Julia's elapsed time includes batches of 64 full matchings and is
divided by 64. Each block includes two reported samples per arm. Every
matching was checked against the original interval coordinates, including
the two essential intervals per side. Both arms received the same stable
partition with essential intervals last to accommodate GUDHI 3.13.0's
indexing. The Julia scale test also checked the original ordering.

The 32-fold O(3) replication returned a complete W₁ assignment for 262,144
and 393,216 intervals in a median of 55.1 ms, with exactly 32 times the
original cost. A shuffled synthetic test with 200,000 distinct intervals
per side returned the known optimum in 90.3 ms per call, measured in
batches of four. Its right endpoints are shifted by 2⁻²² and the dual
potential 1.25 − t stays within the diagonal prices on the entire support.
The flow solver agreed with the exhaustive oracle in 5,000 cases. Another
1,200 ordered cases agreed with the dense Hungarian optimum within floating
point rounding. [Raw samples and verification](docs/maintenance/2026-11-27-wasserstein-ordered-results.jsonl) ·
[Reproduction commands](benchmarks/performance/README.md#ordered-wasserstein-matching-on-o3-h₀)

### Sparse exact Wasserstein on general diagrams

A pair can improve a matching only when it costs less than sending both
endpoints to the diagonal. Bounds on birth, death, and diagonal costs allow
the solver to skip entire boxes of pairs. A sparse shortest augmenting
path solver processes the candidate graph, with a private deletion edge
for each row. A density check selects the compact rectangular solver for
crowded inputs. W₁ can also pair identical integer-coordinate intervals
before building the graph. The triangle inequality and the 1-Lipschitz
distance to the diagonal preserve the optimum.
[Sparse linear assignment](https://doi.org/10.1007/BF02278710)

| Exact full matching | Sparse Julia | Previous compact Julia | GUDHI + POT |
|---|---:|---:|---:|
| Dyadic, 4,096 × 4,096, W₁ with L∞ | **0.120 s** | 0.688 s | 2.960 s |
| Dyadic, 4,096 × 4,096, W₂ with L₂ | **0.366 s** | 1.189 s | 2.197 s |
| Bonsai H₁, sampled to 4,096 × 4,096, W₁ with L∞ | **12.1 ms** | 0.594 s | 4.472 s |

On the full Bonsai H₁ diagrams with 5,871 and 25,117 intervals, Julia
pre-matched 5,345 identical pairs and solved the complete assignment in
**16.7 ms**, against **10.034 s** for GUDHI + POT. Both returned a cost of
58,157. Each Julia sample batched 24 assignments, for about 401 ms of
work. Each direct comparison used six alternating blocks on one pinned
core. Managed allocation per call on the 4,096 × 4,096 dyadic input fell
from 135 MB to 21 MB for W₁ and to 19 MB for W₂.

For 32,768 × 40,960 shuffled intervals from separated synthetic groups,
complete assignments took 29.6 ms for W₁ and 40.3 ms for W₂. GUDHI + POT
verified the optimum by solving each of the 512 independent groups. An
assignment-only probe on the dyadic graphs took 0.121 s and 0.416 s in
Julia, versus 0.467 s and 1.681 s in SciPy's LAPJVsp, with the same finite
edges and one private deletion edge per row. The regression checks cover
8,000 exhaustive sparse graphs, 600 comparisons with dense solvers, and
220 integer-coordinate cancellation cases. [Raw timings and validation](docs/maintenance/2026-11-27-wasserstein-sparse-results.jsonl) ·
[Reproduction commands](benchmarks/performance/README.md#sparse-wasserstein-matching-on-general-diagrams) ·
[SciPy sparse assignment](https://docs.scipy.org/doc/scipy/reference/generated/scipy.sparse.csgraph.min_weight_full_bipartite_matching.html)

### Persistence-weighted Gaussian Gram matrices

The default-weight Gram matrix prepares the finite coordinates and
weights once per diagram. The outer Gaussian also computes each
diagram's squared embedding norm once. Pairwise custom weights use the
existing callable kernel path. All measured Julia matrices had the same
entries as the previous version.

| Ragged Float64 diagrams, outer Gaussian | Previous Julia | Cached Julia | Per-call allocation before / after |
|---|---:|---:|---:|
| 64 with about 96 intervals | 160.73 ms | **66.50 ms** | 98.52 / 0.42 MB |
| 96 with about 192 intervals | 1.245 s | **0.505 s** | 527.12 / 1.45 MB |
| 32 with one 1,536-interval diagram | 370.67 ms | **12.71 ms** | 21.59 / 0.18 MB |

The two-thread large-input comparisons each used eight paired blocks,
with shortest batches of 218 and 686 ms respectively. In a separate series
on the same cores, GUDHI 3.13.0's inner Gram with the equivalent outer
transformation in NumPy took 0.531 s on the 64-diagram input and 2.232 s
on the 96-diagram input at its fastest tested worker counts. The largest
absolute entry difference was 1.05 × 10⁻¹⁴. [Raw timings, controls, and tests](docs/maintenance/2026-11-29-weighted-gaussian-gram-results.jsonl) ·
[Reproduction protocol](benchmarks/performance/README.md#weighted-gaussian-gram-matrices) ·
[GUDHI kernel source](https://gudhi.inria.fr/python/latest/_modules/gudhi/representations/kernel_methods.html)

### ToMATo clustering on supplied graphs

The vertex sweep scans the existing adjacency lists twice and records an
absorbed peak's saddle by vertex ID. It builds the merge dictionary once
after the sweep. On large Float32 and Float64 inputs it sorts packed
density prefixes with vertex IDs and resolves conflicting prefixes using
the full grades. The earlier comparison against the original union-find
implementation lowered managed allocation on the 262,144-vertex path
from 54.9 to 25.8 MB per call before adding packed density keys.

| Graph | Julia with deferred records | Julia with packed density keys | GUDHI 3.13.0 |
|---|---:|---:|---:|
| Path, 262,144 vertices | 94.5 ms | **71.6 ms** | 131.1 ms |
| Path, 1,048,576 vertices | 540.3 ms | **447.5 ms** | 734.0 ms |
| Grid 512², 262,144 vertices | **83.0 ms** | 85.4 ms | 165.0 ms |

Each row uses six counterbalanced blocks at one pinned core. Each sample
batches two or three full fits after a warm-up. Both packages receive
the existing graph and density array, and the timing includes every
unrestricted merge. Exact comparisons use partitions up to cluster labels
and complete merge diagrams including essential peaks. The packed version
beat GUDHI in all six blocks of each case. On the two paths it also beat
the deferred-record Julia version in all six blocks. Tests of 1,024 graphs
on five vertices checked 24,576 combinations of densities, thresholds and
background cutoffs against the original implementation.
[Raw timings and output hashes](docs/maintenance/2026-11-27-tomato-cross-framework-results.jsonl) ·
[Reproduction commands](benchmarks/performance/README.md#unrestricted-tomato-clustering)

A second comparison uses the installed code, the original union-find
sweep and GUDHI 3.13.0. On a held-out grid with continuous densities,
Julia allocated 19.9 MB per fit against 59.6 MB for the original sweep.

| Graph and densities | Original Julia | Current Julia | GUDHI 3.13.0 |
|---|---:|---:|---:|
| Path, 1,048,576 vertices, permuted grades | 906.4 ms | **514.6 ms** | 714.3 ms |
| Grid 512², 262,144 vertices, continuous grades | 193.1 ms | **98.3 ms** | 200.0 ms |

Each arm contributed one batch per block and used all six execution
orders. Hashes matched for complete merge diagrams and partitions in
every block. The ToMATo package test suite passed on Julia 1.12.5.
[Installed-code measurements](docs/maintenance/2026-11-27-tomato-cross-framework-results.jsonl)

### ToMATo from point clouds

Large low-dimensional Float64 radius graphs use a dual-tree search to find
each undirected pair once. An expanded search and a cutoff check retain
the original BallTree queries when an edge lies close to the radius.
Capped searches reuse a radius-query buffer and select the smallest
vertex IDs when truncating. Both paths build sorted adjacency lists in
bulk. Indexed Euclidean density estimates skip sorting when the requested
summary is the minimum or maximum.

| Cloud | Edges | Previous Julia | Optimized Julia | SciPy 1.18.1 and GUDHI 3.13.0 |
|---|---:|---:|---:|---:|
| Uniform 2D, 262,144 points | 2,420,948 | 1.184 s | **0.652 s** | 0.916 s |
| Uniform 3D, 262,144 points | 1,938,057 | 1.593 s | **0.827 s** | 1.162 s |
| Separated 2D clouds, 131,072 points | 1,134,802 | 0.540 s | **0.273 s** | 0.423 s |
| Uniform 2D, 524,288 points | 4,918,713 | 2.531 s | **1.376 s** | 1.958 s |

The measured workflow starts with the coordinates and includes the
uncapped graph, the inverse tenth-neighbor distance, a common stable
ranking of densities, and unrestricted clustering. SciPy uses a single
tree for radius and nearest-neighbor queries. Every block matched the
whole graph, the raw densities bit for bit, the partition up to labels,
and the complete merge diagram in density ranks. Each workload used all
six execution orders on one pinned core. Optimized Julia finished first
in all 24 blocks. The shortest measurement was 271 ms. In 3D, the graph
step fell from 1.070 s to 0.267 s. On 524,288 points, Julia's warmed
worker peaked at 773 MiB, compared with 955 MiB for the previous Julia
version and 658 MiB for SciPy and GUDHI.

A separate cap-five graph test on 65,536 points reduced time from
246 ms to 175 ms and allocation from 557 MB to 142 MB. A sparse case
with frequent k-nearest fallbacks took 161 and 158 ms. Both matched the
previous graph, as did 160 scaled radius cases covering duplicates and
boundary distances. The ToMATo package tests passed with NearestNeighbors
0.4.29 on Julia 1.12.5 and 0.4.22 on Julia 1.10.10. The MetricSpaces
suite passed on Julia 1.12.5.
[Raw timings, memory and output hashes](docs/maintenance/2026-11-27-tomato-pipeline-results.jsonl) ·
[Reproduction commands](benchmarks/performance/README.md#tomato-from-point-clouds)

#### Radius graphs without an intermediate pair list

For large 2D and 3D radius graphs, a bounded spatial grid groups points
by cell and visits each neighboring cell pair once per pass. The first
pass counts adjacency entries and checks for pairs near the radius.
The second fills the exact-sized adjacency vectors. Sparse bounding
boxes use the existing tree search, and ambiguous distances use the
original point queries. The matrix constructor also copies columns
directly into the final vector of static points.

| Cloud | Previous Julia, time and peak RSS | Grid Julia, time and peak RSS | SciPy and GUDHI, time and peak RSS |
|---|---:|---:|---:|
| Uniform 2D, 524,288 points | 1.427 s, 781 MiB | **1.224 s**, 653 MiB | 1.998 s, 658 MiB |
| Uniform 3D, 262,144 points | 0.828 s, 653 MiB | **0.775 s**, 610 MiB | 1.184 s, 311 MiB |
| Separated 2D clouds, 131,072 points | 0.276 s, 599 MiB | **0.219 s**, 592 MiB | 0.425 s, 206 MiB |
| Uniform 2D, 1,048,576 points | 3.019 s, 971 MiB | **2.555 s, 860 MiB** | 4.247 s, 1,244 MiB |

Julia finished ahead of SciPy and GUDHI in all 24 blocks. The shortest
timed call was 218 ms. At 1,048,576 points there were 9,847,382 edges,
and the grid used less peak RSS than both comparison arms in all six
blocks. Density estimation accounted for about 1.34 s of the 2.56 s
median. On 524,288 points, the graph stage fell from 572 to 307 ms. Managed
allocation across the timed workflow fell from 490 to 194 MB. SciPy and
GUDHI used more peak RSS than the grid in three of six blocks on that
cloud. A separate matrix conversion benchmark reduced allocation per
constructor call from 113.2 to 8.4 MB. It used six pairs of 96-call
batches, with a shortest batch of 59 ms.

The full graphs, raw densities, partitions, and rank-based merge diagrams
matched in every trial. Another 160 radius graphs preserved the previous
implementation's results at several coordinate scales, including
duplicates and distances on the cutoff. The ToMATo and MetricSpaces
package tests passed on Julia 1.12.5. The ToMATo tests also passed on
Julia 1.10.10 with NearestNeighbors 0.4.22.
[Raw timings, memory and output hashes](docs/maintenance/2026-11-27-tomato-grid-results.jsonl) ·
[Reproduction commands](benchmarks/performance/README.md#tomato-radius-grid-memory-comparison)

#### Shared radius neighborhoods for density estimation

`proximity_graph_and_density` returns the uncapped radius graph and
the inverse k-th-neighbor densities. It selects the k-th distance from
the radius neighbors where the rank can be determined, traversing points
in spatial cell order when available. Queries that lack enough neighbors
or have different distances close to the k-th rank use the existing
indexed distance estimator. Both routes use the same compiled Float64
Euclidean distance calculation.

| Cloud | Separate Julia geometry | Shared Julia geometry | Separate Julia workflow | Shared Julia workflow | SciPy and GUDHI workflow |
|---|---:|---:|---:|---:|---:|
| Uniform 2D, 1,048,576 points | 1.920 s | **1.449 s** | 2.695 s | **2.057 s** | 4.313 s |
| Uniform 2D, 524,288 points | 0.793 s | **0.651 s** | 1.135 s | **0.944 s** | 1.957 s |
| Uniform 3D, 262,144 points | 0.630 s | **0.335 s** | 0.739 s | **0.431 s** | 1.167 s |
| Separated 2D clouds, 131,072 points | 0.174 s | **0.123 s** | 0.246 s | **0.168 s** | 0.426 s |
| Sparse 2D, 262,144 points | 0.308 s | 0.304 s | 0.456 s | **0.378 s** | 0.585 s |

Geometry includes graph construction and density estimation. The full
workflow uses unrestricted clustering with the same stable density ranks.
Every trial compares the complete graph, raw densities, partition up to
labels, and rank-based merge diagram. The sparse cloud uses the
standalone density estimator, with similar geometry times in the two
Julia versions. The shared workflow beat SciPy and GUDHI in all 30
blocks. The shortest timed call was 163 ms. Peak worker RSS on the
million-point cloud was 999 MiB for separate Julia, 889 MiB for shared
Julia, and 1,245 MiB for SciPy and GUDHI. On the 3D fixture those peaks
were 604, 613, and 311 MiB.

Tests cover equal or nearly equal distances, duplicate points, radius
cutoffs, several coordinate scales, Float32 and Float64, and sparse
neighborhoods. The ToMATo and MetricSpaces suites passed on Julia 1.12.5,
and the ToMATo suite passed on Julia 1.10.10 with NearestNeighbors 0.4.22.
The 262,144-point 3D fixture also matched with four Julia threads at
prominence cutoffs 0, 5, and Inf. All 36 standalone density hashes matched
the previous code in the sampled Float32 and Float64 workloads.

A separate comparison with GUDHI checked seven finite cutoffs and Inf on
the 3D and separated-cloud fixtures using the same density ranks. Both
packages assigned the same number of groups at every cutoff. At
50,000.5, cluster membership differed on both fixtures. The remaining
partitions matched, up to label numbering.
[Raw timings and output hashes](docs/maintenance/2026-11-27-tomato-shared-density-results.jsonl) ·
[Reproduction commands](benchmarks/performance/README.md#tomato-shared-radius-neighborhoods)

#### Prominence cuts over peak basins

Each vertex stores its original ascent basin. Unions and saddle records
are maintained per basin, which avoids storing a peak and saddle slot per
vertex. When no two distinct density grades can pass a finite cutoff,
the sweep assigns basins without checking unions. Other finite cuts
skip candidate pairs whose two upper neighbors are already at or above the
eligible peak height.

| Cloud and cutoff in density ranks | Previous Julia clustering | Basin Julia clustering | Previous Julia workflow | Basin Julia workflow | SciPy and GUDHI workflow |
|---|---:|---:|---:|---:|---:|
| Uniform 2D, 1,048,576 points, 0.5 | 594 ms | **387 ms** | 2.085 s | **1.901 s** | 4.290 s |
| Uniform 3D, 262,144 points, 5000.5 | 97 ms | **81 ms** | 0.444 s | **0.421 s** | 1.169 s |
| Separated 2D clouds, 131,072 points, 5000.5 | 41 ms | **35 ms** | 0.165 s | 0.179 s | 0.435 s |
| Uniform 2D, 524,288 points, Inf | 254 ms | **246 ms** | 0.963 s | 0.962 s | 2.036 s |

Both Julia arms use the shared radius graph and density estimator. The
three arms match whole-graph, raw-density and partition hashes at the
listed finite cuts. The Julia arms also match the accepted-merge diagram.
At Inf the diagrams match across all three arms. The optimized Julia
workflow finished ahead of SciPy and GUDHI in all 24 blocks. The shortest
batch took 416 ms. At a million points, peak RSS was 890 MiB for previous
Julia, 842 MiB for optimized Julia and 1,240 MiB for SciPy and GUDHI.
On the separated clouds, the geometry stage rose from 120 to 139 ms
while clustering fell from 41 to 35 ms.
In a separate four-block run with collector counters, the optimized
workflow finished first in three blocks. Collector time in the geometry
stage varied from 6 to 36 ms per call across the two Julia versions.

On the prepared 524,288-vertex graph at cutoff 0.5, the clustering stage
fell from 315 to 212 ms and allocated 17.05 MiB per call, down from
26.52 MiB. At cutoff 5000.5, the stage fell from 306 to 265 ms with
allocation falling to 17.25 MiB. The unrestricted sweep fell from 286
to 262 ms and from 26.38 to 16.98 MiB. These two-arm tests use six
paired batches of two calls each.

The six-vertex witness uses densities `[65, 21, 17, 55, 91, 89]` and
edges `(1,3), (2,3), (2,6), (3,4), (4,5)`. At cutoff 48.5, Julia's
neighbor order lets peak 89 absorb peak 65 at the three-way saddle.
GUDHI's unrestricted sweep processes the adjacent components in component
order, records the merge into peak 91, and replays the recorded merges
by prominence. Both return two groups with different memberships. At
cutoff 48, Julia's strict inequality retains three groups and GUDHI
returns two. [GUDHI threshold setter](https://gudhi.inria.fr/python/3.13.0/_modules/gudhi/clustering/tomato.html) ·
[GUDHI hierarchy implementation](https://github.com/GUDHI/gudhi-devel/blob/master/src/python/gudhi/clustering/_tomato.cc)

The Julia sweep matched the prior implementation in 47,264 tests,
including every simple graph on five vertices, tied densities, several
numeric types and finite cuts. The package suite passed on Julia 1.12.5
and 1.10.10.
[Raw timings and the six-vertex witness](docs/maintenance/2026-11-27-tomato-finite-cutoff-results.jsonl) ·
[Reproduction commands](benchmarks/performance/README.md#tomato-finite-prominence-cuts)

#### Repeated cuts without rebuilding basins

`prepare_tomato` stores the original basin assignments and the first
contact between each pair of basins, in the same order as the one-shot
sweep. A rejected pair remains rejected at a lower saddle because
component peaks can only increase. Blocks of contacts carry a
conservative lower bound on the cutoff needed to merge any pair in
that block. Prepared queries use fresh union state and can write labels
into an existing buffer with `tomato_labels!`.

The peer comparison uses six prominence cutoffs, from 0.5 to 5000.5, on
the same graph and stable density ranks. Julia uses `tomato_labels` for
partition queries and checks `tomato_labels!` separately. GUDHI creates
one hierarchy and updates the threshold for each query. The reference
Julia version uses its public `tomato` method, which also returns the
accepted-merge diagram. [GUDHI threshold setter](https://gudhi.inria.fr/python/3.13.0/_modules/gudhi/clustering/tomato.html)

| Point cloud | Previous total | Prepared total | SciPy + GUDHI total | Prepared queries | GUDHI queries | Julia with reused labels |
|---|---:|---:|---:|---:|---:|---:|
| 1,048,576 uniform 2D | 4.431 s | 2.111 s | 4.301 s | 9.65 ms | 10.92 ms | 2.98 ms |
| 524,288 uniform 2D | 2.041 s | 0.970 s | 1.983 s | 5.04 ms | 5.37 ms | 1.33 ms |
| 262,144 uniform 3D | 0.892 s | 0.532 s | 1.166 s | 2.15 ms | 2.64 ms | 0.61 ms |
| 131,072 in 2D islands | 0.349 s | 0.187 s | 0.428 s | 0.89 ms | 1.30 ms | 0.27 ms |

Each row summarizes six counterbalanced blocks pinned to one CPU.
Totals include graph and density construction, ranking, preparation
where applicable, and the first six cuts. Query times are normalized
per six-cut series. Julia and SciPy + GUDHI produced the same graph,
densities, and all six partitions in all 24 blocks. Julia finished
first in all 24 end-to-end comparisons and all 24 repeated partition
comparisons. The shortest query batch was 223 ms with allocating
output and 99.97 ms with a reused buffer.

The median process peak after the first six cuts was 877 MiB for
prepared Julia and 1,249 MiB for SciPy + GUDHI at 1,048,576 points.
SciPy + GUDHI used less peak memory on the other three clouds. The
262,144-point 3D case peaked at 659 MiB in Julia and 311 MiB in
SciPy + GUDHI.

On the 524,288-point cloud, a separate Julia-only comparison starts
from the same graph and returns both the labels and the diagram for
each of the six cutoffs. Four alternating blocks measured a median of
1.375 s for the previous sweep and 11.75 ms for the prepared sweep.
All six outputs were identical, including label IDs and merge order.

The prepared result owns its data without retaining the original graph.
On 1,048,576 points it holds 37,649 peaks and 119,888 contacts, using
7.89 MB of Julia objects compared with 207.89 MB for the graph. On the
262,144-point 3D cloud the corresponding sizes are 2.16 MB and 43.59 MB.
These are retained sizes measured with `Base.summarysize`.

The prepared labels and diagrams match the one-shot sweep in 115,648
assertions covering all five-vertex graphs, seeded larger graphs, tied
and extreme densities, signed zeros, and the background label. Another
1,152 assertions compared the prepared operations to the previous source
around representable thresholds over several coordinate scales. The
package suite passed on Julia 1.10.10 and 1.12.5. On the two retained-size
fixtures, prepared cuts matched with raw densities and in four
simultaneous rank queries.
[Raw timings, output hashes and retained sizes](docs/maintenance/2026-11-27-tomato-repeated-cuts-results.jsonl) ·
[Reproduction commands](benchmarks/performance/README.md#repeated-tomato-prominence-cuts)

#### Direct preparation with compact radius adjacency

`prepare_tomato(X, radius; k)` builds the radius graph and density,
then keeps the basin contacts used by repeated cuts. On eligible
two- and three-dimensional Float64 grids, each vertex's adjacency
is a sorted slice of one contiguous Int32 array. The original
vertex order determines ties. The optional `density_transform`
lets the caller express cutoffs in rescaled density units.

The compact intermediate occupies 87.17 MB for 9,847,382 edges
on 1,048,576 points, down from 207.89 MB for the SimpleGraph.
On 262,144 points in 3D the sizes are 17.60 MB and 43.59 MB.
With four Julia threads, every neighbor list and raw density matched
on all four fixtures. The Julia results matched exactly at seven
raw-density cutoffs, including the merge diagrams. Package tests
passed on Julia 1.10.10 and 1.12.5.

| Point cloud | Previous total | Compact total | SciPy + GUDHI total | Previous peak RSS | Compact peak RSS | SciPy + GUDHI peak RSS |
|---|---:|---:|---:|---:|---:|---:|
| 1,048,576 uniform 2D | 2.089 s | 1.740 s | 4.321 s | 847 MiB | 716 MiB | 1,240 MiB |
| 524,288 uniform 2D | 0.978 s | 0.737 s | 1.992 s | 744 MiB | 612 MiB | 658 MiB |
| 262,144 uniform 3D | 0.499 s | 0.363 s | 1.176 s | 635 MiB | 534 MiB | 311 MiB |
| 131,072 in 2D islands | 0.203 s | 0.140 s | 0.429 s | 611 MiB | 528 MiB | 206 MiB |

The warmed workflow starts from coordinates and ends after six cuts
on stable density ranks. All six partitions matched in every block.
Compact preparation improved both time and peak RSS over the
previous Julia version in all 24 blocks. It also beat SciPy + GUDHI
on time in all 24 blocks and on peak RSS in all 12 blocks of
the two largest clouds. The shortest complete timed workflow took
139 ms.

The package precompiles its frequent Float64 calls for 2D and 3D.
The first-workflow benchmark uses those native code caches with
raw densities and starts timing after the import. The six-block
medians fell from 4.377 s to 1.792 s on 1,048,576 points, from
2.864 s to 0.571 s on 262,144 points, and from 2.529 s to 0.356 s
on 131,072 points. The six raw-density partitions matched in
every block. In a separate single-build probe on CPU 24,
building the ToMATo cache took
11.79 s compared with 2.01 s before. The cache grew from 0.29 MB to
6.22 MB, including the native image and Julia metadata.
[Julia module precompilation](https://docs.julialang.org/en/v1.9.1/manual/modules/)

[Raw timings, memory and partition hashes](docs/maintenance/2026-11-27-tomato-direct-preparation-results.jsonl) ·
[Reproduction commands](benchmarks/performance/README.md#direct-tomato-preparation-from-coordinates)

#### Reusing the radius grid for missing density ranks

When relatively few density ranks remain unresolved after scanning the
initial graph, ToMATo searches enlarged local boxes in the existing grid.
The accepted rank must be strictly interior to the search radius and
separated from nearby ranks by the rounding margin. Remaining and
ambiguous queries use the distance tree. On eligible 2D grids, writing
neighbor rows in spatial order keeps the entries contiguous while
preserving the original vertex IDs and sorted neighbor lists.

| Direct preparation and six cuts, one Julia worker | Previous | Grid density | Grid density and ordered rows |
|---|---:|---:|---:|
| Uniform 2D, 1,048,576 points | 1.733 s | 1.474 s | **1.344 s** |
| Uniform 2D, 524,288 points | 752.5 ms | 641.0 ms | **587.6 ms** |
| Uniform 3D, 262,144 points | 393.6 ms | 347.0 ms | **334.0 ms** |
| Islands in 2D, 131,072 points | 178.7 ms | 158.0 ms | **151.7 ms** |

The combined revision finished first against the baseline in all 24
blocks. The million-point batches took at least 1.254 s, and allocated
bytes per call fell from 232.44 to 197.88 MB. The checks matched the
ordered adjacency, raw densities, six partitions, and merge diagrams.
The 3D case exercises the density change. All 330 package assertions
passed on Julia 1.10.10 and 1.12.5, along with 54 threaded boundary
checks.

On a separate 1,048,576-point NumPy fixture with density ranks, both Julia
arms used direct preparation. The times for preparing and querying six
cuts were 1.698 s in the previous revision, 1.312 s in the combined
revision, and 4.274 s in SciPy 1.17.1 with GUDHI 3.13.0. All six partitions
matched in every block. The combined revision won all six blocks against
both arms. [Samples, fingerprints, and controls](docs/maintenance/2026-11-29-tomato-grid-density-results.jsonl) ·
[Reproduction protocol](benchmarks/performance/README.md#grid-density-and-spatial-adjacency-in-tomato)

### Mapper with fixed lens intervals

An ordered interval cover finds the range of matching intervals by searching
its lower and upper endpoints. For near-regular floating-point intervals,
an estimated position is checked against the exact endpoints before use.
In 2D, each point contributes to the Cartesian product of its two axis
membership lists. Empty grid cells are omitted in
the original cell order. For graph nerves on densely indexed inputs, the
point-to-cover incidence lists now share a contiguous buffer with 32-bit
offsets. Per-point cursors count each shared member once even if it appears
more than once in a cover element.

| Lens and cover | Previous Julia | Current Julia | KeplerMapper 2.1.0 |
|---|---:|---:|---:|
| Uniform 2D, 262,144 points, 32² cells | 849.2 ms | **32.1 ms** | 5.181 s |
| Uniform 1D, 1,048,576 points, 128 intervals | 479.3 ms | **90.0 ms** | 3.359 s |
| Annulus 2D, 131,072 points, 24² cells | 248.8 ms | **15.9 ms** | 952.9 ms |

The timed pipeline runs the pullback, one cluster per occupied cell, and
the graph nerve over the exact same interval endpoints and in-memory lens.
Six counterbalanced blocks ran on one pinned core after warm-up. The three
rows used batches of four, two, and eight calls, respectively. All batches
took at least 40 ms, and every
result agreed on the complete node memberships and edges. On the uniform
1D case, Julia's managed allocation fell from 178.9 MB to 39.8 MB per
call. On the annulus the two implementations agreed on 240 occupied cells.
A seeded validation sweep checked 400 interval and grid pullbacks against
direct membership tests and 2,000 graph nerves against the generic index.
The approximate interval search matched all 48 checks of near-regular
grids, including exact endpoints and adjacent floating-point grades.
The full TDAmapper package tests passed on Julia 1.12.5.
[Raw timings and output hashes](docs/maintenance/2026-11-27-mapper-cross-framework-results.jsonl) ·
[Reproduction commands](benchmarks/performance/README.md#mapper-with-fixed-lens-intervals) ·
[KeplerMapper graph nerve](https://kepler-mapper.scikit-tda.org/en/latest/reference/stubs/kmapper.GraphNerve.html)

### DBSCAN and density-refined Mapper

The refiner reuses a single radius-query buffer and visits each point once.
Generation stamps collect only the members reached by the current group.
In low dimensions, a small bounding-box diameter and an empty halo out to
twice the seed radius certify an isolated clique. The remaining clusters
use the regular traversal, including the original border assignment and
minimum cluster size. With both minimum sizes set to one, the 1D pipeline
sorts coordinates and splits on consecutive gaps. The cover refiner groups
integer labels in a single pass and retains the order of their first points.

| Workload | Previous Julia | Optimized Julia | Peer |
|---|---:|---:|---:|
| DBSCAN, 262,144 points on a line | 216.0 ms | **11.8 ms** | scikit-learn 548.1 ms |
| DBSCAN, 1,048,576 points on a line | 958.9 ms | **70.8 ms** | scikit-learn 2.754 s |
| DBSCAN, 65,536 points in 4,096 separated clouds | 216.3 ms | **12.6 ms** | scikit-learn 130.5 ms |
| DBSCAN, 262,144 points in 1,024 separated clouds | 871.1 ms | **46.5 ms** | scikit-learn 616.6 ms |
| DBSCAN, 262,144 uniform 2D points | 295.9 ms | **185.2 ms** | scikit-learn 817.1 ms |
| Full Mapper with DBSCAN, 65,536 points, 6² cells | 204.2 ms | **15.6 ms** | KeplerMapper 610.2 ms |
| Full Mapper with DBSCAN, annulus of 131,072 points, 16² cells | 257.6 ms | **149.8 ms** | KeplerMapper 1.004 s |

The runs use six counterbalanced orders on one pinned CPU, matching
coordinates, Euclidean radius, and minimum neighborhood size. The Python
adapter groups outliers as one cluster to match TDAmapper. Full Mapper
runs also share exact lens bounds and compare every node and edge up to
label order. The shortest timed batch ran for 42 ms. On the 262,144-point
separated clouds, Julia-managed allocation fell from 1.65 GB to 10.6 MB
per call. The warmed worker's median peak RSS was 614 MiB in Julia and
739 MiB in scikit-learn on that case. On the uniform 2D cloud, those peaks
were 610 and 254 MiB, respectively.

The validation sweep checked 5,184 assignments against the previous
Julia refiner across dimensions, Float32 and Float64, duplicate coordinates,
and minimum cluster sizes. The full TDAmapper package tests passed.
[Timing, memory, and partition checks](docs/maintenance/2026-11-27-dbscan-cross-framework-results.jsonl) ·
[Reproduction commands](benchmarks/performance/README.md#dbscan-and-density-refined-mapper) ·
[scikit-learn DBSCAN API](https://scikit-learn.org/stable/modules/generated/sklearn.cluster.DBSCAN.html)

### Next engineering targets

1. **Reduce memory on medium volumes and startup cost on real data.** Bonsai 128³ ran in 341 ms in Julia and 413 ms in FlashCubical with two cores available and both processes warmed. After reducing the native cache, the first-call process on one core took 1.511 s in Julia and 0.506 s in FlashCubical. Reduce the remaining load overhead and the live middle-dimensional workspace, and profile garbage collection across repeated small-volume calls. [FlashCubical paper](https://arxiv.org/html/2606.04801v1) · [Discrete Morse Sandwich](https://arxiv.org/abs/2206.13932)
2. **Improve end-to-end Rips time across graph sizes.** O(3) through 12,288 points and the larger sphere retain a lead in the counterbalanced runs. The phase probe attributes most backward sweep time to the initial witness search, later ranks, and grade shifts. Compare pass limits using the surviving edge counts and clique work. Include new seeds and track cold calls and peak RSS alongside timing. [Perseus benchmarks](https://people.maths.ox.ac.uk/nanda/perseus/index.html#performance)
3. **Choose exact Rips backends from graph structure.** Sweep radius, density, dimension, and connected-component sizes on held-out inputs. Use indexed graph construction where eligible, packed collapse where its quadratic neighborhood storage pays off, and sparse adjacency otherwise. Compare RedZeD active enumeration for H₁ and Dory's batched reduction for large sparse H₂. Include precomputed graphs, duplicate points, tied and cutoff grades, odd fields, and representative-producing calls before promoting any default. [RedZeD](https://arxiv.org/abs/2606.06310) · [Dory](https://pmc.ncbi.nlm.nih.gov/articles/PMC11105796/)
4. **Measure GPU crossovers end to end.** Compare dense Rips against Ripser++, which reports up to 30× over original Ripser using GPU apparent-pair discovery. For cubical PH, benchmark cuCube on large 2D inputs and TopoGPU on matching 3D top-cell filtrations. TopoGPU reports a 53.2× average over CubicalRipser on RTX 4080 workloads. Record both resident-device time and host-to-host time, including transfers, synchronization, and peak VRAM. [Ripser++ paper](https://arxiv.org/abs/2003.07989) · [cuCube paper](https://drops.dagstuhl.de/entities/document/10.4230/LIPIcs.ESA.2026.5) · [TopoGPU paper](https://arxiv.org/abs/2610.10959)
5. **Extend alpha coverage and benchmark the rest of the ecosystem.** Measure GUDHI on fully coplanar and higher-dimensional alpha inputs, and profile the remaining gap against safe mode on regular grids. Compare density-refined Mapper against giotto-tda and extend the fixtures to include lens computation. Profile the remaining ToMATo import and nearest-neighbor fallback memory on smaller clouds. Compare exact diagram matching with GUDHI and tolerance-bounded matching with Hera. Include FastZigzag for offline barcodes and multipers/mpfree for equivalent bifiltration outputs. Keep Julia's existing Euler, nerve, density, bifiltration, and kernel benchmarks in the same release record. [GUDHI alpha](https://gudhi.inria.fr/python/latest/delaunay_complex_ref.html) · [GUDHI ToMATo](https://gudhi.inria.fr/python/latest/clustering.html) · [KeplerMapper](https://github.com/scikit-tda/kepler-mapper) · [giotto-tda](https://github.com/scikit-tda/giotto-tda) · [Hera](https://arxiv.org/abs/1606.03357) · [FastZigzag](https://arxiv.org/abs/2204.11080) · [multipers](https://davidlapous.github.io/multipers/source/multipers.html)

Additional release baselines include TamerOp's Julia Rips and cubical engines. Its benchmarks report workload-dependent results against C++ Ripser and a 2.18× aggregate advantage over CubicalRipser across 48 image and volume requests. Keep direct peer results and published figures attached to their own fixtures and hardware. A release comparison should use reserved fixtures and report passes, failures, throughput, cold latency, and peak memory alongside warmed wall time. [TamerOp Rips benchmarks](https://www.tamerop.com/benchmarks/ripser_cpp.html) · [TamerOp cubical benchmarks](https://www.tamerop.com/benchmarks/cubicalripser.html)

## Completed work · 26 November 2026

The table records the original prototypes. The production implementations, dispatch rules, and validation sweeps are in the [26 November verification report](docs/maintenance/2026-11-26-roadmap.md). The original Julia comparisons use the committed package sources pinned in the evidence bundle, Julia 1.12.5, an i9-13980HX, and one BLAS thread. The CPU benchmarks below report five warmed wall-time samples by median. CPU–GPU comparisons for sub-millisecond image operations use 31 synchronized or completed calls per arm. [Reproduction scripts, revisions, and raw timings](docs/maintenance/2026-11-26-performance-evidence.zip)

| Workload | Current | Prototype | Output checked |
|---|---:|---:|---|
| Edge collapse and PH on the shared `klein500` matrix through H₂, one thread | 67.9 ms | **6.07 ms** | Retained edge weights, endpoints, and birth/death simplex IDs |
| Edge collapse and PH on the shared `o3_1024` matrix through H₃, one thread | 581 ms | **109 ms** | Same checks as Klein |
| Cubical Euler characteristic curve, 96² continuous image, all 9,216 grades | 374 ms | **2.69 ms** | Every threshold and integer curve value |
| Mapper 2-skeleton, 80 overlapping sets of 10 points | 28.4 ms | **0.108 ms** | All 80 vertices, 234 edges, and 232 triangles in order |
| Weak witness filtration through triangles, 768 witnesses × 24 landmarks | 62.5 ms | **2.78 ms** | Every simplex and filtration grade |
| Euclidean distance-to-measure, 16,000 3D points, k = 10, eight threads | 77.3 ms | **4.48 ms** | Every neighbor summary, including tree construction in the timing |
| Function-Rips bifiltration, 1,200 2D points, radius 0.03, through triangles | 44.5 ms | **8.71 ms** | All 4,443 simplices and both grades of each simplex |
| Sliced Wasserstein Gram matrix, 64 ragged diagrams, 50 slices, eight threads | 83.5 ms | **28.2 ms** | Every entry matched exactly, including projection preparation in the timing |

- [x] **Revisit only eligible edges during Rips collapse — TDARipserer.** Represent vertex neighborhoods as packed bits. After retaining an edge, queue earlier incident edges in descending filtration order and refresh a vertex's neighborhood only when a dominance check needs it. The retained weights also matched on all 1,024 labeled simple graphs with five vertices and on 45 weighted, thresholded cases with ties. The eight-thread giotto-ph 0.2.4 collapse arm took 64.1 ms on Klein and 124.3 ms on O(3), with all five endpoint comparisons passing on each fixture. Expand to independent dense fixtures and sweep vertex count and density before choosing this backend automatically. Its packed adjacency uses quadratic space in vertex count. On the 5,000-point sparse torus, indexed PH took 11.6 ms and allocated 8.7 MiB, versus 11.2 ms and 15.5 MiB with the prototype.
- [x] **Accumulate Euler characteristic changes once — MetricSpaces.** Assign each cell's signed contribution to its first included threshold, then take a cumulative sum. Verify ties, irregular grids, masks, and empty sublevels. For 2D UInt8 images, accumulate the 256-bin histogram directly from neighboring pixels. On a masked 512² image, the specialized eight-thread CPU path took 0.221 ms and the RTX 4070 Laptop GPU took 0.111 ms including both transfers and the host prefix sum. At 96², CPU took 0.0148 ms and GPU took 0.0425 ms. All 256 values matched. Measure the crossover on additional image sizes before choosing a device.
- [x] **Build higher Mapper simplices from shared points — TDAmapper.** Enumerate the cover sets containing each point and deduplicate the simplices those memberships witness. The 2-skeleton prototype reduced cumulative allocation from 90.1 to 0.17 MiB. Preserve empty layers, ordering, and the distinction between pairwise overlap and a shared point. Extend beyond triangles and benchmark high-overlap covers.
- [x] **Reuse nearest-landmark ranks in weak witness construction — TDARipserer.** For a simplex of size k, its nearest outside landmark is among the first k + 1 when an outside landmark exists. Cache these candidates per witness and stop scanning once the best possible grade reaches the facet lower bound. Validate beyond triangles, including tied distances and the simplex containing every landmark.
- [x] **Index Euclidean neighbors for density estimation — MetricSpaces.** Build one tree per reference cloud and query with reusable per-worker buffers. This also serves ToMATo's k-neighbor density path. The prototype matched duplicate-point, self-neighbor, and k-above-sample-count cases. Sweep dimensions and metrics to choose between indexed and exhaustive evaluation.
- [x] **Build sparse function-Rips bifiltrations from the radius graph — MultiparameterPersistence.** Intersect forward neighbor lists to enumerate cliques and carry both the maximum edge length and maximum vertex value. The prototype reduced allocation from 128 to 7.3 MiB. Extend to higher dimensions and test exact radius boundaries, duplicate points, simplex limits, and the dense crossover.
- [x] **Cache sorted projections for sliced Wasserstein kernels — TDAPersistenceDiagrams.** Project and sort each diagram and its diagonal once per direction. For each diagram pair, merge the sorted sequences. Both arms used the existing threaded Gram traversal. Cumulative allocation fell from 190 to 3.73 MiB. Verify the finite-interval convention, different bandwidths and slice counts, and the memory crossover for a large projection cache.

## Baseline · 25 November 2026

Times are medians of five warmed runs on an Intel Core i9-13980HX with Julia 1.12.5 and one BLAS thread. Core Julia PH used one Julia thread. The snapshot includes working-tree backends. For comparisons on shared distance matrices and the image, the interval endpoints matched exactly in every dimension. The two torus construction paths agreed within an absolute tolerance of 10⁻¹². [Benchmark scripts, source snapshot, versions, and raw results](docs/maintenance/2026-11-25-performance-evidence.zip)

| Workload | Julia baseline | Alternatives measured on the same input |
|---|---:|---|
| First 5,000 points of `torus10k`, radius 0.15, through H₂ | 335 ms with `sparse=true`, 577 MiB allocated | Indexed radius graph **11.3 ms**, 9.9 MiB allocated. Graph construction alone fell from 316 to 4.2 ms for 12,886 edges. |
| `klein500`, Float32 distance matrix, threshold 1.5, through H₂ | 526 ms cohomology | Julia edge collapse **88 ms**, RedZeD 184 ms. giotto-ph with edge collapse took 53 ms on either one or eight threads. |
| `o3_1024`, Float32 distance matrix, threshold 1.8, through H₃ | 1,613 ms cohomology | Julia RedZeD **639 ms**, edge collapse 946 ms. giotto-ph with edge collapse took 184 ms on one thread and **111 ms** on eight. |
| 256 × 256 crop of `lena1024`, vertex lower-star H₀/H₁ | 19.9 ms cohomology | Julia cubical union-find **9.45 ms**. CubicalRipser took **8.81 ms** with locations. |
| Mapper `SimpleNerve`, sparse 512-set cover | 19.6 ms on eight threads, 126 MiB allocated | Serial point-to-cover membership index **0.30 ms**, 1.1 MiB allocated. Both produced the same 511 edges. |
| Scale-space Gram matrix, 48 diagrams × 80 finite intervals, Float64 | 61.2 ms serial | Threaded prototype **15.1 ms** on eight threads. RTX 4070 Laptop GPU prototype **2.57 ms** including both transfers, plus 0.03 ms to pack inputs. Maximum absolute error was 1.14 × 10⁻¹³. |

## Completed work · 25 November 2026

The [verification report](docs/maintenance/2026-11-25-roadmap.md) describes the implementations and acceptance checks. The [benchmark commands](benchmarks/performance/README.md) reproduce the workload sweeps. The related release milestones are P4.1, P4.2, P4.4, and P4.5 in the [ecosystem roadmap](ROADMAP.md).

### First priorities

- [x] **Fix threaded nerve construction — TDAmapper.** Eight threads missed edges in 91 of 100 runs on a 96-set cover where every set shares one point. Threads can overwrite each other's bits in the shared `BitMatrix`. Build the simple nerve from point memberships and audit the minimum-count, Jaccard, and percentage nerves for the same race. Verify the complete graph has all 4,560 edges on repeated threaded runs, compare each nerve against a serial reference, and rerun the sparse-cover benchmark. **25 November 2026.** All four nerve implementations use point memberships. The 512-set fixture fell from 14.8 ms to 0.080 ms; all 100 complete-cover checks passed. [Benchmark code](benchmarks/performance/sweeps.jl) · [Measurements](docs/maintenance/2026-11-25-roadmap-data/nerve.csv)
- [x] **Select indexed Rips construction for eligible clouds — TDARipserer.** The explicit `radius_graph=true` path provides the baseline. Sweep point count, ambient dimension, and retained edge density to find where indexing wins. Verify any automatic choice against the explicit paths, including thresholds at floating-point boundaries, and keep a way to select the backend. **25 November 2026.** Opt-in `radius_graph=:auto` chose indexing in 10 of 48 cases. The 4,096-point 4D sparse fixture fell from 329 to 7.47 ms. [Benchmark code](benchmarks/performance/sweeps.jl) · [Measurements](docs/maintenance/2026-11-25-roadmap-data/radius.csv)
- [x] **Reduce dense H₂/H₃ work — TDARipserer.** On `klein500`, the default engine assembled 1.58 million H₂ columns for three H₂ intervals. Assembly took 90 ms, and sorting and reduction took 395 ms. Profile the edge collapser's backward scans and prototype parallel apparent-pair discovery before the shared pivot reduction. Report stage and end-to-end timings on both dense fixtures, with matching endpoints and the same requested output. Edge collapse and RedZeD traded places between the two fixtures. [giotto-ph](https://github.com/giotto-ai/giotto-ph) · [Ripser++](https://github.com/simonzhang00/ripser-plusplus) **25 November 2026.** Parallel apparent-pair discovery and backward-scan profiling are complete. O(3) H₃ assembly was 355 ms and discovery plus reduction was 638 ms, compared with 329 ms and 1,129 ms for the reference stages. [Benchmark code](benchmarks/performance/bench.jl) · [Measurements](docs/maintenance/2026-11-25-roadmap-data/o3.jsonl)
- [x] **Establish a repeatable cross-framework benchmark — JuliaTDA.** Start with the sparse torus, Klein, and O(3) fixtures above, then sweep sizes and thresholds. Record revisions, hardware, field, precision, requested metadata, thread counts, cold and warm wall time, and peak RAM. For GPU runs, include peak VRAM and transfer time. Compare full barcode multisets, including essential intervals. Publish results by workload so another machine can reproduce each claim. **25 November 2026.** The fixture sweeps cover torus, Klein and O(3), with full barcode comparison and per-process timing and RSS. The eight-thread giotto-ph collapse arm showed intermittent O(3) mismatches, which the runner now records per sample. [Benchmark code](benchmarks/performance/run.py) · [Measurements](docs/maintenance/2026-11-25-roadmap-data/giotto-collapse-stability.json)

### Threads, GPU, and follow-up workloads

- [x] **Thread diagram kernel matrices — TDAPersistenceDiagrams.** Distribute independent diagram pairs across workers. Match the serial result and benchmark across diagram counts, interval counts, and thread counts to find the smallest batch that benefits. **25 November 2026.** Use `kernel_matrix(...; threaded=true)`. The 48-diagram ragged corpus with up to 80 intervals fell from 29.8 to 9.72 ms. [Benchmark code](benchmarks/performance/sweeps.jl) · [Measurements](docs/maintenance/2026-11-25-roadmap-data/gram-8.csv)
- [x] **Evaluate an optional GPU scale-space kernel — TDAPersistenceDiagrams.** Extend the measured prototype to variable-length, empty, and essential-interval inputs. Compare Float64 results to the CPU implementation and report end-to-end timings against threaded CPU across batch sizes. GPU persistent homology needs its own benchmark, beginning with apparent-pair discovery. **25 November 2026.** The Float64 prototype matched CPU results across 15 ragged corpora. At 48 diagrams with up to 80 intervals, it took 1.42 ms including transfers, plus 0.073 ms for packing. The separate apparent-pair prototype matched all sampled H₂/H₃ columns. [Benchmark code](benchmarks/performance/device.py) · [Measurements](docs/maintenance/2026-11-25-roadmap-data/gpu-gram.jsonl)
- [x] **Benchmark cubical persistence at image and volume scale — TDARipserer.** Extend the 2D result to larger images and 3D volumes. Time grid construction and each requested homology dimension, especially the 3D H₁ cohomology path. Compare endpoints, boundary conventions, output metadata, and peak memory with CubicalRipser. **25 November 2026.** CubicalRipser matched every endpoint through 1,024² images and 64³ volumes. The 64³ Julia union-find run took 264 ms, with about 107 ms in H₁ reduction. [Benchmark code](benchmarks/performance/bench.jl) · [Measurements](docs/maintenance/2026-11-25-roadmap-data/volume.jsonl)
- [x] **Parallelize permutation replicates — PersistenceInference.** The current loop recomputes PH for two groups per permutation. Generate sample indices in seeded order and use a bounded worker pool. Check the full null distribution and p-value against serial execution, then measure time and peak memory as worker count grows. This candidate comes from source inspection. **25 November 2026.** One to eight workers reduced 442 ms to 96.3 ms with the same seeded null distribution and p-value. [Benchmark code](benchmarks/performance/sweeps.jl) · [Measurements](docs/maintenance/2026-11-25-roadmap-data/permutation.csv)
- [x] **Avoid full relabeling on each cluster merge — ToMATo.** Prototype union-find with a final label pass. Exercise ties and multiway saddles against explicit expected partitions and merge records, then measure scaling on graphs with many accepted merges. This candidate comes from source inspection. **25 November 2026.** Union-find reduced the 32,768-vertex path from 121 to 3.40 ms with identical merge records and partition. [Benchmark code](benchmarks/performance/sweeps.jl) · [Measurements](docs/maintenance/2026-11-25-roadmap-data/tomato.csv)
