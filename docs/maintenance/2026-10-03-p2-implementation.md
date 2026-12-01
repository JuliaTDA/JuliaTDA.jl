# P2 implementation, 3 October 2026

Registration is explicitly deferred. Preserve the existing experimental package identities
and all working-tree changes. Implement the six requested tracks with the following scope.

1. **MetricSpaces**: vertex-based cubical ECC, simplicial and cubical ECT, exact centered
   SECT integrals, reproducible directions and NamedTuple tables. Binary-image height,
   radial, Euclidean dilation/erosion and signed-distance filtrations; optional MLJ adapter.
2. **MultiparameterPersistence**, bundled in JuliaTDA.jl/lib so CI can use it before
   separate publication: function-Rips bifiltrations with size limits, exact F₂
   homology and inclusion maps on finite grids, Hilbert/Euler surfaces, Koszul bigraded
   Betti numbers β₀/β₁/β₂, Hilbert signed measures, Gaussian measure features and an MLJ
   transformer. This is a reference implementation for small complexes, not a replacement
   for RIVET. No MMA or minimal-presentation implementation is requested.
3. **TDARipserer**: sparse boundary extraction, F₂ minimum-weight homologous cycles and
   filling volumes through JuMP/HiGHS. Check solver optimality and document deterministic
   tie breaking. Cocycle conversion is restricted to H₁; cycle representatives support
   higher dimensions. Include brute-force optimality and boundary checks.
4. **TDARipserer/DelayEmbeddings extension**: use the upstream embedding and delay estimator;
   compute sliding-window PH without reimplementing the dynamics stack. Two seeded examples
   compose embedded points with MetricSpaces/Mapper.
5. **Image integration**: transformed arrays feed Cubical through a finite-threshold helper;
   test the cubical Euler convention and MLJ composition.
6. **TDAmapper**: explicit MLP parameter trees, generic optimizer parameter trees, optional
   Flux/Lux adapters with fixed inference states, and a reproducible radial-filter example
   with a quantitative comparison to a linear filter.

Every public API gets validation, docstrings, reference tests, a runnable example and a
changelog entry. Test new functionality in an isolated environment resolved from local
checkouts; run existing suites for changed packages and Julia 1.10 compatibility where
dependencies permit. Update the roadmap only from verified results.

Mathematical references: Turner et al. (2014), ECT; Meng et al. (2022), SECT,
https://arxiv.org/abs/2204.12699; Lesnick, Notes on Multiparameter Persistence,
https://mlesnick.github.io/840_2022/Math840_Notes_22.pdf (Koszul definition);
Oudot and Scoccola, https://arxiv.org/abs/2112.11901 (Hilbert signed invariants);
Dey, Hirani and Krishnamoorthy, https://arxiv.org/abs/1001.0338 (optimal chains).
The F₂ integer program here is not the oriented real/integer LP of the latter paper.

## Verified outcome

All six tracks are implemented and exported through JuliaTDA. Complete Julia 1.12
package suites pass for MetricSpaces, MultiparameterPersistence, TDAmapper,
TDARipserer and JuliaTDA (TDARipserer's two existing broken Rips expectations remain
marked broken). All six examples run in their own resolved environment, real MLJ
machines compose image preprocessing with cubical PH, and the new feature pages
render with Documenter.

Reference checks cover independent Euler cell counts, analytical SECT integrals,
anisotropic brute-force distances, exact Hilbert/Koszul identities including β₂,
Möbius reconstruction and feature perturbation bounds, exhaustive optimal-chain
search, parity certificates and neural parameter gradients. Julia 1.10 passes 112
core P2 assertions. Minimum-version checks pass 67 Euler/image assertions on 1.8,
16 neural assertions on 1.9, and 10 base PH workflow assertions on 1.6. Optional
extensions need Julia 1.9 or newer.

The radial-filter example's MSE is 0.2155343435 for least-squares linear regression
with an intercept and 0.0033644901 for the seeded MLP with a small graph penalty.
Registration, publication and unrelated P1/P3 changes remain outside this work.
