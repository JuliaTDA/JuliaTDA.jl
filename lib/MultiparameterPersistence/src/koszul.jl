include("component_forest.jl")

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

function _component_ranked_grades(grades, scales, levels, used_scales, used_levels)
    result = Vector{NTuple{2,Int}}(undef, length(grades))
    ns, nl = length(scales), length(levels)
    @inbounds for i in eachindex(grades)
        a, b = grades[i]
        x = a > last(scales) ? ns + 1 : _koszul_rank_grade(scales, a)
        y = b > last(levels) ? nl + 1 : _koszul_rank_grade(levels, b)
        result[i] = (x, y)
        if x <= ns && y <= nl
            used_scales[x] = true
            used_levels[y] = true
        end
    end
    return result
end

@inline function _component_touch!(parents, sizes, stamps, u, stamp)
    @inbounds if stamps[u] != stamp
        stamps[u] = stamp
        parents[u] = u
        sizes[u] = 1
    end
    return nothing
end

function _component_betti(F, scales, levels)
    vertex_ids, edge_ids, endpoints = _component_incidence(F)
    ns, nl = length(scales), length(levels)
    n = length(vertex_ids)
    used_scales, used_levels = falses(ns), falses(nl)
    x, y = _koszul_rank_axis(scales), _koszul_rank_axis(levels)
    vertices = _component_ranked_grades(@view(F.grades[vertex_ids]), x, y, used_scales, used_levels)
    edges = _component_ranked_grades(@view(F.grades[edge_ids]), x, y, used_scales, used_levels)
    # An axis position with no events repeats the previous complex, so its
    # Koszul square has an identity direction and contributes zero.
    active_scales, active_levels = findall(used_scales), findall(used_levels)
    # The row sweep is cheaper on short grids. A dynamic forest avoids
    # revisiting all events for each level on taller grids.
    if length(active_levels) >= 192 && n <= typemax(Int32) ÷ 2 && nl <= typemax(UInt32)
        return _dynamic_component_betti(vertices, edges, endpoints, ns, nl)
    end
    beta0, beta1, beta2 = zeros(Int, ns, nl), zeros(Int, ns, nl), zeros(Int, ns, nl)
    parents = Vector{Int}(undef, n)
    sizes, fresh, oldest = similar(parents), similar(parents), similar(parents)
    dims, previous_dims = zeros(Int, length(active_scales)), zeros(Int, length(active_scales))
    link_ends, previous_link_ends = similar(dims), zeros(Int, length(active_scales))
    links = Vector{NTuple{2,Int}}(undef, min(n, length(endpoints)))
    previous_links = similar(links)
    merged, merged_sizes, stamps = similar(parents), similar(parents), zeros(Int, n)

    @inbounds for level in active_levels
        vertex = edge = 1
        components = left_dim = corner_dim = link_count = previous_link_end = 0
        for (i, scale) in enumerate(active_scales)
            # These links form a basis of the corner-to-below kernel. Their
            # images in the left components are incidence edges, so a failed
            # union contributes one dimension to the common kernel.
            syzygies = 0
            last_link = previous_link_ends[i]
            stamp = (level - 1) * ns + scale
            for k in (previous_link_end + 1):last_link
                u, v = previous_links[k]
                a = _component_root!(parents, u)
                b = _component_root!(parents, v)
                _component_touch!(merged, merged_sizes, stamps, a, stamp)
                _component_touch!(merged, merged_sizes, stamps, b, stamp)
                syzygies += !_join_components!(merged, merged_sizes, a, b)
            end
            previous_link_end = last_link

            # Each newly born component must contain only vertices first active
            # at this exact grid position.
            born = 0
            corner_end = vertex - 1
            while vertex <= n && vertices[vertex][1] <= scale
                if vertices[vertex][2] <= level
                    parents[vertex] = vertex
                    oldest[vertex] = vertex
                    sizes[vertex] = 1
                    is_new = vertices[vertex] == (scale, level)
                    fresh[vertex] = is_new ? scale : 0
                    components += 1
                    born += is_new
                end
                vertex += 1
            end
            while edge <= length(endpoints) && edges[edge][1] <= scale
                if edges[edge][2] <= level
                    u, v = endpoints[edge]
                    a = _component_root!(parents, u)
                    b = _component_root!(parents, v)
                    if a != b
                        if sizes[a] < sizes[b]
                            a, b = b, a
                        end
                        # IDs follow scale order. Keep an older representative
                        # even when this merge reaches it through a new vertex.
                        u, v = oldest[a], oldest[b]
                        if u <= corner_end && v <= corner_end
                            link_count += 1
                            links[link_count] = (u, v)
                        end
                        oldest[a] = min(u, v)
                        new_a, new_b = fresh[a] == scale, fresh[b] == scale
                        born -= new_a || new_b
                        fresh[a] = new_a && new_b ? scale : 0
                        parents[b] = a
                        sizes[a] += sizes[b]
                        components -= 1
                    end
                end
                edge += 1
            end

            r2 = corner_dim - syzygies
            beta0[scale, level] = born
            beta1[scale, level] = left_dim + previous_dims[i] - (components - born) - r2
            beta2[scale, level] = syzygies
            dims[i], link_ends[i] = components, link_count
            left_dim, corner_dim = components, previous_dims[i]
        end
        dims, previous_dims = previous_dims, dims
        links, previous_links = previous_links, links
        link_ends, previous_link_ends = previous_link_ends, link_ends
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

