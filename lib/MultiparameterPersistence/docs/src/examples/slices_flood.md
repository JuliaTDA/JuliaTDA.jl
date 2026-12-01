# Slice barcodes and Sublevel Flood

```@meta
CurrentModule = MultiparameterPersistence
```

Restrict a bifiltration to an affine line whose two coordinates increase
together. A grade `(r,a)` enters the filtration at the first parameter `t` for
which both coordinates of `origin + t * direction` dominate it. For a simplex
with several incomparable grades, use the earliest entry among those grades.

```@example slices
using MultiparameterPersistence
using TDARipserer, TDAPersistenceDiagrams
points = [[0., 0.], [1., 0.], [1., 1.], [0., 1.]]
F = bifiltration(points, zeros(4); dim_max=1)
diagram = slice_barcode(F; origin=(0., 0.), direction=(2., 1.), dim=1)
[(bar.birth, bar.death) for bar in diagram]
```

The square closes at `t = 1/2` and fills at `t = sqrt(2)/2` on this line.
Endpoints are in units of the supplied line parameter and may be negative.
Intervals are half-open. An infinite death denotes an essential class in the
supplied complex, including classes made essential by truncation. Each line
yields one ordinary persistence diagram.

## Multiple grades per simplex

A [`MulticriticalBifiltration`](@ref) represents the activation region of each
simplex as a union of the quadrants above its minimal grades. Replacing
`(0,2)` and `(2,0)` with `(0,0)` would add a simplex prematurely at `(1,1)`.
Supply the finite grade sets explicitly or convert a `Bifiltration` with
`MulticriticalBifiltration(F)`. Use [`slice_barcode`](@ref),
[`euler_surface`](@ref), and [`hilbert_function`](@ref) on either representation.
The sparse multicritical Hilbert calculation reduces boundaries at each grade
independently.

## A discretized Sublevel Flood construction

[`sublevel_flood`](@ref) implements the unmasked discretization described by
Clémot, Digne, and Tierny. Build the Delaunay triangulation on a fixed subset
of landmarks. At each function level, associate to a simplex the largest
distance from any of its barycentric samples to the closest point in the
eligible sublevel set. That radius can drop as additional points enter the
sublevel set, so a simplex can have multiple minimal grades.

```@example slices
points = [0. 6. 3. 3.; 0. 0. 5. 2.]
F = sublevel_flood(points, [0., 0., 0., 1.];
    landmarks=[1, 2, 3], points_per_edge=4)
diagram = slice_barcode(F; direction=(1., 0.1), dim=1)
[(bar.birth, bar.death) for bar in diagram]
```

The fourth observation can change the birth grades without becoming a
vertex. The reference restriction in the example retains a loop from scale
`2` through scales strictly below `10/3`. Use sufficiently many chain
dimensions to represent its death. In this example the triangle fills the
loop, so `max_dimension=1` would make it essential.

The Julia constructor is a CPU reference for ambient dimensions 1–3.
Select landmark indices explicitly and supply a full-dimensional set of
distinct landmark coordinates. Different triangulators may choose different
simplices at Delaunay ties. The samples approximate the continuous radius
on a simplex. Increasing the resolution adds work and can change diagram
endpoints. The unmasked calculation visits every point for each sample.
Simplex and distance-count guards bound this work.

See the [paper](https://arxiv.org/abs/2610.05441), the
[official implementation](https://github.com/MClemot/SLFlood), and the
[RIVET line parameterization](https://rivet.readthedocs.io/en/latest/rivetconsole.html#barcode-queries).
The package's `test/reference` directory documents the endpoint comparisons
against RIVET and against a slice of the official implementation.


## Varying the sampling resolution

Run from the umbrella checkout after resolving the ecosystem.

```sh
julia --project=. lib/MultiparameterPersistence/benchmark/sublevel_flood.jl
```

The benchmark holds four landmarks and the H₁ query line fixed. It measures
Flood construction and compares each barcode to the same construction at
257 samples per edge. The reference is itself discretized. Allocated bytes
are total Julia allocations during construction. The timings show the
fastest of five runs following the reference computation.

| Samples per edge | Time (ms) | Allocated bytes | Bottleneck distance |
| ---: | ---: | ---: | ---: |
| 3 | 0.054 | 35,448 | 0.19922 |
| 5 | 0.065 | 43,000 | 0.19922 |
| 9 | 0.081 | 64,280 | 0.14844 |
| 17 | 0.146 | 135,080 | 0.14844 |
| 33 | 0.386 | 399,784 | 0.01592 |
| 65 | 1.377 | 1,454,840 | 0.01592 |

In this Julia 1.12.5 run, the H₁ interval present in the reference appeared at
nine samples per edge. The distance quantifies discrepancy for the fixed H₁ slice.
