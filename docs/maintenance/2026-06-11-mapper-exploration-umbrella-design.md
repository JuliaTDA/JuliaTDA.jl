# Design: Mapper Exploration UX + JuliaTDA Umbrella (2026-06-11)

Approved design. Follows the 2026 Roadmap; serves the goal "do TDA explorations
with these packages, explore datasets with Mapper".

## Part 1 — Tables.jl extension in TDAmapper

Package extension `TDAmapperTablesExt` (weak dep: Tables.jl).

- `euclidean_space(table; cols=nothing, standardize=false) -> EuclideanSpace`
  Converts numeric columns of any Tables.jl source to `EuclideanSpace`.
  `cols` selects columns; default = all columns with `eltype <: Real`.
  `standardize=true` centers/scales each column.
- `node_statistics(M::AbstractMapper, table; stats=(mean,))`
  Returns a Tables.jl-compatible column table, one row per mapper node:
  `node`, `size`, then for each numeric column: one column per stat
  (`<col>_mean`, ...) plus `<col>_z` — standardized difference of node mean
  vs global mean in units of global std (0 when global std ≈ 0).
  Answers "which variables distinguish this flare?". Works on columns not
  used as filter.

Function stubs are declared (and exported) in TDAmapper proper; methods added
in the extension. Tests use DataFrames as a test dep.

## Part 2 — Interactive `mapper_explorer` in TDAplots

`mapper_explorer(M; data=nothing, node_values=nothing, node_size=nothing,
colormap=:viridis, layout_function=NetworkLayout.Spring(dim=2), markersize=6)`

- Two linked panels: left = mapper graph (same rendering rules as
  `mapper_plot`), right = scatter of original point cloud (first 2–3 dims of
  `M.X`, or user-supplied `data` positions).
- Hover node → tooltip: node id, point count, summary value (DataInspector
  `inspector_label`).
- Click node → member points highlighted in right panel, others dimmed;
  click empty space resets. Built on Makie Observables + `pick`;
  backend-agnostic (interactive under GLMakie/WGLMakie, static under
  CairoMakie).
- Returns the Figure; selection state observable accessible for tests.
- Tests (CairoMakie): construction + driving the selection observable
  directly and asserting color updates.

## Part 3 — Per-point eccentricity in MetricSpaces

`eccentricity(X)` per-point method (mean distance of each point to all
others), complementing the existing two-space scalar method. The
"filters for Mapper" worked example lands in the Part 4 docs site.

## Part 4 — JuliaTDA.jl umbrella + Documenter site

- New repo `JuliaTDA.jl` v0.1.0: `@reexport`s MetricSpaces, TDAmapper,
  TDAplots, ToMATo, TDARipserer (which already re-exports TDAPersistenceDiagrams).
  Resolve export collisions explicitly. Smoke tests that key symbols resolve.
- Documenter.jl site + GitHub Pages CI: landing page with ecosystem map,
  install instructions, 3 worked examples: (a) Mapper dataset exploration
  (`node_statistics`, `mapper_explorer`, density/eccentricity filters),
  (b) PH for ML (TDARipserer → vectorizations), (c) ToMATo clustering.

## Build order

Parts 1–3 in parallel (independent repos). Part 4 after, so its examples use
the new features.

## Workflow constraints (all parts)

Commit directly to `main` in each package's own repo; stage only files the
task touches; conventional-commit prefixes; reference roadmap sections;
do not push.
