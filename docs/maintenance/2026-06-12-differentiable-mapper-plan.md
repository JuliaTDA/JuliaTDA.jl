# Differentiable Mapper (pragmatic core) — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add gradient-based Mapper filter optimization to TDAmapper.jl — a soft cover, a differentiable 0-dimensional persistence of the Mapper graph, and an `optimize_filter` routine — following the design in `Docs/2026-06-12-differentiable-mapper-design.md`.

**Architecture:** New `src/differentiable/` files plus a Zygote/Optimisers package extension. The persistence *pairing* (union-find) runs inside `ChainRulesCore.@ignore_derivatives`, returning integer node indices; the diagram is formed by plain indexing (`v[idx]`), which Zygote differentiates natively. Gradients flow `θ → filter values f_X → node filtration v → diagram → loss`, with the graph combinatorics rebuilt between epochs but held fixed within a gradient step.

**Tech Stack:** Julia 1.9+, Graphs.jl, ChainRulesCore.jl (new direct dep), Zygote.jl + Optimisers.jl (weakdeps, extension), FiniteDifferences.jl (test-only), TestItems.jl.

---

## File Structure

- `TDAmapper.jl/Project.toml` — add `ChainRulesCore` dep; add test extras + (Task 6) weakdeps/extension.
- `TDAmapper.jl/src/TDAmapper.jl` — add `using ChainRulesCore`; `include` + `export` the new files.
- `TDAmapper.jl/src/differentiable/graph_persistence.jl` — `persistence_pairs`, `persistence_diagram`, `total_persistence` (the reusable core).
- `TDAmapper.jl/src/differentiable/soft_cover.jl` — `soft_membership`, `_sigmoid`.
- `TDAmapper.jl/src/differentiable/filters.jl` — `LinearFilter`.
- `TDAmapper.jl/src/differentiable/soft_mapper.jl` — `SoftMapper`, `node_filtration`, `soft_mapper`, `optimize_filter` stub, and the end-to-end `@testitem`.
- `TDAmapper.jl/ext/TDAmapperZygoteExt.jl` — the `optimize_filter` method.

Tests are `@testitem` blocks embedded in each source file (house convention). Run with:
`julia --project=. -e 'using Pkg; Pkg.test()'`

Workflow: commit directly to `main` in `TDAmapper.jl/`; stage only touched files; conventional-commit prefixes; do **not** push.

---

## Task 1: Dependencies & test configuration

**Files:**
- Modify: `TDAmapper.jl/Project.toml`

- [ ] **Step 1: Add `ChainRulesCore` to `[deps]`**

In `[deps]`, add the line (keep alphabetical-ish ordering is not required):
```toml
ChainRulesCore = "d360d2e6-b24c-11e9-a2a3-2a2ae2dbcce4"
```

- [ ] **Step 2: Add test-only deps to `[extras]` and the test target**

In `[extras]`, add:
```toml
FiniteDifferences = "26cc04aa-876d-5657-8c51-4c34ba976000"
Optimisers = "3bd65402-5787-11e9-1adc-39752487f4e2"
Zygote = "e88e6eb3-aa80-5325-afca-941959d7151f"
```
Change the `[targets]` line to:
```toml
[targets]
test = ["DataFrames", "FiniteDifferences", "Optimisers", "Tables", "Test", "TestItemRunner", "Zygote"]
```

- [ ] **Step 3: Add `[compat]` bounds**

In `[compat]`, add:
```toml
ChainRulesCore = "1"
FiniteDifferences = "0.12, 0.13"
Optimisers = "0.3, 0.4"
Zygote = "0.6, 0.7"
```

- [ ] **Step 4: Verify the package resolves and loads**

Run: `cd TDAmapper.jl && julia --project=. -e 'using Pkg; Pkg.resolve(); using TDAmapper; println("ok")'`
Expected: prints `ok` (after possibly precompiling new deps), no errors.

- [ ] **Step 5: Commit**

