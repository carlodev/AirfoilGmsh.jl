# Reading and writing airfoil coordinates: CSV, Selig and Lednicer .dat files, NACA 4-digit airfoils

using AirfoilGmsh: read_coordinates, parse_dat, airfoil_name_from_url
using Downloads

@testset "naca4" begin
    x, y = naca4("0012"; n = 50)
    @test length(x) == length(y) == 101
    @test x[1] == x[end] == 1 && abs(y[1]) < 1e-12 && abs(y[end]) < 1e-12   # closed trailing edge
    @test x[51] == 0 && y[51] == 0                                      # leading edge
    @test y ≈ -reverse(y)                                               # symmetric
    @test 2maximum(y) ≈ 0.12 atol = 1e-3                                # 12 % thick
    @test all(diff(x[1:51]) .< 0) && all(diff(x[51:end]) .> 0)          # Selig order
    xc, yc = naca4("2412")
    mid = (yc[1:101] .+ reverse(yc[101:end])) ./ 2                      # camber line
    @test maximum(mid) ≈ 0.02 atol = 1e-3
    @test xc[1:101][argmax(mid)] ≈ 0.4 atol = 0.02
    @test_throws ArgumentError naca4("012")
    @test_throws ArgumentError naca4("00x2")
    @test_throws ArgumentError naca4("2012")   # camber without its position
    @test_throws ArgumentError naca4("0000")   # no thickness
    @test_throws ArgumentError naca4("0012"; n = 3)
end

mktempdir() do dir
    x, y = naca4("2412"; n = 30)

    @testset "CSV round trip" begin
        f = write_airfoil_csv(joinpath(dir, "a.csv"), x, y)
        @test readline(f) == "x,y,z"
        xr, yr = read_airfoil(f)
        @test xr == x && yr == y
        P = read_coordinates(f)
        @test size(P) == (61, 3) && all(iszero, P[:, 3])
        @test_throws DimensionMismatch write_airfoil_csv(joinpath(dir, "b.csv"), x, y[1:end-1])
    end

    @testset "CSV variants" begin
        # byte order mark, semicolons, no z column, blank lines
        f = joinpath(dir, "bom.csv")
        write(f, "﻿x;y\n" * join(["$a;$b" for (a, b) in zip(x, y)], "\n") * "\n\n")
        @test read_airfoil(f) == (x, y)
        # no header at all: the first point is kept
        f = joinpath(dir, "noheader.csv")
        write(f, join(["$a,$b,0" for (a, b) in zip(x, y)], "\r\n"))
        @test read_airfoil(f) == (x, y)
        # a line that is not numbers after the data starts is an error
        f = joinpath(dir, "bad.csv")
        write(f, "x,y,z\n1,0,0\n0.5,0.1,0\nfoo,bar\n0,0,0\n0.5,-0.1,0\n1,0,0\n")
        @test_throws ArgumentError read_airfoil(f)
        @test_throws ArgumentError read_airfoil(joinpath(dir, "missing.csv"))
        f = joinpath(dir, "short.csv")
        write(f, "x,y\n1,0\n0,0\n")
        @test_throws ArgumentError read_airfoil(f)
    end

    @testset ".dat files" begin
        line(a, b) = "  $(round(a, digits = 6))  $(round(b, digits = 6))"
        xs, ys = round.(x, digits = 6), round.(y, digits = 6)
        selig = "NACA 2412\n" * join(line.(x, y), "\n") * "\n"
        P = parse_dat(selig)
        @test P[:, 1] == xs && P[:, 2] == ys
        @test parse_dat(replace(selig, "\n" => "\r\n")) == P   # Windows line ends
        # Lednicer: the point counts, then both surfaces from the leading edge
        upper, lower = 31:-1:1, 31:61
        lednicer = "NACA 2412\n  31.  31.\n\n" * join(line.(x[upper], y[upper]), "\n") * "\n\n" *
                   join(line.(x[lower], y[lower]), "\n") * "\n"
        @test parse_dat(lednicer) == P
        @test_throws ArgumentError parse_dat("NACA 2412\n  31.  31.\n  0.0 0.0\n  1.0 0.0\n")
        @test_throws ArgumentError parse_dat("no numbers here\n")

        dat = joinpath(dir, "naca2412.dat")
        write(dat, selig)
        csv = dat_to_csv(dat)
        @test csv == joinpath(dir, "naca2412.csv") && isfile(csv)
        @test read_airfoil(csv) == (xs, ys)
        @test dat_to_csv(dat, joinpath(dir, "other.csv")) == joinpath(dir, "other.csv")
    end

    @testset "from_url_to_csv: line ends and the CSV name (offline, file:// URLs)" begin
        selig = "NACA 2412\n" * join(("  $(round(a, digits = 6))  $(round(b, digits = 6))" for (a, b) in zip(x, y)), "\n") * "\n"
        xs, ys = round.(x, digits = 6), round.(y, digits = 6)
        fileurl(f) = "file://" * (Sys.iswindows() ? "/" * replace(f, '\\' => '/') : f)
        for (ends, eol) in (("unix", "\n"), ("windows", "\r\n"))
            dat = joinpath(dir, "naca2412_$ends.dat")
            write(dat, replace(selig, "\n" => eol))
            out = joinpath(dir, "url_$ends.csv")
            @test from_url_to_csv(fileurl(dat), out) == out                   # the name as the second argument (PR #6)
            @test read_airfoil(out) == (xs, ys)
            @test from_url_to_csv(fileurl(dat); output = out) == out          # or as a keyword
        end
        dat = joinpath(dir, "naca2412_unix.dat")
        @test cd(() -> from_url_to_csv(fileurl(dat), ""), dir) == "naca2412_unix.csv"   # empty name: the default
        @test isfile(joinpath(dir, "naca2412_unix.csv"))
    end

    @testset "airfoil name from a URL" begin
        @test airfoil_name_from_url("https://m-selig.ae.illinois.edu/ads/coord/e387.dat") == "e387"
        @test airfoil_name_from_url("http://airfoiltools.com/airfoil/seligdatfile?airfoil=sd7003-il") == "sd7003-il"
        @test airfoil_name_from_url("http://airfoiltools.com/airfoil/lednicerdatfile?airfoil=naca2412-il&x=1") == "naca2412-il"
    end

    @testset "download (needs the network)" begin
        csv = try
            cd(() -> from_url_to_csv("https://m-selig.ae.illinois.edu/ads/coord/e387.dat"), dir)
        catch err
            err isa Downloads.RequestError || rethrow()
            @warn "No network: the download test is skipped" exception = err
            nothing
        end
        if csv === nothing
            @test_skip false
        else
            @test csv == "e387.csv"
            a = AirfoilParams(joinpath(dir, csv))
            @test a.points.num > 50 && is_sharp(a)
        end
    end
end