function _koszul_ranks(center, left, below, corner, boundaries, added, joined)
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
        fill!(added, nothing)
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
        fill!(joined, nothing)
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

function _cancel_koszul_cofaces(
    down, up, grades, higher_grades, scales, levels, ::Val{Ranked}=Val(false)
) where {Ranked}
    isempty(up) && return down, up, grades, higher_grades
    cell_slots = Ranked ? grades : [_koszul_grid_grade(g, scales, levels) for g in grades]
    higher_slots = Ranked ? higher_grades : [_koszul_grid_grade(g, scales, levels) for g in higher_grades]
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
    minimum_level = Dict{Vector{Int},Int}()
    for h in (Ranked ? eachindex(up) : sortperm(higher_slots))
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
            if !isempty(members)
                # Keep identical residual boundaries only at incomparable grades.
                sort!(members)
                if hg[2] < get(minimum_level, members, typemax(Int))
                    support = copy(members)
                    minimum_level[support] = hg[2]
                    retained[h] = support
                end
            end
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
    cofaces = findall(!isnothing, retained)
    return down[keep], [BitSet(mapping[row] for row in retained[h]::Vector{Int}) for h in cofaces],
        grades[keep], higher_grades[cofaces]
end

function _koszul_supports(F, rows, columns, ::Val{N}) where {N}
    isempty(columns) && return NTuple{N + 1,Int}[]
    lookup = Dict{NTuple{N,Int},Int}()
    sizehint!(lookup, length(rows))
    for (i, id) in enumerate(rows)
        lookup[F.simplices[id]::NTuple{N,Int}] = i
    end
    support = Vector{NTuple{N + 1,Int}}(undef, length(columns))
    for (i, id) in enumerate(columns)
        simplex = F.simplices[id]::NTuple{N + 1,Int}
        support[i] = ntuple(Val(N + 1)) do omit
            face = ntuple(j -> simplex[j + (j >= omit)], Val(N))
            lookup[face]
        end
    end
    return support
end

function _koszul_supports(F, rows, columns, n::Integer)
    n == 1 && return _koszul_supports(F, rows, columns, Val(1))
    n == 2 && return _koszul_supports(F, rows, columns, Val(2))
    n == 3 && return _koszul_supports(F, rows, columns, Val(3))
    return _boundary_supports(F, rows, columns)
end

