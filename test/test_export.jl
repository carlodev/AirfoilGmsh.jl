# Exporting to other solvers: one entity per physical group, and CGNS boundaries named after the groups

using HDF5
using AirfoilGmsh: gmsh, with_gmsh, group_physical_entities, name_cgns_boundaries!

"The physical groups of a mesh file: (dimension, name) => (entities, elements)."
function group_summary(msh)
    with_gmsh() do
        gmsh.open(msh)
        Dict((d, gmsh.model.getPhysicalName(d, t)) =>
                 (length(gmsh.model.getEntitiesForPhysicalGroup(d, t)),
                  sum(sum(length, gmsh.model.mesh.getElements(d, e)[2]; init = 0) for e in gmsh.model.getEntitiesForPhysicalGroup(d, t)))
             for (d, t) in gmsh.model.getPhysicalGroups())
    end
end

"The nodes of a CGNS file with the label `l` under the HDF5 group `g`."
cgns_children(g, l) = sort([k for k in keys(g) if g[k] isa HDF5.Group && haskey(attributes(g[k]), "label") &&
                            read(attributes(g[k])["label"]) == l])
cgns_chars(g) = String(UInt8.(read(g[" data"])))

const EXPORT_DIVS = DomainMeshDivisions(inlet = DomainDivision(10, 1.0), vertical = DomainDivision(8, 1.2),
                                        shear = DomainDivision(8, 1.2), airfoil_top = DomainDivision(15, 1.0),
                                        airfoil_bottom = DomainDivision(15, 1.0), nz = DomainDivision(1, 1.0))
const EXPORT_BL = BoundaryLayer(H_levels = 0.35, N_levels = 6, G = 1.2)

mktempdir() do dir
    csv = copy_airfoil("sd7003s", dir)

    @testset "one entity per physical group" begin
        # (dimension, cells, the far field, the sides of the airfoil)
        for (d, cells, far, sides) in ((2, :quad, ["inlet", "outlet", "limits"], ["airfoil_top", "airfoil_bottom"]),
                                       (3, :hex, ["inlet", "outlet", "limits", "zm", "zp"], ["airfoil_top", "airfoil_bottom"]))
            geo = create_geofile(csv, EXPORT_DIVS, DomainInfo(dimension = d, elements = cells, Hz = 0.01), EXPORT_BL)
            msh = create_msh(geo)
            before = group_summary(msh)
            # the airfoil as its sides (the default, when the mesh has them) or whole: each boundary element in one group
            for side_groups in (true, false)
                grouped = joinpath(dir, "grouped_$(d)D_$side_groups.msh")
                labels = group_physical_entities(msh, grouped; side_groups)
                airfoil = side_groups && !isempty(sides) ? sides : ["airfoil"]
                letter = d == 3 ? "S" : "L"
                id(n) = findfirst(==(n), AirfoilGmsh.BOUNDARY_GROUPS)
                @test labels == [sort(["$(letter)_$(id(n))" => n for n in [far; airfoil]]; by = p -> id(p[2]));
                                 "$(d == 3 ? "V" : "S")_100" => "fluid"]
                after = group_summary(grouped)
                # those groups of the cells and of the boundary are kept, each one entity with all its elements; the
                # lower ones (curves and points in 3D) are left out
                @test Set(keys(after)) == Set(k for k in keys(before) if k[1] >= d - 1 && (k[1] == d || k[2] in [far; airfoil]))
                @test all(after[k] == (1, before[k][2]) for k in keys(after))
                @test element_counts(grouped) == element_counts(msh)
                # the boundary elements, once each
                @test sum(after[k][2] for k in keys(after) if k[1] == d - 1) ==
                      sum(before[(d - 1, n)][2] for n in ["airfoil"; far])
            end
        end
    end

    @testset "CGNS boundaries named after the groups" begin
        # a CGNS file the official Gmsh 4.15 wrote from a 2D mesh with one entity per group (see export_cgns)
        cgns = cp(joinpath(@__DIR__, "data", "naca0012_2D_gmsh.cgns"), joinpath(dir, "naca0012_2D.cgns"); force = true)
        @test name_cgns_boundaries!(cgns) == cgns
        h5open(cgns, "r") do f
            base = f[only(cgns_children(f, "CGNSBase_t"))]
            @test cgns_children(base, "Family_t") == ["airfoil", "fluid", "inlet", "limits", "outlet"]
            @test all(isempty(cgns_children(base[k], "FamilyName_t")) for k in cgns_children(base, "Family_t"))
            zone = base[only(cgns_children(base, "Zone_t"))]
            bcs = zone["ZoneBC"]
            @test cgns_children(bcs, "BC_t") == ["airfoil", "inlet", "limits", "outlet"]   # none on the cells
            @test all(cgns_chars(bcs[k]["FamilyName"]) == k for k in cgns_children(bcs, "BC_t"))
            @test all(read(attributes(bcs[k])["name"]) == k for k in cgns_children(bcs, "BC_t"))
            @test cgns_children(zone, "Elements_t") == ["airfoil", "fluid", "inlet", "limits", "outlet"]
        end
        @test_throws ArgumentError name_cgns_boundaries!(joinpath(dir, "no_such_file.cgns"))
    end

    @testset "export_cgns" begin
        geo = create_geofile(csv, EXPORT_DIVS, DomainInfo(dimension = 3, elements = :hex, Hz = 0.01), EXPORT_BL)
        msh = create_msh(geo)
        @test_throws ArgumentError export_cgns(msh; gmsh_exe = "no_such_gmsh_executable")
        @test_throws ArgumentError export_cgns(joinpath(dir, "missing.msh"))
        # the CGNS file is written by a Gmsh executable built with CGNS: ENV["AIRFOILGMSH_GMSH"] (then it must work), or
        # a gmsh on the PATH, if it has CGNS. CI has neither, so there the test is skipped.
        exe = get(ENV, "AIRFOILGMSH_GMSH", "")
        if isempty(exe) && Sys.which("gmsh") !== nothing
            exe = try
                AirfoilGmsh.cgns_gmsh("gmsh")
            catch e
                e isa ArgumentError || rethrow()
                ""
            end
        end
        if isempty(exe)
            @test_skip "export_cgns needs a Gmsh executable with CGNS (ENV[\"AIRFOILGMSH_GMSH\"], or gmsh on the PATH)"
        else
            "The boundary conditions of a CGNS file."
            bcs(file) = h5open(file, "r") do f
                base = f[only(cgns_children(f, "CGNSBase_t"))]
                cgns_children(base[only(cgns_children(base, "Zone_t"))]["ZoneBC"], "BC_t")
            end
            out = export_cgns(msh; gmsh_exe = exe, output = joinpath(dir, "export.cgns"))
            @test bcs(out) == ["airfoil_bottom", "airfoil_top", "inlet", "limits", "outlet", "zm", "zp"]
            # 2D: the airfoil as its sides, or whole
            msh2 = create_msh(create_geofile(csv, EXPORT_DIVS, DomainInfo(dimension = 2, elements = :quad), EXPORT_BL))
            @test bcs(export_cgns(msh2; gmsh_exe = exe, output = joinpath(dir, "sides.cgns"))) ==
                  ["airfoil_bottom", "airfoil_top", "inlet", "limits", "outlet"]
            @test bcs(export_cgns(msh2; gmsh_exe = exe, output = joinpath(dir, "whole.cgns"), side_groups = false)) ==
                  ["airfoil", "inlet", "limits", "outlet"]
        end
    end
end
