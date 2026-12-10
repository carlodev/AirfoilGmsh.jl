# The airfoil read from a CSV file: trailing edge, leading-edge spline, orientation

using AirfoilGmsh: read_coordinates

@testset "sharp and blunt trailing edges" begin
    a = AirfoilParams(joinpath(DATA, "sd7003s.csv"))
    @test is_sharp(a) && a.sharp_idx == 1 && a.points.trailing_edge == [1]
    @test get_airfoil_name(joinpath(DATA, "sd7003s.csv")) == joinpath(DATA, "sd7003s")
    b = AirfoilParams(joinpath(DATA, "NACA6422.csv"))
    @test !is_sharp(b) && b.sharp_idx == 2 && length(b.points.trailing_edge) == 2
    # n0012.csv has a trailing-edge gap of 0.25 % of the chord: below 0.5 % it is closed (sharp)
    @test is_sharp(AirfoilParams(joinpath(DATA, "n0012.csv")))
    for name in ("E387", "c141a", "e1098", "n0009sm", "DU89")
        @test AirfoilParams(joinpath(DATA, "$name.csv")) isa AirfoilParams
    end
end

@testset "leading-edge spline" begin
    for name in ("sd7003s", "NACA6422", "E387")
        a = AirfoilParams(joinpath(DATA, "$name.csv"))
        P = get_coordinates(a)
        le = a.points.leading_edge
        @test length(le) == 2 && le[1] < le[2]
        @test all(abs.(P[le, 1] .- 0.07) .< 0.03)   # around x = 0.07 chords
        @test P[le[1], 2] > P[le[2], 2]              # upper, then lower surface
        @test minimum(P[le[1]:le[2], 1]) < 1e-3      # the nose is between them
        @test a.points.num == size(P, 1)
    end
end

mktempdir() do dir
    @testset "orientation" begin
        P = read_coordinates(joinpath(DATA, "sd7003s.csv"))
        ref = get_coordinates(AirfoilParams(joinpath(DATA, "sd7003s.csv")))
        # clockwise points are reversed: ending at the trailing edge
        rev = write_airfoil_csv(joinpath(dir, "rev.csv"), reverse(P[:, 1]), reverse(P[:, 2]))
        @test get_coordinates(AirfoilParams(rev)) == ref
        # or starting there, along the lower surface first
        k = [1; size(P, 1):-1:2]
        low = write_airfoil_csv(joinpath(dir, "low.csv"), P[k, 1], P[k, 2])
        @test get_coordinates(AirfoilParams(low)) == ref
        # a closed outline, both ways round
        x, y = naca4("2412"; n = 40)
        a = get_coordinates(AirfoilParams(write_airfoil_csv(joinpath(dir, "ccw.csv"), x, y)))
        b = get_coordinates(AirfoilParams(write_airfoil_csv(joinpath(dir, "cw.csv"), reverse(x), reverse(y))))
        @test a == b && a[1, 1] == 1 && a[2, 2] > 0
        # the outline must start (or end) at the trailing edge
        k = circshift(1:size(P, 1), 10)
        bad = write_airfoil_csv(joinpath(dir, "bad.csv"), P[k, 1], P[k, 2])
        @test_throws ArgumentError AirfoilParams(bad)
        @test_throws ArgumentError get_airfoil_name("airfoil.dat")
    end

    @testset "chord" begin
        x, y = naca4("0012")
        f = write_airfoil_csv(joinpath(dir, "c2.csv"), 2x, 2y)
        a = AirfoilParams(f, 2.0)
        @test a.chord == 2 && is_sharp(a)
        @test all(abs.(get_coordinates(a)[a.points.leading_edge, 1] .- 0.14) .< 0.05)
    end
end
