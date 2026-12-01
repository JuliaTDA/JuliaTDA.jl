function hilbert_function(F::MulticriticalBifiltration; scales, levels, dim::Integer=0,
        max_grid=4096, max_chain=2048, max_workspace=100_000_000)
    dim >= 0 || throw(ArgumentError("dim must be nonnegative"))
    x, y = _grid(scales, levels; max_grid)
    _computation_limits(F, length(x) * length(y), max_chain, max_workspace)
    dim >= maximum(length, F.simplices; init=0) &&
        return GridInvariant(x, y, zeros(Int, length(x), length(y)))
    lower = findall(s -> length(s) == dim, F.simplices)
    cells = findall(s -> length(s) == dim + 1, F.simplices)
    higher = findall(s -> length(s) == dim + 2, F.simplices)
    down = _boundary_supports(F, lower, cells)
    up = _boundary_supports(F, cells, higher)
    down_basis = Vector{Union{Nothing,BitSet}}(nothing, length(lower))
    up_basis = Vector{Union{Nothing,BitSet}}(nothing, length(cells))
    values = zeros(Int, length(x), length(y))
    for (j, level) in enumerate(y), (i, scale) in enumerate(x)
        grade = (scale, level)
        fill!(down_basis, nothing)
        fill!(up_basis, nothing)
        count = 0
        for (id, column) in zip(cells, down)
            if _active_grade(F.grades[id], grade)
                count += 1 - _raise_rank!(down_basis, column)
            end
        end
        for (id, column) in zip(higher, up)
            if _active_grade(F.grades[id], grade)
                count -= _raise_rank!(up_basis, column)
            end
        end
        values[i, j] = count
    end
    return GridInvariant(x, y, values)
end

function euler_surface(F::MulticriticalBifiltration; scales, levels, max_grid=4096)
    x, y = _grid(scales, levels; max_grid)
    values = zeros(Int, length(x), length(y))
    for (simplex, grades) in zip(F.simplices, F.grades)
        sign = isodd(length(simplex)) ? 1 : -1
        for (j, level) in enumerate(y), (i, scale) in enumerate(x)
            if _active_grade(grades, (scale, level))
                values[i, j] += sign
            end
        end
    end
    return GridInvariant(x, y, values)
end
