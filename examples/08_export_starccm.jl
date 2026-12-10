# Example 8: export meshes to Simcenter STAR-CCM+ as CGNS files, with one named boundary per physical group.
#
# The Gmsh library inside AirfoilGmsh is built without CGNS, so the CGNS file is written by a Gmsh executable that
# has it: download Gmsh from https://gmsh.info, unzip it, and give the path of gmsh(.exe) as the argument of this
# script or in ENV["AIRFOILGMSH_GMSH"]. HDF5 names the boundaries after the groups (airfoil, inlet, ...).
#
#   julia --project=examples examples/08_export_starccm.jl C:/path/to/gmsh.exe
#
# In STAR-CCM+: File > Import > Import Volume Mesh, and pick the .cgns file.

using AirfoilGmsh
using HDF5

out = mkpath(joinpath(@__DIR__, "output"))
gmsh_exe = isempty(ARGS) ? get(ENV, "AIRFOILGMSH_GMSH", "gmsh") : ARGS[1]
csv = write_airfoil_csv(joinpath(out, "naca4412.csv"), naca4("4412")...)

# 1. A 3D structured mesh: hexahedra over a span of 0.2 chords, in 8 layers. The boundaries are airfoil, inlet,
#    outlet, limits, and zm, zp at z = 0 and z = Hz (a periodic pair in STAR-CCM+, or symmetry planes).
divs = DomainMeshDivisions(Airfoil_Top = DomainDivision(120, 1.0), Airfoil_Bottom = DomainDivision(80, 1.0),
                           Nz = DomainDivision(8, 1.0))
info = DomainInfo(dimension = 3, AoA = 4.0, elements = :hex, Hz = 0.2)
_, geo = create_geofile(csv, divs, info, BoundaryLayer(H_levels = 0.2, N_levels = 40, G = 1.12))
cgns = export_cgns(create_msh(geo); gmsh_exe, output = joinpath(out, "naca4412_3D.cgns"))
println(basename(cgns))

# 2. A 2D case: STAR-CCM+ makes 2D meshes from a 3D mesh one cell thick (Convert to 2D), so extrude in one layer.
#    Here the all-quadrilateral hybrid mesh, with its structured boundary layer.
_, geo = create_geofile(csv, DomainMeshDivisions(divs; Nz = DomainDivision(1, 1.0)),
                        DomainInfo(info; Hz = 0.01, hybrid = true, bl_mesh = :structured),
                        BoundaryLayer(H_levels = 0.02, N_levels = 15, G = 1.15), HybridSizes(wake = 0.03, wake_width = 0.15))
msh = create_msh(geo; output = joinpath(out, "naca4412_one_layer.msh"))
println(basename(export_cgns(msh; gmsh_exe)), ": ", element_counts(msh))   # naca4412_one_layer.cgns
