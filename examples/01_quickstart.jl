# Example 1: quick start. A 2D structured C-mesh around a NACA 0012, loaded in Gridap.
#
#   airfoil points (.csv) → create_geofile → .geo → create_msh → .msh → Gridap
#
# Run from the repository folder:
#   julia --project=examples -e 'using Pkg; Pkg.instantiate()'   # once
#   julia --project=examples examples/01_quickstart.jl

using AirfoilGmsh
using Gridap, GridapGmsh

out = mkpath(joinpath(@__DIR__, "output"))   # every file is written here

# 1. Airfoil coordinates. create_geofile reads a CSV file with the columns x, y, z, in Selig order: from the trailing
#    edge over the upper surface to the leading edge and back along the lower surface. naca4 makes one.
csv = write_airfoil_csv(joinpath(out, "naca0012.csv"), naca4("0012")...)

# 2. The Gmsh geometry, written next to the CSV. Anything not passed keeps its default (see the README).
#    Gridap exports QUAD, TRI, HEX and TETRA too: with both packages loaded use the symbols :quad, :tri, :hex, :tetra
#    (or AirfoilGmsh.QUAD()).
info = DomainInfo(dimension = 2, AoA = 4.0, elements = :quad)
divs = DomainMeshDivisions(Airfoil_Top = DomainDivision(120, 1.0), Airfoil_Bottom = DomainDivision(120, 1.0))
_, geo = create_geofile(csv, divs, info, BoundaryLayer())            # -> output/naca0012_2D.geo

# 3. Mesh it with the Gmsh library that comes with the package.
msh = create_msh(geo)                                                # -> output/naca0012_2D.msh
println("cells: ", element_counts(msh))                              # one cell type, as GridapGmsh needs

# 4. Load it in Gridap: the physical groups are the boundary tags.
model = GmshDiscreteModel(msh)
println("tags: ", get_face_labeling(model).tag_to_name)              # airfoil, inlet, outlet, limits, fluid

Ω = Triangulation(model)
Γ = BoundaryTriangulation(model, tags = "airfoil")
println("domain area:       ", round(sum(∫(1)Measure(Ω, 2)), digits = 3), "   (π 6²/2 + 12·6 - airfoil)")
println("airfoil perimeter: ", round(sum(∫(1)Measure(Γ, 2)), digits = 4), "   (NACA 0012: 2.039)")
writevtk(model, joinpath(out, "naca0012_2D"))                       # open the .vtu files in ParaView

# 5. The angle of attack, the node counts and the domain are parameters of the .geo: the same .geo meshes an
#    angle-of-attack sweep, without calling create_geofile again (they are under "Parameters" in the Gmsh GUI too).
for α in (0.0, 8.0, 12.0)
    m = create_msh(geo; params = Dict("AoA" => α), output = joinpath(out, "naca0012_AoA$(Int(α)).msh"))
    println("AoA = $(α)° -> ", basename(m))
end