# Raw simplex boundaries contain only a few row indices. Expand the
# surviving columns only once, when the sweep starts doing XOR reductions.
_koszul_bitsets(supports::Vector{BitSet}) = supports
_koszul_bitsets(supports) = BitSet[BitSet(rows) for rows in supports]

@inline function _koszul_vertex_key(vertices, bits)
    key = UInt64(0)
    for vertex in vertices
        key = (key << bits) | UInt64(vertex)
    end
    return key
end

function _koszul_encoded_supports(F, rows, columns, ::Val{N}, bits) where {N}
    isempty(columns) && return NTuple{N + 1,Int}[]
    lookup = Dict{UInt64,Int}()
    sizehint!(lookup, length(rows))
    @inbounds for (i, id) in enumerate(rows)
        simplex = F.simplices[id]::NTuple{N,Int}
        lookup[_koszul_vertex_key(simplex, bits)] = i
    end
    support = Vector{NTuple{N + 1,Int}}(undef, length(columns))
    shifts = ntuple(i -> (N + 1 - i) * bits, Val(N + 1))
    masks = map(shift -> (UInt64(1) << shift) - UInt64(1), shifts)
    @inbounds for (i, id) in enumerate(columns)
        simplex = F.simplices[id]::NTuple{N + 1,Int}
        packed = _koszul_vertex_key(simplex, bits)
        support[i] = ntuple(Val(N + 1)) do omit
            shift = shifts[omit]
            lower = packed & masks[omit]
            upper = (packed >>> (shift + bits)) << shift
            lookup[upper | lower]
        end
    end
    return support
end

function _koszul_encoded_supports(F, rows, columns, n::Integer, bits)
    if n in (1, 2, 3) && (Int(n) + 1) * bits <= 64
        return _koszul_encoded_supports(F, rows, columns, Val(Int(n)), bits)
    end
    return _koszul_supports(F, rows, columns, n)
end

function _order_koszul_grades(ids, grades, nx, ny, ::Val{Both}) where {Both}
    # A fixed primary-axis order is enough for the sweep. Upper
    # boundaries also need lexicographic order for filtered contraction.
    key(grade) = Both ? (grade[1] - 1) * ny + grade[2] : grade[1]
    positions = zeros(Int, Both ? nx * ny : nx)
    @inbounds for grade in grades
        positions[key(grade)] += 1
    end
    first = 1
    @inbounds for i in eachindex(positions)
        count = positions[i]
        positions[i] = first
        first += count
    end
    ordered_ids, ordered_grades = similar(ids), similar(grades)
    @inbounds for i in eachindex(ids)
        grade = grades[i]
        bucket = key(grade)
        position = positions[bucket]
        ordered_ids[position] = ids[i]
        ordered_grades[position] = grade
        positions[bucket] += 1
    end
    return ordered_ids, ordered_grades
end

function _koszul_grid_chains(F, scales, levels, dim, coordinate)
    lower, cells, higher = Int[], Int[], Int[]
    cell_grades, higher_grades = NTuple{2,Int}[], NTuple{2,Int}[]
    other = 3 - coordinate
    largest_vertex = 0
    @inbounds for i in eachindex(F.simplices)
        dimension = length(F.simplices[i]) - 1
        dim - 1 <= dimension <= dim + 1 || continue
        grade = F.grades[i]
        grade[coordinate] <= last(scales) && grade[other] <= last(levels) || continue
        largest_vertex = max(largest_vertex, last(F.simplices[i]))
        if dimension == dim - 1
            push!(lower, i)
        else
            slot = _koszul_grid_grade((grade[coordinate], grade[other]), scales, levels)
            if dimension == dim
                push!(cells, i)
                push!(cell_grades, slot)
            else
                push!(higher, i)
                push!(higher_grades, slot)
            end
        end
    end
    nx, ny = length(scales), length(levels)
    cells, cell_grades = _order_koszul_grades(cells, cell_grades, nx, ny, Val(false))
    higher, higher_grades = _order_koszul_grades(higher, higher_grades, nx, ny, Val(true))
    bits = 64 - leading_zeros(UInt64(largest_vertex))
    down = _koszul_encoded_supports(F, lower, cells, dim, bits)
    up = _koszul_encoded_supports(F, cells, higher, dim + 1, bits)
    return lower, down, up, cell_grades, higher_grades
