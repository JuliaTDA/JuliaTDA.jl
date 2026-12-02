```@raw html
---
layout: home
title: JuliaTDA.jl
description: Topological data analysis in Julia with persistent homology, Mapper and topological clustering.
---
```

```@meta
CurrentModule = JuliaTDA
```

## What is Topological Data Analysis?

**Topological Data Analysis (TDA)** is a family of techniques that study the
*shape* of data. Instead of asking only "where are the points?", TDA asks "how
are the points connected?" — does the data form loops, branches, clusters, or
voids? These questions are answered with tools from algebraic topology, adapted
to noisy, finite point clouds. The two flagship techniques are **persistent
homology**, which tracks topological features (connected components, loops,
voids) across every scale and records how long each one persists, and
**Mapper**, which builds a compressed graph (or simplicial complex) summarising
the data's structure by covering the range of a chosen *filter* function and
gluing together the clusters found in each piece.

TDA shines when the interesting signal in the data is *geometric* or
*relational* rather than purely statistical: detecting a cyclic process in a
time series, finding rare "flares" of anomalous behaviour branching off a dense
core, comparing the shape of two datasets, or turning the shape of a point
cloud into a fixed-length feature vector for downstream machine learning. The
JuliaTDA ecosystem provides a composable, pure-Julia implementation of this
whole pipeline.

## The ecosystem

A single `using JuliaTDA` brings the entire stack into scope:

| Package | Role |
|:--------|:-----|
| [MetricSpaces.jl](https://github.com/JuliaTDA/MetricSpaces.jl) | Geometry foundation: `EuclideanSpace`, distances, samplers, filters, transformations, and the `Datasets` submodule |
| [TDAmapper.jl](https://github.com/JuliaTDA/TDAmapper.jl) | The Mapper algorithm: `mapper`, `classical_mapper`, `ball_mapper`, plus Tables.jl helpers |
| [TDAplots.jl](https://github.com/JuliaTDA/TDAplots.jl) | Makie-based plotting, including the interactive `mapper_explorer` |
| [TDARipserer.jl](https://github.com/JuliaTDA/Ripserer.jl) | Persistent homology: `ripserer` and several filtrations |
| [TDAPersistenceDiagrams.jl](https://github.com/JuliaTDA/PersistenceDiagrams.jl) | Persistence diagrams, distances, and vectorizations for ML |
| [ToMATo.jl](https://github.com/JuliaTDA/ToMATo.jl) | Topological mode-seeking clustering: `tomato`, `proximity_graph` |
| [PersistenceInference.jl](https://github.com/JuliaTDA/PersistenceInference.jl) | Diagram resampling, curve confidence bands, explicit-null maximum-persistence and independence tests |
| [MultiparameterPersistence.jl](https://github.com/JuliaTDA/MultiparameterPersistence.jl) | Small-complex exact F₂ Hilbert/Koszul Betti/Euler invariants, signed measures and MLJ features |

[Explore the MultiparameterPersistence manual and worked examples](https://juliatda.github.io/MultiparameterPersistence.jl/dev/).

### How the packages compose

```
MetricSpaces  ──►  TDAmapper  ──►  TDAplots
                                      │
TDARipserer  ──►  TDAPersistenceDiagrams ◄──┘   (TDARipserer re-exports the basics)

ToMATo  (density-based clustering, built on MetricSpaces)
```

* **MetricSpaces → TDAmapper → TDAplots** is the Mapper pipeline. You start from
  a metric space, run the Mapper algorithm to get a graph, and plot it.
* **TDARipserer → TDAPersistenceDiagrams** is the persistent-homology pipeline.
  TDARipserer computes diagrams; TDAPersistenceDiagrams analyses and vectorizes them.
  TDARipserer already re-exports the *basics* of TDAPersistenceDiagrams (`birth`,
  `death`, `persistence`, `barcode`, …) as the very same bindings, so there is
  no name clash.
* **ToMATo** is an independent clustering algorithm that also builds on
  MetricSpaces.
* **PersistenceInference** works on point clouds or collections of diagrams,
  depending on the method. Its tests require an appropriate sampling/null
  design; see [Choosing a workflow](workflows.md).
* **MultiparameterPersistence** is a standalone package.
  It supplies reference algorithms for finite two-parameter grids rather than
  a general multiparameter barcode.

### Name resolution

Both `MetricSpaces` and `ToMATo` export a `knn_density`. Under `using JuliaTDA`
the unqualified name resolves to **MetricSpaces'** density filter; ToMATo's
clustering variant stays reachable as `JuliaTDA.ToMATo.knn_density`. Similarly,
`eccentricity` and `center` (also exported by `Graphs`) are pinned to their
MetricSpaces meaning.

## Tables.jl, built in

Because JuliaTDA depends on `Tables` directly, TDAmapper's Tables.jl extension
is always active. You can build a metric space straight from a `NamedTuple`, a
`DataFrame`, or any Tables.jl source with [`euclidean_space`](@ref), and
summarise a Mapper's nodes against the original table with
[`node_statistics`](@ref).

## Installation

### Development install (now)

Registration is deferred. From a local JuliaTDA.jl checkout, develop the ecosystem repositories in the same call:

```julia
using Pkg
Pkg.activate(".") # run from a local JuliaTDA.jl checkout
Pkg.develop([
    PackageSpec(url = "https://github.com/JuliaTDA/MultiparameterPersistence.jl"),
    PackageSpec(url = "https://github.com/JuliaTDA/MetricSpaces.jl"),
    PackageSpec(url = "https://github.com/JuliaTDA/TDAmapper.jl"),
    PackageSpec(url = "https://github.com/JuliaTDA/TDAplots.jl"),
    PackageSpec(url = "https://github.com/JuliaTDA/Ripserer.jl"),
    PackageSpec(url = "https://github.com/JuliaTDA/PersistenceDiagrams.jl"),
    PackageSpec(url = "https://github.com/JuliaTDA/ToMATo.jl"),
    PackageSpec(url = "https://github.com/JuliaTDA/PersistenceInference.jl"),
])
Pkg.instantiate()
```

For the current sibling checkouts (including unpublished changes), follow the
isolated-environment instructions in [Your first shape analysis](getting_started.md).
The umbrella requires Julia 1.10 or later. A plotting backend is separate;
`using JuliaTDA` does not activate one.

### Registry install (later)

Once the ecosystem is registered this becomes a single line:

```julia
using Pkg; Pkg.add("JuliaTDA")
```

## Worked examples

[Browse tutorials and worked examples](tutorials.md) by workflow. If you
use Ripser.py, KeplerMapper or R, see [Coming from Python or R?](migration.md)
for runnable translations. See [Troubleshooting and reproducibility](troubleshooting.md)
when moving to your own data.

Each package owns its complete API documentation. The umbrella focuses on
how the pieces compose and on interpretation of the resulting objects. Small
documentation examples demonstrate behavior; they do not replace calibration
or sensitivity checks for a scientific study.

## Project links

* GitHub organisation: <https://github.com/JuliaTDA>
* This package: <https://github.com/JuliaTDA/JuliaTDA.jl>
