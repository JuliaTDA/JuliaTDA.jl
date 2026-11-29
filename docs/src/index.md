# JuliaTDA.jl

*The umbrella package for Topological Data Analysis in Julia.*

```@meta
CurrentModule = JuliaTDA
```

```@raw html
<a class="juliatda-showcase" href="assets/showcase/index.html">
  <img src="assets/showcase/m87.jpg" width="240" height="240" alt="The orange ring in the EHT image of M87*.">
  <span>
    <strong>How long does the ring last?</strong>
    <span>Drag a brightness threshold across the image of M87* and watch a loop appear and disappear.</span>
    <span class="juliatda-showcase-action">Open the interactive gallery</span>
  </span>
</a>
<p class="juliatda-showcase-credit">Image by <a href="https://www.eso.org/public/images/eso1907a/">EHT Collaboration</a>, <a href="https://creativecommons.org/licenses/by/4.0/">CC BY 4.0</a>. Square crop.</p>
```

New here? Start with [Your first shape analysis](getting_started.md), an
executed circle-to-PH-and-Mapper tutorial. Use [Choosing a workflow](workflows.md)
to pick a method, [Reading topological results](concepts.md) to interpret it,
and [Troubleshooting and reproducibility](troubleshooting.md) when moving to
your own data. Registration is deferred; the installation guide uses local
checkouts of the current stack.

Already using Ripser.py, KeplerMapper or R? See [Coming from Python or R?](migration.md) for runnable translations.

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
| MultiparameterPersistence (bundled in `lib/`) | Small-complex exact F₂ Hilbert/Koszul Betti/Euler invariants, signed measures and MLJ features |

```@raw html
<p><a href="multiparameter/index.html">Explore the MultiparameterPersistence manual and worked examples</a>.</p>
```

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
* **MultiparameterPersistence** is a separate package bundled under `lib/`.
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

Registration is deferred. From a local JuliaTDA.jl checkout, develop the bundled
multiparameter package and the sibling repositories in the same call:

```julia
using Pkg
Pkg.activate(".") # run from a local JuliaTDA.jl checkout
Pkg.develop([
    PackageSpec(path = "lib/MultiparameterPersistence"),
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

* [Mapper exploration](@ref) — load a table, choose a filter, run Mapper, colour
  by the filter, and use `node_statistics` to find what makes a flare special;
  plus the interactive `mapper_explorer`.
* [Persistent homology for ML](@ref) — point clouds → `ripserer` → diagram plots
  → `Landscape`/`PersistenceImage` feature matrix ready for a classifier.
* [ToMATo clustering](@ref) — a noisy multi-blob dataset → density →
  `proximity_graph` → `tomato` → a scatter coloured by cluster.
* [P2 expansion workflows](@ref) — Euler descriptors, multiparameter invariants,
  optimal chains, time series, cubical images and trainable Mapper filters.
* [Inference, differentiable PH, descriptors and tuning](@ref) — population
  mean bands and an introduction to optional learning integrations.
* [Changing shapes and comparing diagrams](examples/p3.md) — landmarks,
  cell edits, filtration-value updates, diagram means and kernels.

Each package owns its complete API documentation. The umbrella focuses on
how the pieces compose and on interpretation of the resulting objects. Small
documentation examples demonstrate behavior; they do not replace calibration
or sensitivity checks for a scientific study.

## Project links

* GitHub organisation: <https://github.com/JuliaTDA>
* This package: <https://github.com/JuliaTDA/JuliaTDA.jl>
