const _PresentationGrade = NTuple{2,Rational{BigInt}}

function _exact_rational(x)
    x isa Union{Integer,Rational} && !iszero(denominator(x)) ||
        throw(ArgumentError("expected a finite integer or rational, got $x"))
    return convert(Rational{BigInt}, x)
end

function _presentation_grade(g)
    g isa Union{Tuple,AbstractVector} && length(g) == 2 ||
        throw(ArgumentError("expected a two-coordinate grade, got $g"))
    x, y = g
    return (_exact_rational(x), _exact_rational(y))
end

_grade_leq(a, b) = a[1] <= b[1] && a[2] <= b[2]

function _is_binary_matrix(A)
    return A isa AbstractMatrix && all(x -> x isa Integer && (iszero(x) || isone(x)), A)
end

"""
    BigradedPresentation(generator_grades, relation_grades, coefficients)

A finite F₂ presentation with one matrix row per generator and one column per
relation. Each grade is a pair of integers or finite rationals in the product
order. Each nonzero entry must place the generator at or below the relation.
The constructor copies the grades and the binary matrix. Empty rows or columns
are supported, including zero generators and zero relations.

A fiber is the span of generators whose grades are reached, modulo the span of
relations whose grades are reached.
"""
struct BigradedPresentation
    generator_grades::Vector{_PresentationGrade}
    relation_grades::Vector{_PresentationGrade}
    coefficients::Matrix{Bool}

    function BigradedPresentation(generator_grades, relation_grades, coefficients)
        _is_binary_matrix(coefficients) ||
            throw(ArgumentError("presentation coefficients must be a matrix of zeros and ones"))
        generators = _PresentationGrade[_presentation_grade(g) for g in generator_grades]
        relations = _PresentationGrade[_presentation_grade(g) for g in relation_grades]
        p = new(generators, relations, Matrix{Bool}(coefficients))
        _valid_presentation(p) ||
            throw(ArgumentError("invalid matrix dimensions or incidence with the supplied grades"))
        return p
    end
end

function _valid_presentation(p::BigradedPresentation)
    size(p.coefficients) == (length(p.generator_grades), length(p.relation_grades)) || return false
    # The exposed arrays may have been edited after construction.
    for grades in (p.generator_grades, p.relation_grades), g in grades
        all(isfinite, g) || return false
    end
    for j in axes(p.coefficients, 2), i in axes(p.coefficients, 1)
        if p.coefficients[i, j] && !_grade_leq(p.generator_grades[i], p.relation_grades[j])
            return false
        end
    end
    return true
end

function _f2_product(A, B)
    C = falses(size(A, 1), size(B, 2))
    for j in axes(B, 2), k in axes(B, 1)
        if B[k, j]
            @views C[:, j] .= xor.(C[:, j], A[:, k])
        end
    end
    return C
end

# A column vanishes in a graded quotient iff the active relation columns span
# it. Group requests at the same grade so they can share a rank computation.
function _vanish_at_birth(p, vectors, grades)
    for grade in unique(grades)
        query = @view vectors[:, findall(==(grade), grades)]
        any(query) || continue
        active = findall(r -> _grade_leq(r, grade), p.relation_grades)
        relations = @view p.coefficients[:, active]
        _rank(hcat(relations, query)) == _rank(relations) || return false
    end
    return true
end

function _defines_map(source, target, F)
    for i in axes(F, 2), j in axes(F, 1)
        if F[j, i] && !_grade_leq(target.generator_grades[j], source.generator_grades[i])
            return false
        end
    end
    images = _f2_product(F, source.coefficients)
    return _vanish_at_birth(target, images, source.relation_grades)
end

function _acts_as_identity(p, F, G)
    residual = _f2_product(G, F)
    for i in axes(residual, 1)
        residual[i, i] = !residual[i, i]
    end
    return _vanish_at_birth(p, residual, p.generator_grades)
end