```bash
cd TDAmapper.jl
git add Project.toml
git commit -m "build: add ChainRulesCore dep and Zygote/Optimisers/FiniteDifferences test deps (Phase 5 Tier G)"
```

---

## Task 2: Differentiable graph persistence

**Files:**
- Create: `TDAmapper.jl/src/differentiable/graph_persistence.jl`
- Modify: `TDAmapper.jl/src/TDAmapper.jl`

- [ ] **Step 1: Wire `using ChainRulesCore` and the include+export into the module**

In `src/TDAmapper.jl`, after the line `using Graphs` (line ~15) add:
```julia
using ChainRulesCore
```
After the `include("classical_mapper.jl")` / `export classical_mapper` block (around line 59), add:
```julia
include("differentiable/graph_persistence.jl")
export persistence_pairs, persistence_diagram, total_persistence
```

- [ ] **Step 2: Write the failing test (in the new file)**

Create `src/differentiable/graph_persistence.jl` with ONLY the test first:
```julia
@testitem "graph persistence — hand-computed barcode" begin
    using TDAmapper
    using Graphs

    g = path_graph(4)                     # edges (1,2),(2,3),(3,4)
    v = [1.0, 4.0, 0.5, 2.0]

    pairs = persistence_pairs(g, v)
    @test pairs.birth_idx == [1]
    @test pairs.death_idx == [2]

    d = persistence_diagram(g, v)
    @test d.births == [1.0]
    @test d.deaths == [4.0]

    @test total_persistence(g, v) ≈ 3.0

    # one local minimum (monotone) ⇒ no finite bars
    @test total_persistence(path_graph(4), [1.0, 2.0, 3.0, 4.0]) == 0.0
end

@testitem "graph persistence — gradient matches finite differences" begin
    using TDAmapper
    using Graphs
    using Zygote
    using FiniteDifferences

    g = path_graph(4)
    v = [1.0, 4.0, 0.5, 2.0]

    gz = Zygote.gradient(vv -> total_persistence(g, vv), v)[1]
    gfd = FiniteDifferences.grad(central_fdm(5, 1), vv -> total_persistence(g, vv), v)[1]

    @test gz ≈ [-1.0, 1.0, 0.0, 0.0] atol = 1e-6
    @test gz ≈ gfd atol = 1e-5
end
```

- [ ] **Step 3: Run the test to verify it fails**

Run: `cd TDAmapper.jl && julia --project=. -e 'using Pkg; Pkg.test()'`
Expected: FAIL — `UndefVarError: persistence_pairs not defined` (the function does not exist yet).

- [ ] **Step 4: Write the implementation (prepend above the tests in the same file)**

