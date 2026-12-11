# The airfoil of a mesh: AirfoilTools reads the points and finds the trailing and leading edge; AirfoilGmsh adds the
# ends of the leading-edge spline. The coordinate I/O, the trailing-edge rules and CST are tested in AirfoilTools.

using AirfoilGmsh: GeoAirfoil, is_sharp, get_airfoil_name
using AirfoilTools: AirfoilTools, AirfoilPoints, CSTDesign, read_coordinates, selig, leading_edge

@testset "re-exports from AirfoilTools" begin
    for f in (read_airfoil, write_airfoil_csv, dat_to_csv, from_url_to_csv, naca4, cst_fit)
        @test getfield(AirfoilTools, nameof(f)) === f
    end
    @test Base.isexported(AirfoilGmsh, :AirfoilPoints) && AirfoilGmsh.AirfoilPoints === AirfoilTools.AirfoilPoints
    @test !isdefined(AirfoilGmsh, :AirfoilParams)
end

@testset "sharp and blunt trailing edges" begin
    a = GeoAirfoil(joinpath(DATA, "sd7003s.csv"), 1.0)
    @test is_sharp(a) && a.te == [1]
    @test a.name == get_airfoil_name(joinpath(DATA, "sd7003s.csv")) == "sd7003s"   # without the folder
    b = GeoAirfoil(joinpath(DATA, "NACA6422.csv"), 1.0)
    @test !is_sharp(b) && b.te == [1, b.num]
    # n0012.csv has a trailing-edge gap of 0.25 % of the chord: below 0.5 % it is closed (sharp)
    @test is_sharp(GeoAirfoil(joinpath(DATA, "n0012.csv"), 1.0))
    for name in ("E387", "c141a", "e1098", "n0009sm", "DU89")
        @test GeoAirfoil(joinpath(DATA, "$name.csv"), 1.0) isa GeoAirfoil
    end
end

@testset "points of AirfoilTools, in Selig order" begin
    for name in ("sd7003s", "NACA6422", "E387", "n0012")
        file = joinpath(DATA, "$name.csv")
        a, ap = GeoAirfoil(file, 1.0), AirfoilPoints(read_airfoil(file)...)
        x, y, i_le = selig(ap)
        @test a.num == size(a.P, 1) == length(x) - is_sharp(a)   # a sharp trailing edge once
        @test a.P == [x[1:a.num] y[1:a.num]]
        @test a.i_le == i_le && Tuple(a.P[a.i_le, :]) == leading_edge(ap)
    end
end

@testset "leading-edge spline" begin
    for name in ("sd7003s", "NACA6422", "E387")
        a = GeoAirfoil(joinpath(DATA, "$name.csv"), 1.0)
        P, le = a.P, a.le_spline
        @test length(le) == 2 && le[1] < a.i_le < le[2]   # the leading edge of AirfoilTools is inside it
        @test all(abs.(P[le, 1] .- 0.07) .< 0.03)         # around x = 0.07 chords
        @test P[le[1], 2] > P[le[2], 2]                    # upper, then lower surface
        @test minimum(P[le[1]:le[2], 1]) < 1e-3
    end
end

mktempdir() do dir
    @testset "orientation" begin
        P = read_coordinates(joinpath(DATA, "sd7003s.csv"))
        ref = GeoAirfoil(joinpath(DATA, "sd7003s.csv"), 1.0).P
        # clockwise points are reversed: ending at the trailing edge, or starting there along the lower surface
        rev = write_airfoil_csv(joinpath(dir, "rev.csv"), reverse(P[:, 1]), reverse(P[:, 2]))
        @test GeoAirfoil(rev, 1.0).P == ref
        k = [1; size(P, 1):-1:2]
        low = write_airfoil_csv(joinpath(dir, "low.csv"), P[k, 1], P[k, 2])
        @test GeoAirfoil(low, 1.0).P == ref
        # a closed outline, both ways round
        x, y = naca4("2412"; n = 40)
        a = GeoAirfoil(write_airfoil_csv(joinpath(dir, "ccw.csv"), x, y), 1.0).P
        b = GeoAirfoil(write_airfoil_csv(joinpath(dir, "cw.csv"), reverse(x), reverse(y)), 1.0).P
        @test a == b && a[1, 1] == 1 && a[2, 2] > 0
        # the outline must start (or end) at the trailing edge
        k = circshift(1:size(P, 1), 10)
        bad = write_airfoil_csv(joinpath(dir, "bad.csv"), P[k, 1], P[k, 2])
        @test_throws ArgumentError GeoAirfoil(bad, 1.0)
        @test_throws ArgumentError get_airfoil_name("airfoil.dat")
    end

    @testset "chord" begin
        x, y = naca4("0012")
        f = write_airfoil_csv(joinpath(dir, "c2.csv"), 2x, 2y)
        a = GeoAirfoil(f, 2.0)
        @test a.chord == 2 && is_sharp(a)
        @test all(abs.(a.P[a.le_spline, 1] .- 0.14) .< 0.05)
        # the chord option must match the points, within 1 %
        err = try GeoAirfoil(f, 1.0) catch e; e end
        @test err isa ArgumentError && occursin("DomainInfo(chord = ...)", err.msg)
        @test_throws ArgumentError create_geofile(f, DomainInfo(dimension = 2))
        @test GeoAirfoil(f, 2.01) isa GeoAirfoil
    end

    @testset "from AirfoilTools points" begin
        ap = AirfoilPoints(naca4("4412"; n = 60)...; name = "naca4412")
        a = GeoAirfoil(ap, 1.0)
        @test a.name == "naca4412" && is_sharp(a) && a.num == 2 * 60
        @test a.P == GeoAirfoil(write_airfoil_csv(joinpath(dir, "naca4412.csv"), ap), 1.0).P
    end

    @testset "deprecated CST helpers" begin
        wl, wu = [-0.17, -0.10, -0.12, -0.05], [0.17, 0.20, 0.22, 0.18, 0.20, 0.15]
        x, y = @test_deprecated CST_airfoil(wl, wu, 0.0, 200)
        @test length(x) == 201 && (x[1], y[1]) == (x[end], y[end]) == (1, 0)
        @test (x, y) == selig(CSTDesign(wu, wl, 200).ap)[1:2]
        xs = [1.0, 0.5, 0.1]
        xp, yp = @test_deprecated CST_airfoil(wl, wu, 0.002, xs, xs)
        @test xp == [xs; xs] && yp[1] ≈ 0.002 && yp[4] ≈ -0.002
        xb, yb = cd(() -> (@test_deprecated cst2csv(wl, wu, 0.004, 100; airfoil_name = "blunt")), dir)
        a = GeoAirfoil(joinpath(dir, "blunt_CST.csv"), 1.0)
        @test !is_sharp(a) && a.P == [xb yb]
        coarse = write_airfoil_csv(joinpath(dir, "coarse.csv"), naca4("2412"; n = 15)...)
        xf, yf, wlf, wuf = @test_deprecated increase_resolution_airfoil(coarse, 300; write_cst = true)
        @test length(xf) == 301 && length(wlf) == 4 && length(wuf) == 6
        @test isfile(joinpath(dir, "coarse_CST.csv"))
    end
end
