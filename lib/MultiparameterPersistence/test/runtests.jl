using Test
using Tables
using MultiparameterPersistence
import MLJModelInterface as MMI

@testset "Koszul grid ranks keep floating-point boundary conventions" begin
    for axis in ([-2.0, -1.0, -0.0, 1.0], [-2.0, -0.25, 0.0, 1.5],
                 [0x1p52 - 2, 0x1p52 - 1, 0x1p52], [-0x1p52, -0x1p52 + 1])
        ranked_axis = MultiparameterPersistence._koszul_rank_axis(axis)
        grades = [value for tick in axis for value in (prevfloat(tick), tick, nextfloat(tick))
                  if value <= last(axis)]
        push!(grades, -floatmax(Float64))
        @test all(grades) do grade
            MultiparameterPersistence._koszul_rank_grade(ranked_axis, grade) ==
                searchsortedfirst(axis, grade; lt=(<))
        end
    end
end

@testset "Function-Rips and exact F₂ invariants" begin
    F=bifiltration([[0.0],[1.0]],[0.,1.])
    axes=(scales=[0.,1.],levels=[0.,1.])
    H=hilbert_function(F;axes...)
    @test H.values==[1 2;1 1]
    @test euler_surface(F;axes...).values==H.values
    @test length(Tables.columntable(H).value)==4
    B=bigraded_betti(F;axes...)
    @test B.beta0.values==[1 1;0 0]
    @test B.beta1.values==[0 0;0 1]
    @test all(iszero,B.beta2.values)
    @test cumsum(cumsum(B.beta0.values-B.beta1.values+B.beta2.values;dims=1);dims=2)==H.values

    # Two disks sharing their boundary: six relations on five graph loops,
    # with one relation between relations. A genuine β₂, not a finite difference.
    ss=Tuple{Vararg{Int}}[(i,) for i in 1:5]
    append!(ss,[(1,2),(2,3),(1,3),(1,4),(2,4),(3,4),(1,5),(2,5),(3,5)])
    gg=fill((0.,0.),length(ss))
    append!(ss,[(1,2,4),(2,3,4),(1,3,4),(1,2,5),(2,3,5),(1,3,5)])
    append!(gg,[(1.,0.),(1.,0.),(1.,0.),(0.,1.),(0.,1.),(0.,1.)])
    disk=Bifiltration(ss,gg)
    HD=hilbert_function(disk;axes...,dim=1)
    @test HD.values==[5 2;2 0]
    BD=bigraded_betti(disk;axes...,dim=1)
    @test BD.beta0.values==[5 0;0 0]
    @test BD.beta1.values==[0 3;3 0]
    @test BD.beta2.values==[0 0;0 1]
    @test cumsum(cumsum(BD.beta0.values-BD.beta1.values+BD.beta2.values;dims=1);dims=2)==HD.values
    H2=hilbert_function(disk;axes...,dim=2)
    @test H2.values==[0 0;0 1]
    @test euler_surface(disk;axes...).values==hilbert_function(disk;axes...).values-HD.values+H2.values

    square=bifiltration([[0.,0.],[1.,0.],[1.,1.],[0.,1.]],zeros(4))
    @test hilbert_function(square;scales=[0.,1.,sqrt(2)],levels=[0.],dim=1).values[:,1]==[0,1,0]
    @test_throws ArgumentError bifiltration([[0.],[1.]],zeros(2);max_simplices=2)
    @test_throws ArgumentError Bifiltration([(1,2)],[(0.,0.)])
    @test_throws ArgumentError Bifiltration([(1,),(2,),(1,2)],[(1.,0.),(0.,0.),(0.,0.)])
    @test_throws ArgumentError hilbert_function(F;scales=[1.,0.],levels=[0.])
    @test_throws ArgumentError hilbert_function(F;axes...,max_grid=3)
    @test_throws ArgumentError hilbert_function(F;axes...,max_chain=1)
    @test_throws ArgumentError bigraded_betti(F;axes...,max_workspace=1)
    @test_throws ArgumentError GridInvariant([0.],[0.],zeros(2,2))
end

