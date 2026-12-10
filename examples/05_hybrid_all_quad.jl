# Example 5: all-quadrilateral hybrid meshes. The boundary layer is a structured band around the airfoil, continued
# by a short structured wake strip; the upstream box can be a structured strip from the inlet, fused with the band at
# the leading edge (C-mesh style). The rest is unstructured, recombined into quadrilaterals: no triangle is left, so
# GridapGmsh reads it, in 2D (quadrilaterals) and 3D (hexahedra), sharp or blunt trailing edge.
#
#   julia --project=examples examples/05_hybrid_all_quad.jl

using AirfoilGmsh
using Gridap, GridapGmsh

out = mkpath(joinpath(@__DIR__, "output"))
airfoil(name) = cp(joinpath(pkgdir(AirfoilGmsh), "data", "$name.csv"), joinpath(out, "$name.csv"); force = true)

bl = BoundaryLayer(H_levels = 0.02, N_levels = 15, G = 1.15)
divs = DomainMeshDivisions(Airfoil_Top = DomainDivision(120, 1.0), Airfoil_Bottom = DomainDivision(80, 1.0),
                           Edge = DomainDivision(7, 1.0), Nz = DomainDivision(4, 1.0))

# 1. bl_mesh = :structured: the band, H_levels thick, and a wake strip strip_length chords long that widens to square
#    cells at its end, where the unstructured mesh takes over. On the leading edge the spacing follows the curvature
#    (curv_turn_deg), from the nose to the airfoil spacing.
sizes = HybridSizes(farfield = 0.5, wake = 0.04, wake_width = 0.15, strip_length = 0.5, curv_turn_deg = 5.0)
info = DomainInfo(dimension = 2, AoA = 4.0, elements = :quad, hybrid = true, bl_mesh = :structured)
_, geo = create_geofile(airfoil("sd7003s"), divs, info, bl, sizes)
msh = create_msh(geo)
println(basename(msh), ": ", element_counts(msh))                     # only quadrilaterals

# 2. A blunt trailing edge: one more block of the wake strip behind the base.
_, geo = create_geofile(airfoil("NACA6422"), divs, info, bl, sizes)
println(basename(create_msh(geo)), ": ", element_counts(joinpath(out, "NACA6422_2D_hybrid.msh")))

# 3. upstream_mesh = :structured: the upstream box is a structured strip y = y_LE ± upstream_width from the inlet to
#    upstream_gap chords ahead of the leading edge, with cells upstream long. A structured block joins it to the band
#    around the leading edge, so the mesh is structured from the inlet to the airfoil. The box must reach the inlet:
#    upstream_length at least the distance from the leading edge to it (3 for the corner (-3, 2)).
sizes_up = HybridSizes(sizes; upstream = 0.04, upstream_length = 3.0, upstream_width = 0.3, upstream_gap = 0.5)
info_up = DomainInfo(info; upstream_mesh = :structured, inlet_shape = :straight, inlet_corner = (-3.0, 2.0))
_, geo_up = create_geofile(airfoil("sd7003s"), divs, info_up, bl, sizes_up)
msh_up = create_msh(geo_up; output = joinpath(out, "sd7003s_2D_hybrid_upstream.msh"))
println(basename(msh_up), ": ", element_counts(msh_up))

# 4. 3D: hexahedra, periodic in z.
info3 = DomainInfo(info_up; dimension = 3, Hz = 0.2, elements = :hex)
_, geo3 = create_geofile(airfoil("sd7003s"), divs, info3, bl, sizes_up)
msh3 = create_msh(geo3)
model = GmshDiscreteModel(msh3)
println(basename(msh3), ": ", element_counts(msh3), ", tags ", get_face_labeling(model).tag_to_name)