function _junction_valid(source, target, maps)
    if isnothing(maps)
        return source.generator_grades == target.generator_grades &&
            source.relation_grades == target.relation_grades &&
            source.coefficients == target.coefficients
    end
    maps isa Pair || return false
    forward, backward = first(maps), last(maps)
    dims = (length(target.generator_grades), length(source.generator_grades))
    forward isa AbstractMatrix && size(forward) == dims || return false
    backward isa AbstractMatrix && size(backward) == reverse(dims) || return false
    _is_binary_matrix(forward) && _is_binary_matrix(backward) || return false
    F, G = Matrix{Bool}(forward), Matrix{Bool}(backward)
    return _defines_map(source, target, F) && _defines_map(target, source, G) &&
        _acts_as_identity(source, F, G) && _acts_as_identity(target, G, F)
end

function _grade_cost(before, after)
    cost = zero(Rational{BigInt})
    for (a, b) in zip(before, after)
        cost += abs(a[1] - b[1]) + abs(a[2] - b[2])
    end
    return cost
end

"""
    presentation_chain_bound(source, target, moves; junctions=nothing)

Verify an explicit chain for the two-parameter **1-presentation distance** over
F₂. Return its exact cost as a `Rational{BigInt}`, or `nothing` for an invalid
witness. The cost certifies an upper bound on the distance.

Each move is a pair `before => after` of [`BigradedPresentation`](@ref)s whose
coefficient matrices agree in the supplied row and column order. The move costs
the sum of the Manhattan distances moved by all generators and relations.

For `m` moves, provide `m+1` junctions, in order from `source` to the first
move, between moves, and from the last move to `target`. A junction
`F => G` gives mutually inverse maps on the *quotient modules*: columns give
generator images, with target generators in rows. The verifier checks grade
compatibility, images of relations at birth, and both composites modulo active
relations. Use `nothing` at a junction of identical labelled presentations, or
omit `junctions` when all junctions are identical. An empty move list checks
a single isomorphism between the supplied endpoints.
"""
function presentation_chain_bound(source::BigradedPresentation, target::BigradedPresentation,
                                  moves; junctions=nothing)
    moves isa Union{Tuple,AbstractVector} || return nothing
    if !isnothing(junctions)
        junctions isa Union{Tuple,AbstractVector} && length(junctions) == length(moves) + 1 ||
            return nothing
    end
    _valid_presentation(source) && _valid_presentation(target) || return nothing
    previous = source
    cost = zero(Rational{BigInt})
    maps = isnothing(junctions) ? nothing : collect(junctions)
    for (i, move) in enumerate(moves)
        move isa Pair || return nothing
        before, after = first(move), last(move)
        before isa BigradedPresentation && after isa BigradedPresentation || return nothing
        _valid_presentation(before) && _valid_presentation(after) || return nothing
        _junction_valid(previous, before, isnothing(maps) ? nothing : maps[i]) || return nothing
        before.coefficients == after.coefficients || return nothing
        cost += _grade_cost(before.generator_grades, after.generator_grades)
        cost += _grade_cost(before.relation_grades, after.relation_grades)
        previous = after
    end
    _junction_valid(previous, target, isnothing(maps) ? nothing : last(maps)) || return nothing
    return cost
end

"""
    verify_presentation_chain(source, target, moves; budget, junctions=nothing)

Return `true` if the supplied presentation chain is valid and its exact cost is
at most `budget`, including equality. The budget must be a finite nonnegative
integer or rational. A rejected witness gives no lower bound on the distance.
See [`presentation_chain_bound`](@ref) for the encoding.
"""
function verify_presentation_chain(source::BigradedPresentation, target::BigradedPresentation,
                                   moves; budget, junctions=nothing)
    bound = _exact_rational(budget)
    bound >= 0 || throw(ArgumentError("budget must be nonnegative"))
    cost = presentation_chain_bound(source, target, moves; junctions)
    return !isnothing(cost) && cost <= bound
end