```julia
"""
    persistence_pairs(g, v) -> (birth_idx, death_idx)

Pairing of the 0-dimensional **sublevel** persistence of graph `g` filtered by
node values `v` (edge value = max of its endpoints; elder rule via union-find).
Returns vectors of **node indices** into `v`: each finite class is born at
`v[birth_idx[k]]` and dies at `v[death_idx[k]]`. The single essential class
(global minimum) is dropped. Non-differentiable (pure combinatorics).
"""
function persistence_pairs(g, v::AbstractVector)
    n = length(v)
    parent = collect(1:n)
    function find(x)
        while parent[x] != x
            parent[x] = parent[parent[x]]
            x = parent[x]
        end
        return x
    end

    birth_val = collect(float.(v))    # per-root: min value in the component
    birth_node = collect(1:n)         # per-root: node index achieving that min

    es = collect(Graphs.edges(g))
    evals = [max(v[Graphs.src(e)], v[Graphs.dst(e)]) for e in es]
    order = sortperm(evals)

    birth_idx = Int[]
    death_idx = Int[]
    for k in order
        e = es[k]
        a = Graphs.src(e)
        b = Graphs.dst(e)
        ra = find(a)
        rb = find(b)
        ra == rb && continue
        # elder rule: the component with the larger birth value is the younger one and dies
        older, younger = birth_val[ra] <= birth_val[rb] ? (ra, rb) : (rb, ra)
        if evals[k] > birth_val[younger]
            dnode = v[a] >= v[b] ? a : b      # endpoint realizing the edge value
            push!(birth_idx, birth_node[younger])
            push!(death_idx, dnode)
        end
        parent[younger] = older               # older keeps its (smaller) birth_val/birth_node
    end
    return (birth_idx = birth_idx, death_idx = death_idx)
end

"""
    persistence_diagram(g, v) -> (births, deaths)

0-dimensional sublevel persistence diagram of `g` under node filtration `v`,
as value vectors. Differentiable in `v`: the pairing is computed inside
`@ignore_derivatives` and the values are gathered from `v` by indexing.
"""
function persistence_diagram(g, v::AbstractVector)
    pairs = ChainRulesCore.@ignore_derivatives persistence_pairs(g, v)
    return (births = v[pairs.birth_idx], deaths = v[pairs.death_idx])
end

"""
    total_persistence(g, v) -> Real

Sum of bar lengths of the 0-dimensional sublevel persistence of `g` under node
filtration `v`. Differentiable in `v`. Default loss for `optimize_filter`
(negate it to *maximize* topological signal).
"""
function total_persistence(g, v::AbstractVector)
    d = persistence_diagram(g, v)
    return sum(abs.(d.deaths .- d.births))
end
```

- [ ] **Step 5: Run the test to verify it passes**

Run: `cd TDAmapper.jl && julia --project=. -e 'using Pkg; Pkg.test()'`
Expected: PASS for both `graph persistence` testitems.

- [ ] **Step 6: Commit**

```bash
cd TDAmapper.jl
git add src/differentiable/graph_persistence.jl src/TDAmapper.jl
git commit -m "feat: differentiable 0-dim graph persistence (Phase 5 Tier G)"
```

---

## Task 3: Soft cover assignment

**Files:**
- Create: `TDAmapper.jl/src/differentiable/soft_cover.jl`
- Modify: `TDAmapper.jl/src/TDAmapper.jl`

- [ ] **Step 1: Wire include+export**

In `src/TDAmapper.jl`, immediately after the `graph_persistence.jl` block, add:
```julia
include("differentiable/soft_cover.jl")
export soft_membership
```

- [ ] **Step 2: Write the failing test (in the new file)**

Create `src/differentiable/soft_cover.jl` with the test first:
```julia
@testitem "soft_membership → hard membership as sharpness grows" begin
    using TDAmapper

    f_X = [0.3, 0.8, 1.5]
    U = [Interval(0.0, 0.6), Interval(0.4, 1.0)]

    Q = soft_membership(f_X, U; sharpness = 1000.0)
    hard = [1.0 0.0; 0.0 1.0; 0.0 0.0]

    @test size(Q) == (3, 2)
    @test all(0.0 .<= Q .<= 1.0)
    @test Q ≈ hard atol = 1e-3
end
```

- [ ] **Step 3: Run the test to verify it fails**

Run: `cd TDAmapper.jl && julia --project=. -e 'using Pkg; Pkg.test()'`
Expected: FAIL — `UndefVarError: soft_membership not defined`.

- [ ] **Step 4: Write the implementation (prepend above the test)**

```julia
_sigmoid(z) = 1 / (1 + exp(-z))

"""
    soft_membership(f_X, U; sharpness=10.0) -> Matrix

Smooth (differentiable) cover membership. Returns `Q ∈ [0,1]^{n×r}` where
`Q[i,j] = σ(sharpness·(f_X[i]-aⱼ))·σ(sharpness·(bⱼ-f_X[i]))` is a smooth bump
approximating the indicator of `f_X[i] ∈ Uⱼ = [aⱼ, bⱼ]`. As `sharpness → ∞`,
`Q` converges to TDAmapper's hard membership (`f_X[i] ∈ Uⱼ`) at interior
points. Generalizes `ImageCovers.R1Cover` membership.
"""
function soft_membership(f_X::AbstractVector{<:Real}, U::AbstractVector{<:Interval}; sharpness::Real = 10.0)
    n = length(f_X)
    r = length(U)
    Q = Matrix{Float64}(undef, n, r)
    for j in 1:r
        a = U[j].a
        b = U[j].b
        for i in 1:n
            t = f_X[i]
            Q[i, j] = _sigmoid(sharpness * (t - a)) * _sigmoid(sharpness * (b - t))
        end
    end
    return Q
end
```