@testset "Generated function-Rips cliques keep canonical order" begin
    points = [[0.0], [0.25], [0.5], [0.875], [1.25]]
    values = [0.0, -0.0, 0.75, -1.0, 0.25]
    for dim_max in 0:3, backend in (:dense, :sparse)
        F = bifiltration(points, values; dim_max, backend, max_scale=0.875)
        validated = Bifiltration(F.simplices, F.grades)
        @test validated.simplices == F.simplices
        @test isequal(validated.grades, F.grades)
    end
    for backend in (:dense, :sparse)
        @test_throws ArgumentError bifiltration([[0.0], [1e308]], zeros(2); backend)
    end
end

@testset "Bigraded H₀ with a cycle in the corner component maps" begin
    F = Bifiltration(
        [(7,), (13,), (21,), (32,), (7, 13), (21, 32), (7, 21), (13, 32)],
        [(0, 0), (0, 0), (0, 0), (0, 0), (0, 1), (0, 1), (1, 0), (1, 0)],
    )
    axes = (scales=[-0.0, 1.0, 2.0], levels=[0.0, 1.0, 2.0])
    B = bigraded_betti(F; axes...)
    @test B.beta0.values == [4 0 0; 0 0 0; 0 0 0]
    @test B.beta1.values == [0 2 0; 2 0 0; 0 0 0]
    @test B.beta2.values == [0 0 0; 0 1 0; 0 0 0]

    # A vertex born at the horizontal step can link two older components.
    keep = findall(!=((7, 21)), F.simplices)
    bridge = Bifiltration(vcat(F.simplices[keep], [(41,), (7, 41), (21, 41)]),
                          vcat(F.grades[keep], fill((1, 0), 3)))
    @test map(grid -> grid.values, bigraded_betti(bridge; axes...)) == map(grid -> grid.values, B)

    # Occupied levels trigger the dynamic forest. The first component needs
    # an edge replacement, and the later vertices stay isolated.
    extra_levels = 3:196
    tall = Bifiltration(vcat(bridge.simplices, [(100 + i,) for i in extra_levels]),
                        vcat(bridge.grades, [(2, i) for i in extra_levels]))
    forest = bigraded_betti(tall; scales=axes.scales, levels=0:last(extra_levels))
    for (order, (table, coarse)) in enumerate(zip(forest, B))
        expected = zeros(Int, 3, last(extra_levels) + 1)
        expected[:, 1:3] = coarse.values
        order == 1 && (expected[3, 4:end] .= 1)
        @test table.values == expected
    end

    fine = bigraded_betti(F; scales=[-2.0, -0.0, 0.25, 1.0, 1.5, 2.0, 5.0],
                         levels=[-2.0, 0.0, 0.2, 1.0, 1.9, 2.0, 5.0])
    for (refined, coarse) in zip(fine, B)
        expected = zeros(Int, 7, 7)
        expected[[2, 4, 6], [2, 4, 6]] = coarse.values
        @test refined.values == expected
    end
    @test all(grid -> all(iszero, grid.values), bigraded_betti(Bifiltration([], []); axes..., dim=2))
end

@testset "Bigraded cancellation on the sampled grid" begin
    simplices = [(1,), (2,), (3,), (4,), (1, 2), (2, 3), (3, 4), (1, 4),
                 (1, 3), (1, 2, 3), (1, 3, 4)]
    grades = [(fill((0.0, 0.0), 8))...,
              (0.25, 0.5), (0.5, 0.75), (2.0, 1.0)]
    F = Bifiltration(simplices, grades)

    coarse = bigraded_betti(F; scales=[0, 1, 2], levels=[0, 1], dim=1)
    @test coarse.beta0.values == [1 0; 0 0; 0 0]
    @test coarse.beta1.values == [0 0; 0 0; 0 1]
    @test all(iszero, coarse.beta2.values)

    fine = bigraded_betti(F; scales=[0, 0.25, 0.5, 2], levels=[0, 0.5, 0.75, 1], dim=1)
    @test findall(!iszero, fine.beta0.values) ==
          [CartesianIndex(1, 1), CartesianIndex(2, 2)]
    @test findall(!iszero, fine.beta1.values) ==
          [CartesianIndex(3, 3), CartesianIndex(4, 4)]
    @test all(iszero, fine.beta2.values)

    scales = [0.0, 0.25, 0.5, 2.0]
    levels = 0.0:0.125:1.0
    tall = bigraded_betti(F; scales, levels, dim=1)
    reversed = Bifiltration(F.simplices, reverse.(F.grades))
    wide = bigraded_betti(reversed; scales=levels, levels=scales, dim=1)
    @test Tuple(grid.values for grid in tall) == Tuple(permutedims(grid.values) for grid in wide)
