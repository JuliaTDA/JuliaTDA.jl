"""
    Bifiltration(simplices, grades)

A finite, downward-closed simplicial complex with grades `(scale, function)`.
Vertex labels are positive integers. Every face must occur and have a componentwise
smaller or equal grade. Coefficients throughout this package are F₂.

Supply one finite two-coordinate grade per nonempty simplex. The constructor
sorts vertex labels, rejects duplicate simplices/repeated vertices, and orders
the stored complex by simplex dimension and vertex labels. `F.simplices[i]`
and `F.grades[i]` refer to the same simplex. A simplex is active at `(r,a)`
when both grade coordinates are at most those thresholds.
"""
struct Bifiltration
    simplices::Vector{Tuple{Vararg{Int}}}
    grades::Vector{NTuple{2,Float64}}
    function Bifiltration(simplices, grades)
        ss = Tuple{Vararg{Int}}[Tuple(sort!(collect(Int, s))) for s in simplices]
        gg = NTuple{2,Float64}[(Float64(g[1]), Float64(g[2])) for g in grades]
        length(ss) == length(gg) || throw(ArgumentError("one grade per simplex is required"))
        all(s -> !isempty(s) && all(>(0), s) && allunique(s), ss) ||
            throw(ArgumentError("simplices must have distinct positive vertex labels"))
        allunique(ss) || throw(ArgumentError("duplicate simplices"))
        all(g -> all(isfinite, g), gg) || throw(ArgumentError("grades must be finite"))
        lookup = Dict(s => g for (s, g) in zip(ss, gg))
        for (s, g) in zip(ss, gg), face in _faces(s)
            haskey(lookup, face) || throw(ArgumentError("missing face $face"))
            all(lookup[face] .<= g) || throw(ArgumentError("face $face is born after $s"))
        end
        order = sortperm(ss; by=s -> (length(s), s))
        new(ss[order], gg[order])
    end

    function Bifiltration(simplices, grades, ::Val{:function_rips}, ordered)
        all(g -> all(isfinite, g), grades) || throw(ArgumentError("grades must be finite"))
        ordered && return new(simplices, grades)
        # Clique enumeration visits each fixed-size subsequence in vertex order.
        order = sortperm(simplices; by=length)
        return new(simplices[order], grades[order])
    end
end

_faces(s) = length(s) == 1 ? Tuple{Vararg{Int}}[] :
    [Tuple(s[j] for j in eachindex(s) if j != i) for i in eachindex(s)]

"""
    bifiltration(points, values; dim_max=1, max_scale=Inf, max_simplices=20_000, backend=:auto)

Function-Rips bifiltration: the grade of a simplex is its maximum pairwise
Euclidean distance and maximum vertex function value. `points` are a vector of
coordinate vectors (or a matrix with points in columns). Enumerates through
dimension `dim_max + 1`, including the boundaries needed for H`dim_max`.
`max_scale` truncates the Rips complex. Enumeration is exponential: the explicit
size limit prevents accidentally requesting a large dense research computation.

`values` contains one finite function value per point. Matrix input uses **points
in columns**; vector input uses equally sized finite coordinate vectors. Scale
is an edge-length threshold with no factor of two; vertices have scale grade 0.
Function levels may be negative. Returns a [`Bifiltration`](@ref).

The constructor includes all simplices of size at most `dim_max+2` whose maximum
edge length is at most `max_scale`. `dim_max` must be nonnegative, `max_scale`
nonnegative (possibly `Inf`), and `max_simplices` at least the vertex count.
Euler invariants concern this actual dimension-truncated complex, including the
extra chain dimension, rather than a full Rips complex in all dimensions.
Use `backend=:sparse` to enumerate cliques in the radius graph or
`backend=:dense` to use a full distance matrix. `backend=:auto` keeps
the dense path for very small inputs and enumerates cliques otherwise.
It builds the radius graph by scanning pairs when a sample indicates that most
pairs are within the radius, or when the input is unsuitable for a KD tree.
"""
function bifiltration(points, values; dim_max::Integer=1, max_scale=Inf,
        max_simplices::Integer=20_000, backend::Symbol=:auto)
    backend in (:auto, :sparse, :dense) ||
        throw(ArgumentError("backend must be :auto, :sparse, or :dense"))
    X = points isa AbstractMatrix ? collect(eachcol(points)) : collect(points)
    n = length(X)
    n > 0 || throw(ArgumentError("points must be nonempty"))
    length(values) == n || throw(ArgumentError("one function value per point"))
    dim_max >= 0 || throw(ArgumentError("dim_max must be nonnegative"))
    max_scale >= 0 && !isnan(max_scale) || throw(ArgumentError("invalid max_scale"))
    max_simplices >= n || throw(ArgumentError("max_simplices is smaller than vertex count"))
    d = length(first(X))
    d > 0 && all(x -> length(x) == d && all(isfinite, x), X) ||
        throw(ArgumentError("finite, equally sized coordinate vectors required"))
    all(isfinite, values) || throw(ArgumentError("function values must be finite"))
    max_size = dim_max >= n - 2 ? n : Int(dim_max) + 2
    if backend === :dense || (backend === :auto && n < 16)
        return _dense_function_rips(X, values, max_size, max_scale, max_simplices)
    end
    index = _function_rips_index(X, d, max_scale)
    if backend === :auto && _dense_radius_sample(index, n)
        index = nothing
    end
    return _sparse_function_rips(X, values, max_size, max_scale, max_simplices, index)
end

