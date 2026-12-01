function _minimum_relation_basis(p)
    order = sortperm(p.relation_grades; by=sum)
    _, pivots = _rref(view(p.coefficients, :, order))
    return order[pivots]
end

function _distance_to_zero(p, basis)
    length(basis) == length(p.generator_grades) || return big(1)//big(0)
    return sum(j -> sum(p.relation_grades[j]), basis; init=zero(Rational{BigInt})) -
        sum(sum, p.generator_grades; init=zero(Rational{BigInt}))
end

"""
    presentation_distance_to_zero(p; certificate=false)

Compute the exact 1-presentation distance from a [`BigradedPresentation`](@ref)
to zero. Sort relation columns by the sum of their two grade coordinates and
find a minimum-weight basis with F₂ elimination. Subtract the total generator
weight from its weight. The result is a `Rational{BigInt}`, with positive
infinity when the relation columns do not span the generator space.

With `certificate=true`, return `(distance, target, moves, junctions)` as a
named tuple. For finite distance, `target` is the empty presentation and
`moves` and `junctions` form an attaining chain for
[`verify_presentation_chain`](@ref). At infinite distance, `target` is still
the empty presentation and both witness fields are `nothing`.
"""
function presentation_distance_to_zero(p::BigradedPresentation; certificate::Bool=false)
    _valid_presentation(p) || throw(ArgumentError("invalid bigraded presentation"))
    basis = _minimum_relation_basis(p)
    distance = _distance_to_zero(p, basis)
    certificate || return distance

    target = BigradedPresentation([], [], falses(0, 0))
    isinf(distance) && return (distance=distance, target=target, moves=nothing, junctions=nothing)
    moves, junctions = _chain_to_zero(p, basis)
    return (distance=distance, target=target, moves=moves, junctions=junctions)
end

function _chain_to_zero(p, basis)
    moves = Pair{BigradedPresentation,BigradedPresentation}[]
    junctions = Union{Nothing,Pair{BitMatrix,BitMatrix}}[]
    n = length(p.generator_grades)
    identity_map = falses(n, n)
    for i in 1:n
        identity_map[i, i] = true
    end

    current = p
    for axis in 1:2
        births = [grade[axis] for grade in p.generator_grades]
        birth_counts = Dict{Rational{BigInt},Int}()
        for birth in births
            birth_counts[birth] = get(birth_counts, birth, 0) + 1
        end
        remaining = sum(j -> current.relation_grades[j][axis], basis; init=zero(Rational{BigInt})) -
            sum(births; init=zero(Rational{BigInt}))
        while remaining > 0
            # Some level has more basis columns than rows born at that level.
            # A dependence of their restrictions lets us clear those rows.
            by_level = Dict{Rational{BigInt},Vector{Int}}()
            for j in basis
                level = current.relation_grades[j][axis]
                push!(get!(Vector{Int}, by_level, level), j)
            end
            level = minimum(a for (a, cols) in by_level if length(cols) > get(birth_counts, a, 0))
            cols = sort!(by_level[level]; by=j -> current.relation_grades[j][3-axis])
            rows = findall(==(level), births)
            dependence = findall(view(_kernel(view(current.coefficients, rows, cols)), :, 1))
            j = cols[last(dependence)]
            coefficients = copy(current.coefficients)
            for k in cols[dependence[1:end-1]]
                @views coefficients[:, j] .= xor.(coefficients[:, j], coefficients[:, k])
            end
            added_columns = length(dependence) > 1
            before = added_columns ?
                BigradedPresentation(p.generator_grades, current.relation_grades, coefficients) : current

            # Every added column was available at the replaced column's grade,
            # so the identity on generators gives the junction in both directions.
            push!(junctions, added_columns ? (identity_map => identity_map) : nothing)
            support = findall(view(coefficients, :, j))
            earlier = maximum(view(births, support))
            grades = copy(current.relation_grades)
            grades[j] = Base.setindex(grades[j], earlier, axis)
            after = BigradedPresentation(p.generator_grades, grades, coefficients)
            push!(moves, before => after)
            current = after
            remaining -= level - earlier
        end
    end

    # At zero residual weight, all generator grades match basis-column grades
    # through nonzero coefficients. The terminal quotient is zero at every grade.
    push!(junctions, falses(0, n) => falses(n, 0))
    return moves, junctions
end