- [ ] **Step 5: Run the test to verify it passes**

Run: `cd TDAmapper.jl && julia --project=. -e 'using Pkg; Pkg.test()'`
Expected: PASS for `soft_membership`.

- [ ] **Step 6: Commit**

```bash
cd TDAmapper.jl
git add src/differentiable/soft_cover.jl src/TDAmapper.jl
git commit -m "feat: smooth soft cover membership (Phase 5 Tier G)"
```

---

## Task 4: Linear filter

**Files:**
- Create: `TDAmapper.jl/src/differentiable/filters.jl`
- Modify: `TDAmapper.jl/src/TDAmapper.jl`

- [ ] **Step 1: Wire include+export**

In `src/TDAmapper.jl`, after the `soft_cover.jl` block, add:
```julia
include("differentiable/filters.jl")
export LinearFilter
```

- [ ] **Step 2: Write the failing test (in the new file)**

Create `src/differentiable/filters.jl` with the test first:
```julia
@testitem "LinearFilter values and gradient" begin
    using TDAmapper
    using Zygote

    X = EuclideanSpace([[1.0, 0.0], [0.0, 1.0], [1.0, 1.0]])
    f = LinearFilter()

    @test f(X, [1.0, 0.0]) ≈ [1.0, 0.0, 1.0]
    @test f(X, [0.0, 1.0]) ≈ [0.0, 1.0, 1.0]

    g = Zygote.gradient(θ -> sum(f(X, θ)), [1.0, 1.0])[1]
    @test g ≈ [2.0, 2.0]
end
```

- [ ] **Step 3: Run the test to verify it fails**

Run: `cd TDAmapper.jl && julia --project=. -e 'using Pkg; Pkg.test()'`
Expected: FAIL — `UndefVarError: LinearFilter not defined`.

- [ ] **Step 4: Write the implementation (prepend above the test)**

```julia
"""
    LinearFilter()

Parameterized linear filter `f_θ(x) = ⟨x, θ⟩` (the paper's linear filter).
Callable as `LinearFilter()(X, θ)`, returning the vector `[⟨xᵢ, θ⟩]`,
differentiable in `θ`. Any callable `(X, θ) -> Vector{<:Real}` may be used in
its place; only `LinearFilter` ships in v1.
"""
struct LinearFilter end

function (::LinearFilter)(X, θ::AbstractVector)
    P = ChainRulesCore.@ignore_derivatives reduce(hcat, collect(X))  # d × n, θ-independent
    return vec(transpose(θ) * P)
end
```

- [ ] **Step 5: Run the test to verify it passes**

Run: `cd TDAmapper.jl && julia --project=. -e 'using Pkg; Pkg.test()'`
Expected: PASS for `LinearFilter`.

- [ ] **Step 6: Commit**

```bash
cd TDAmapper.jl
git add src/differentiable/filters.jl src/TDAmapper.jl
git commit -m "feat: differentiable LinearFilter (Phase 5 Tier G)"
```

---

## Task 5: `soft_mapper`, `SoftMapper`, `node_filtration`, `optimize_filter` stub

**Files:**
- Create: `TDAmapper.jl/src/differentiable/soft_mapper.jl`
- Modify: `TDAmapper.jl/src/TDAmapper.jl`

- [ ] **Step 1: Wire include+export**

In `src/TDAmapper.jl`, after the `filters.jl` block, add:
```julia
include("differentiable/soft_mapper.jl")
export soft_mapper, SoftMapper, node_filtration, optimize_filter
```

