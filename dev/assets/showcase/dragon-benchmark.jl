# Usage: julia --project=JuliaTDA.jl/docs -t 1 dragon-benchmark.jl dragon2000.pts
using LinearAlgebra
using Statistics
using TDARipserer

length(ARGS) == 1 || error("Pass the path to dragon2000.pts.")
BLAS.set_num_threads(1)
points = [Tuple(parse.(Float64, split(line))) for line in eachline(only(ARGS))]
length(points) == 2000 || error("Expected the 2,000-point Dragon fixture.")

alpha_persistence() = ripserer(Alpha, points; dim_max=2, modulus=2)
diagrams = alpha_persistence()
milliseconds = [1000 * @elapsed(alpha_persistence()) for _ in 1:7]
println("Julia ", VERSION, " · TDARipserer ", pkgversion(TDARipserer))
println("Intervals by dimension: ", length.(diagrams))
println("Warm repetitions (ms): ", milliseconds)
println("Median (ms): ", median(milliseconds))