_rips_distance(a, b) = sqrt(sum(abs2, a .- b))

function _add_rips_simplex!(simplices, grades, simplex, scale, level, max_simplices)
    length(simplices) < max_simplices ||
        throw(ArgumentError("max_simplices exceeded; lower max_scale or dim_max"))
    push!(simplices, Tuple(simplex))
    push!(grades, (scale, level))
    return nothing
end

function _dense_function_rips(X, values, max_size, max_scale, max_simplices)
    n = length(X)
    D = [_rips_distance(X[i], X[j]) for i in 1:n, j in 1:n]
    simplices, grades = Tuple{Vararg{Int}}[], NTuple{2,Float64}[]
    function visit(simplex, scale, level)
        _add_rips_simplex!(simplices, grades, simplex, scale, level, max_simplices)
        length(simplex) >= max_size && return
        for j in (last(simplex) + 1):n
            grade = max(scale, maximum(D[i, j] for i in simplex))
            grade <= max_scale && visit(vcat(simplex, j), grade, max(level, values[j]))
        end
    end
    for i in 1:n
        visit([i], 0.0, Float64(values[i]))
    end
    return Bifiltration(simplices, grades, Val(:function_rips), false)
end

# Use the index only where the search coordinates preserve the input arithmetic.
# Pad the candidate radius for rounding and underflow. Check the original
# radius using the same distance computation as the dense backend.
function _function_rips_index(X, dim, radius)
    isfinite(radius) && 1 <= dim <= 12 || return nothing
    all(x -> x isa AbstractVector{Float64} && axes(x, 1) == Base.OneTo(dim), X) ||
        return nothing
    limit = sqrt(floatmax(Float64) / dim) / 4
    all(x -> all(y -> abs(y) <= limit, x), X) || return nothing
    coordinates = stack(X)
    bound = nextfloat(max(Float64(radius), sqrt(floatmin(Float64))) * (1 + 4dim * eps()))
    return (; tree=KDTree(coordinates), coordinates, bound)
end

_dense_radius_sample(::Nothing, n) = false

function _dense_radius_sample(index, n)
    neighbors = Int[]
    samples = 8
    found = 0
    for i in 0:(samples - 1)
        empty!(neighbors)
        inrange!(neighbors, index.tree, view(index.coordinates, :, 1 + div(i * n, samples)),
            index.bound)
        found += length(neighbors) - 1
    end
    return found > samples * (n - 1) ÷ 2
end

function _radius_candidates!(buffer, ::Nothing, i, n)
    return (i + 1):n
end

function _radius_candidates!(buffer, index, i, n)
    empty!(buffer)
    inrange!(buffer, index.tree, view(index.coordinates, :, i), index.bound)
    sort!(buffer)
    return view(buffer, (searchsortedlast(buffer, i) + 1):length(buffer))
end

const _RipsCandidate = Tuple{Int,Float64}

function _sparse_function_rips(X, values, max_size, max_scale, max_simplices, index)
    n = length(X)
    forward = [_RipsCandidate[] for _ in 1:n]
    simplices, grades = Tuple{Vararg{Int}}[], NTuple{2,Float64}[]
    neighbors = Int[]
    for i in 1:n
        _add_rips_simplex!(simplices, grades, (i,), 0.0, values[i], max_simplices)
    end
    if max_size >= 2
        for i in 1:n, j in _radius_candidates!(neighbors, index, i, n)
            distance = _rips_distance(X[i], X[j])
            distance <= max_scale || continue
            _add_rips_simplex!(simplices, grades, (i, j), distance,
                max(Float64(values[i]), values[j]), max_simplices)
            max_size > 2 && push!(forward[i], (j, distance))
        end
    end
    if max_size > 2
        buffers = [_RipsCandidate[] for _ in 3:max_size]
        simplex = Int[]
        for i in 1:n, (position, (j, distance)) in enumerate(forward[i])
            push!(simplex, i, j)
            common = _intersect_forward!(buffers[1], forward[i], position + 1, forward[j])
            _extend_rips_clique!(simplices, grades, simplex, distance,
                max(Float64(values[i]), values[j]), common, forward, buffers, values,
                max_size, max_simplices)
            empty!(simplex)
        end
    end
    return Bifiltration(simplices, grades, Val(:function_rips), max_size <= 3)
end

# Each candidate carries the largest edge to the current clique. Intersecting
# with a new vertex's forward neighbors adds one edge to that maximum.
function _intersect_forward!(common, candidates, start, neighbors)
    empty!(common)
    i, j = start, 1
    @inbounds while i <= length(candidates) && j <= length(neighbors)
        u, a = candidates[i]
        v, b = neighbors[j]
        if u == v
            push!(common, (u, max(a, b)))
            i += 1
            j += 1
        elseif u < v
            i += 1
        else
            j += 1
        end
    end
    return common
end

function _extend_rips_clique!(simplices, grades, simplex, scale, level, candidates,
        forward, buffers, values, max_size, max_simplices)
    for (position, (v, distance)) in enumerate(candidates)
        push!(simplex, v)
        grade = max(scale, distance)
        next_level = max(level, values[v])
        _add_rips_simplex!(simplices, grades, simplex, grade, next_level, max_simplices)
        if length(simplex) < max_size
            common = _intersect_forward!(buffers[length(simplex) - 1], candidates,
                position + 1, forward[v])
            _extend_rips_clique!(simplices, grades, simplex, grade, next_level, common,
                forward, buffers, values, max_size, max_simplices)
        end
        pop!(simplex)
    end
    return nothing
end
