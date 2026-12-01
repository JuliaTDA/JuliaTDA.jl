# P3 implementation and verification

The requested scope is all five P3 roadmap items. Registration is deferred.
The current package identities are TDARipserer and TDAPersistenceDiagrams.

## Deliverables

1. **Witness complexes:** weak/relaxed witness filtration and a lazy witness
   filtration using the existing PH engine. Validate face closure and known
   topology; benchmark a large witness cloud with few landmarks against Rips.
2. **Zigzag persistence:** an online simplex insertion/deletion API, interval
   decomposition over F2 in arbitrary requested dimensions, sparse binary
   algebra, and an independent rank-invariant test oracle. Include a changing
   complex example and reproducible performance measurements.
3. **Diagram averaging:** weighted squared Euclidean Wasserstein Fréchet
   minimization with optimal assignments, diagonal-aware updates, convergence
   diagnostics and multiple deterministic initializations. Support essential
   intervals with equal cardinality, and document local/non-unique optima.
4. **Vineyards/incremental persistence:** retain and update boundary reduction
   under filtration changes; track interval identities through adjacent
   transpositions rather than independently matching endpoint diagrams. Compare
   each update to a fresh PH computation and report reused work.
5. **Kernels:** the persistence scale-space kernel and persistence weighted
   Gaussian kernel (linear embedding and optional outer Gaussian). Verify paper
   formulas, Gram PSD, diagonal behavior and finite-interval conventions.

Each feature needs public docstrings, unit/reference tests, a runnable example,
a changelog entry and an umbrella integration test. Update ROADMAP only after
the corresponding implementation and verification are complete. Run the full
affected package suites and supported Julia versions before completion.

## Mathematical references

- de Silva and Carlsson, *Topological estimation using witness complexes*,
  https://doi.org/10.2312/SPBG/SPBG04/157-166
- Carlsson and de Silva, *Zigzag Persistence*,
  https://arxiv.org/abs/0812.0197
- Turner et al., *Fréchet Means for Distributions of Persistence Diagrams*,
  https://arxiv.org/abs/1206.2790
- Cohen-Steiner, Edelsbrunner and Morozov, *Vines and vineyards by updating
  persistence in linear time*, https://mrzv.org/publications/vineyards/
- Reininghaus et al., *A Stable Multi-Scale Kernel for Topological Machine
  Learning*, https://arxiv.org/abs/1412.6821
- Kusano, Fukumizu and Hiraoka, *Persistence weighted Gaussian kernel for
  topological data analysis*, https://arxiv.org/abs/1601.01741

## Progress

- Initial state inspected: none of P3 is implemented. Existing uncommitted fork
  migration and release preparation must be preserved.
- All five implementations, public APIs, reference tests, examples and changelog
  entries are present in TDARipserer and TDAPersistenceDiagrams. JuliaTDA exposes
  them through its existing re-export chain.
- Complete affected-package suites passed on Julia 1.12.5, including Aqua. P3
  tests also passed on Julia 1.6.7. Final targeted checks cover recycled zigzag
  coordinates and vineyard ties/crossings across cell dimensions.
- Documenter built the P3 pages and executed their examples. Reproducible
  benchmarks are in `TDARipserer.jl/benchmark/p3.jl`; verification results and
  supported scopes are recorded in [P3 verification](p3-verification.md).