- [ ] **Step 2: Write the failing test (in the new file)**

Create `src/differentiable/soft_mapper.jl` with the `soft_mapper` test first (the `optimize_filter` test is added in Task 6):
```julia
@testitem "soft_mapper builds a SoftMapper with node values" begin
    using TDAmapper
    using TDAmapper.IntervalCovers: Uniform
    using TDAmapper.Refiners: Trivial
    using TDAmapper.Nerves: SimpleNerve
    using Graphs

    pts = [[Float64(i), 0.0] for i in 0:9]
    X = EuclideanSpace(pts)

    sm = soft_mapper(X, [1.0, 0.0];
                     cover = Uniform(length = 4, expansion = 0.3),
                     refiner = Trivial(), nerve = SimpleNerve())

    @test sm isa SoftMapper
    @test length(sm.v) == length(sm.C)
    @test Graphs.nv(sm.g) == length(sm.C)
    @test size(sm.Q, 1) == length(X)
    @test all(isfinite, sm.v)
end

@testitem "node_filtration averages the filter over each node" begin
    using TDAmapper
    members = [[1, 2], [3]]
    f_X = [10.0, 20.0, 5.0]
    @test node_filtration(members, f_X) == [15.0, 5.0]
end
```

- [ ] **Step 3: Run the test to verify it fails**

Run: `cd TDAmapper.jl && julia --project=. -e 'using Pkg; Pkg.test()'`
Expected: FAIL — `UndefVarError: soft_mapper not defined`.

- [ ] **Step 4: Write the implementation (prepend above the tests)**

```julia
using TDAmapper.ImageCovers: R1Cover
using TDAmapper.IntervalCovers: Uniform
using TDAmapper.Refiners: Trivial
using TDAmapper.Nerves: SimpleNerve

"""
    SoftMapper{S<:MetricSpace, G}

Result of [`soft_mapper`](@ref). Wraps the metric space `X`, per-node point
index sets `C`, the nerve graph `g`, the node filtration values `v`
(`mean` of the filter over each node), the soft membership matrix `Q`
(n points × r intervals), and the filter values `f_X` at the given `θ`.

`Q` is stored for inspection and as the bridge to the Monte-Carlo (faithful)
version; it does **not** enter the v1 gradient.
"""
@kwdef struct SoftMapper{S<:MetricSpace, G}
    X::S
    C::Covering
    g::G
    v::Vector{Float64}
    Q::Matrix{Float64}
    f_X::Vector{Float64}
end

import Graphs
function Base.show(io::IO, sm::SoftMapper)
    print(io, "SoftMapper with $(Graphs.nv(sm.g)) nodes and $(Graphs.ne(sm.g)) edges")
end

"""
    node_filtration(members, f_X) -> Vector

Node filtration value of each mapper node: the `mean` of the filter values
`f_X` over the node's member point indices. Differentiable in `f_X`.
"""
node_filtration(members, f_X) = [mean(f_X[m]) for m in members]

"""
    soft_mapper(X, θ; filter=LinearFilter(), cover=Uniform(), refiner=Trivial(),
                nerve=SimpleNerve(), sharpness=10.0) -> SoftMapper

Build a Mapper at filter parameters `θ` together with its differentiable node
filtration and soft membership. The graph combinatorics use the existing hard
`R1Cover` (`f_X[i] ∈ interval`); node values are `mean(f_X)` over each node.
"""
function soft_mapper(X::MetricSpace, θ::AbstractVector;
        filter = LinearFilter(), cover = Uniform(), refiner = Trivial(),
        nerve = SimpleNerve(), sharpness::Real = 10.0)
    f_X = collect(float.(filter(X, θ)))
    cov = R1Cover(f_X, cover)
    M = mapper(X, cov, refiner, nerve)
    members = M.C
    v = Float64.(node_filtration(members, f_X))
    Q = soft_membership(f_X, cov.U; sharpness = sharpness)
    return SoftMapper(X = X, C = members, g = M.g, v = v, Q = Q, f_X = f_X)
end

"""
    optimize_filter(X, θ₀; kwargs...)

Gradient-tune the Mapper filter parameters. **Stub** — the method is provided
by the `TDAmapperZygoteExt` package extension, which loads once both `Zygote`
and `Optimisers` are present (`using Zygote, Optimisers`).
"""
function optimize_filter end
```

