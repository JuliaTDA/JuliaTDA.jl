using LinearAlgebra, Random, SparseArrays, Statistics
import MetricSpaces as MS
import MultiparameterPersistence as MP
import TDARipserer as PH
import TDAPersistenceDiagrams as PD
import TDAmapper.Nerves as Nerves

BLAS.set_num_threads(1)

function samples(operation, check; repeats=5, gc=true)
    check(operation())
    times = Float64[]
    allocations = Int[]
    for _ in 1:repeats
        gc && GC.gc()
        sample = @timed operation()
        check(sample.value)
        push!(times, 1e3 * sample.time)
        push!(allocations, sample.bytes)
    end
    return median(times), median(allocations) / 2^20
end

function record(workload, fixture, backend, operation, check; kwargs...)
    println(join((workload, fixture, backend, Threads.nthreads(),
        samples(operation, check; kwargs...)...), ','))
    flush(stdout)
end

function collapse_signature(diagrams)
    return [sort!([(PH.birth(x), PH.death(x), PH.index(x.birth_simplex),
        isnothing(x.death_simplex) ? 0 : PH.index(x.death_simplex)) for x in d])
        for d in diagrams]
end

function collapse_bench(fixture_dir)
    for (name, n, radius, dim) in (("klein500", 500, 1.5f0, 2), ("o3_1024", 1024, 1.8f0, 3),
            ("sphere100", 100, 1.2f0, 2), ("dragon2000", 384, 0.19f0, 2))
        points = [Tuple(parse.(Float64, split(line)))
            for line in Iterators.take(eachline(joinpath(fixture_dir, name * ".pts")), n)]
        D = Float32.(PH.distances(points))
        rips = PH.Rips(D; threshold=radius)
        collapsed = PH.EdgeCollapsedRips(rips; backend=:sparse)
        expected = collapse_signature(PH.ripserer(collapsed; dim_max=dim))
        fixture = join((name, n, length(PH.edges(rips)), "H$dim"), '_')
        for backend in (:sparse, :packed, :auto)
            record("collapse_ph", fixture, backend,
                () -> PH.ripserer(PH.EdgeCollapsedRips(PH.Rips(D; threshold=radius); backend); dim_max=dim),
                result -> (@assert collapse_signature(result) == expected))
            record("collapse", fixture, backend, () -> PH.EdgeCollapsedRips(rips; backend),
                result -> (@assert isequal(result.adj, collapsed.adj)))
        end
    end
    collapse_size_sweep((32, 64, 128, 512, 1024, 2048))
    collapse_size_sweep((4096,))
    torus_bench(fixture_dir)
end

function collapse_size_sweep(sizes)
    rng = Xoshiro(477)
    for n in sizes, degree in (5, 16, 64, 128)
        (degree >= n || (n >= 4096 && degree > 16)) && continue
        # A band graph with random tied filtration weights and controlled mean degree.
        pairs = [(i, j) for i in 1:n for j in (i + 1):min(n, i + degree ÷ 2)]
        ii, jj = first.(pairs), last.(pairs)
        w = rand(rng, Float32[1, 2, 3, 4], length(pairs))
        D = sparse(vcat(ii, jj), vcat(jj, ii), vcat(w, w), n, n)
        rips = PH.Rips(D; threshold=4)
        reference = PH.EdgeCollapsedRips(rips; backend=:sparse).adj
        fixture = join((n, length(pairs), degree), '_')
        for backend in (:sparse, :packed)
            record("collapse_sweep", fixture, backend, () -> PH.EdgeCollapsedRips(rips; backend),
                result -> (@assert isequal(result.adj, reference)); repeats=3, gc=false)
        end
    end
end

