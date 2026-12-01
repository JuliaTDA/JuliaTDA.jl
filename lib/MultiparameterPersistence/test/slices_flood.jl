using Test
using MultiparameterPersistence
using TDARipserer
using TDAPersistenceDiagrams: PersistenceDiagram

@test Base.get_extension(MultiparameterPersistence, :MultiparameterPersistenceTDARipsererExt) !== nothing

_slice_endpoints(diagram) = sort!([(i.birth, i.death) for i in diagram])

function _test_slice_endpoints(diagram, expected; atol)
    actual = _slice_endpoints(diagram)
    @test length(actual) == length(expected)
    for ((a, b), (c, d)) in zip(actual, sort(expected))
        @test isapprox(a, c; atol, rtol=0)
        @test isapprox(b, d; atol, rtol=0)
    end
end

@testset "Slice barcodes against RIVET" begin
    rows = filter(line -> !isempty(line) && !startswith(line, "--"),
        readlines(joinpath(@__DIR__, "reference", "rivet_bifiltration.txt")))
    fields = [split(line, " ; ") for line in rows]
    # Nonconsecutive labels exercise the TDARipserer adapter.
    simplices = [Tuple(7 + 3 * parse(Int, v) for v in split(s)) for (s, _) in fields]
    grades = [Tuple(parse.(Float64, split(g))) for (_, g) in fields]
    F = Bifiltration(simplices, grades)
    h0 = [
        [(0., Inf), (0., 2.82843), (0., 1.41421), (0., 1.41421), (1.41421, 2.82843)],
        [(0., Inf), (0., 2.3094), (0., 2.3094), (0., 1.1547), (0., 1.1547)],
        [(-2.3094, Inf), (0., 1.6906), (0., 1.1547), (-1.1547, -0.309401), (1.1547, 1.6906)],
    ]
    h1 = [
        [(2.82843, Inf), (4.24264, 5.65685)],
        [(2.3094, Inf), (3.4641, 4.6188)],
        [(2.3094, Inf), (3.6906, 5.6906)],
    ]
    lines = readlines(joinpath(@__DIR__, "reference", "rivet_lines.txt"))
    for (k, line) in enumerate(lines)
        angle, offset = parse.(Float64, split(line))
        direction = (cosd(angle), sind(angle))
        origin = offset >= 0 ? (0., offset / direction[1]) : (-offset / direction[2], 0.)
        for (dim, expected) in ((0, h0[k]), (1, h1[k]))
            diagram = slice_barcode(F; origin, direction, dim)
            @test diagram isa PersistenceDiagram
            @test diagram.dim == dim
            _test_slice_endpoints(diagram, expected; atol=6e-6)
            @test _slice_endpoints(slice_barcode(MulticriticalBifiltration(F); origin, direction, dim)) ==
                  _slice_endpoints(diagram)
        end
    end

    @test isempty(slice_barcode(Bifiltration([], [])))
    @test isempty(slice_barcode(F; dim=2))

    vertices = (1, 5, 20, 50)
    tetrahedron = [Tuple(v for (i, v) in enumerate(vertices) if isodd(mask >> (i - 1)))
                   for mask in 1:15]
    tetrahedron_grades = [length(s) < 4 ? (0, 0) : (1, 1) for s in tetrahedron]
    F3 = Bifiltration(tetrahedron, tetrahedron_grades)
    @test _slice_endpoints(slice_barcode(F3; dim=2)) == [(0., 1.)]
    @test isempty(slice_barcode(F3; dim=3))
    @test_throws ArgumentError slice_barcode(F; dim=-1)
    @test_throws ArgumentError slice_barcode(F; direction=(0, 1))
    @test_throws ArgumentError slice_barcode(F; direction=(1, -1))
    @test_throws ArgumentError slice_barcode(F; direction=(Inf, 1))
    @test_throws ArgumentError slice_barcode(F; origin=(1, 2, 3))

    # Two components merge as the second vertex enters, leaving only the
    # essential component. Their arbitrary labels work even in sparse complexes.
    tied = Bifiltration([(7,), (23,), (7, 23)], [(-2, -2), (1, 1), (1, 1)])
    @test _slice_endpoints(slice_barcode(tied)) == [(-2., Inf)]
    @test isempty(slice_barcode(tied; dim=1))
    @test _slice_endpoints(slice_barcode(Bifiltration([(23,)], [(0, 0)]);
        origin=(1, 2))) == [(-1., Inf)]
end

@testset "Multicritical antichains" begin
    F = MulticriticalBifiltration([(1,), (2,), (1, 2)], [
        [(2, 0), (0, 2), (0, 2), (2, 1)],
        [(0, 0)],
        [(4, 0), (0, 4)],
    ])
    @test F.grades[1] == [(0., 2.), (2., 0.)]
    @test _slice_endpoints(slice_barcode(F; direction=(1, 2))) == [(0., Inf), (1., 2.)]
    @test _slice_endpoints(slice_barcode(F; direction=(2, 1))) == [(0., Inf), (1., 2.)]
end

@testset "Unmasked Sublevel Flood against SLFlood and GUDHI" begin
    points = [0. 6. 3. 3.; 0. 0. 5. 2.]
    levels = [0., 0., 0., 1.]
    options = (landmarks=[1, 2, 3], points_per_edge=4)
    F = sublevel_flood(points, levels; options...)
    @test length(F.simplices) == 7
    @test any(gs -> length(gs) > 1, F.grades)
    direction = (1, 0.1)
    _test_slice_endpoints(slice_barcode(F; direction),
        [(0., Inf), (0., 1.9436506032943726), (0., 1.943650722503662)]; atol=2e-7)
    _test_slice_endpoints(slice_barcode(F; direction, dim=1),
        [(2., 3.3333332538604736)]; atol=2e-7)

    E = sublevel_flood(points, levels; options..., max_dimension=1)
    @test length(E.simplices) == 6
    @test _slice_endpoints(slice_barcode(E; direction, dim=1)) == [(2., Inf)]
    @test_throws ArgumentError sublevel_flood(points, levels; options..., max_simplices=6)
    @test_throws ArgumentError sublevel_flood(points, levels; options..., max_distance_evaluations=10)
    @test_throws ArgumentError sublevel_flood(points, levels; landmarks=[1, 1, 2])
    @test_throws ArgumentError sublevel_flood(points, levels; options..., max_dimension=3)

    line = sublevel_flood([[2.], [0.], [1.]], [0., 0., 1.];
        landmarks=[1, 2], points_per_edge=3)
    @test line.grades == [[(0., 0.)], [(0., 0.)], [(0., 1.), (1., 0.)]]

    tetra = [[0., 0., 0.], [1., 0., 0.], [0., 1., 0.], [0., 0., 1.]]
    G = sublevel_flood(tetra, zeros(4); landmarks=1:4, points_per_edge=2)
    @test length(G.simplices) == 15
    @test all(==([(0., 0.)]), G.grades)
    @test isempty(slice_barcode(G; dim=1))
    @test hilbert_function(G; dim=2, scales=[0.], levels=[0.]).values == zeros(Int, 1, 1)
    @test_throws ArgumentError sublevel_flood(
        [[0., 0.], [0., 1.], [0., 2.]], zeros(3); landmarks=1:3)
end
