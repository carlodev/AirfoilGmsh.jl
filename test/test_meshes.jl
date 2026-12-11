# End to end: .geo -> Gmsh -> .msh -> Gridap, for the structured and the hybrid mesh in 2D and 3D. Every mesh must
# have one cell type, the physical groups Gridap needs, the right area (no hole, no overlap), no self-intersection,
# every boundary vertex in exactly one of the far-field groups and airfoil, the sides of the airfoil splitting
# airfoil at the leading edge, and in 3D be periodic in z.

using Gridap, GridapGmsh
using Gridap.Geometry: get_grid_topology, get_isboundary_face, get_face_mask, get_vertex_coordinates
using AirfoilGmsh: gmsh, with_gmsh, GeoAirfoil
using AirfoilTools: AirfoilTools, CSTDesign, leading_edge

include("mesh_checks.jl")

const BOUNDARY = ["airfoil", "inlet", "outlet", "limits"]

# Coarse node counts and sizes, so that the tests run fast
const DIVS = DomainMeshDivisions(inlet = DomainDivision(20, 1.0), vertical = DomainDivision(15, 1.15),
                                 shear = DomainDivision(15, 1.1), airfoil_top = DomainDivision(40, 1.0),
                                 airfoil_bottom = DomainDivision(30, 1.0), edge = DomainDivision(5, 1.0),
                                 nz = DomainDivision(3, 1.0))
const BL_STRUCTURED = BoundaryLayer(H_levels = 0.3, N_levels = 10, G = 1.1)   # clears the thick, cambered NACA 6422
const BL_HYBRID = BoundaryLayer(H_levels = 0.02, N_levels = 10, G = 1.15)
const SIZES = HybridSizes(farfield = 1.0, wake = 0.1, wake_width = 0.2)
const SIZES_UPSTREAM = HybridSizes(farfield = 1.0, wake = 0.1, wake_width = 0.2, upstream = 0.1, upstream_length = 6.0)

"Area and perimeter of the airfoil polygon (its spline differs by O(h²))."
function airfoil_polygon(csv, chord = 1.0)
    P = GeoAirfoil(csv, chord).P
    n = size(P, 1)
    area = abs(sum(P[i, 1] * P[mod1(i + 1, n), 2] - P[mod1(i + 1, n), 1] * P[i, 2] for i in 1:n)) / 2
    perimeter = sum(hypot(P[mod1(i + 1, n), 1] - P[i, 1], P[mod1(i + 1, n), 2] - P[i, 2]) for i in 1:n)
    return area, perimeter
end

"Area of the far field of `info`: a half disc and a rectangle (curved inlet), or a rectangle."
function far_field_area(info::DomainInfo)
    if info.inlet_shape == :curved
        return π * info.C^2 / 2 + 2info.C * info.L
    end
    x, y = info.inlet_corner === nothing ? (-info.C, info.C) : info.inlet_corner
    return (info.L - x) * 2y
end

"Number of nodes in a .msh file."
mesh_nodes(msh) = with_gmsh(() -> (gmsh.open(msh); length(gmsh.model.mesh.getNodes()[1])))

"Number of inverted cells in a .msh file: cells whose signed inverse condition number is not positive."
function inverted_cells(msh)
    with_gmsh() do
        gmsh.open(msh)
        _, tags, _ = gmsh.model.mesh.getElements(gmsh.model.getDimension())
        count(<=(0), gmsh.model.mesh.getElementQualities(reduce(vcat, tags), "minSICN"))
    end
end

