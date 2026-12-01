_manhattan(a, b) = abs(a[1] - b[1]) + abs(a[2] - b[2])

# Shortest augmenting paths for the square linear assignment problem. Indices
# 2:n+1 represent target columns; index 1 is the root of the alternating tree.
function _grade_assignment(source, target)
    n = length(source)
    infinity = big(1)//big(0)
    n == length(target) || return (distance=infinity, matching=nothing)
    costs = [_manhattan(a, b) for a in source, b in target]
    row_potential = zeros(Rational{BigInt}, n)
    col_potential = zeros(Rational{BigInt}, n + 1)
    row_at = zeros(Int, n + 1)
    parent = zeros(Int, n + 1)
    for root in 1:n
        row_at[1] = root
        col = 1
        used = falses(n + 1)
        slack = fill(infinity, n + 1)
        while row_at[col] != 0
            used[col] = true
            row = row_at[col]
            next_col = 0
            delta = infinity
            for j in 2:n+1
                used[j] && continue
                reduced = costs[row, j-1] - row_potential[row] - col_potential[j]
                if reduced < slack[j]
                    slack[j] = reduced
                    parent[j] = col
                end
                if slack[j] < delta
                    delta = slack[j]
                    next_col = j
                end
            end
            for j in 1:n+1
                if used[j]
                    row_potential[row_at[j]] += delta
                    col_potential[j] -= delta
                else
                    slack[j] -= delta
                end
            end
            col = next_col
        end
        while col != 1
            prev = parent[col]
            row_at[col] = row_at[prev]
            col = prev
        end
    end
    matching = zeros(Int, n)
    for j in 1:n
        matching[row_at[j+1]] = j
    end
    cost = sum((costs[i, matching[i]] for i in 1:n); init=zero(Rational{BigInt}))
    return (distance=cost, matching=matching)
end

"""
    free_presentation_matching(source_grades, target_grades)

Compute the exact 1-presentation distance between two finite free bigraded F₂
modules from their lists of generator birth grades. Coordinates are integers or
finite rationals. Repeated grades count separately. Returns a named tuple with
`distance::Rational{BigInt}` and a permutation `matching` such that source
occurrence `i` moves to target occurrence `matching[i]` in an optimal one-link
chain. Different ranks give positive infinity and `matching=nothing`.

The minimum total Manhattan assignment gives this distance even when intermediate
modules are allowed to have relations. The assignment takes O(n³) arithmetic
operations and O(n²) storage for two lists of length n.
"""
function free_presentation_matching(source_grades, target_grades)
    source = _PresentationGrade[_presentation_grade(g) for g in source_grades]
    target = _PresentationGrade[_presentation_grade(g) for g in target_grades]
    return _grade_assignment(source, target)
end

# Columns of `projection` are the labelled generators in terminal quotient
# coordinates: its kernel is the column span of the relation matrix.
function _terminal_flag_grades(p::BigradedPresentation)
    _valid_presentation(p) || throw(ArgumentError("invalid bigraded presentation"))
    grades = p.generator_grades
    any(p.coefficients) || return copy(grades)
    projection = transpose(_kernel(transpose(p.coefficients)))
    rank = size(projection, 1)
    result = _PresentationGrade[]
    iszero(rank) && return result

    # This basis is adapted to the second coordinate. Its prefix spans exactly
    # the images of generators up to the corresponding second-coordinate cut.
    by_y = sortperm(grades; by=last)
    _, independent = _rref(projection[:, by_y])
    basis = by_y[independent]
    coords = _coordinates(projection[:, basis], projection)
    reduced = falses(rank, rank)
    assigned = falses(rank)
    for i in sortperm(grades; by=first)
        v = coords[:, i]
        pivot = findlast(v)
        while !isnothing(pivot) && assigned[pivot]
            @views v .= xor.(v, reduced[:, pivot])
            pivot = findlast(v)
        end
        isnothing(pivot) && continue
        reduced[:, pivot] = v
        assigned[pivot] = true
        # Distinct largest pivots cannot cancel. At each first-coordinate cut,
        # pivots inside a y-prefix therefore count the flag intersection rank.
        push!(result, (grades[i][1], grades[basis[pivot]][2]))
    end
    return result
end

"""
    presentation_distance_lower_bound(source, target)

Return an exact rational lower bound on the 1-presentation distance between
arbitrary finite [`BigradedPresentation`](@ref)s. The two axis filtrations of
each terminal vector space give one point per terminal dimension via their
mixed intersection jumps. Their minimum Manhattan assignment cost bounds the
distance and is exact when both modules are free, including presentations with
redundant generators and relations. Unequal terminal ranks give positive
infinity.

When both distances to zero are finite, their absolute difference gives an
additional lower bound by the reverse triangle inequality.
"""
function presentation_distance_lower_bound(source::BigradedPresentation, target::BigradedPresentation)
    source_flags = _terminal_flag_grades(source)
    target_flags = _terminal_flag_grades(target)
    if isempty(source_flags) && isempty(target_flags)
        return abs(presentation_distance_to_zero(source) - presentation_distance_to_zero(target))
    end
    return _grade_assignment(source_flags, target_flags).distance
end
