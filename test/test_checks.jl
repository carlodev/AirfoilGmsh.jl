# create_geofile checks its options before it writes anything, and warns about meshes Gridap cannot read

mktempdir() do dir
    csv = copy_airfoil("sd7003s", dir)
    geo2 = joinpath(dir, "sd7003s_2D.geo")
    hyb = DomainInfo(dimension = 2, hybrid = true, elements = :tri)
    bl = BoundaryLayer(H_levels = 0.02, N_levels = 10, G = 1.15)
    divs = DomainMeshDivisions()

    @testset "errors" begin
        @test_throws ArgumentError create_geofile(csv, DomainInfo(dimension = 4))
        @test_throws ArgumentError create_geofile(csv, DomainInfo(inlet_shape = :square))
        @test_throws ArgumentError create_geofile(csv, DomainInfo(inlet_corner = (-3.0, 2.0)))                         # curved inlet
        @test_throws ArgumentError create_geofile(csv, DomainInfo(inlet_shape = :straight, inlet_corner = (1.0, 2.0)))  # x > 0
        @test_throws ArgumentError create_geofile(csv, DomainInfo(bl_mesh = :structured))       # hybrid only
        @test_throws ArgumentError create_geofile(csv, DomainInfo(upstream_mesh = :structured)) # hybrid only
        @test_throws ArgumentError create_geofile(csv, divs, DomainInfo(), bl, HybridSizes())   # HybridSizes needs hybrid = true
        @test_throws ArgumentError create_geofile(csv, divs, hyb, bl, HybridSizes(curv_turn_deg = -1.0))
        @test_throws ArgumentError create_geofile(csv, divs, DomainInfo(dimension = 2, hybrid = true, bl_mesh = :wall), bl)
        @test_throws ArgumentError create_geofile(csv, divs, DomainInfo(dimension = 2, hybrid = true, upstream_mesh = :yes), bl)
        # a structured upstream strip needs the upstream box to reach the inlet
        @test_throws ArgumentError create_geofile(csv, divs, DomainInfo(dimension = 2, hybrid = true, upstream_mesh = :structured), bl)
        @test_throws ArgumentError create_geofile(csv, divs, DomainInfo(dimension = 2, hybrid = true, upstream_mesh = :structured), bl,
                                                  HybridSizes(upstream_length = 1.0))
        # the leading-edge spline is split at the leading edge: `inlet` needs 3 nodes where it is used
        @test_throws ArgumentError create_geofile(csv, DomainMeshDivisions(inlet = DomainDivision(2, 1.0)), DomainInfo(dimension = 2),
                                                  BoundaryLayer())
        @test_throws ArgumentError create_geofile(csv, DomainMeshDivisions(inlet = DomainDivision(2, 1.0)), hyb, bl,
                                                  HybridSizes(curv_turn_deg = 0.0))
        @test create_geofile(csv, DomainMeshDivisions(inlet = DomainDivision(2, 1.0)), hyb, bl) isa String   # not used there
        # the structured band must fit inside the domain
        @test_throws ArgumentError create_geofile(csv, divs, DomainInfo(dimension = 2, hybrid = true, bl_mesh = :structured), bl,
                                                  HybridSizes(strip_length = 10.0))
        # the far field of the structured mesh must contain its refinement band
        @test_throws ArgumentError create_geofile(csv, DomainInfo(dimension = 2, C = 0.2))
        @test_throws ArgumentError create_geofile(csv, DomainInfo(dimension = 2, inlet_shape = :straight, inlet_corner = (-0.1, 3.0)))
        @test_throws ArgumentError create_geofile(csv, DomainMeshDivisions(inlet = DomainDivision(3, 1.0)),
                                                  DomainInfo(dimension = 2, inlet_shape = :straight), BoundaryLayer())
        # the structured band must clear the airfoil: its edge is straight from the nose arc to above the trailing edge
        thick = copy_airfoil("NACA6422", dir)
        err = try
            create_geofile(thick, divs, DomainInfo(dimension = 2), BoundaryLayer(H_levels = 0.1, N_levels = 25, G = 1.12))
        catch e
            e
        end
        @test err isa ArgumentError && occursin("cuts through the airfoil", err.msg)
        # the thickness it suggests works
        h = parse(Float64, match(r"H_levels = ([0-9.]+), \.\.\.", err.msg)[1])
        @test endswith(create_geofile(thick, divs, DomainInfo(dimension = 2), BoundaryLayer(H_levels = h, N_levels = 25, G = 1.12)),
                       "NACA6422_2D.geo")
        naca = write_airfoil_csv(joinpath(dir, "naca4412.csv"), naca4("4412")...)
        @test_throws ArgumentError create_geofile(naca, divs, DomainInfo(dimension = 2), BoundaryLayer(H_levels = 0.05, N_levels = 25, G = 1.1))
        # band_clearance scales with the chord
        x, y = naca4("4412")
        naca2 = write_airfoil_csv(joinpath(dir, "naca4412x2.csv"), 2 .* x, 2 .* y)
        @test AirfoilGmsh.band_clearance(AirfoilGmsh.GeoAirfoil(naca2, 2.0), 6.0, 0.4) ≈
              2 * AirfoilGmsh.band_clearance(AirfoilGmsh.GeoAirfoil(naca, 1.0), 6.0, 0.2)
        # nothing is written when the options are wrong
        @test !isfile(geo2)
    end

    @testset "warnings" begin
        # all-quad hybrid meshes need the structured band
        @test_logs (:warn, r"Quad hybrid mesh with bl_mesh = :field") match_mode = :any create_geofile(csv, divs,
            DomainInfo(dimension = 2, hybrid = true, elements = :quad), bl)
        # a hybrid boundary layer is a few percent of the chord thick
        @test_logs (:warn, r"Hybrid mesh: the boundary layer is H_levels") match_mode = :any create_geofile(csv, divs, hyb,
            BoundaryLayer(H_levels = 0.2, N_levels = 10, G = 1.1))
        # skewed cells at the corners of a long straight inlet
        @test_logs (:warn, r"angles down to about") match_mode = :any create_geofile(csv,
            DomainInfo(dimension = 2, inlet_shape = :straight, inlet_corner = (-6.0, 1.0)))
    end

    @testset "return value" begin
        geo = create_geofile(csv, DomainInfo(dimension = 2))
        @test geo == geo2 && isfile(geo)
        @test endswith(create_geofile(csv, divs, hyb, bl), "sd7003s_2D_hybrid.geo")
        @test endswith(create_geofile(csv, DomainInfo(dimension = 3)), "sd7003s_3D.geo")
        @test endswith(create_geofile(csv), "sd7003s_3D.geo")   # 3D by default
        @test endswith(create_geofile(csv, divs), "sd7003s_3D.geo")
        @test endswith(create_geofile(csv, BoundaryLayer(H_levels = 0.2, N_levels = 30, G = 1.1)), "sd7003s_3D.geo")
        t = read(geo2, String)
        @test occursin("SetFactory(\"OpenCASCADE\");", t)
        @test occursin("structured C-mesh of sd7003s: 2D, quadrilaterals, curved inlet", t)
        @test occursin("Name \"Parameters/AoA\"", t) && occursin("Physical Surface(\"fluid\", 100)", t)
        # only the parameters the mesh uses are written
        @test !occursin("Size_farfield", t) && !occursin("Hz = DefineNumber", t)
    end

    @testset "where the .geo goes" begin
        # a file: next to it, named after it, unless dir and name say otherwise (dir is made if needed)
        sub = joinpath(dir, "out", "geo")
        @test create_geofile(csv, DomainInfo(dimension = 2); dir = sub) == joinpath(sub, "sd7003s_2D.geo")
        @test create_geofile(csv, DomainInfo(dimension = 2); name = "wing") == joinpath(dir, "wing_2D.geo")
        @test read(joinpath(sub, "sd7003s_2D.geo"), String) == read(geo2, String)
        # points: in the current folder, named after the airfoil, or "airfoil" when it has none
        ap = AirfoilPoints(read_airfoil(csv)...)
        cd(dir) do
            @test create_geofile(ap, DomainInfo(dimension = 2)) == joinpath(pwd(), "airfoil_2D.geo")
            @test create_geofile(AirfoilPoints(ap.xu, ap.yu, ap.xl, ap.yl; name = "sd"), DomainInfo(dimension = 2)) ==
                  joinpath(pwd(), "sd_2D.geo")
        end
        @test isfile(joinpath(dir, "airfoil_2D.geo")) && isfile(joinpath(dir, "sd_2D.geo"))
        @test create_geofile(ap, divs, hyb, bl; dir = sub, name = "sd7003s") == joinpath(sub, "sd7003s_2D_hybrid.geo")
        @test_throws ArgumentError create_geofile(ap, DomainInfo(dimension = 2); dir, name = "")
        @test_throws ArgumentError create_geofile(joinpath(dir, "sd7003s.dat"), DomainInfo(dimension = 2))   # CSV files only
    end
end
