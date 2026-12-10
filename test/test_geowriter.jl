# The .geo writer: numbering, curve lookup, parameters, fields

using AirfoilGmsh: GeoFile, point!, line!, circle!, spline!, curve, loop_through, surface!, parameter, variable,
                   transfinite_curves!, field!, idlist, save

text(g) = String(take!(copy(g.io)))

@testset "entities" begin
    g = GeoFile()
    p = [point!(g, x, y) for (x, y) in ((0, 0), (1, 0), (1, 1), (0, "Y"))]
    @test p == 1:4
    l1, l2, l3 = line!(g, 1, 2), line!(g, 2, 3), line!(g, 4, 3)
    l4 = line!(g, 4, 1)
    @test (l1, l2, l3, l4) == (1, 2, 3, 4)
    @test curve(g, 1, 2) == 1 && curve(g, 2, 1) == -1 && curve(g, 3, 4) == -3
    @test_throws ErrorException curve(g, 1, 3)
    @test loop_through(g, [1, 2, 3, 4]) == [1, 2, -3, 4]
    s = surface!(g, loop_through(g, [1, 2, 3, 4]))
    @test s == 1
    @test spline!(g, [1, 2, 3, 5, 7, 8, 9]) == 5
    @test circle!(g, 2, 1, 4) == 6
    t = text(g)
    @test occursin("Point(4) = {0, Y, 0};", t)
    @test occursin("Line(3) = {4, 3};", t)
    @test occursin("Spline(5) = {1:3, 5, 7:9};", t)
    @test occursin("Circle(6) = {2, 1, 4};", t)
    @test occursin("Curve Loop(loop1) = {1, 2, -3, 4};", t) && occursin("Plane Surface(1) = {loop1};", t)
end

@testset "parameters and node counts" begin
    g = GeoFile()
    parameter(g, "AoA_deg", 4.0; label = "AoA", doc = "angle of attack")
    variable(g, "AoA", "AoA_deg*Pi/180")
    transfinite_curves!(g, [1, -2], "N", 1.1)
    transfinite_curves!(g, Int[], "N")   # nothing to write
    k = field!(g, "Box", "VIn" => 0.1, "XMin" => "x_TE")
    t = text(g)
    @test occursin("AoA_deg = DefineNumber[ 4.0, Name \"Parameters/AoA\" ];   // angle of attack", t)
    @test occursin("AoA = AoA_deg*Pi/180;", t)
    @test occursin("Transfinite Curve {1, -2} = N Using Progression 1.1;", t)
    @test k == 1 && occursin("Field[1] = Box;\nField[1].VIn = 0.1;\nField[1].XMin = x_TE;", t)
    @test idlist([1, 2, 4, 5, 6]) == "1, 2, 4:6"
end

mktempdir() do dir
    @testset "save" begin
        g = GeoFile()
        point!(g, 0, 0)
        f = joinpath(dir, "t.geo")
        io = save(g, f)
        @test !isopen(io) && read(f, String) == "Point(1) = {0, 0, 0};\n"
    end
end