- [ ] **Step 5: Run the test to verify it passes**

Run: `cd TDAmapper.jl && julia --project=. -e 'using Pkg; Pkg.test()'`
Expected: PASS for both `soft_mapper` and `node_filtration` testitems.

- [ ] **Step 6: Commit**

```bash
cd TDAmapper.jl
git add src/differentiable/soft_mapper.jl src/TDAmapper.jl
git commit -m "feat: soft_mapper + node_filtration + optimize_filter stub (Phase 5 Tier G)"
```

---

## Task 6: `optimize_filter` Zygote/Optimisers extension

**Files:**
- Create: `TDAmapper.jl/ext/TDAmapperZygoteExt.jl`
- Modify: `TDAmapper.jl/Project.toml` (weakdeps + extensions)
- Modify: `TDAmapper.jl/src/differentiable/soft_mapper.jl` (add the end-to-end `@testitem`)

- [ ] **Step 1: Create the extension file**

Create `ext/TDAmapperZygoteExt.jl`:
```julia
"""
    TDAmapperZygoteExt

Package extension providing the [`optimize_filter`](@ref) method. Loads
automatically once both Zygote.jl and Optimisers.jl are available
(`using Zygote, Optimisers`).
"""
module TDAmapperZygoteExt

using TDAmapper
using TDAmapper: optimize_filter, total_persistence, node_filtration, LinearFilter
using TDAmapper.ImageCovers: R1Cover
using TDAmapper.IntervalCovers: Uniform
using TDAmapper.Refiners: Trivial
using TDAmapper.Nerves: SimpleNerve
import Zygote
import Optimisers

"""
    optimize_filter(X, θ₀; filter=LinearFilter(), loss=total_persistence,
                    cover=Uniform(), refiner=Trivial(), nerve=SimpleNerve(),
                    optimizer=Optimisers.Adam(), n_epochs=200) -> (θ, history)

Gradient-tune the filter parameters `θ` to minimize `loss(g, v(θ))` over the
Mapper graph. Each epoch rebuilds the graph combinatorics at the current `θ`
(held fixed within the step) and backpropagates the loss through the node
filtration into `θ`. Returns the optimized `θ` and the per-epoch loss `history`.
Negate `loss` to *maximize* (e.g. `loss = (g, v) -> -total_persistence(g, v)`).
"""
function TDAmapper.optimize_filter(X::MetricSpace, θ₀::AbstractVector;
        filter = LinearFilter(), loss = total_persistence,
        cover = Uniform(), refiner = Trivial(), nerve = SimpleNerve(),
        optimizer = Optimisers.Adam(), n_epochs::Integer = 200)
    θ = collect(float.(θ₀))
    state = Optimisers.setup(optimizer, θ)
    history = Float64[]
    for _ in 1:n_epochs
        f_X = collect(float.(filter(X, θ)))           # concrete values for combinatorics
        M = TDAmapper.mapper(X, R1Cover(f_X, cover), refiner, nerve)
        members = M.C
        g = M.g
        L = θ_ -> loss(g, node_filtration(members, filter(X, θ_)))
        out = Zygote.withgradient(L, θ)
        push!(history, out.val)
        grad = out.grad[1]
        grad === nothing && break
        state, θ = Optimisers.update!(state, θ, grad)
    end
    return (θ = θ, history = history)
end

end # module
```

- [ ] **Step 2: Register the extension in Project.toml**