end

_koszul_arity(simplex::Tuple) = length(simplex)
_koszul_arity(arity::Integer) = arity

function _koszul_rank_axis(axis)
    lo, hi = first(axis), last(axis)
    # Consecutive integer levels allow an exact rank without a binary search.
    integer_limit = min(0x1p52, Float64(typemax(Int) >>> 1))
    if isinteger(lo) && max(abs(lo), abs(hi)) <= integer_limit &&
            all(i -> axis[i] == lo + (i - 1), eachindex(axis))
        start = Int(lo)
        return start:(start + length(axis) - 1)
    end
    return axis
end

@inline function _koszul_rank_grade(axis::UnitRange{Int}, grade)
    grade <= first(axis) && return 1
    return ceil(Int, grade) - first(axis) + 1
end
@inline _koszul_rank_grade(axis, grade) = searchsortedfirst(axis, grade; lt=(<))

function _koszul_ordered_free_cells(F, indices, scales, levels, coordinate)
    isempty(indices) && return Int[], NTuple{2,Int}[], 0
    nx, ny = length(scales), length(levels)
    other = 3 - coordinate
    positions = zeros(Int, nx)
    slots = Vector{Int}(undef, length(indices))
    count = largest = 0
    @inbounds for (j, i) in enumerate(indices)
        grade = F.grades[i]
        a, b = grade[coordinate], grade[other]
        if a > last(scales) || b > last(levels)
            slots[j] = 0
            continue
        end
        x = _koszul_rank_grade(scales, a)
        y = _koszul_rank_grade(levels, b)
        key = (x - 1) * ny + y
        slots[j] = key
        positions[x] += 1
        count += 1
        largest = max(largest, last(F.simplices[i]))
    end
    first = 1
    @inbounds for i in eachindex(positions)
        next = first + positions[i]
        positions[i] = first
        first = next
    end
    ids = Vector{Int}(undef, count)
    grades = Vector{NTuple{2,Int}}(undef, count)
    @inbounds for (j, i) in enumerate(indices)
        key = slots[j]
        iszero(key) && continue
        x, y = divrem(key - 1, ny)
        bucket = x + 1
        position = positions[bucket]
        ids[position] = i
        grades[position] = (x + 1, y + 1)
        positions[bucket] += 1
    end
    return ids, grades, largest
end

function _free_koszul_betti(F, scales, levels, dim, coordinate)
    simplices = F.simplices
    lower_start = searchsortedlast(simplices, dim - 1; by=_koszul_arity) + 1
    lower_end = searchsortedlast(simplices, dim; by=_koszul_arity)
    x, y = _koszul_rank_axis(scales), _koszul_rank_axis(levels)
    lower = Int[]
    largest = 0
    other = 3 - coordinate
    @inbounds for i in lower_start:lower_end
        grade = F.grades[i]
        if grade[coordinate] <= last(x) && grade[other] <= last(y)
            push!(lower, i)
            largest = max(largest, last(simplices[i]))
        end
    end
    cells, cell_grades, cell_max = _koszul_ordered_free_cells(
        F, lower_end+1:length(simplices), x, y, coordinate)
    bits = 64 - leading_zeros(UInt64(max(largest, cell_max)))
    down = _koszul_encoded_supports(F, lower, cells, dim, bits)
    return _cycle_betti(down, cell_grades, length(lower), length(scales), length(levels))
end

function _active_koszul_axes(cells, cofaces, nx, ny)
    used_scales, used_levels = falses(nx), falses(ny)
    for chain in (cells, cofaces)
        @inbounds for (i, j) in chain
            used_scales[i] = true
            used_levels[j] = true
        end
    end
    return findall(used_scales), findall(used_levels)
end

