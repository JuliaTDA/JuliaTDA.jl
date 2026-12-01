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

function _sparse_betti_sweep(F, scales, levels, dim, coordinate)
    lower, down, up, cell_grades, higher_grades =
        _koszul_grid_chains(F, scales, levels, dim, coordinate)
    down, up, cell_grades, higher_grades =
        _cancel_koszul_cofaces(down, up, cell_grades, higher_grades, scales, levels, Val(true))
    nx, ny = length(scales), length(levels)
    if isempty(up)
        return _cycle_betti(down, cell_grades, length(lower), nx, ny)
    end
    down, up = _koszul_bitsets(down), _koszul_bitsets(up)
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
    images = _KoszulBasis(nothing, length(lower))
    preimages = _KoszulBasis(nothing, length(lower))
    kernel = BitSet[]
    added = _KoszulBasis(nothing, width)
    joined = _KoszulBasis(nothing, 2width)
    for level in active_levels
        boundaries = _KoszulBasis(nothing, width)
        fill!(images, nothing)
        fill!(preimages, nothing)
        empty!(kernel)
        c = h = 1
        active = 0
        for (i, scale) in enumerate(active_scales)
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