"""
    check_sides(model, csv, info)

The sides of the airfoil in the Gridap model: `airfoil_top`, `airfoil_bottom` and, for a blunt trailing edge,
`airfoil_base` split `airfoil` (each of its faces is in exactly one of them, and they hold no other face), the
leading edge of AirfoilTools is in `airfoil_top` and `airfoil_bottom` (in 3D, every vertex along it), each corner of
a blunt base is in its side and in the base, and each side is as long as the polyline of AirfoilTools on that side
(times the span in 3D), within 0.5 %.
"""
function check_sides(model, csv, info)
    D = info.dimension
    ap = AirfoilPoints(read_airfoil(csv)...)
    sharp = AirfoilTools.is_sharp(ap)
    labels = get_face_labeling(model)
    sides = sharp ? ["airfoil_top", "airfoil_bottom"] : ["airfoil_top", "airfoil_bottom", "airfoil_base"]
    @test issubset(sides, labels.tag_to_name) && ("airfoil_base" in labels.tag_to_name) == !sharp
    mask(tag, d) = get_face_mask(labels, [tag], d)
    @test sum(Int.(mask(t, D - 1)) for t in sides) == Int.(mask("airfoil", D - 1))

    # vertices at a point (x, y) of the airfoil, turned by AoA (all along the span in 3D)
    xy = get_vertex_coordinates(get_grid_topology(model))
    function vertices_at((x, y))
        p = (x * cosd(info.AoA) + y * sind(info.AoA), -x * sind(info.AoA) + y * cosd(info.AoA))
        found = findall(v -> hypot(v[1] - p[1], v[2] - p[2]) < 1e-8, xy)
        @test length(found) == (D == 2 ? 1 : DIVS.nz.numdiv)
        return found
    end
    top0, bottom0 = mask("airfoil_top", 0), mask("airfoil_bottom", 0)
    le = vertices_at(leading_edge(ap))
    @test all(top0[le]) && all(bottom0[le])
    if !sharp
        base0 = mask("airfoil_base", 0)
        upper, lower = vertices_at((ap.xu[end], ap.yu[end])), vertices_at((ap.xl[end], ap.yl[end]))
        @test all(top0[upper]) && all(base0[upper]) && !any(bottom0[upper])
        @test all(bottom0[lower]) && all(base0[lower]) && !any(top0[lower])
    end

    polyline(x, y) = sum(hypot.(diff(x), diff(y)))
    lengths = Dict("airfoil_top" => polyline(ap.xu, ap.yu), "airfoil_bottom" => polyline(ap.xl, ap.yl),
                   "airfoil_base" => hypot(ap.xu[end] - ap.xl[end], ap.yu[end] - ap.yl[end]))
    span = D == 3 ? info.Hz * info.chord : 1.0
    for t in sides
        @test sum(∫(1)Measure(BoundaryTriangulation(model, tags = t), 2)) ≈ lengths[t] * span rtol = 5e-3
    end
end

"""
Mesh the airfoil `name` with the options `args` and check the mesh in Gridap; `cell` is the one expected cell type.
Returns the .msh file and its cell count.
"""
function check_mesh(dir, name, cell, args...; label = "")
    csv = copy_airfoil(name, dir)
    info = args[2]
    d = info.dimension
    geo = create_geofile(csv, args...)
    msh = create_msh(geo)
    counts = element_counts(msh)
    @test collect(keys(counts)) == [cell]   # one cell type, as GridapGmsh needs
    @test inverted_cells(msh) == 0
    @test isempty(mesh_defects(msh))        # no element overlaps another (in 3D: in the plane z = 0)

    model = GmshDiscreteModel(msh)
    names = get_face_labeling(model).tag_to_name
    @test issubset(d == 2 ? [BOUNDARY; "fluid"] : [BOUNDARY; "zm"; "zp"; "fluid"], names)

    area, perimeter = airfoil_polygon(csv)
    span = d == 3 ? info.Hz * info.chord : 1.0
    Ω = Triangulation(model)
    @test sum(∫(1)Measure(Ω, 2)) ≈ (far_field_area(info) - area) * span rtol = 5e-3
    Γ = BoundaryTriangulation(model, tags = "airfoil")
    @test sum(∫(1)Measure(Γ, 2)) ≈ perimeter * span rtol = 5e-3
    check_sides(model, csv, info)

    if d == 2
        # every boundary vertex is in exactly one of the groups: the Dirichlet DOFs of the groups, together and one by
        # one, are the boundary vertices
        reffe = ReferenceFE(lagrangian, Float64, 1)
        nb = count(get_isboundary_face(get_grid_topology(model), 0))
        @test num_dirichlet_dofs(TestFESpace(model, reffe; dirichlet_tags = BOUNDARY)) == nb
        @test sum(num_dirichlet_dofs(TestFESpace(model, reffe; dirichlet_tags = [t])) for t in BOUNDARY) == nb
    else
        # periodic in z: the z = Hz layer of nodes is glued to the z = 0 one
        nz = DIVS.nz.numdiv
        @test num_vertices(model) == mesh_nodes(msh) * nz ÷ (nz + 1)
    end
    @info "mesh $label" counts
    return msh, counts[cell]
end

