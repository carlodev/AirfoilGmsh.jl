# CST airfoils: class and shape functions, coordinates, least-squares fit, CSV output

using AirfoilGmsh: ClassFunction, ShapeFunction, find_lower_upper, compute_error

const WL = [-0.17, -0.10, -0.12, -0.05]
const WU = [0.17, 0.20, 0.22, 0.18, 0.20, 0.15]

@testset "class and shape functions" begin
    @test ClassFunction([0.0, 0.25, 1.0], 0.5, 1) ≈ [0.0, 0.5 * 0.75, 0.0]
    @test_throws ArgumentError ClassFunction([0.5], 0, 1)
    x = collect(range(0, 1, length = 11))
    @test ShapeFunction(ones(6), x) ≈ ones(11)   # the Bernstein polynomials add up to one
    @test ShapeFunction([1.0, 0.0], x) ≈ 1 .- x
end

@testset "CST_airfoil" begin
    x, y = CST_airfoil(WL, WU, 0.0, 100)
    @test length(x) == length(y) == 101
    @test x[1] == 1 && x[51] == 0 && x[end] == 1
    @test y[1] == 0 && y[end] == 0 && y[51] == 0       # sharp trailing edge, nose at the origin
    @test all(y[2:50] .> 0) && all(y[52:end-1] .< 0)   # upper, then lower surface
    xb, yb = CST_airfoil(WL, WU, 0.004, 100)
    @test xb == x && yb[1] ≈ 0.004 && yb[end] ≈ -0.004
    @test_throws ArgumentError CST_airfoil(WL, WU, 0.0, 101)
    xp, yp = CST_airfoil(WL, WU, 0.0, [0.0, 0.5, 1.0], [1.0, 0.5])
    @test xp == [1.0, 0.5, 0.0, 0.5, 1.0] && yp[[1, 3, 5]] == [0, 0, 0]
end

@testset "cst_fit" begin
    # the fit recovers the weights of a CST airfoil exactly
    x, y = CST_airfoil(WL, WU, 0.003, 200)
    xu, xl, yu, yl = find_lower_upper(x, y)
    @test cst_fit(xu, yu, 6; dz = 0.003) ≈ WU atol = 1e-10
    @test cst_fit(xl, yl, 4; dz = -0.003) ≈ WL atol = 1e-10
    @test_throws ArgumentError cst_fit([0.0, 1.0], [0.0, 0.0], 3)
    @test_throws DimensionMismatch cst_fit(xu, yu[1:end-1], 3)
end

mktempdir() do dir
    @testset "increase_resolution_airfoil" begin
        # 31 points of a NACA 2412, refitted and resampled at 301
        coarse = write_airfoil_csv(joinpath(dir, "naca2412.csv"), naca4("2412"; n = 15)...)
        x, y, wl, wu = increase_resolution_airfoil(coarse, 300; write_cst = true)
        @test length(x) == 301 && length(wl) == 4 && length(wu) == 6
        cst = joinpath(dir, "naca2412_CST.csv")
        @test isfile(cst) && read_airfoil(cst) == (x, y)
        # close to the exact airfoil at points the fit did not see
        xe, ye = naca4("2412"; n = 80)
        exact = write_airfoil_csv(joinpath(dir, "exact.csv"), xe, ye)
        xu, xl, yu, yl = get_airfoil_coordinates(exact)
        _, yfit = CST_airfoil(wl, wu, 0.0, xl, xu)
        @test maximum(abs.(yfit .- [yu; yl])) < 3e-3   # 0.3 % of the chord, at the nose
        @test compute_error([yu; yl], yfit) < 5e-4
        x2, y2, wl2, wu2 = increase_resolution_airfoil(coarse, 100; n_lower = 6, n_upper = 6)
        @test length(wl2) == 6 && length(x2) == 101
    end

    @testset "cst2csv" begin
        cd(dir) do
            x, y = cst2csv(WL, WU, 0.0, 200; airfoil_name = "sharp")
            @test isfile("sharp_CST.csv") && read_airfoil("sharp_CST.csv") == (x, y)
            @test is_sharp(AirfoilParams("sharp_CST.csv"))
            # a base thicker than 0.5 % of the chord is a blunt trailing edge
            cst2csv(WL, WU, 0.004, 200; airfoil_name = "blunt")
            @test !is_sharp(AirfoilParams("blunt_CST.csv"))
        end
    end

    @testset "upper and lower surfaces" begin
        f = write_airfoil_csv(joinpath(dir, "n.csv"), naca4("0012"; n = 20)...)
        xu, xl, yu, yl = get_airfoil_coordinates(f)
        @test all(yu .>= -1e-12) && all(yl .<= 1e-12) && length(xu) + length(xl) == 41
        x, y = get_airfoil_coordinates_(f)
        @test x == [xu; xl] && y == [yu; yl]
    end
end