end

@testset "A coface is active when a fundamental cycle closes" begin
    F = Bifiltration(
        [(10,), (20,), (30,), (10, 20), (20, 30), (10, 30), (10, 20, 30)],
        [(0, 0), (0, 0), (0, 0), (0, 0), (0, 0), (1, 0), (1, 1)],
    )
    B = bigraded_betti(F; scales=0:1, levels=0:1, dim=1)
    @test B.beta0.values == [0 0; 1 0]
    @test B.beta1.values == [0 0; 0 1]
    @test all(iszero, B.beta2.values)
end

@testset "Pending coface pivots use the current parity" begin
    MP = MultiparameterPersistence
    down = [BitSet() for _ in 1:6]
    grades = [(0.0, 0.0) for _ in 1:6]
    up = BitSet[BitSet((1, 4, 6)), BitSet((2, 4, 5)), BitSet((3, 4)),
                BitSet((2, 5, 6)), BitSet((5, 6)), BitSet((4, 5))]
    higher = [(0.0, 0.0) for _ in 1:3]
    append!(higher, [(1.0, 1.0), (1.0, 1.0), (2.0, 1.0)])

    downs, ups, cell_grades, coface_grades =
        MP._cancel_koszul_cofaces(down, up, grades, higher, 0:2, 0:1)
    @test length(downs) == length(cell_grades) == 3
    @test ups == [BitSet((1,)), BitSet((1, 2)), BitSet((2,))]
    @test coface_grades == higher[4:end]
end

@testset "Projected cofaces keep incomparable grades" begin
    MP = MultiparameterPersistence
    down = [BitSet() for _ in 1:70]
    grades = fill((0.0, 0.0), 70)
    grades[70] = (1.0, 0.0)
    up = BitSet[BitSet((1, 70)), BitSet((1, 2)), BitSet((2, 70)),
                BitSet((1, 2)), BitSet((2, 70))]
    higher = [(1.0, 0.0), (1.0, 3.0), (2.0, 1.0), (2.0, 2.0), (3.0, 3.0)]
    downs, ups, cell_grades, coface_grades =
        MP._cancel_koszul_cofaces(down, up, grades, higher, 0:3, 0:3)
    @test length(downs) == length(cell_grades) == 69
    @test ups == [BitSet((1, 2)), BitSet((1, 2))]
    @test coface_grades == [(1.0, 3.0), (2.0, 1.0)]
end

@testset "Sweeps agree with pointwise finite-grid invariants" begin
    MP = MultiparameterPersistence
    f = Bifiltration(
        [(8,), (2,), (9,), (10,), (2, 8), (2, 9), (8, 9), (2, 8, 9), (9, 10)],
        [(-2, 0), (-2, -1), (0, -1), (0, 0), (-1, 0), (0, 0),
         (0, 1), (1, 2), (2, 1)],
    )
    empty = Bifiltration([], [])
    for F in (f, empty), scales in ([-3.0, -0.0, 1.0, 2.0], [-0.0], [0.0, 0.5, 3.0]),
        levels in ([-2.0, -0.0, 1.0, 2.0], [-0.0], [0.0, 2.0])
        expected_euler = zeros(Int, length(scales), length(levels))
        for dim in 0:3
            expected = [MP._dimension(MP._homology(F, dim, (a, b))) for a in scales, b in levels]
            @test hilbert_function(F; scales, levels, dim).values == expected
            expected_euler .+= (-1)^dim .* expected
        end
        @test euler_surface(F; scales, levels).values == expected_euler
    end
end

