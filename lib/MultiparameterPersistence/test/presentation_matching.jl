@testset "Exact distance and matching of free bigraded modules" begin
    empty_grades = Tuple{Int,Int}[]
    @test free_presentation_matching(empty_grades, empty_grades) == (distance=0, matching=Int[])
    mismatch = free_presentation_matching([(0, 0)], empty_grades)
    @test isinf(mismatch.distance) && isnothing(mismatch.matching)
    @test_throws ArgumentError free_presentation_matching([(0.5, 0)], [(0, 0)])
    source = [(0, 0), (1, 1)]
    target = [(0, 1), (1, 0)]
    result = free_presentation_matching(source, target)
    @test result.distance == 2
    @test sort(result.matching) == [1, 2]
    # Construct the optimal graded link and explicitly switch back to the input labelling.
    free(gs) = BigradedPresentation(gs, [], falses(length(gs), 0))
    labelled = free(target[result.matching])
    perm = [j == result.matching[i] for j in eachindex(target), i in eachindex(source)]
    @test verify_presentation_chain(free(source), free(target), [free(source) => labelled];
        budget=result.distance, junctions=(nothing, perm => transpose(perm)))
    @test presentation_distance_lower_bound(free(source), free(target)) == result.distance
    large = free_presentation_matching([(typemin(Int), -1//7)], [(typemax(Int), 1//5)])
    @test large.distance isa Rational{BigInt}
    @test large.distance == big(typemax(Int)) - big(typemin(Int)) + 12//35
    # Exhaust *all* assignments of each pair of 3-point multisets on the square.
    grid = [(0, 0), (0, 1), (1, 0), (1, 1)]
    triples = [[grid[i], grid[j], grid[k]] for i in 1:4 for j in i:4 for k in j:4]
    perms = [(i, j, k) for i in 1:3 for j in 1:3 for k in 1:3 if i != j && i != k && j != k]
    length1(p, q) = abs(p[1]-q[1]) + abs(p[2]-q[2])
    for s in triples, t in triples
        optimum = minimum(sum(length1(s[i], t[m[i]]) for i in 1:3) for m in perms)
        candidate = free_presentation_matching(s, t)
        @test candidate.distance == optimum
        @test sort(candidate.matching) == [1,2,3] && sum(length1(s[i], t[candidate.matching[i]]) for i in 1:3) == optimum
    end
end

@testset "Mixed jumps of the terminal image flags" begin
    free(gs) = BigradedPresentation(gs, [], falses(length(gs), 0))
    origin = free([(0, 0)])
    zero_module = free([])
    shifted = free([(3//5, -1)])
    redundant = BigradedPresentation([(0, 0), (1, 0)], [(1, 0)], reshape([1, 1], 2, 1))
    @test presentation_distance_lower_bound(redundant, shifted) == 8//5
    # Both generators represent the *same* terminal vector; each separate axis
    # sees it at zero, although there is no fiber at the origin.
    fork = BigradedPresentation([(1, 0), (0, 1)], [(1, 1)], reshape([1, 1], 2, 1))
    @test presentation_distance_lower_bound(fork, origin) == 0
    @test presentation_distance_lower_bound(fork, shifted) == 8//5
    transient = BigradedPresentation([(0, 0)], [(5, 5)], trues(1, 1))
    @test presentation_distance_lower_bound(transient, zero_module) == 10
    @test isinf(presentation_distance_lower_bound(transient, origin))
    @test isinf(presentation_distance_lower_bound(origin, zero_module))
    edited = BigradedPresentation([(0, 0)], [(0, 0)], trues(1, 1))
    empty!(edited.generator_grades)
    @test_throws ArgumentError presentation_distance_lower_bound(edited, zero_module)

    # Independent quotient oracle for all 64 binary 3x2 matrices at three
    # different assignments of the generator grades. Represent each vector in a
    # quotient by the smallest integer in its coset and intersect enumerated sets.
    function oracle(grades, a, b)
        rels = [0, a, b, xor(a,b)]
        rep(v) = minimum(xor(v,r) for r in rels)
        function flag(axis, level)
            mask = sum((1 << (i-1) for i in eachindex(grades) if grades[i][axis] <= level); init=0)
            return Set(rep(v) for v in 0:7 if (v & mask) == v)
        end
        k = [trailing_zeros(length(intersect(flag(1,x), flag(2,y)))) for x in -1:1, y in -1:1]
        births = Tuple{Int,Int}[]
        for i in 2:3, j in 2:3
            multiplicity = k[i,j] - k[i-1,j] - k[i,j-1] + k[i-1,j-1]
            append!(births, fill((i-2, j-2), multiplicity))
        end
        return births
    end
    for grades in ([(0,1),(1,0),(1,1)], [(1,1),(0,0),(0,1)], [(0,1),(0,1),(1,0)]), a in 0:7, b in 0:7
        coefficients = [isodd(v >> (i-1)) for i in 1:3, v in (a,b)]
        p = BigradedPresentation(grades, [(1,1),(1,1)], coefficients)
        expected = oracle(grades, a, b)
        @test presentation_distance_lower_bound(p, free(expected)) == 0
        # Move one generator coordinate; both endpoints have this same matrix.
        next_grades = copy(grades)
        next_grades[1] = (1 - grades[1][1], grades[1][2])
        q = BigradedPresentation(next_grades, [(1,1),(1,1)], coefficients)
        @test presentation_distance_lower_bound(p, q) <= presentation_chain_bound(p, q, [p => q])
    end
end