function torus_bench(fixture_dir)
    points = [Tuple(parse.(Float64, split(line))) for line in
        Iterators.take(eachline(joinpath(fixture_dir, "torus10k.pts")), 5000)]
    rips = PH.Rips(points; threshold=0.15, radius_graph=true)
    reference = PH.EdgeCollapsedRips(rips; backend=:sparse).adj
    for backend in (:sparse, :packed, :auto)
        record("collapse_sweep", "torus5000", backend,
            () -> PH.EdgeCollapsedRips(rips; backend),
            result -> (@assert isequal(result.adj, reference)))
    end
    endpoints(ds) = [sort!([(PH.birth(x), PH.death(x)) for x in d]) for d in ds]
    indexed() = PH.ripserer(points; threshold=0.15, radius_graph=true, dim_max=2)
    expected = endpoints(indexed())
    check(result) = (@assert endpoints(result) == expected)
    record("collapse_ph", "torus5000_H2", "indexed", indexed, check)
    for backend in (:packed, :auto)
        record("collapse_ph", "torus5000_H2", backend,
            () -> PH.ripserer(PH.EdgeCollapsedRips(points; threshold=0.15, radius_graph=true, backend);
                dim_max=2), check)
    end
end

function continuous_euler_bench()
    rng = Xoshiro(88)
    image = rand(rng, 96, 96)
    thresholds = sort!(vec(copy(image)))
    function rescan()
        births, weights = MS._cubical_events(image, trues(size(image)))
        levels = sort!(unique(births))
        values = [sum(w for (b, w) in zip(births, weights) if b <= t; init=0)
            for t in levels]
        return MS.EulerCurve(levels, values)
    end
    reference = rescan().values
    check(result) = (@assert result.thresholds == thresholds && result.values == reference)
    record("euler", "96x96_continuous", "rescan", rescan, check)
    record("euler", "96x96_continuous", "production", () -> MS.cubical_ecc(image), check)
end

function mapper_bench(baseline)
    fixtures = [
        ("80_sliding_triangles", [collect(3i + 1:3i + 10) for i in 0:79], 2),
        ("28_high_overlap_dim4", [[1, 2, 3, 4, i + 4] for i in 1:28], 4),
        ("32_staggered_overlap_dim4", [collect(i:(i + 9)) for i in 1:32], 4),
    ]
    for (label, cover, dim) in fixtures
        function check(result)
            layers = result.simplices
            @assert length(layers) == dim + 1
            @assert layers[1] == [[i] for i in eachindex(cover)]
            for k in 2:length(layers)
                reference = [collect(s) for s in PH.IterTools.subsets(eachindex(cover), k)
                    if !isempty(intersect((cover[i] for i in s)...))]
                @assert layers[k] == reference
            end
        end
        record("nerve", label, baseline ? "baseline" : "memberships",
            () -> Nerves.make_graph(Int[], cover, Nerves.SimplicialNerve(dim)), check; repeats=3)
    end
end

function witness_bench(baseline)
    rng = Xoshiro(903)
    for (w, l, dim) in ((768, 24, 2), (128, 12, 4))
        pts = rand(rng, 3, w)
        D = [sqrt(sum(abs2, pts[:, i] .- pts[:, j])) for i in 1:w, j in 1:l]
        threshold = 0.2
        reference = PH.simplex_dicts(PH.Witness(D; max_dimension=dim, threshold))
        record("witness", "$(w)x$(l)_dim$(dim)", baseline ? "baseline" : "ranks",
            () -> PH.Witness(D; max_dimension=dim, threshold),
            result -> (@assert reference == PH.simplex_dicts(result)))
    end
end

