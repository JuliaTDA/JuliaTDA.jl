module PerformanceRoadmapTests

using Random, SparseArrays, Statistics, Test
import MetricSpaces as MS
import MultiparameterPersistence as MP
import TDAPersistenceDiagrams as PD
import TDARipserer as PH
import TDAmapper.Nerves as Nerves
import ToMATo

@testset "Packed Rips edge collapse" begin
    pairs = [(i, j) for i in 1:5 for j in (i + 1):5]
    for bits in 0:1023
        D = zeros(Int, 5, 5)
        for (k, (i, j)) in enumerate(pairs)
            if isodd(bits >> (k - 1))
                D[i, j] = D[j, i] = 1
            end
        end
        rips = PH.Rips(sparse(D); threshold=1)
        @test PH.EdgeCollapsedRips(rips; backend=:packed).adj ==
            PH.EdgeCollapsedRips(rips; backend=:sparse).adj
    end
    rng = Xoshiro(711)
    for n in (5, 23, 64, 65, 104), threshold in (1, 3, 5), _ in 1:3
        D = zeros(Float32, n, n)
        for i in 1:n
            D[i, i] = rand(rng, 0:2)
            for j in 1:(i - 1)
                D[i, j] = D[j, i] = max(D[i, i], D[j, j], rand(rng, 1:5))
            end
        end
        rips = PH.Rips(D; threshold)
        @test PH.EdgeCollapsedRips(rips; backend=:packed).adj ==
            PH.EdgeCollapsedRips(rips; backend=:sparse).adj ==
            PH.EdgeCollapsedRips(rips).adj
    end
    @test_throws ArgumentError PH.EdgeCollapsedRips([0 1; 1 0]; backend=:invalid)
end

function brute_witness(d, dim, threshold)
    n = size(d, 2)
    layers = [Dict{Int,Float64}() for _ in 0:max(1, min(dim, n - 1))]
    for i in 1:n
        layers[1][i] = 0
    end
    for k in 2:min(dim + 1, n), subset in PH.IterTools.subsets(n:-1:1, k)
        simplex = Tuple(subset)
        lower = maximum(get(layers[k - 1], PH.index(Tuple(face)), Inf)
            for face in PH.IterTools.subsets(simplex, k - 1))
        outside = setdiff(1:n, subset)
        raw = minimum(eachrow(d)) do row
            farthest = maximum(i -> row[i], subset)
            nearest_outside = minimum((row[i] for i in outside); init=Inf)
            max(0.0, farthest - nearest_outside)
        end
        value = max(lower, raw)
        value <= threshold && (layers[k][PH.index(simplex)] = value)
    end
    return layers
end

@testset "Ranked weak witness grades" begin
    rng = Xoshiro(5)
    for n in (1, 4, 7), dim in (0, 2, 4, 8), threshold in (0.0, 1.0, Inf)
        d = Float64.(rand(rng, 0:5, 12, n))
        actual = PH.Witness(d; max_dimension=dim, threshold)
        @test PH.simplex_dicts(actual) == brute_witness(d, dim, threshold)
    end
    d = [10.0 1.0 1.0 2.0 3.0]
    actual = PH.Witness(d; max_dimension=4)
    @test PH.simplex_dicts(actual) == brute_witness(d, 4, Inf)
    @test only(values(last(PH.simplex_dicts(actual)))) > 0
end

@testset "Euler jump accumulation" begin
    rng = Xoshiro(9)
    for dims in ((9,), (7, 5), (4, 8, 3)), masked in (false, true)
        a = rand(rng, 0:5, dims)
        mask = masked ? rand(rng, Bool, dims) : trues(dims)
        thresholds = [-1.0, 0.0, 0.75, 3.0, 5.0, 8.0]
        births, weights = MS._cubical_events(a, mask)
        reference = [sum(w for (b, w) in zip(births, weights) if b <= t; init=0)
            for t in thresholds]
        @test MS.cubical_ecc(a; thresholds, mask).values == reference
        if length(dims) == 2
            @test MS.cubical_ecc(UInt8.(a); thresholds, mask).values == reference
        end
    end
    image = UInt8[2 4 2; 4 2 4]
    @test MS.cubical_ecc(image).thresholds == [2.0, 4.0]
    @test MS.cubical_ecc(image).values == [3, 1]
    @test MS.cubical_ecc(image; mask=falses(size(image))).thresholds == [0.0]
    @test MS.cubical_ecc(image; thresholds=[-1.0, 1.9]).values == [0, 0]
    @test MS.cubical_ecc([0.0, -0.0]; thresholds=[-0.0, 0.0]).values == [1, 1]
    @test MS.cubical_ecc([NaN, 1.0]; mask=Bool[false, true]).values == [1]
    @test_throws ArgumentError MS.cubical_ecc(image; max_cells=14)
    @test_throws ArgumentError MS.cubical_ecc(image; mask=trues(6))
    @test_throws ArgumentError MS.cubical_ecc(Float64.(image); device=:gpu)
    if Base.get_extension(MS, :MetricSpacesCUDAExt) === nothing
        @test_throws ArgumentError MS.cubical_ecc(image; device=:gpu)
    end
    large = rand(rng, UInt8, 270, 250)
    mask = rand(rng, Bool, size(large))
    @test MS.cubical_ecc(large; mask, thresholds=0:255).values ==
        MS.cubical_ecc(Int.(large); mask, thresholds=0:255).values
