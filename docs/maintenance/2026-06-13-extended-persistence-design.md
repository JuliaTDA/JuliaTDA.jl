# Design: Extended-persistence upgrade for differentiable Mapper (2026-06-13)

Approved design. Follows the Phase 5 Addendum (Tier G) and builds on
`Docs/2026-06-12-differentiable-mapper-design.md`. Makes the differentiable
Mapper loss **loop-aware**: ordinary 0-dim persistence of a Mapper graph is
near-trivial for a 1-D filter (monotone node values → zero gradient and blind
to loops), so this adds extended persistence — branches, per-component spread,
and **loops (H₁)** — as a differentiable loss.

## Key idea (why this is tractable)

Full extended persistence normally needs boundary-matrix reduction, but for a
**graph** two union-find passes (ascending + descending) recover the three
families we need. Every birth/death is a **vertex** value (edges take max/min of
endpoints), so the `@ignore_derivatives` pairing + gather differentiability from
the ordinary version carries over unchanged. Crucially, the *loss* needs only
the per-family **totals**, which are pairing-independent.

The three families on a graph `g` with node filtration `v`:

- **Ord0** (branches): the ascending sublevel merges — exactly the existing
  `persistence_pairs`. # = V − C.
- **Ext0** (per-component spread): one bar per connected component,
  `(min-node, max-node)` of that component. # = C.
- **Ext1** (loops / H₁): ascending **negative edges** (cycle creators) give H₁
  births = their **higher**-endpoint node; descending negative edges give H₁
  deaths = their **lower**-endpoint node. # = E − V + C = β₁. Total Ext1
  persistence = `Σ births − Σ deaths`, independent of the births↔deaths pairing.

Verified by hand on a 4-node ring with heights `[0,1,2,1]`: Ord0 = 0, Ext0 = 2,
**Ext1 = 2** (the loop's height range). A tent gives the opposite (Ext1 = 0,
Ord0 > 0).

## Approach

**Two-pass union-find** (not full boundary-matrix reduction): simpler, reuses
the existing union-find, returns node indices for gradients, and gives the
**exact** loss for any β₁. Caveat: individual Ext1 *bars* for β₁ > 1 use a
canonical **sorted** births↔deaths pairing; the **total is always exact**, and
the diagram is only used for inspection/vectorization, never the gradient.

## Part 1 — Shared persistence pass

New file `src/differentiable/extended_persistence.jl`.

- `_persistence_pass(g, v; ascending) -> (ord_pairs, neg_nodes, roots, comp_min, comp_max)`
  One union-find sweep (non-differentiable; pure combinatorics).
  - `ascending=true`: edge value = `max(v[u],v[v])`, processed ascending; elder
    rule with component birth = min value. `ord_pairs` = `(birth_idx, death_idx)`
    of positive-persistence merges (birth = younger comp's min node, death =
    higher endpoint of the merging edge). `neg_nodes` = higher-endpoint node of
    each negative edge (H₁ births). `roots` = final root per node; `comp_min`/
    `comp_max` = node index of min/max value per root.
  - `ascending=false`: edge value = `min(v[u],v[v])`, processed descending;
    `neg_nodes` = lower-endpoint node of each negative edge (H₁ deaths). Other
    outputs unused by callers.
- `persistence_pairs(g, v)` is re-expressed as `_persistence_pass(g, v; ascending=true).ord_pairs`
  (DRY; the existing public behavior and tests are unchanged).

## Part 2 — Extended diagram

- `_extended_pairs(g, v) -> (ord0, ext0, ext1)` (inside `@ignore_derivatives`):
  - `ord0` = ascending `ord_pairs`.
  - `ext0` = per component: `(comp_min[r], comp_max[r])` for each root `r`.
  - `ext1` = `(asc_neg_nodes, desc_neg_nodes)` paired by **sorted value**
    (both sorted descending, then zipped); exact total regardless of pairing.
- `extended_persistence(g, v) -> (ord0, ext0, ext1)` where each is a
  differentiable `(births, deaths)` pair gathered from `v` (the `v[idx]` trick).

## Part 3 — Loss

- `total_extended_persistence(g, v; dims=(0,1)) -> Real`
  Sum of bar lengths over the selected homology dims: `0` → Ord0 + Ext0,
  `1` → Ext1. Differentiable in `v`. Negate to *maximize*. Default `dims=(0,1)`.

## Part 4 — Integration

- `optimize_filter`'s **default loss** changes from `total_persistence` to
  `total_extended_persistence` → loop-aware out of the box. `total_persistence`
  (ordinary 0-dim) remains for opt-in 0-dim-only use.
- Export `extended_persistence`, `total_extended_persistence`.
- Update the `total_persistence` docstring note to point at the extended
  function instead of calling loops "deferred".

## Tests (`@testitem`)

1. Ring graph `cycle_graph(4)` with `v=[0.0,1.0,2.0,1.0]`: `ext1` total = 2.0,
   `ext0` total = 2.0, `ord0` total = 0.0 (hand-computed).
2. Tent vs circle contrast: tent mapper graph has Ext1 ≈ 0, Ord0 > 0; circle
   mapper graph has Ord0 ≈ 0, Ext1 > 0.
3. Two disconnected edges → exactly 2 Ext0 bars; β₁ = 0 ⇒ empty Ext1.
4. Gradient check: `Zygote` vs `FiniteDifferences` on `total_extended_persistence`
   for a fixed cycle graph with distinct node values.
5. End-to-end: `optimize_filter` on a `sphere` (circle) dataset now produces
   nonzero loss and **moves θ** — the case that was trivial under 0-dim. The
   headline win.

## Out of scope (v1)

Relative (Rel1) bars; exact per-bar Ext1 pairing for β₁ > 1 (sorted canonical
pairing used instead — exact totals). Both are unnecessary for the loss.

## Build order

Part 1 (shared pass) first; Part 2 depends on it; Part 3 on Part 2; Part 4
(integration + default swap) last, with the end-to-end test. Tests land with
each part. New file only; `optimize_filter` lives in the existing
`TDAmapperZygoteExt`.

## Workflow constraints

Commit directly to `main` in the TDAmapper.jl repo; stage only touched files;
conventional-commit prefixes; reference Phase 5 Tier G / the extended-persistence
upgrade; push when the user asks. This design doc lives in the non-git top-level
`Docs/` and is not committed.
