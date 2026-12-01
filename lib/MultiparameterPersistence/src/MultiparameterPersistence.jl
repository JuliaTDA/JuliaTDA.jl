"""Exact finite-grid, two-parameter persistence over F₂ for small simplicial complexes."""
module MultiparameterPersistence

using LinearAlgebra
using NearestNeighbors: KDTree, inrange!
using Tables
using MiniQhull: delaunay

export Bifiltration, bifiltration, GridInvariant, hilbert_function,
    euler_surface, bigraded_betti, SignedMeasure, signed_measure,
    MeasureVectorizer, measure_vectorizer_model,
    MulticriticalBifiltration, sublevel_flood, slice_barcode,
    BigradedPresentation, presentation_chain_bound, verify_presentation_chain,
    free_presentation_matching, presentation_distance_lower_bound,
    presentation_distance_to_zero

include("bifiltration.jl")
include("slices.jl")
include("multicritical.jl")
include("sublevel_flood.jl")
include("linear_algebra.jl")
include("presentation_chain.jl")
include("presentation_zero.jl")
include("presentation_matching.jl")
include("invariants.jl")
include("multicritical_invariants.jl")
include("koszul.jl")
include("measures.jl")

end
