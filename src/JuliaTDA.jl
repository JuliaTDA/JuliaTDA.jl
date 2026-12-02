"""
# JuliaTDA.jl

The umbrella package for the **JuliaTDA** ecosystem: a single `using JuliaTDA`
brings the whole Topological Data Analysis (TDA) stack into scope.

## What it re-exports

| Layer | Package | Brings |
|:------|:--------|:-------|
| Geometry foundation | [MetricSpaces.jl](https://github.com/JuliaTDA/MetricSpaces.jl) | `EuclideanSpace`, distances, samplers, filters (`eccentricity`, `kde`, `dtm_density`, `knn_density`), transformations, `Datasets` submodule |
| Mapper | [TDAmapper.jl](https://github.com/JuliaTDA/TDAmapper.jl) | `mapper`, `classical_mapper`, `ball_mapper`, covers/refiners/nerves, `euclidean_space`/`node_statistics` (Tables.jl) |
| Plotting | [TDAplots.jl](https://github.com/JuliaTDA/TDAplots.jl) | `mapper_plot`, `metricspace_plot`, `mapper_explorer`, persistence/barcode plots, graph layouts |
| Persistent homology | [TDARipserer.jl](https://github.com/JuliaTDA/Ripserer.jl) | `ripserer`, `Rips`, `Alpha`, `Cubical`, `EdgeCollapsedRips`, … |
| Diagrams & ML | [TDAPersistenceDiagrams.jl](https://github.com/JuliaTDA/PersistenceDiagrams.jl) | `PersistenceDiagram`, `Bottleneck`, `Wasserstein`, `Landscape`, `PersistenceImage`, `BettiCurve`, … |
| Statistical inference | [PersistenceInference.jl](https://github.com/JuliaTDA/PersistenceInference.jl) | `confidence_band`, `multiplier_bootstrap`, `max_persistence_significance`, `independence_test`, … |
| Clustering | [ToMATo.jl](https://github.com/JuliaTDA/ToMATo.jl) | `tomato`, `proximity_graph`, `tomato_density` |
| Multiparameter | [MultiparameterPersistence.jl](https://github.com/JuliaTDA/MultiparameterPersistence.jl) | `bifiltration`, `hilbert_function`, `bigraded_betti`, `euler_surface`, signed measures and MLJ features |

## How the packages compose

```
MetricSpaces  ──►  TDAmapper  ──►  TDAplots
                                       │
TDARipserer  ──►  TDAPersistenceDiagrams ◄───┘   (TDARipserer re-exports the basics)

ToMATo  (builds on MetricSpaces; density-based clustering)
```

## Tables.jl integration

JuliaTDA depends on `Tables` directly, so TDAmapper's `TDAmapperTablesExt`
extension loads automatically. `euclidean_space(table; cols, standardize)` and
`node_statistics(M, table; stats)` work on any Tables.jl source (NamedTuple,
`DataFrame`, CSV rows, …) out of the box.

## Density estimators

`knn_density` is the MetricSpaces density filter. `tomato_density` is an alias
for the clustering estimator `JuliaTDA.ToMATo.knn_density`.

## Quick start

```julia
using JuliaTDA
using JuliaTDA.ImageCovers, JuliaTDA.IntervalCovers, JuliaTDA.Refiners, JuliaTDA.Nerves
using Statistics: mean
using CairoMakie

X = JuliaTDA.MetricSpaces.Datasets.sphere(240)   # 240 points on a circle
f = first.(X)                                 # x-coordinate filter
M = classical_mapper(X, R1Cover(f, Uniform(length = 10, expansion = 0.3)),
                     DBscan(radius = 0.2), SimpleNerve())
mapper_plot(M; node_values = [mean(f[c]) for c in M.C])
```
"""
module JuliaTDA

using Reexport

# TDAplots re-exports TDAmapper, which re-exports MetricSpaces.
@reexport using TDAplots

# Resolve names shared with Graphs (center, eccentricity) and ToMATo (knn_density).
import MetricSpaces
using MetricSpaces: center, eccentricity, knn_density
export center, eccentricity, knn_density

# Persistent homology. TDARipserer re-exports the *basics* of TDAPersistenceDiagrams
# (birth, death, persistence, dim, threshold, barcode, …) as the SAME bindings
# it imports from TDAPersistenceDiagrams, so re-exporting both packages introduces
# no ambiguity warning — the overlapping names resolve to one binding.
@reexport using TDARipserer

# The full diagram / vectorization API (Bottleneck, Wasserstein, Landscape,
# PersistenceImage, BettiCurve, the MLJ vectorizers, …). The names it shares
# with TDARipserer are the identical TDAPersistenceDiagrams bindings.
@reexport using TDAPersistenceDiagrams

# Inference uses the same diagram and PH bindings as the two packages above.
@reexport using PersistenceInference

# Finite-grid multiparameter invariants.
@reexport using MultiparameterPersistence

using ToMATo: ToMATo, tomato, proximity_graph
using ToMATo: knn_density as tomato_density
export tomato, proximity_graph, tomato_density

end # module JuliaTDA
