@testset "Exact presentation chain certificates" begin
    P = BigradedPresentation([(0, 0)], [], zeros(Int, 1, 0))
    Q = BigradedPresentation([(1//3, 0)], [], zeros(Int, 1, 0))
    R = BigradedPresentation([(0, 0), (1, 0)], [(1, 0)], reshape([1, 1], 2, 1))
    include_first = reshape([1, 0], 2, 1)
    identify = reshape([1, 1], 1, 2)
    junctions = [identify => include_first, nothing]
    @test presentation_chain_bound(R, Q, [P => Q]; junctions) == 1//3
    @test presentation_chain_bound(R, Q, [P => Q]; junctions) isa Rational{BigInt}
    @test verify_presentation_chain(R, Q, [P => Q]; budget=1//3, junctions)
    @test !verify_presentation_chain(R, Q, [P => Q]; budget=1//4, junctions)
    @test isnothing(presentation_chain_bound(R, Q, [P => Q]))
    @test presentation_chain_bound(P, R, (); junctions=(include_first => identify,)) == 0
    @test presentation_chain_bound(R, P, (); junctions=(identify => include_first,)) == 0
    @test presentation_chain_bound(Q, Q, ()) == 0

    # Nontrivial internal junction with a generator hidden by a relation at its birth.
    S = BigradedPresentation([(0, 0), (1, 0)], [(3//2, 2//5)], R.coefficients)
    path = [Q => P, R => S]
    @test presentation_chain_bound(Q, S, path; junctions=(nothing, include_first => identify, nothing)) ==
        1//3 + 1//2 + 2//5
    # A zero move or identity endpoint does not conceal an invalid adjoining map.
    @test isnothing(presentation_chain_bound(Q, S, path; junctions=(nothing, nothing, nothing)))
    @test isnothing(presentation_chain_bound(P, R, [P => R]))

    # The nontrivial shear squares to identity in F₂.
    free2 = BigradedPresentation([(0, 0), (0, 0)], [], zeros(Int, 2, 0))
    shear = [1 1; 0 1]
    @test verify_presentation_chain(free2, free2, (); budget=0, junctions=[shear => shear])
    # Only one of the two composites is an identity for this inclusion and projection.
    project_first = reshape([1, 0], 1, 2)
    @test !verify_presentation_chain(P, free2, (); budget=0, junctions=[include_first => project_first])
    @test !verify_presentation_chain(free2, P, (); budget=0, junctions=[project_first => include_first])
    unit = ones(Int, 1, 1)
    z = zeros(Int, 1, 1)
    @test !verify_presentation_chain(P, P, (); budget=0, junctions=[z => z])

    # Equal ultimate modules and inverse generator matrices do not certify the active fibers.
    early = BigradedPresentation([(0, 0)], [(0, 1)], unit)
    late = BigradedPresentation([(0, 0)], [(1, 1)], unit)
    for (src, dst) in [(early, late), (late, early)]
        @test !verify_presentation_chain(src, dst, (); budget=0, junctions=[unit => unit])
    end
    @test !verify_presentation_chain(P, Q, (); budget=0, junctions=[unit => unit])
    later_generator = reshape([0, 1], 2, 1)
    @test !verify_presentation_chain(P, R, (); budget=0, junctions=[later_generator => identify])

    # Dependence on a *span*, not on membership in the list of relation columns.
    gens = fill((0, 0), 3)
    left = BigradedPresentation(gens, [(0, 1), (0, 1)], [1 0; 0 1; 1 1])
    right = BigradedPresentation(gens, [(0, 1), (0, 1)], [1 1; 0 1; 1 0])
    id3 = [1 0 0; 0 1 0; 0 0 1]
    @test verify_presentation_chain(left, right, (); budget=0, junctions=[id3 => id3])
    too_late = BigradedPresentation(gens, [(0, 1), (1, 1)], right.coefficients)
    @test !verify_presentation_chain(left, too_late, (); budget=0, junctions=[id3 => id3])

    empty_p = BigradedPresentation([], [], zeros(Int, 0, 0))
    trivial = BigradedPresentation([(0, 0)], [(0, 0)], unit)
    to_empty, from_empty = zeros(Int, 0, 1), zeros(Int, 1, 0)
    @test verify_presentation_chain(empty_p, empty_p, (); budget=0)
    @test verify_presentation_chain(trivial, empty_p, (); budget=0, junctions=[to_empty => from_empty])
    @test !verify_presentation_chain(P, empty_p, (); budget=0, junctions=[to_empty => from_empty])
    # Zero relations still count as labelled positions in the cost of a supplied move.
    zero_rel = BigradedPresentation([], [(0, 0)], zeros(Int, 0, 1))
    shifted_zero = BigradedPresentation([], [(0, -1//5)], zeros(Int, 0, 1))
    @test presentation_chain_bound(zero_rel, shifted_zero, (zero_rel => shifted_zero,)) == 1//5
    @test presentation_chain_bound(zero_rel, shifted_zero, (); junctions=[zeros(Int, 0, 0) => zeros(Int, 0, 0)]) == 0

    # Promote before subtracting or adding, even when each coordinate fits into Int.
    lo = BigradedPresentation([(typemin(Int), -1//3)], [], zeros(Int, 1, 0))
    hi = BigradedPresentation([(typemax(Int), 1//7)], [], zeros(Int, 1, 0))
    expected = big(typemax(Int)) - big(typemin(Int)) + 10//21
    @test presentation_chain_bound(lo, hi, [lo => hi]) == expected
    @test verify_presentation_chain(lo, hi, [lo => hi]; budget=expected)
    @test !verify_presentation_chain(lo, hi, [lo => hi]; budget=expected-1//big(2)^120)
    a = BigradedPresentation([(1//typemax(Int), 0)], [], zeros(Int, 1, 0))
    b = BigradedPresentation([(1//(typemax(Int)-2), 0)], [], zeros(Int, 1, 0))
    @test presentation_chain_bound(a, b, [a => b]) == 2//(big(typemax(Int))*(typemax(Int)-2))

    @test_throws ArgumentError BigradedPresentation([(1, 1)], [(0, 1)], unit)
    @test_throws ArgumentError BigradedPresentation([(1, 1)], [], unit)
    @test_throws ArgumentError BigradedPresentation([(Inf, 0)], [], zeros(Int, 1, 0))
    @test_throws ArgumentError BigradedPresentation([(1//0, 0)], [], zeros(Int, 1, 0))
    @test_throws ArgumentError BigradedPresentation([(0, 0)], [(0, 0)], 2unit)
    @test_throws ArgumentError BigradedPresentation([(0, 0)], [(0, 0)], Float64.(unit))
    @test_throws ArgumentError BigradedPresentation([(0, 0, 0)], [], zeros(Int, 1, 0))
    for budget in (-1, 1.5, 1//0, NaN)
        @test_throws ArgumentError verify_presentation_chain(P, P, (); budget)
    end
    for maps in ([z => 2unit], [unit => Float64.(unit)], [unit => shear], [(unit, unit)], [], :invalid)
        @test isnothing(presentation_chain_bound(P, P, (); junctions=maps))
    end
    for moves in (:invalid, [(P, P)], [nothing => P], [P => Q, P => Q])
        @test isnothing(presentation_chain_bound(P, P, moves))
    end
    killed = BigradedPresentation([(0, 0)], [(0, 0)], unit)
    free = BigradedPresentation([(0, 0)], [(0, 0)], z)
    @test isnothing(presentation_chain_bound(killed, free, [killed => free]))

    # Inputs are copied; later edits to the exposed arrays are validated when verifying.
    births, coeffs = [(0, 0)], fill(true, 1, 1)
    edited = BigradedPresentation(births, [(0, 0)], coeffs)
    births[1] = (1, 1)
    coeffs[1, 1] = false
    @test edited.generator_grades == [(0, 0)] && edited.coefficients == unit
    edited.generator_grades[1] = (1, 1)
    @test isnothing(presentation_chain_bound(edited, edited, ()))
    pop!(edited.generator_grades)
    @test isnothing(presentation_chain_bound(empty_p, empty_p, [edited => edited]))
end

@testset "Generator lifts agree with direct fiber enumeration" begin
    # The oracle enumerates every generator vector and every linear combination
    # of active relations in each fiber. Bit masks encode vectors in F₂².
    function fiber(p, q)
        reached(g) = g[1] <= q[1] && g[2] <= q[2]
        active_mask = sum(1 << (i-1) for i in eachindex(p.generator_grades) if reached(p.generator_grades[i]); init=0)
        vectors = [x for x in 0:3 if (x & active_mask) == x]
        zeros_in_quotient = Set([0])
        for (j, g) in pairs(p.relation_grades)
            reached(g) || continue
            column = Int(p.coefficients[1, j]) + 2 * Int(p.coefficients[2, j])
            union!(zeros_in_quotient, Set(x ⊻ column for x in zeros_in_quotient))
        end
        return (; vectors, zeros_in_quotient)
    end
    image_of(columns, x) = (isodd(x) ? columns[1] : 0) ⊻ (x >= 2 ? columns[2] : 0)
    function check_direction(source, target, forward, backward)
        for x in source.vectors
            y = image_of(forward, x)
            y in target.vectors || return false
            if x in source.zeros_in_quotient && !(y in target.zeros_in_quotient)
                return false
            end
            (x ⊻ image_of(backward, y)) in source.zeros_in_quotient || return false
        end
        return true
    end
    presentations = [
        BigradedPresentation([(0, 0), (0, 0)], [], zeros(Int, 2, 0)),
        BigradedPresentation([(0, 0), (1, 0)], [(1, 0)], reshape([1, 1], 2, 1)),
        BigradedPresentation([(0, 1), (1, 0)], [(1, 1)], reshape([1, 1], 2, 1)),
        BigradedPresentation([(0, 1), (1, 0)], [(0, 1), (1, 1)], [1 1; 0 1]),
    ]
    points = [(0, 0), (0, 1), (1, 0), (1, 1)]
    fibers = [[fiber(p, q) for q in points] for p in presentations]
    maps = [((a, b), [a%2 b%2; a÷2 b÷2]) for a in 0:3 for b in 0:3]
    for (i, p) in pairs(presentations), (j, q) in pairs(presentations), (f, F) in maps, (g, G) in maps
        expected = all(zip(fibers[i], fibers[j])) do (s, t)
            check_direction(s, t, f, g) && check_direction(t, s, g, f)
        end
        @test verify_presentation_chain(p, q, (); budget=0, junctions=(F => G,)) == expected
    end
end
