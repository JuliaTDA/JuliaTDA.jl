# A loop needs the right distance and level

Four observations sit at the corners of a square. The last corner has
vertex value 1 and an observation at the center has value 2. At fixed
distance 1, raising the level opens a window in which the corners form a
loop. Admitting the center fills it with triangles.

## Compute the window

```@example loop_window
using MultiparameterPersistence

points = [[0.0, 0.0], [1.0, 0.0], [1.0, 1.0], [0.0, 1.0], [0.5, 0.5]]
values = [0.0, 0.0, 0.0, 1.0, 2.0]
F = bifiltration(points, values; dim_max=1)
scales, levels = [0.0, sqrt(0.5), 1.0, sqrt(2.0)], [0.0, 1.0, 2.0]
H = hilbert_function(F; scales, levels, dim=1)
@assert H.values[3, :] == [0, 1, 0]
@assert sum(H.values) == 1
H.values
```

Each row is a distance and each column is a maximum allowed vertex value.
The value in a cell is the dimension of H₁ over F₂ at that specific grade.
A simplex enters when both thresholds reach its grade. Sampling these
critical distances and levels reveals the lone cell with a cycle.

## See what changes at distance 1

```@example loop_window
using CairoMakie

fig = Figure(size=(790, 580), backgroundcolor=:white)
for (col, level) in enumerate(levels)
    ax = Axis(fig[1, col]; title="Level $(Int(level)) · dim H₁ = $(H.values[3, col])",
              aspect=DataAspect())
    limits!(ax, -0.18, 1.18, -0.18, 1.18)
    hidedecorations!(ax)
    hidespines!(ax)
    active = [σ for (σ, grade) in zip(F.simplices, F.grades)
              if grade[1] <= 1.0 && grade[2] <= level]
    for σ in active
        length(σ) == 3 || continue
        poly!(ax, [Point2f(points[i]...) for i in σ]; color=(:mediumpurple, 0.33))
    end
    for σ in active
        length(σ) == 2 || continue
        lines!(ax, first.(points[collect(σ)]), last.(points[collect(σ)]);
               color=:indigo, linewidth=2.5)
    end
    for i in eachindex(points)
        scatter!(ax, [points[i][1]], [points[i][2]];
                 color=values[i] <= level ? :indigo : :lightgray, markersize=13)
    end
end

ax = Axis(fig[2, 1:3]; xlabel="Rips distance threshold", ylabel="Maximum vertex value",
          title="H₁ dimension on the grid",
          xticks=(1:4, ["0", "√(½)", "1", "√2"]), yticks=(1:3, ["0", "1", "2"]))
heatmap!(ax, 1:4, 1:3, H.values; colormap=[:lavender, :indigo], colorrange=(0, 1))
for level in 1:3, scale in 1:4
    count = H.values[scale, level]
    text!(ax, scale, level; text=string(count), align=(:center, :center),
          color=iszero(count) ? :indigo : :white, fontsize=17)
end
fig
```

At distance 1 and level 0, the three admitted corners form a path. At level
1, the fourth corner closes the loop. At level 2, four triangles meet at the
center and their boundary is the square. Gray points in the top row are
observations with a value above the current threshold.

## Reach the same grade in two orders

```@example loop_window
distance_first = [H.values[i, j] for (i, j) in [(1,1), (3,1), (3,2), (3,3)]]
level_first = [H.values[i, j] for (i, j) in [(1,1), (1,3), (2,3), (3,3)]]
@assert distance_first == [0, 0, 1, 0]
@assert level_first == [0, 0, 0, 0]
(; distance_first, level_first)
```

Both sequences end at distance 1 and level 2. The distance-first path
exposes a loop on the way. Along the level-first path, the center is already
present by the time the distance has reached 1. A single path can therefore
miss a feature of the two-parameter grid.

The Hilbert grid gives counts at individual grades. To see how the package
records module generators and relations, continue to
[Understanding the invariants](../invariants.md).