end

@testset "Shared-point simplicial nerve" begin
    cover = [[1, 1, 9], [2, 9], [3, 9], [4, 9], [5, 9], [9], Int[]]
    layers = Nerves.make_graph(Int[], cover, Nerves.SimplicialNerve(8)).simplices
    @test layers[1] == [[i] for i in 1:7]
    for k in 2:6
        @test layers[k] == collect(PH.IterTools.subsets(1:6, k))
    end
    @test length(layers) == 7 && isempty(layers[end])
    pairwise = [[1, 2], [2, 3], [1, 3]]
    @test Nerves.make_graph(Int[], pairwise, Nerves.SimplicialNerve(4)).simplices ==
        [[[1], [2], [3]], [[1, 2], [1, 3], [2, 3]], Vector{Int}[]]
    @test length(Nerves.make_graph(Int[], [Int[], [1]], Nerves.SimplicialNerve(4)).simplices) == 2
end

@testset "Indexed distance to measure" begin
    rng = Xoshiro(58)
    for T in (Float32, Float64)
        Y = MS.EuclideanSpace(rand(rng, T, 3, 600))
        Y[2] = Y[1]
        X = Y[1:160]
        # The two loops can round the Euclidean reduction at the input precision.
        agrees(a, b) = all(isapprox.(a, b; rtol=4eps(T), atol=0))
        for (k, summary_function) in ((1, maximum), (10, mean), (40, first), (650, maximum))
            brute = MS.distance_to_measure(X, Y; k, summary_function, backend=:brute)
            @test agrees(MS.distance_to_measure(X, Y; k, summary_function, backend=:indexed), brute)
            @test agrees(MS.distance_to_measure(X, Y; k, summary_function), brute)
        end
        @test MS.distance_to_measure(X, Y; k=2, backend=:indexed)[1:2] == [0, 0]
        @test agrees(ToMATo.knn_density(Y; k=10),
            1.0 ./ (MS.distance_to_measure(Y, Y; k=10, backend=:brute) .+ 1e-10))
        @test MS.distance_to_measure(X, Y; d=MS.dist_cityblock) ==
            MS.distance_to_measure(X, Y; d=MS.dist_cityblock, backend=:brute)
        @test_throws ArgumentError MS.distance_to_measure(X, Y; d=MS.dist_cityblock, backend=:indexed)
    end
    @test MS.distance_to_measure([3.0], Float64[]; summary_function=sum) == [0.0]
end

@testset "Function-Rips radius cliques" begin
    rng = Xoshiro(7)
    data = [0.0 0.0 1.0 1.0 1.0 2.0; 0.0 0.0 0.0 0.0 0.0 0.0]
    values = [-5, -4, -3, -2, -1, 0]
    for X in (data, collect(eachcol(data)), Float32.(data)), r in (0.0, prevfloat(1.0), 1.0, nextfloat(1.0), Inf)
        dense = MP.bifiltration(X, values; dim_max=4, max_scale=r, backend=:dense)
        sparse = MP.bifiltration(X, values; dim_max=4, max_scale=r, backend=:sparse)
        @test sparse.simplices == dense.simplices
        @test sparse.grades == dense.grades
        @test sparse.grades[findfirst(==((1, 2)), sparse.simplices)] == (0, -4)
        @test ((1, 3) in sparse.simplices) == (r >= 1.0)
    end
    for n in (64, 300)
        X = rand(rng, 4, n)
        f = rand(rng, n)
        dense = MP.bifiltration(X, f; max_scale=0.23, backend=:dense)
        automatic = MP.bifiltration(X, f; max_scale=0.23)
        @test automatic.simplices == dense.simplices && automatic.grades == dense.grades
    end
    for backend in (:dense, :sparse)
        @test length(MP.bifiltration(data, values; dim_max=4, max_simplices=63, backend).simplices) == 63
        @test_throws ArgumentError MP.bifiltration(data, values; dim_max=4, max_simplices=62, backend)
    end
end

@testset "Cached sliced Wasserstein Gram projections" begin
    diagrams = PD.PersistenceDiagram.([
        Tuple{Float64,Float64}[], [(0.0, Inf)], [(-0.0, 0.0), (1.0, 1.0), (2.0, Inf)],
        [(-4.0, 1.0), (2.0, 5.0), (2.0, 5.0)], [(0.1, 0.2)], [(2.0, Inf), (3.0, 5.0)],
    ])
    for slices in (1, 7, 50), bandwidth in (0.3, 2.0), symmetric in (false, true)
        k = PD.SlicedWassersteinKernel(; slices, bandwidth)
        expected = [k(a, b) for a in diagrams, b in diagrams]
        @test PD.kernel_matrix(k, (d for d in diagrams); symmetric) == expected
        @test PD.kernel_matrix(k, diagrams; symmetric, threaded=true) == expected
        @test PD.kernel_matrix(k, diagrams; symmetric, projection_cache_bytes=1) == expected
        @test PD.kernel_matrix(k, diagrams; symmetric, projection_cache_bytes=0) == expected
    end
    k = PD.SlicedWassersteinKernel()
    @test PD.kernel_matrix(k, [diagrams[2], diagrams[2]]) == ones(2, 2)
    nested = [diagrams[1:2], diagrams[3:4]]
    @test PD.kernel_matrix(k, nested) == [k(a, b) for a in nested, b in nested]
end

end