function _cycle_betti_grid(add_cycle::F, reset::R, grades, nx, ny) where {F,R}
    beta0, beta1, beta2 = zeros(Int, nx, ny), zeros(Int, nx, ny), zeros(Int, nx, ny)
    scales, levels = _active_koszul_axes(grades, (), nx, ny)
    previous = zeros(Int, length(scales))
    @inbounds for level in levels
        reset()
        column = 1
        cycles = left = corner = 0
        for (i, scale) in enumerate(scales)
            while column <= length(grades) && grades[column][1] <= scale
                if grades[column][2] <= level
                    cycles += add_cycle(column)
                end
                column += 1
            end
            # The two incoming cycle spaces intersect in the corner.
            # Without upper boundaries the first Betti table is their
            # Hilbert-function difference and the other two vanish.
            below = previous[i]
            beta0[scale, level] = cycles - left - below + corner
            previous[i] = cycles
            left, corner = cycles, below
        end
    end
    return beta0, beta1, beta2
end

function _cycle_betti(edges::Vector{NTuple{2,Int}}, grades, vertices, nx, ny)
    parents = Vector{Int}(undef, vertices)
    sizes = similar(parents)
    function reset()
        parents .= eachindex(parents)
        fill!(sizes, 1)
        return nothing
    end
    add_cycle(i) = @inbounds !_join_components!(parents, sizes, edges[i]...)
    return _cycle_betti_grid(add_cycle, reset, grades, nx, ny)
end

function _cycle_betti(down, grades, lower, nx, ny)
    columns = _koszul_bitsets(down)
    images = _KoszulBasis(nothing, lower)
    reset() = fill!(images, nothing)
    add_cycle(i) = @inbounds !_insert_koszul_column!(images, copy(columns[i]))
    return _cycle_betti_grid(add_cycle, reset, grades, nx, ny)
end

function _sparse_betti(F, scales, levels, dim)
    # Simplex sizes are ordered. Without cofaces, only the cycle sweep is needed.
    free = isempty(F.simplices) || length(last(F.simplices)) - 1 <= dim
    sweep = free ? _free_koszul_betti : _sparse_betti_sweep
    if length(levels) > 2length(scales)
        # The Koszul square is symmetric in the two axes over F₂.
        # Sweep the longer axis to rebuild the boundary basis fewer times.
        return map(permutedims, sweep(F, levels, scales, dim, 2))
    end
    return sweep(F, scales, levels, dim, 1)
end

struct _KoszulGraphCycles
    components::Vector{Int}
    sizes::Vector{Int}
    parents::Vector{Int}
    parent_edges::Vector{Int}
    marks::Vector{Int}
end

_KoszulGraphCycles(n::Int) = _KoszulGraphCycles(ntuple(_ -> Vector{Int}(undef, n), 5)...)

function _reset_koszul_cycles!(forest::_KoszulGraphCycles)
    forest.components .= eachindex(forest.components)
    fill!(forest.sizes, 1)
    fill!(forest.parents, 0)
    fill!(forest.marks, 0)
    return nothing
end

function _koszul_cycle_meeting!(forest, u, v, index)
    parents, marks = forest.parents, forest.marks
    # Alternate both upward walks until they meet at the common ancestor.
    @inbounds while true
        if u != 0
            marks[u] == -index && return u
            marks[u] = index
            u = parents[u]
        end
        if v != 0
            marks[v] == index && return v
            marks[v] = -index
            v = parents[v]
        end
    end
end