@testset "Signed measure reconstruction and bounded-Lipschitz features" begin
    G=GridInvariant([0.,1.],[0.,2.],[1 2;3 1])
    m=signed_measure(G)
    reconstructed=[sum(w for (p,w) in zip(eachcol(m.locations),m.weights) if p[1]<=x && p[2]<=y;init=0.) for x in G.scales,y in G.levels]
    @test reconstructed==G.values
    v=MeasureVectorizer([0. 1.;0. 1.];bandwidth=.7)
    @test length(v(m))==2
    delta=1e-4
    shifted=SignedMeasure(m.locations .+ [delta,0.],m.weights)
    @test maximum(abs.(v(m)-v(shifted)))<=sum(abs,m.weights)*delta/(.7*sqrt(exp(1)))+1e-12
    @test v(SignedMeasure(zeros(2,0),Float64[]))==[0.,0.]
    @test_throws ArgumentError MeasureVectorizer(ones(3,2))
    @test_throws ArgumentError MeasureVectorizer(ones(2,2);bandwidth=0)
    model=measure_vectorizer_model(resolution=(3,4),bandwidth=.7)
    fit,_,report=MMI.fit(model,0,[m,shifted])
    @test report.n_features==12
    @test length(Tables.columnnames(MMI.transform(model,fit,[m])))==12
    fixed=copy(fit.centers)
    MMI.transform(model,fit,[SignedMeasure(m.locations.+100,m.weights)])
    @test fit.centers==fixed
    @test_throws ArgumentError measure_vectorizer_model(resolution=(0,3))
    F=bifiltration([[0.],[1.]],[0.,1.])
    perturbed=Bifiltration(F.simplices,[(g[1]+delta,g[2]) for g in F.grades])
    @test maximum(abs.(v(signed_measure(F))-v(signed_measure(perturbed))))<=
        length(F.simplices)*delta/(.7*sqrt(exp(1)))+1e-12
end

@testset "Free cycles and unused samples in bigraded Betti tables" begin
    # The last edge creates a cycle at the join of two incomparable grades.
    simplices = [(1,), (2,), (3,), (1, 2), (2, 3), (1, 3), (1, 2, 3)]
    grades = [(0.0, 0.0), (0.0, 0.0), (0.0, 0.0), (1.0, 0.0),
              (0.0, 1.0), (0.0, 0.0), (3.0, 3.0)]
    for offset in (0, typemax(Int) ÷ 4)
        F = Bifiltration([map(v -> v + offset, s) for s in simplices], grades)
        # A fine second axis also exercises the transposed sweep.
        for end_level in (2.0, 3.5)
            scales = [-1.0, -0.0, 0.0, 1.0, 2.0, 3.0]
            levels = collect(-1.0:0.25:end_level)
            result = bigraded_betti(F; scales, levels, dim=1)
            expected0 = zeros(Int, length(scales), length(levels))
            expected0[findfirst(==(1.0), scales), findfirst(==(1.0), levels)] = 1
            expected1 = zeros(Int, size(expected0))
            if end_level >= 3.0
                expected1[end, findfirst(==(3.0), levels)] = 1
            end
            @test result.beta0.values == expected0
            @test result.beta1.values == expected1
            @test all(iszero, result.beta2.values)
        end
    end

    vertices = [(1,), (2,), (3,), (4,)]
    edges = [(a, b) for a in 1:3 for b in (a + 1):4]
    triangles = [(1, 2, 3), (1, 2, 4), (1, 3, 4), (2, 3, 4)]
    F = Bifiltration(vcat(vertices, edges, triangles),
                    vcat(fill((0.0, 0.0), 10), [(1.0, 0.0), (0.0, 1.0), (0.0, 0.0), (0.0, 0.0)]))
    B = bigraded_betti(F; scales=[0.0, 1.0, 2.0], levels=[0.0, 1.0, 2.0], dim=2)
    @test B.beta0.values == [0 0 0; 0 1 0; 0 0 0]
    @test all(iszero, B.beta1.values)
    @test all(iszero, B.beta2.values)
    for dim in (Int32(2), big(2))
        other = bigraded_betti(F; scales=[0.0, 1.0, 2.0], levels=[0.0, 1.0, 2.0], dim)
        @test map(d -> d.values, other) == map(d -> d.values, B)
    end
end

include("multicritical_flood.jl")
include("presentation_chain.jl")
include("presentation_matching.jl")
include("presentation_zero.jl")
