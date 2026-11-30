@inline function _join_components!(parents, sizes, u, v)
    a, b = _component_root!(parents, u), _component_root!(parents, v)
    a == b && return false
    if sizes[a] < sizes[b]
        a, b = b, a
    end
    parents[b] = a
    sizes[a] += sizes[b]
    return true
end

function _component_betti(F, scales, levels)
    vertex_ids, edge_ids, endpoints = _component_incidence(F)
    vertex_grades, edge_grades = F.grades[vertex_ids], F.grades[edge_ids]
    ns, nl = length(scales), length(levels)
    n = length(vertex_ids)
    beta0, beta1, beta2 = zeros(Int, ns, nl), zeros(Int, ns, nl), zeros(Int, ns, nl)

    previous, current = zeros(Int, n, ns), zeros(Int, n, ns)
    previous_dims, current_dims = zeros(Int, ns), zeros(Int, ns)
    previous_merges, current_merges = zeros(Int, ns), zeros(Int, ns)
    active = falses(n)
    parents, sizes = Vector{Int}(undef, n), Vector{Int}(undef, n)
    merged, merged_sizes = Vector{Int}(undef, 2n), Vector{Int}(undef, 2n)
    incoming = zeros(Int, n)

    @inbounds for (j, level) in enumerate(levels)
        parents .= eachindex(parents)
        fill!(sizes, 1)
        fill!(active, false)
        vertex = edge = 1
        components = merges = 0
        for (i, scale) in enumerate(scales)
            new_vertex = false
            while vertex <= n && vertex_grades[vertex][1] <= scale
                if vertex_grades[vertex][2] <= level
                    active[vertex] = true
                    components += 1
                    new_vertex = true
                end
                vertex += 1
            end
            while edge <= length(endpoints) && edge_grades[edge][1] <= scale
                if edge_grades[edge][2] <= level
                    u, v = endpoints[edge]
                    joined = _join_components!(parents, sizes, u, v)
                    components -= joined
                    merges += joined
                end
                edge += 1
            end
            current_dims[i] = components
            current_merges[i] = merges

            # H₀ maps component labels to component labels. The first
            # Koszul rank counts the center components hit by either map.
            # The second is the incidence rank of a bipartite graph on
            # the left and below components, with an edge per corner component.
            count_incoming = i == 1 || new_vertex
            left_dim = i > 1 ? current_dims[i - 1] : 0
            corner_dim = i > 1 ? previous_dims[i - 1] : 0
            # A map with no component merges is injective. Otherwise
            # visit only the root of each corner component.
            count_corner = corner_dim != 0 && previous_merges[i] != previous_merges[i - 1]
            if count_corner
                merged .= eachindex(merged)
                fill!(merged_sizes, 1)
            end
            stamp = (j - 1) * ns + i
            r1 = count_incoming ? 0 : components
            r2 = count_corner ? 0 : corner_dim
            for v in eachindex(parents)
                center = active[v] ? _component_root!(parents, v) : 0
                current[v, i] = center
                iszero(center) && continue
                if count_incoming && incoming[center] != stamp &&
                        ((i > 1 && current[v, i - 1] != 0) || previous[v, i] != 0)
                    incoming[center] = stamp
                    r1 += 1
                end
                if count_corner && previous[v, i - 1] == v
                    r2 += _join_components!(merged, merged_sizes, current[v, i - 1], n + previous[v, i])
                end
            end
            beta0[i, j] = components - r1
            beta1[i, j] = left_dim + previous_dims[i] - r1 - r2
            beta2[i, j] = corner_dim - r2
        end
        previous, current = current, previous
        previous_dims, current_dims = current_dims, previous_dims
        previous_merges, current_merges = current_merges, previous_merges
    end
    return beta0, beta1, beta2
end

const _KoszulBasis = Vector{Union{Nothing,BitSet}}

function _insert_koszul_column!(basis::_KoszulBasis, column)
    while !isempty(column)
        pivot = last(column)
        previous = basis[pivot]
        if isnothing(previous)
            basis[pivot] = column
            return true
        end
        symdiff!(column, previous)
    end
    return false
end

struct _KoszulSpace
    boundaries::_KoszulBasis
    boundary_pivots::Vector{Int}
    representatives::Vector{BitSet}
end

function _append_koszul_cycle!(kernel, images, preimages, column, index)
    image, preimage = copy(column), BitSet((index,))
    while !isempty(image)
        pivot = last(image)
        previous = images[pivot]
        if isnothing(previous)
            images[pivot], preimages[pivot] = image, preimage
            return nothing
        end
        symdiff!(image, previous)
        symdiff!(preimage, preimages[pivot]::BitSet)
    end
    push!(kernel, preimage)
    return nothing
end

function _koszul_space(boundaries, kernel)
    # Scale sweeps only fill empty pivot slots. A snapshot keeps its list
    # of current pivots and shares their unchanged boundary columns.
    representatives = [cycle for cycle in kernel if isnothing(boundaries[last(cycle)])]
    return _KoszulSpace(boundaries, findall(!isnothing, boundaries), representatives)
end

