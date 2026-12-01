const _Bigrade = NTuple{2,Float64}

_grade_precedes(p, q) = p[1] <= q[1] && p[2] <= q[2]

function _grade_antichain(grades)
    ordered = _Bigrade[_slice_coordinates(g, "grade") for g in grades]
    sort!(ordered; lt=(p, q) -> p[1] < q[1] || (p[1] == q[1] && p[2] < q[2]))
    minimal = _Bigrade[]
    for grade in ordered
        if isempty(minimal) || grade[2] < last(minimal)[2]
            push!(minimal, grade)
        end
    end
    return minimal
end

"""
    MulticriticalBifiltration(simplices, grades)
    MulticriticalBifiltration(F::Bifiltration)

A finite simplicial complex with a nonempty set of finite minimal bigrades per
simplex. A simplex is present at a threshold if any of its grades is
componentwise at most that threshold. Duplicate and dominated grades are
discarded. Every grade of a simplex must dominate at least one grade of each
of its faces.

`F.grades[i]` is a vector of incomparable `(scale, function)` grades for
`F.simplices[i]`. Simplices are sorted by dimension and then by vertex labels,
and each antichain is sorted by increasing scale.
"""
struct MulticriticalBifiltration
    simplices::Vector{Tuple{Vararg{Int}}}
    grades::Vector{Vector{_Bigrade}}

    function MulticriticalBifiltration(simplices, grades)
        ss = Tuple{Vararg{Int}}[Tuple(sort!(collect(Int, s))) for s in simplices]
        gg = Vector{_Bigrade}[_grade_antichain(gs) for gs in grades]
        length(ss) == length(gg) || throw(ArgumentError("one grade set per simplex is required"))
        all(s -> !isempty(s) && all(>(0), s) && allunique(s), ss) ||
            throw(ArgumentError("simplices must have distinct positive vertex labels"))
        allunique(ss) || throw(ArgumentError("duplicate simplices"))
        all(!isempty, gg) || throw(ArgumentError("each simplex needs a grade"))
        lookup = Dict(s => g for (s, g) in zip(ss, gg))
        for (s, gs) in zip(ss, gg), face in _faces(s)
            haskey(lookup, face) || throw(ArgumentError("missing face $face"))
            all(g -> _active_grade(lookup[face], g), gs) ||
                throw(ArgumentError("face $face is born after $s"))
        end
        order = sortperm(ss; by=s -> (length(s), s))
        return new(ss[order], gg[order])
    end
end

MulticriticalBifiltration(F::Bifiltration) =
    MulticriticalBifiltration(F.simplices, ((g,) for g in F.grades))

function _active_grade(grades, threshold)
    i = searchsortedlast(grades, (threshold[1], Inf); by=first, lt=(<))
    return i > 0 && _grade_precedes(grades[i], threshold)
end

_slice_times(F::MulticriticalBifiltration, origin, direction) =
    Float64[minimum(g -> _slice_time(g, origin, direction), grades) for grades in F.grades]
