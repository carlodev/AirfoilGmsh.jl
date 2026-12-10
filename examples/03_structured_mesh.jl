# Example 3: the structured C-mesh. Node counts and growth, the refinement band, curved or straight inlet, blunt
# trailing edge, and the 3D mesh, extruded over the span and periodic in z.
#
#   julia --project=examples examples/03_structured_mesh.jl

using AirfoilGmsh
using Gridap, GridapGmsh

out = mkpath(joinpath(@__DIR__, "output"))
data = joinpath(pkgdir(AirfoilGmsh), "data")
airfoil(name) = cp(joinpath(data, "$name.csv"), joinpath(out, "$name.csv"); force = true)   # the .geo goes next to it

# 1. Nodes on each family of curves: DomainDivision(n, progression). Only Vertical and Shear use their progression.
divs = DomainMeshDivisions(
    Inlet          = DomainDivision(40, 1.0),    # around the leading edge (x < 0.07): its spline, the band arc, the inlet
    Vertical       = DomainDivision(35, 1.12),   # from the refinement band out to the far field, growing outward
    Shear          = DomainDivision(50, 1.08),   # along the wake, from the trailing edge to the outlet
    Airfoil_Top    = DomainDivision(100, 1.0),   # upper surface, x = 0.07 to the trailing edge
    Airfoil_Bottom = DomainDivision(70, 1.0),    # lower surface
    Edge           = DomainDivision(9, 1.0),     # across a blunt trailing edge
    Nz             = DomainDivision(8, 1.0),     # element layers across the span (3D)
)

# 2. The refinement band around the airfoil and its wake: H_levels thick, N_levels nodes across, growing by G from
#    the wall, so the first cell is H_levels (G - 1) / (G^(N_levels - 1) - 1) high.
#    Its edge is straight from the arc around the leading edge to above the trailing edge, so H_levels must exceed the
#    height of the airfoil above its chord line: create_geofile checks it and suggests a value.
bl = BoundaryLayer(H_levels = 0.2, N_levels = 30, G = 1.12)

# 3. Curved inlet (default): a half circle of radius C around the leading edge, limits y = ±C, outlet x = L.
_, geo = create_geofile(airfoil("sd7003s"), divs, DomainInfo(dimension = 2, AoA = 4.0, C = 8.0, L = 10.0), bl)
println(basename(create_msh(geo)), ": ", element_counts(joinpath(out, "sd7003s_2D.msh")))

# 4. Straight inlet: the rectangle [-C, L] × [-C, C], or [x, L] × [-y, y] with the top inlet corner (x, y).
#    NACA6422.csv has a blunt trailing edge: one more block behind its base, with Edge nodes across.
info = DomainInfo(dimension = 2, elements = :tri, inlet_shape = :straight, inlet_corner = (-3.0, 2.0))
_, geo = create_geofile(airfoil("NACA6422"), divs, info, BoundaryLayer(H_levels = 0.3, N_levels = 30, G = 1.12))   # thick, cambered: a thicker band
println(basename(create_msh(geo)), ": ", element_counts(joinpath(out, "NACA6422_2D.msh")))

# 5. 3D: the 2D mesh extruded over the span Hz (in chords) in Nz layers, hexahedra (or tetrahedra), periodic in z.
#    The faces z = 0 and z = Hz are the groups zm and zp.
info3 = DomainInfo(dimension = 3, AoA = 6.0, Hz = 0.2, elements = :hex)
_, geo3 = create_geofile(airfoil("E387"), divs, info3, bl)
msh3 = create_msh(geo3)
model = GmshDiscreteModel(msh3)
println(basename(msh3), ": ", element_counts(msh3), ", tags ", get_face_labeling(model).tag_to_name)
Γ = BoundaryTriangulation(model, tags = "airfoil")
println("airfoil area: ", round(sum(∫(1)Measure(Γ, 2)), digits = 4), " = perimeter × span")

# 6. The .geo is parametric: change the band, the node counts or the domain when meshing.
fine = create_msh(geo3; params = Dict("N_airfoil_top" => 160, "Nz" => 16, "P_refinement" => 1.1),
                  output = joinpath(out, "E387_3D_fine.msh"))
println(basename(fine), ": ", element_counts(fine))