function density_bench()
    rng = Xoshiro(784)
    for (n, d) in ((256, 3), (512, 3), (4000, 2), (4000, 4), (4000, 8),
            (4000, 12), (4000, 16), (4000, 24), (16000, 3)),
            metric in (MS.dist_euclidean, MS.dist_cityblock, MS.dist_chebyshev)
        if metric !== MS.dist_euclidean && d ∉ (3, 8, 16)
            continue
        end
        X = MS.EuclideanSpace(rand(rng, d, n))
        k = 10
        reference = MS.distance_to_measure(X, X; d=metric, k, backend=:brute)
        fixture = "$(n)_$(d)_$(nameof(typeof(metric)))"
        check(result) = (@assert all(isapprox.(result, reference; rtol=1e-12, atol=1e-14)))
        for backend in (metric === MS.dist_euclidean ? (:brute, :indexed, :auto) : (:brute, :auto))
            record("dtm", fixture, backend,
                () -> MS.distance_to_measure(X, X; d=metric, k, backend), check; repeats=3)
        end
        if metric !== MS.dist_euclidean
            # Measure the KD tree for these metrics while public dispatch stays Euclidean.
            record("dtm", fixture, "experimental_index",
                () -> MS._indexed_distances!(zeros(n), X, X, metric, k, maximum), check; repeats=3)
        end
    end
end

function bifiltration_bench()
    rng = Xoshiro(2034)
    for (n, r, dim) in ((8, 0.03, 1), (8, Inf, 1), (16, 0.45, 1), (32, 0.10, 1), (32, Inf, 1),
            (64, 0.03, 1), (64, 0.45, 1), (128, 0.03, 2), (128, 0.22, 2),
            (128, 0.60, 1), (256, 0.03, 1), (256, 0.45, 0), (512, 0.10, 2),
            (1200, 0.03, 1), (1200, 0.04, 2), (1200, 0.06, 0))
        X = rand(rng, 2, n)
        f = rand(rng, -4:4, n)
        budget = 400_000
        reference = MP.bifiltration(X, f; dim_max=dim, max_scale=r, max_simplices=budget, backend=:dense)
        for backend in (:dense, :sparse, :auto)
            record("bifiltration", "$(n)_$(r)_H$(dim)_$(length(reference.simplices))", backend,
                () -> MP.bifiltration(X, f; dim_max=dim, max_scale=r, max_simplices=budget, backend),
                result -> (@assert reference.simplices == result.simplices && reference.grades == result.grades);
                repeats=3)
        end
    end
end

function sliced_bench()
    rng = Xoshiro(903)
    for (n, npoints, slices) in ((24, 64, 50), (64, 64, 50), (8, 550, 50),
            (16, 2100, 50), (16, 4200, 50))
        diagrams = [PD.PersistenceDiagram([(b, b + rand(rng))
            for b in rand(rng, rand(rng, (npoints ÷ 2):(3npoints ÷ 2)))]) for _ in 1:n]
        diagrams[1] = PD.PersistenceDiagram([(0.0, Inf)])
        diagrams[2] = PD.PersistenceDiagram(Tuple{Float64,Float64}[])
        k = PD.SlicedWassersteinKernel(; slices, bandwidth=2.0)
        payload = 2 * sizeof(Float64) * slices * sum(d -> count(isfinite, d), diagrams)
        reference = PD.kernel_matrix(k, diagrams; threaded=true, projection_cache_bytes=0)
        for (label, cap) in (("pairwise", 0), ("cached", payload), ("auto", 32 * 2^20))
            record("sliced", "$(n)_$(npoints)_$(slices)_$(payload)", label,
                () -> PD.kernel_matrix(k, diagrams; threaded=true, projection_cache_bytes=cap),
                result -> (@assert isequal(result, reference)); repeats=3)
        end
    end
end

group = first(ARGS)
println("workload,fixture,backend,julia_threads,median_ms,allocated_mib")
if group == "collapse"
    collapse_bench(ARGS[2])
elseif group == "collapse-size"
    collapse_size_sweep(parse.(Int, ARGS[2:end]))
elseif group == "torus"
    torus_bench(ARGS[2])
elseif group == "euler"
    continuous_euler_bench()
elseif group == "mapper"
    mapper_bench("baseline" in ARGS)
elseif group == "witness"
    witness_bench("baseline" in ARGS)
elseif group == "density"
    density_bench()
elseif group == "bifiltration"
    bifiltration_bench()
elseif group == "sliced"
    sliced_bench()
else
    error("unknown group: $group")
end
