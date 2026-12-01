# Design: Differentiable Mapper (pragmatic core) (2026-06-12)

Approved design. Follows the 2026 Roadmap Phase 5 Addendum (Tier G, items 19–20);
serves the goal "optimize the Mapper filter function by gradient descent",
adapting Oulhaj–Carrière–Michel, *Differentiable Mapper for Topological
Optimization of Data Representation*, ICML 2024 (arXiv:2402.12854).

Scope is the **pragmatic core**: a smooth/soft cover assignment plus a
differentiable 0-dimensional persistence of the Mapper graph, optimized
deterministically with Zygote. The Monte-Carlo Bernoulli sampling, extended
persistence, and convergence-theory noise term from the paper are deferred to a
later "faithful reproduction" pass (see Out of scope). All code lands in
TDAmapper.jl; the gradient loop ships as a package extension so core TDAmapper
stays dependency-light.

## Gradient strategy (applies throughout)

The persistence *pairing* (which node/edge gives birth/death) is discrete and
non-differentiable; only the diagram *values* are differentiable. We compute the
pairing inside `ChainRulesCore.@ignore_derivatives`, returning integer indices
into the node-value vector, then form the diagram by plain indexing
(`v[birth_idx]`, `v[death_idx]`) — which Zygote differentiates natively. No
hand-written `rrule`. This is also the reusable seed for the Tier H
differentiable-persistence primitive.

## Part 1 — Soft cover assignment

New file `src/differentiable/soft_cover.jl`.

- `soft_membership(f_X::Vector{<:Real}, U::Vector{<:Interval}; sharpness=10.0) -> Matrix`
  Returns `Q ∈ [0,1]^{n×r}`, `Q[i,j] = σ(sharpness·(f_X[i]-aⱼ))·σ(sharpness·(bⱼ-f_X[i]))`
  for interval `Uⱼ = [aⱼ,bⱼ]` (smooth bump approximating the indicator). As
  `sharpness → ∞`, `Q` converges to TDAmapper's existing hard membership
  (`f_X[i] ∈ Uⱼ`). Differentiable in `f_X`. Generalizes `ImageCovers.R1Cover`
  membership rather than forking a parallel cover path.

## Part 2 — Differentiable graph persistence (the reusable core)

New file `src/differentiable/graph_persistence.jl`.

- `persistence_pairs(g, v::Vector{<:Real}) -> (birth_idx::Vector{Int}, death_idx::Vector{Int})`
  0-dimensional **sublevel** persistence of graph `g` under node filtration `v`
  (edge value = max of its endpoints; elder rule via union-find). Non-differentiable;
  returns indices into `v`. The infinite class (global component) is dropped in v1.
- `persistence_diagram(g, v) -> (births::Vector, deaths::Vector)`
  `idx = @ignore_derivatives persistence_pairs(g, v); (v[idx.birth_idx], v[idx.death_idx])`.
  Differentiable in `v`.
- `total_persistence(g, v) = sum(abs, deaths .- births)`
  Default loss functional. Differentiable in `v`.

## Part 3 — Parameterized filter

New file `src/differentiable/filters.jl`.

