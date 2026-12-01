"""Exact finite-grid, two-parameter persistence over F₂ for small simplicial complexes."""
module MultiparameterPersistence

using LinearAlgebra
using Tables

export Bifiltration, bifiltration, GridInvariant, hilbert_function,
    euler_surface, bigraded_betti, SignedMeasure, signed_measure,
    MeasureVectorizer, measure_vectorizer_model,
    BigradedPresentation, presentation_chain_bound, verify_presentation_chain,
    free_presentation_matching, presentation_distance_lower_bound,
    presentation_distance_to_zero

include("bifiltration.jl")
include("linear_algebra.jl")
include("presentation_chain.jl")
include("presentation_zero.jl")
include("presentation_matching.jl")
include("invariants.jl")
include("measures.jl")

end
