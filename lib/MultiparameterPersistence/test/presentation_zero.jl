@testset "Exact presentation distance to zero" begin
    empty = BigradedPresentation([], [], falses(0, 0))
    zero_with_relations = BigradedPresentation([], [(-3, 1//5)], falses(0, 1))
    killed_at_birth = BigradedPresentation([(1, 3)], [(1, 3)], trues(1, 1))
    for p in (empty, zero_with_relations, killed_at_birth)
        result = presentation_distance_to_zero(p; certificate=true)
        @test iszero(result.distance)
        @test isempty(result.moves)
        @test verify_presentation_chain(p, result.target, result.moves;
            budget=result.distance, junctions=result.junctions)
    end

    deficient = BigradedPresentation([(0, 0), (0, 0)], [(1, 1)], trues(2, 1))
    @test isinf(presentation_distance_to_zero(deficient))
    result = presentation_distance_to_zero(deficient; certificate=true)
    @test isinf(result.distance) && isnothing(result.moves) && isnothing(result.junctions)
    @test iszero(presentation_distance_lower_bound(deficient, deficient))
    @test isinf(presentation_distance_lower_bound(deficient, empty))

    # Clearing the second row from the second column requires a junction.
    # The resulting column advances on both axes, leaving the redundant third
    # column fixed.
    p = BigradedPresentation([(0, -1//3), (1, 0)], [(1, 0), (1, 1//5), (4, 4)],
        [1 0 1; 1 1 0])
    q = BigradedPresentation([(0, 0)], [(1, 0)], trues(1, 1))
    result = presentation_distance_to_zero(p; certificate=true)
    @test result.distance isa Rational{BigInt}
    @test result.distance == presentation_distance_to_zero(p) == 23//15
    @test length(result.moves) == 2
    @test result.junctions[1] !== nothing
    @test last(result.moves[end]).relation_grades[3] == (4, 4)
    @test presentation_chain_bound(p, result.target, result.moves; junctions=result.junctions) ==
        result.distance
    @test verify_presentation_chain(p, result.target, result.moves;
        budget=result.distance, junctions=result.junctions)
    @test presentation_distance_lower_bound(p, q) == presentation_distance_lower_bound(q, p) == 8//15
    @test presentation_distance_lower_bound(p, empty) == result.distance

    p.relation_grades[1] = (-1, 0)
    @test_throws ArgumentError presentation_distance_to_zero(p)

    # At rank two, two binary columns span exactly when both are nonzero and
    # distinct. Compare against all possible bases with admissible incidences.
    grid = [(0, 0), (0, 1), (1, 0), (1, 1)]
    for birth in grid, death in grid, a in 0:3, b in 0:3, c in 0:3
        births = [(0, 0), birth]
        deaths = [(1, 1), death, (1, 1)]
        masks = (a, b, c)
        coefficients = [isodd(mask >> (i-1)) for i in 1:2, mask in masks]
        all(!coefficients[i, j] || all(births[i] .<= deaths[j]) for i in 1:2, j in 1:3) || continue
        p = BigradedPresentation(births, deaths, coefficients)
        weights = [sum(deaths[i]) + sum(deaths[j]) for i in 1:3 for j in (i+1):3
                   if !iszero(masks[i]) && !iszero(masks[j]) && masks[i] != masks[j]]
        expected = isempty(weights) ? big(1)//big(0) : minimum(weights) - sum(sum, births)
        result = presentation_distance_to_zero(p; certificate=true)
        @test result.distance == expected
        if isfinite(expected)
            @test presentation_chain_bound(p, result.target, result.moves; junctions=result.junctions) ==
                expected
        end
    end
end