In `TDAmapper.jl/Project.toml`, add a `[weakdeps]` entry for Zygote/Optimisers (Tables is already there) so the block reads:
```toml
[weakdeps]
Optimisers = "3bd65402-5787-11e9-1adc-39752487f4e2"
Tables = "bd369af6-aec1-5ad0-b16a-f7cc5008161c"
Zygote = "e88e6eb3-aa80-5325-afca-941959d7151f"
```
And extend `[extensions]` to:
```toml
[extensions]
TDAmapperTablesExt = "Tables"
TDAmapperZygoteExt = ["Zygote", "Optimisers"]
```

- [ ] **Step 3: Write the failing end-to-end test (append to `src/differentiable/soft_mapper.jl`)**

```julia
@testitem "optimize_filter runs and moves the filter" begin
    using TDAmapper
    using TDAmapper.IntervalCovers: Uniform
    using TDAmapper.Refiners: Trivial
    using TDAmapper.Nerves: SimpleNerve
    using Zygote, Optimisers       # triggers TDAmapperZygoteExt

    # two clusters separated along x, deterministic
    pts = vcat([[Float64(i) * 0.1, 0.0] for i in 0:9],
               [[3.0 + Float64(i) * 0.1, 0.0] for i in 0:9])
    X = EuclideanSpace(pts)

    θ0 = [1.0, 0.0]
    out = optimize_filter(X, θ0;
                          cover = Uniform(length = 8, expansion = 0.3),
                          refiner = Trivial(), nerve = SimpleNerve(),
                          n_epochs = 30)

    @test length(out.history) == 30
    @test all(isfinite, out.history)
    @test length(out.θ) == 2
    @test out.θ != θ0                              # optimizer moved the filter
end
```

- [ ] **Step 4: Run the test to verify it fails (before the extension is valid)**

Run: `cd TDAmapper.jl && julia --project=. -e 'using Pkg; Pkg.resolve()'`
Then: `cd TDAmapper.jl && julia --project=. -e 'using Pkg; Pkg.test()'`
Expected: the `optimize_filter` testitem FAILS if the extension/method is not yet picked up (e.g. `MethodError: no method matching optimize_filter`). If you created the extension file *and* edited Project.toml in Steps 1–2 already, this step instead confirms it PASSES — in that case proceed.

- [ ] **Step 5: Run the full suite to verify everything passes**

Run: `cd TDAmapper.jl && julia --project=. -e 'using Pkg; Pkg.test()'`
Expected: PASS — all testitems including `optimize_filter runs and moves the filter`.

- [ ] **Step 6: Commit**

```bash
cd TDAmapper.jl
git add ext/TDAmapperZygoteExt.jl Project.toml src/differentiable/soft_mapper.jl
git commit -m "feat: optimize_filter via Zygote/Optimisers extension (Phase 5 Tier G)"
```

---

## Self-Review notes (already applied)

- **Spec coverage:** soft cover (Task 3), differentiable graph persistence (Task 2), `LinearFilter` (Task 4), `soft_mapper`/`SoftMapper`/`node_filtration` (Task 5), `optimize_filter` extension (Task 6), `@ignore_derivatives` gradient strategy (Tasks 2 & 4), dependency changes (Task 1), all five spec tests (Tasks 2,3,4,5,6). Out-of-scope items (MC sampling, extended persistence, non-linear filters) intentionally absent.
- **Type consistency:** `persistence_pairs` returns `(birth_idx, death_idx)`; `persistence_diagram` returns `(births, deaths)`; `total_persistence(g, v)`; `node_filtration(members, f_X)`; `optimize_filter(...) -> (θ, history)`; `SoftMapper` fields `X, C, g, v, Q, f_X`. These names are used consistently across Tasks 2, 5, 6.
- **Note:** `optimize_filter` is a bare stub (matches the `euclidean_space`/`node_statistics` Tables-stub house pattern); calling it without `using Zygote, Optimisers` raises a `MethodError`. This is a deliberate, minor deviation from the spec's "informative `MapperArgumentError`" for house consistency.