- `struct LinearFilter end` with `(::LinearFilter)(X, θ) -> Vector` computing
  `X·θ` (the paper's linear filter `f_θ(x)=⟨x,θ⟩`). Default filter.
- Any callable `(X, θ) -> Vector{<:Real}` is accepted in its place; only
  `LinearFilter` ships in v1 (YAGNI — covers the paper's experiments).

## Part 4 — `soft_mapper` construction

New file `src/differentiable/soft_mapper.jl`.

- `soft_mapper(X::MetricSpace, θ; filter=LinearFilter(), cover, refiner, nerve, sharpness=10.0) -> SoftMapper`
  1. `f_X = filter(X, θ)`.
  2. Build the graph combinatorics from the existing **hard** cover at the
     current `θ` (reuse `make_cover`/`refine_cover`/`make_graph` unchanged —
     `ImageCovers.R1Cover` semantics, `f_X[i] ∈ interval`).
  3. Node `k` covers point-set `cₖ`; node value `v[k] = mean(f_X[i] for i in cₖ)`
     (differentiable in `θ`).
  4. Also compute `Q = soft_membership(f_X, U; sharpness)`.
  5. Return `SoftMapper(X, C, g, v, Q, node_members)` — a struct wrapping the
     graph `g`, node values `v`, soft memberships `Q`, and per-node index sets,
     usable both for the loss and for inspection/plotting.
- `validate(::SoftMapper)` per house convention (errors.jl pattern).

**Where the gradient flows in v1:** through the node filtration `θ → f_X → v`
(the `mean` over each node's fixed member set), then through the differentiable
diagram. The soft membership `Q` is **stored for inspection and as the bridge to
the faithful (Monte-Carlo) version, but does not enter the v1 gradient** — the
combinatorics come from the hard cover and are held fixed within a gradient
step. This matches the paper's per-sample gradient (which differentiates the
filtration on a fixed graph), minus the sampling.

## Part 5 — `optimize_filter` (package extension)

New extension `ext/TDAmapperZygoteExt.jl` (weak deps: `Zygote`, `Optimisers`).
Stub `optimize_filter` declared+exported in TDAmapper proper; method in the
extension (mirrors the `TDAmapperTablesExt` pattern). Calling it without Zygote
loaded throws an informative `MapperArgumentError`.

- `optimize_filter(X, θ₀; filter=LinearFilter(), loss=total_persistence, cover, refiner, nerve, optimizer=Optimisers.Adam(), n_epochs=200, sharpness=10.0) -> (θ, history)`
  Each epoch: rebuild the graph at the current `θ`; define
  `L(θ) = loss(g, v(θ))`; `grad = Zygote.gradient(L, θ)`; update `θ` via
  `Optimisers`. Returns optimized `θ` and the per-epoch loss `history`.

Correctness note (documented in the docstring): combinatorics are refreshed
*between* epochs but held fixed *within* a gradient step — exactly the
per-sample gradient the paper takes, minus Monte-Carlo sampling. The
non-differentiable refiner is therefore fine.

## Dependencies

- Add `ChainRulesCore` as a direct dep (lightweight) for `@ignore_derivatives`.
- Add `Zygote`, `Optimisers` as `[weakdeps]`; register extension
  `TDAmapperZygoteExt = ["Zygote", "Optimisers"]`.
- Test extras: add `Zygote`, `Optimisers`, `FiniteDifferences`.

## Tests (`@testitem`, in the source files)

1. `soft_membership` → hard membership as `sharpness → ∞` (approx).
2. `persistence_pairs`/`persistence_diagram` on a hand-computed small graph
   (path graph, known node values → known barcode).
3. Gradient check: `Zygote.gradient(total_persistence)` vs `FiniteDifferences`
   on a fixed small graph.
4. End-to-end: scaled-down 3D-shape experiment — assert `optimize_filter`
   decreases the loss and rotates `θ` toward the known-good filter direction
   (cosine similarity increases).
5. `@ignore_derivatives` does not perturb combinatorics (pairing identical
   inside/outside an AD context).

## Out of scope (v1) — bridges to the faithful reproduction

Monte-Carlo Bernoulli sampling and the stochastic-subgradient noise term;
extended persistence of the Mapper graph (v1 is ordinary 0-dim sublevel);
non-linear parameterized filters beyond `LinearFilter`. Listed as future work
toward the faithful ICML-2024 mode.

## Build order

Part 2 (graph persistence) and Part 1 (soft cover) are independent — build
first, in parallel. Part 3 (filter) is trivial and independent. Part 4
(`soft_mapper`) depends on 1+3 and the existing cover/refiner/nerve pipeline.
Part 5 (`optimize_filter` extension) depends on 2+4. Tests land with each part.

## Workflow constraints

Commit directly to `main` in the TDAmapper.jl repo; stage only files this task
touches; conventional-commit prefixes; reference Phase 5 Addendum Tier G /
items 19–20; do not push (user pushes manually). This design doc lives in the
non-git top-level `Docs/` and is not committed, matching the existing
`2026-06-11-mapper-exploration-umbrella-design.md`.