mktempdir() do dir
    @testset "self-intersection check" begin
        # mesh_defects finds overlapping and folded elements: a square, two squares that overlap, a folded square
        function square_mesh(file; second = false, fold = false)
            with_gmsh() do
                gmsh.model.occ.addRectangle(0, 0, 0, 1, 1)
                second && gmsh.model.occ.addRectangle(0.5, 0.5, 0, 1, 1)
                gmsh.model.occ.synchronize()
                gmsh.option.setNumber("Mesh.MeshSizeMax", 0.2)
                gmsh.model.mesh.generate(2)
                if fold   # move a node of the inside across its neighbours
                    tags, _, _ = gmsh.model.mesh.getNodes(2, 1)
                    gmsh.model.mesh.setNode(tags[1], [1.7, 0.5, 0.0], Float64[])
                end
                gmsh.write(file)
            end
            return file
        end
        @test isempty(mesh_defects(square_mesh(joinpath(dir, "square.msh"))))
        overlap = mesh_defects(square_mesh(joinpath(dir, "overlap.msh"); second = true))
        @test any(occursin("cross", d) for d in overlap) && any(occursin("counterclockwise", d) for d in overlap)
        @test !isempty(mesh_defects(square_mesh(joinpath(dir, "fold.msh"); fold = true)))
    end

    @testset "structured" begin
        info2 = DomainInfo(dimension = 2, elements = :quad)
        _, nquad = check_mesh(dir, "sd7003s", "Quadrilateral", DIVS, info2, BL_STRUCTURED; label = "structured 2D quad")
        check_mesh(dir, "NACA6422", "Triangle", DIVS,
                   DomainInfo(dimension = 2, elements = :tri, AoA = 5.0, inlet_shape = :straight, inlet_corner = (-4.0, 3.0)),
                   BL_STRUCTURED; label = "structured 2D tri, blunt, straight inlet")
        # the 3D mesh is the 2D one extruded in nz layers
        _, nhex = check_mesh(dir, "sd7003s", "Hexahedron", DIVS, DomainInfo(dimension = 3, elements = :hex), BL_STRUCTURED;
                             label = "structured 3D hex")
        @test nhex == nquad * DIVS.nz.numdiv
        check_mesh(dir, "E387", "Tetrahedron", DIVS, DomainInfo(dimension = 3, elements = :tetra, inlet_shape = :straight),
                   BL_STRUCTURED; label = "structured 3D tetra, straight inlet")
        # the sides in 3D with a blunt base, turned by the angle of attack
        check_mesh(dir, "NACA6422", "Hexahedron", DIVS, DomainInfo(dimension = 3, elements = :hex, AoA = 8.0), BL_STRUCTURED;
                   label = "structured 3D hex, blunt, AoA 8")
    end

    @testset "structured, chord 2" begin
        # the band edge is H_levels above and below the trailing edge, and the wake follows the chord line, for any chord
        x, y = naca4("0012"; n = 60)
        csv = write_airfoil_csv(joinpath(dir, "chord2.csv"), 2 .* x, 2 .* y)
        H = 0.6
        geo = create_geofile(csv, DIVS, DomainInfo(dimension = 2, chord = 2.0, AoA = 8.0, C = 12.0, L = 12.0),
                                BoundaryLayer(H_levels = H, N_levels = 10, G = 1.1))
        points = with_gmsh() do
            gmsh.open(geo)
            [gmsh.model.getValue(0, t, Float64[]) for (_, t) in gmsh.model.getEntities(0)]
        end
        at(px, py) = any(p -> isapprox(p[1], px; atol = 1e-9) && isapprox(p[2], py; atol = 1e-9), points)
        @test at(2cosd(8), -2sind(8) + H) && at(2cosd(8), -2sind(8) - H)
        @test at(12.0, -12sind(8) + H) && at(12.0, -12sind(8) - H)   # at the outlet x = L, on the chord line scaled by L/chord
        msh = create_msh(geo)
        @test inverted_cells(msh) == 0
        @test isempty(mesh_defects(msh))
        area, _ = airfoil_polygon(csv, 2.0)
        @test sum(∫(1)Measure(Triangulation(GmshDiscreteModel(msh)), 2)) ≈ π * 12^2 / 2 + 2 * 12 * 12 - area rtol = 5e-3
    end

    @testset "hybrid" begin
        check_mesh(dir, "sd7003s", "Triangle", DIVS, DomainInfo(dimension = 2, elements = :tri, hybrid = true), BL_HYBRID, SIZES;
                   label = "hybrid 2D tri, field")
        check_mesh(dir, "sd7003s", "Triangle", DIVS, DomainInfo(dimension = 2, elements = :tri, hybrid = true), BL_HYBRID,
                   SIZES_UPSTREAM; label = "hybrid 2D tri, field, upstream box")
        check_mesh(dir, "NACA6422", "Triangle", DIVS, DomainInfo(dimension = 2, elements = :tri, hybrid = true, AoA = 6.0), BL_HYBRID,
                   SIZES; label = "hybrid 2D tri, field, blunt")
        # the structured band gives all quadrilaterals, blunt trailing edge and fused upstream strip included
        check_mesh(dir, "sd7003s", "Quadrilateral", DIVS, DomainInfo(dimension = 2, elements = :quad, hybrid = true, bl_mesh = :structured),
                   BL_HYBRID, SIZES; label = "hybrid 2D quad, band")
        check_mesh(dir, "NACA6422", "Quadrilateral", DIVS,
                   DomainInfo(dimension = 2, elements = :quad, hybrid = true, bl_mesh = :structured, upstream_mesh = :structured),
                   BL_HYBRID, SIZES_UPSTREAM; label = "hybrid 2D quad, band, blunt, upstream strip")
        check_mesh(dir, "sd7003s", "Quadrilateral", DIVS,
                   DomainInfo(dimension = 2, elements = :quad, hybrid = true, bl_mesh = :structured, upstream_mesh = :structured,
                              inlet_shape = :straight, inlet_corner = (-3.0, 2.0), AoA = 4.0),
                   BL_HYBRID, HybridSizes(farfield = 0.5, wake = 0.1, wake_width = 0.2, upstream = 0.1, upstream_length = 3.0);
                   label = "hybrid 2D quad, band, upstream strip, straight inlet")
        check_mesh(dir, "E387", "Hexahedron", DIVS,
                   DomainInfo(dimension = 3, elements = :hex, hybrid = true, bl_mesh = :structured, inlet_shape = :straight),
                   BL_HYBRID, SIZES; label = "hybrid 3D hex, band")
        check_mesh(dir, "sd7003s", "Tetrahedron", DIVS, DomainInfo(dimension = 3, elements = :tetra, hybrid = true), BL_HYBRID, SIZES;
                   label = "hybrid 3D tetra, field")
    end

    @testset "parameters of the .geo" begin
        csv = copy_airfoil("sd7003s", dir)
        geo = create_geofile(csv, DIVS, DomainInfo(dimension = 2), BL_STRUCTURED)
        base = element_counts(create_msh(geo))["Quadrilateral"]
        # the angle of attack: the trailing edge (1, 0) turns to (cos α, -sin α)
        msh = create_msh(geo; params = Dict("AoA" => 10.0), output = joinpath(dir, "aoa10.msh"))
        y_min = with_gmsh() do
            gmsh.open(msh)
            _, xyz = gmsh.model.mesh.getNodesForPhysicalGroup(1, 1)   # airfoil
            minimum(xyz[2:3:end])
        end
        @test y_min ≈ -sind(10) atol = 1e-8
        @test element_counts(msh)["Quadrilateral"] == base
        # node counts, with or without the Parameters/ prefix
        more = create_msh(geo; params = Dict("Parameters/N_airfoil_top" => 60), output = joinpath(dir, "fine.msh"))
        @test element_counts(more)["Quadrilateral"] > base
        @test_throws ArgumentError create_msh(geo; params = Dict("Not_a_parameter" => 1.0))
        @test_throws ArgumentError create_msh(joinpath(dir, "missing.geo"))
        @test_throws ArgumentError element_counts(joinpath(dir, "missing.msh"))
        # the parameters of one mesh do not leak into the next one
        @test element_counts(create_msh(geo; output = joinpath(dir, "again.msh")))["Quadrilateral"] == base
        # binary output, and a mesh of a lower dimension
        @test element_counts(create_msh(geo; binary = true, output = joinpath(dir, "bin.msh")))["Quadrilateral"] == base
        @test isempty(element_counts(create_msh(geo; dim = 1, output = joinpath(dir, "1d.msh")); dim = 2))
        # create_msh leaves an initialized Gmsh initialized
        gmsh.initialize()
        create_msh(geo; output = joinpath(dir, "init.msh"))
        @test gmsh.isInitialized() == 1
        gmsh.finalize()
    end

    @testset "from coordinates to mesh" begin
        # NACA 4-digit and CST airfoils written as CSV mesh like any other
        csv = write_airfoil_csv(joinpath(dir, "naca2412.csv"), naca4("2412"; n = 60)...)
        geo = create_geofile(csv, DIVS, DomainInfo(dimension = 2, AoA = 3.0), BL_STRUCTURED)
        @test haskey(element_counts(create_msh(geo)), "Quadrilateral")
        write_airfoil_csv(joinpath(dir, "blunt_CST.csv"),
                          CSTDesign([0.17, 0.20, 0.22, 0.18, 0.20, 0.15], [-0.17, -0.10, -0.12, -0.05], 200; dz = 0.004).ap)
        geo = create_geofile(joinpath(dir, "blunt_CST.csv"), DIVS,
                                DomainInfo(dimension = 2, elements = :quad, hybrid = true, bl_mesh = :structured), BL_HYBRID, SIZES)
        @test collect(keys(element_counts(create_msh(geo)))) == ["Quadrilateral"]
    end

    @testset "in memory, as from a CSV file" begin
        # the mesh of AirfoilPoints is the mesh of the same points read from a CSV file: the same .geo, the same nodes
        "The nodes and the elements of every dimension of a .msh file."
        function mesh_data(msh)
            with_gmsh() do
                gmsh.open(msh)
                _, xyz, _ = gmsh.model.mesh.getNodes()
                xyz, [gmsh.model.mesh.getElements(d)[3] for d in 0:2]
            end
        end
        ap = AirfoilPoints(naca4("0012"; n = 60)...)
        csv = write_airfoil_csv(joinpath(dir, "naca0012.csv"), ap)
        mem = joinpath(dir, "memory")
        for (info, args) in ((DomainInfo(dimension = 2, AoA = 4.0), (BL_STRUCTURED,)),
                             (DomainInfo(dimension = 2, elements = :quad, hybrid = true, bl_mesh = :structured), (BL_HYBRID, SIZES)))
            from_csv = create_geofile(csv, DIVS, info, args...)
            in_memory = create_geofile(ap, DIVS, info, args...; dir = mem, name = "naca0012")
            @test dirname(in_memory) == mem && basename(in_memory) == basename(from_csv)
            @test read(in_memory, String) == read(from_csv, String)
            # the structured mesh is deterministic (an unstructured one need not be, from run to run)
            info.hybrid || @test mesh_data(create_msh(in_memory)) == mesh_data(create_msh(from_csv))
        end
        # a design is meshed from its points
        d = CSTDesign([0.17, 0.20, 0.22, 0.18, 0.20, 0.15], [-0.17, -0.10, -0.12, -0.05], 200; dz = 0.004)
        info = DomainInfo(dimension = 2, elements = :quad, hybrid = true, bl_mesh = :structured)
        @test read(create_geofile(d, DIVS, info, BL_HYBRID, SIZES; dir = mem, name = "cst"), String) ==
              read(create_geofile(AirfoilTools.airfoil_points(d), DIVS, info, BL_HYBRID, SIZES; dir = mem, name = "cst"), String)
    end

    @testset "VMSAdjoint's structured mesh" begin
        # the options of the README that give VMSAdjoint's own C-mesh: 11220 quadrilaterals, 11429 nodes
        divs = DomainMeshDivisions(inlet = DomainDivision(25, 1.0), vertical = DomainDivision(20, 1.15),
                                   shear = DomainDivision(25, 1.1),
                                   airfoil_top = DomainDivision(60, 1.0), airfoil_bottom = DomainDivision(35, 1.0))
        info = DomainInfo(dimension = 2, C = 8.0, L = 8.0, AoA = 4.0, elements = :quad)
        geo = create_geofile(AirfoilPoints(naca4("0012")...), divs, info, BoundaryLayer(H_levels = 0.35, N_levels = 50, G = 1.15);
                             dir = joinpath(dir, "vmsadjoint"), name = "n0012")
        msh = create_msh(geo)
        @test element_counts(msh) == Dict("Quadrilateral" => 11220)
        @test with_gmsh(() -> (gmsh.open(msh); length(gmsh.model.mesh.getNodes()[1]))) == 11429
    end
end