function _merge_koszul_column!(added, boundaries, column)
    while !isempty(column)
        pivot = last(column)
        previous = boundaries[pivot]
        isnothing(previous) && (previous = added[pivot])
        if isnothing(previous)
            added[pivot] = column
            return true
        end
        symdiff!(column, previous)
    end
    return false
end

function _quotient_koszul_column(space, column)
    residue = copy(column)
    for pivot in Iterators.reverse(space.boundary_pivots)
        if pivot in residue
            symdiff!(residue, space.boundaries[pivot]::BitSet)
        end
    end
    return residue
end

function _koszul_ranks(center, left, below, corner, boundaries)
    width = length(boundaries)
    center_homology = length(center.representatives)
    center_boundaries = length(center.boundary_pivots)
    left_boundaries = length(left.boundary_pivots)
    below_boundaries = length(below.boundary_pivots)
    left_homology = length(left.representatives)
    below_homology = length(below.representatives)
    center_cycles = center_homology + center_boundaries

    # Included cycle spaces of equal dimension coincide, making the map
    # to the center quotient surjective.
    r1 = if center_homology == 0 || (left_homology == 0 && below_homology == 0)
        0
    elseif center_cycles == left_homology + left_boundaries ||
            center_cycles == below_homology + below_boundaries
        center_homology
    else
        added = _KoszulBasis(nothing, width)
        sum(_merge_koszul_column!(added, boundaries, copy(column))
            for source in (left, below) for column in source.representatives; init=0)
    end

    corner_homology = length(corner.representatives)
    corner_boundaries = length(corner.boundary_pivots)
    # Equal boundary dimensions make one of the two inclusion maps
    # injective, hence their diagonal map has full rank.
    if corner_boundaries == left_boundaries || corner_boundaries == below_boundaries
        return r1, corner_homology
    elseif left_homology == 0 && below_homology == 0
        return r1, 0
    end
    r2 = 0
    if !isempty(corner.representatives)
        joined = _KoszulBasis(nothing, 2width)
        for column in corner.representatives
            residue = _quotient_koszul_column(left, column)
            for row in _quotient_koszul_column(below, column)
                push!(residue, width + row)
            end
            r2 += _insert_koszul_column!(joined, residue)
        end
    end
    return r1, r2
end

# Coarsen grades to the requested grid before cancellation. A boundary
# pivot at its coface's grade gives a filtered chain contraction.
function _koszul_grid_grade(grade, scales, levels)
    return (searchsortedfirst(scales, grade[1]; lt=(<)),
            searchsortedfirst(levels, grade[2]; lt=(<)))
end

@inline function _toggle_koszul_row!(marks, touched, pending, removed, row)
    @inbounds begin
        state = marks[row]
        if iszero(state)
            push!(touched, row)
            marks[row] = 0x01
            relation = removed[row]
            iszero(relation) || push!(pending, relation)
        else
            marks[row] = 0x03 - state
        end
    end
    return nothing
end

function _cancel_koszul_cofaces(down, up, grades, higher_grades, scales, levels)
    isempty(up) && return down, up, grades, higher_grades
    cell_slots = [_koszul_grid_grade(g, scales, levels) for g in grades]
    higher_slots = [_koszul_grid_grade(g, scales, levels) for g in higher_grades]
    # The first cancellation must come from an original boundary.
    has_pair = any(eachindex(up)) do h
        hg = higher_slots[h]
        hg[1] <= length(scales) && hg[2] <= length(levels) &&
            any(row -> cell_slots[row] == hg, up[h])
    end
    has_pair || return down, up, grades, higher_grades

    removed = zeros(Int, length(down))
    relations = Vector{Int}[]
    pivots = Int[]
    retained = Vector{Union{Nothing,Vector{Int}}}(nothing, length(up))
    marks = zeros(UInt8, length(down))
    touched, pending, members = Int[], Int[], Int[]
    order = sortperm(higher_slots)
    for h in order
        hg = higher_slots[h]
        hg[1] <= length(scales) && hg[2] <= length(levels) || continue
        for row in up[h]
            _toggle_koszul_row!(marks, touched, pending, removed, row)
        end
        # A relation was reduced against all earlier pivots. Visiting
        # pending pivots in order therefore needs one entry per touched row.
        while !isempty(pending)
            id, position = findmin(pending)
            pending[position] = last(pending)
            pop!(pending)
            if marks[pivots[id]] == 0x01
                for row in relations[id]
                    _toggle_koszul_row!(marks, touched, pending, removed, row)
                end
            end
        end
        pivot = 0
        for row in touched
            if marks[row] == 0x01
                push!(members, row)
                if cell_slots[row] == hg
                    pivot = max(pivot, row)
                end
            end
            marks[row] = 0x00
        end
        if iszero(pivot)
            isempty(members) || (retained[h] = copy(members))
        else
            push!(relations, copy(members))
            push!(pivots, pivot)
            removed[pivot] = length(relations)
        end
        empty!(touched)
        empty!(members)
    end
    keep = findall(iszero, removed)
    mapping = zeros(Int, length(down))
    for (i, row) in enumerate(keep)
        mapping[row] = i
    end
    projected = Vector{Union{Nothing,BitSet}}(nothing, length(up))
    minimum_level = Dict{BitSet,Int}()
    # A repeated support can be dropped once an identical boundary is
    # available at an earlier scale and at or below its level.
    for h in order
        support = retained[h]
        isnothing(support) && continue
        boundary = BitSet(mapping[row] for row in support)
        level = higher_slots[h][2]
        if level < get(minimum_level, boundary, typemax(Int))
            minimum_level[boundary] = level
            projected[h] = boundary
        end
    end
    cofaces = findall(!isnothing, projected)
    return down[keep], BitSet[projected[h] for h in cofaces], grades[keep], higher_grades[cofaces]
