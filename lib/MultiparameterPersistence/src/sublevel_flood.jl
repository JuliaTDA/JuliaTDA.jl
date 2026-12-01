"""
    sublevel_flood(points, values; landmarks, points_per_edge=20,
                   max_dimension=nothing, max_simplices=20_000,
                   max_distance_evaluations=10_000_000)

Construct a multicritical bifiltration using the unmasked, discretized
Sublevel Flood algorithm of Clémot, Digne, and Tierny (arXiv:2610.05441).
Use finite Euclidean points as coordinate vectors or columns of a matrix,
with one finite sublevel function value per point. Supply landmarks as
distinct 1-based point indices. Their order determines vertex labels.

The complex is the Delaunay triangulation of the landmarks, through
max_dimension (the ambient dimension by default). For each simplex and
function sublevel, its scale is the maximum over its barycentric samples
of the distance to the nearest sublevel point. The grid has
points_per_edge evenly spaced samples per edge, including both endpoints.
Equal function values enter together, and only minimal grades are stored.

The implementation supports ambient dimensions 1–3 and requires distinct,
full-dimensional landmarks. Ambiguous Delaunay triangulations can vary by
backend. All input points are used at each simplex. The size guards limit
the simplicial complex and the total number of point-to-sample distances.
"""
function sublevel_flood(points, values; landmarks, points_per_edge::Integer=20,
        max_dimension::Union{Nothing,Integer}=nothing, max_simplices::Integer=20_000,
        max_distance_evaluations::Integer=10_000_000)
    X = points isa AbstractMatrix ? collect(eachcol(points)) : collect(points)
    n = length(X)
    n > 0 || throw(ArgumentError("points must be nonempty"))
    length(values) == n || throw(ArgumentError("one function value per point"))
    dim = length(first(X))
    1 <= dim <= 3 || throw(ArgumentError("Sublevel Flood supports ambient dimensions 1–3"))
    all(x -> length(x) == dim && all(y -> y isa Real && isfinite(Float64(y)), x), X) ||
        throw(ArgumentError("finite, equally sized coordinate vectors required"))
    all(y -> y isa Real && isfinite(Float64(y)), values) ||
        throw(ArgumentError("function values must be finite"))
    coords = stack(x -> collect(Float64, x), X)
    levels = collect(Float64, values)

    ids = collect(landmarks)
    length(ids) >= dim + 1 && all(i -> i isa Integer && 1 <= i <= n, ids) &&
        allunique(ids) ||
        throw(ArgumentError("landmarks must be distinct 1-based indices spanning the ambient space"))
    sites = coords[:, Int.(ids)]
    allunique(eachcol(sites)) ||
        throw(ArgumentError("landmark coordinates must be distinct"))

    top_dim = isnothing(max_dimension) ? dim : max_dimension
    0 <= top_dim <= dim || throw(ArgumentError("max_dimension must lie in 0:$dim"))
    2 <= points_per_edge <= typemax(Int) || throw(ArgumentError("invalid points_per_edge"))
    max_simplices >= length(ids) || throw(ArgumentError("max_simplices is smaller than landmark count"))
    max_distance_evaluations > 0 || throw(ArgumentError("max_distance_evaluations must be positive"))

    simplices = _flood_simplices(sites, top_dim, max_simplices)
    resolutions = [binomial(big(points_per_edge) + k - 2, k - 1) for k in 1:(top_dim + 1)]
    work = sum(s -> resolutions[length(s)], simplices) * n
    work <= min(max_distance_evaluations, typemax(Int)) ||
        throw(ArgumentError("max_distance_evaluations exceeded; lower points_per_edge or max_dimension"))
    sort_order = sortperm(levels)
    sorted_points, sorted_levels = coords[:, sort_order], levels[sort_order]
    grades = [_flood_grades(sorted_points, sorted_levels,
                _flood_samples(sites, s, Int(points_per_edge) - 1, Int(resolutions[length(s)])))
              for s in simplices]
    return MulticriticalBifiltration(simplices, grades)
end

function _flood_simplices(sites, top_dim, max_simplices)
    dim, count = size(sites)
    cells = if dim == 1
        order = sortperm(vec(sites))
        [order[1:(end - 1)]'; order[2:end]']
    else
        centered = sites .- view(sites, :, 1:1)
        all(isfinite, centered) && rank(centered) == dim ||
            throw(ArgumentError("landmarks must span the ambient space"))
        count == dim + 1 ? reshape(1:count, :, 1) : delaunay(sites)
    end
    length(unique(cells)) == count || throw(ArgumentError("Delaunay omitted landmark sites"))
    simplices = Set{Tuple{Vararg{Int}}}()
    for cell in eachcol(cells)
        verts = sort!(collect(cell))
        for mask in 1:((1 << length(verts)) - 1)
            count_ones(mask) <= top_dim + 1 || continue
            simplex = Tuple(v for (i, v) in enumerate(verts) if isodd(mask >> (i - 1)))
            push!(simplices, simplex)
            length(simplices) <= max_simplices ||
                throw(ArgumentError("max_simplices exceeded; use fewer landmarks or a lower max_dimension"))
        end
    end
    return collect(simplices)
end

function _flood_samples(sites, simplex, denominator, count)
    dim, width = size(sites, 1), length(simplex)
    samples = zeros(Float64, dim, count)
    weights = zeros(Int, width)
    next = 1
    function visit(i, remaining)
        if i == width
            weights[i] = remaining
            for (v, weight) in zip(simplex, weights)
                iszero(weight) && continue
                for axis in 1:dim
                    samples[axis, next] += (weight / denominator) * sites[axis, v]
                end
            end
            next += 1
        else
            for weight in 0:remaining
                weights[i] = weight
                visit(i + 1, remaining - weight)
            end
        end
        return nothing
    end
    visit(1, denominator)
    return samples
end

function _flood_grades(points, values, samples)
    nearest = fill(Inf, size(samples, 2))
    grades = _Bigrade[]
    for (i, point) in enumerate(eachcol(points))
        for (j, sample) in enumerate(eachcol(samples))
            radius = 0.0
            for (x, y) in zip(point, sample)
                radius = hypot(radius, x - y)
            end
            nearest[j] = min(nearest[j], radius)
        end
        (i == length(values) || values[i] < values[i + 1]) || continue
        radius = maximum(nearest)
        isfinite(radius) || throw(ArgumentError("Sublevel Flood distances exceed the Float64 range"))
        if isempty(grades) || radius < last(grades)[1]
            push!(grades, (radius, values[i]))
        end
    end
    return grades
end