function _append_koszul_sweep_cycle!(kernel, forest::_KoszulGraphCycles, edge, index, keep)
    groups, sizes = forest.components, forest.sizes
    parents, parent_edges = forest.parents, forest.parent_edges
    u, v = edge
    a, b = _component_root!(groups, u), _component_root!(groups, v)
    @inbounds if a == b
        if keep
            meeting = _koszul_cycle_meeting!(forest, u, v, index)
            support = BitSet((index,))
            for tip in (u, v)
                while tip != meeting
                    push!(support, parent_edges[tip])
                    tip = parents[tip]
                end
            end
            push!(kernel, support)
        end
    else
        if sizes[a] > sizes[b]
            a, b = b, a
            u, v = v, u
        end
        groups[a] = b
        sizes[b] += sizes[a]
        # Reverse only the smaller tree's path to its root, then attach it.
        next_edge = index
        while u != 0
            parent = parents[u]
            old_edge = parent == 0 ? 0 : parent_edges[u]
            parents[u] = v
            parent_edges[u] = next_edge
            u, v, next_edge = parent, u, old_edge
        end
    end
    return nothing
end

_koszul_sweep_cycles(edges::Vector{NTuple{2,Int}}, lower) = edges, _KoszulGraphCycles(lower)
_koszul_sweep_cycles(down, lower) = _koszul_bitsets(down), (_KoszulBasis(nothing, lower), _KoszulBasis(nothing, lower))

function _reset_koszul_cycles!(bases::Tuple{_KoszulBasis,_KoszulBasis})
    fill!(bases[1], nothing)
    fill!(bases[2], nothing)
    return nothing
end

function _append_koszul_sweep_cycle!(kernel, bases::Tuple{_KoszulBasis,_KoszulBasis}, column, index, keep)
    return _append_koszul_cycle!(kernel, bases..., column, index)
end


function _sparse_betti_sweep(F, scales, levels, dim, coordinate)
    lower, down, up, cell_grades, higher_grades =
        _koszul_grid_chains(F, scales, levels, dim, coordinate)
    down, up, cell_grades, higher_grades =
        _cancel_koszul_cofaces(down, up, cell_grades, higher_grades, scales, levels, Val(true))
    nx, ny = length(scales), length(levels)
    if isempty(up)
        return _cycle_betti(down, cell_grades, length(lower), nx, ny)
    end
    down, cycles = _koszul_sweep_cycles(down, length(lower))
    return _ranked_koszul_sweep(down, _koszul_bitsets(up), cell_grades, higher_grades, cycles, nx, ny)
end

function _ranked_koszul_sweep(down, up, cell_grades, higher_grades, cycles, nx, ny)
    width = length(down)
    # A slice without chain events repeats its predecessor. Along that
    # axis one Koszul map is the identity, so the omitted Betti entries are zero.
    active_scales, active_levels = _active_koszul_axes(cell_grades, higher_grades, nx, ny)
    ns = length(active_scales)
    empty = _KoszulSpace(_KoszulBasis(nothing, width), Int[], BitSet[])
    previous, current = fill(empty, ns), Vector{_KoszulSpace}(undef, ns)
    beta0, beta1, beta2 = zeros(Int, nx, ny), zeros(Int, nx, ny), zeros(Int, nx, ny)
    previous_counts = zeros(Int, ns)
    redundant = falses(length(up))
    kernel = BitSet[]
    added = _KoszulBasis(nothing, width)
    joined = _KoszulBasis(nothing, 2width)
    for level in active_levels
        boundaries = _KoszulBasis(nothing, width)
        _reset_koszul_cycles!(cycles)
        empty!(kernel)
        c = h = 1
        active = 0
        for (i, scale) in enumerate(active_scales)
            last_active = active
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
            # A boundary pivot makes this leading edge unnecessary
            # in the quotient basis for the rest of the row.
            while c <= width && cell_grades[c][1] <= scale
                if cell_grades[c][2] <= level
                    _append_koszul_sweep_cycle!(kernel, cycles, down[c], c, isnothing(boundaries[c]))
                    active += 1
                end
                c += 1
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
            r1, r2 = _koszul_ranks(center, left, below, corner, boundaries, added, joined)
            beta0[scale, level] = length(center.representatives) - r1
            beta1[scale, level] = length(left.representatives) + length(below.representatives) - r1 - r2
            beta2[scale, level] = length(corner.representatives) - r2
            current[i] = center
        end
        previous, current = current, previous
    end
    return beta0, beta1, beta2
end