end

function _koszul_supports(F, rows, columns, ::Val{N}) where {N}
    lookup = Dict{NTuple{N,Int},Int}()
    sizehint!(lookup, length(rows))
    for (i, id) in enumerate(rows)
        lookup[F.simplices[id]::NTuple{N,Int}] = i
    end
    support = Vector{BitSet}(undef, length(columns))
    for (i, id) in enumerate(columns)
        simplex = F.simplices[id]::NTuple{N + 1,Int}
        ids = ntuple(Val(N + 1)) do omit
            face = ntuple(j -> simplex[j + (j >= omit)], Val(N))
            lookup[face]
        end
        support[i] = BitSet(ids)
    end
    return support
end

function _koszul_supports(F, rows, columns, n::Integer)
    n == 1 && return _koszul_supports(F, rows, columns, Val(1))
    n == 2 && return _koszul_supports(F, rows, columns, Val(2))
    n == 3 && return _koszul_supports(F, rows, columns, Val(3))
    return _boundary_supports(F, rows, columns)
end

function _sparse_betti(F, scales, levels, dim)
    if length(levels) > 2length(scales)
        # The Koszul square is symmetric in the two axes over F₂.
        # Sweep the longer axis to rebuild the boundary basis fewer times.
        return map(permutedims, _sparse_betti_sweep(F, levels, scales, dim, 2))
    end
    return _sparse_betti_sweep(F, scales, levels, dim, 1)
end

function _sparse_betti_sweep(F, scales, levels, dim, coordinate)
    lower = findall(s -> length(s) == dim, F.simplices)
    cells = _scale_order(F, dim + 1, coordinate)
    higher = _scale_order(F, dim + 2, coordinate)
    down = _koszul_supports(F, lower, cells, dim)
    up = _koszul_supports(F, cells, higher, dim + 1)
    cell_grades, higher_grades = F.grades[cells], F.grades[higher]
    if coordinate == 2
        map!(reverse, cell_grades, cell_grades)
        map!(reverse, higher_grades, higher_grades)
    end
    down, up, cell_grades, higher_grades =
        _cancel_koszul_cofaces(down, up, cell_grades, higher_grades, scales, levels)
    width = length(down)
    ns, nl = length(scales), length(levels)
    empty = _KoszulSpace(_KoszulBasis(nothing, width), Int[], BitSet[])
    previous, current = fill(empty, ns), Vector{_KoszulSpace}(undef, ns)
    beta0, beta1, beta2 = zeros(Int, ns, nl), zeros(Int, ns, nl), zeros(Int, ns, nl)
    previous_counts = zeros(Int, ns)
    redundant = falses(length(up))
    images = _KoszulBasis(nothing, length(lower))
    preimages = _KoszulBasis(nothing, length(lower))
    kernel = BitSet[]
    for (j, level) in enumerate(levels)
        boundaries = _KoszulBasis(nothing, width)
        fill!(images, nothing)
        fill!(preimages, nothing)
        empty!(kernel)
        c = h = 1
        active = 0
        for (i, scale) in enumerate(scales)
            last_active = active
            while c <= width && cell_grades[c][1] <= scale
                if cell_grades[c][2] <= level
                    _append_koszul_cycle!(kernel, images, preimages, down[c], c)
                    active += 1
                end
                c += 1
            end
            while h <= length(up) && higher_grades[h][1] <= scale
                if higher_grades[h][2] <= level
                    # Earlier columns still span a dependency at every later level.
                    if !redundant[h]
                        redundant[h] = !_insert_koszul_column!(boundaries, copy(up[h]))
                    end
                    active += 1
                end
                h += 1
            end
            left = i == 1 ? empty : current[i - 1]
            corner = i == 1 ? empty : previous[i - 1]
            below = previous[i]
            # With monotone active sets, equal counts certify equal chain data.
            center = if active == last_active
                left
            elseif active == previous_counts[i]
                below
            else
                _koszul_space(boundaries, kernel)
            end
            previous_counts[i] = active
            r1, r2 = _koszul_ranks(center, left, below, corner, boundaries)
            beta0[i, j] = length(center.representatives) - r1
            beta1[i, j] = length(left.representatives) + length(below.representatives) - r1 - r2
            beta2[i, j] = length(corner.representatives) - r2
            current[i] = center
        end
        previous, current = current, previous
    end
    return beta0, beta1, beta2
end
