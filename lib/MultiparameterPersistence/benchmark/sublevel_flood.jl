using MultiparameterPersistence
using TDARipserer
using TDAPersistenceDiagrams: Bottleneck

function run_flood_benchmark()
    # Fixed, non-cospherical planar sites and four additional observations.
    points = [0. 6. 3. -1. 3. 3. 1. 2.; 0. 0. 5. 3. 2. -1. 1. 4.]
    levels = [0.0, 0.0, 0.0, 0.0, 1.0, 0.5, 0.5, 1.5]
    landmarks = 1:4
    direction = (1.0, 0.1)
    benchmark_resolution = 257
    construct(resolution) = sublevel_flood(points, levels;
        landmarks, points_per_edge=resolution)
    diagram(F) = slice_barcode(F; direction, dim=1)
    reference = diagram(construct(benchmark_resolution))
    println("Julia ", VERSION, "; ", length(landmarks), " landmarks; direction ", direction)
    println("Reference has ", length(reference), " H1 intervals at ",
        benchmark_resolution, " samples per edge")
    println("points_per_edge,seconds,allocated_bytes,minimal_grades,h1_intervals,bottleneck_h1")
    for resolution in (3, 5, 9, 17, 33, 65)
        trials = [@timed construct(resolution) for _ in 1:5]
        best = trials[argmin(getproperty.(trials, :time))]
        F = best.value
        slice = diagram(F)
        println(join((resolution, best.time, best.bytes, sum(length, F.grades),
            length(slice), Bottleneck()(slice, reference)), ','))
    end
end

run_flood_benchmark()
