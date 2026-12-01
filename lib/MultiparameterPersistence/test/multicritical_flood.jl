@testset "Multicritical antichains" begin
    F = MulticriticalBifiltration([(1,), (2,), (1, 2)], [
        [(2, 0), (0, 2), (0, 2), (2, 1)],
        [(0, 0)],
        [(4, 0), (0, 4)],
    ])
    @test F.grades[1] == [(0., 2.), (2., 0.)]
    # These two points lie outside the union of the grade upsets, even
    # though they dominate the componentwise minimum of the antichain.
    @test !MultiparameterPersistence._active_grade(F.grades[1], (0., 0.))
    @test !MultiparameterPersistence._active_grade(F.grades[1], (1., 1.))
    grid = (scales=[0., 1., 2., 4.], levels=[0., 1., 2., 4.])
    expected = [1 1 2 1; 1 1 2 1; 2 2 2 1; 1 1 1 1]
    @test hilbert_function(F; grid...).values == expected
    @test euler_surface(F; grid...).values == expected
    @test_throws ArgumentError MulticriticalBifiltration([(1,)], [[]])
    @test_throws ArgumentError MulticriticalBifiltration([(1,)], [[(0, Inf)]])
    @test_throws ArgumentError MulticriticalBifiltration([(1, 2)], [[(0, 0)]])
    @test_throws ArgumentError MulticriticalBifiltration(F.simplices,
        [F.grades[1], F.grades[2], [(1, 1)]])
end

@testset "Standalone Flood construction and invariants" begin
    points = [[2.], [0.], [1.]]
    F = sublevel_flood(points, [0., 0., 1.]; landmarks=[1, 2], points_per_edge=3)
    @test F.grades == [[(0., 0.)], [(0., 0.)], [(0., 1.), (1., 0.)]]
    grid = (scales=[0., 1.], levels=[0., 1.])
    @test hilbert_function(F; grid...).values == [2 1; 1 1]
    @test euler_surface(F; grid...).values == [2 1; 1 1]
    @test_throws ArgumentError sublevel_flood(points, [0., 0., 1.];
        landmarks=[1, 2], max_distance_evaluations=1)
end
