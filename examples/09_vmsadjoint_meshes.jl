# Example 9: the two meshes VMSAdjoint built with its own Gmsh code, made with AirfoilGmsh options. VMSAdjoint meshes
# each design in memory, as here: create_geofile(points or design, ...; dir, name), then create_msh.
#
#   julia --project=examples examples/09_vmsadjoint_meshes.jl
#
# Compared with VMSAdjoint's own meshes (its NACA 0012, Gmsh 4.15.2, the default meshref = 1):
#
#   mesh                     AoA   VMSAdjoint                                  AirfoilGmsh
#   structured, QUAD          0    11220 quads, angles 35.0°–145.0°            11220 quads, angles 54.0°–126.1°
#   structured, QUAD          4    11220 quads, angles 30.7°–149.3°            11220 quads, angles 54.0°–126.1°
#   unstructured, TRI         0    40914–40936 triangles, angles 1.14°–131.4°  40158–40180 triangles, 1.20°–126.0°
#   unstructured, TRI         4    39936–39942 triangles, angles 1.14°–135.8°  40606 triangles, 1.20°–127.8°
#
# The ranges are two runs: Gmsh's unstructured meshes change a little from run to run. The mean quality
# (signed inverse condition number) of the triangles is 0.53–0.55 in both.

using AirfoilGmsh
using Gridap, GridapGmsh

out = mkpath(joinpath(@__DIR__, "output"))
meshref = 1.0      # VMSAdjoint's mesh refinement: 2 doubles the node counts (structured) or halves the sizes (unstructured)
AoA = 4.0

ap = AirfoilPoints(naca4("0012")...)   # or airfoil_points(design), or the design itself

# 1. The structured C-mesh: inlet radius and wake length 8 chords; a band 0.35 chords thick with 50 nodes across, growing
#    by 1.15 from the wall; 25 nodes around the leading edge, 60 on the upper and 35 on the lower surface; 20 nodes
#    from the band to the far field (growth 1.15) and 25 along the wake (growth 1.1). Only the 20 does not scale with
#    meshref.
n(k) = round(Int, k * meshref)
divs = DomainMeshDivisions(inlet = DomainDivision(n(25), 1.0), vertical = DomainDivision(20, 1.15),
                           shear = DomainDivision(n(25), 1.1),
                           airfoil_top = DomainDivision(n(60), 1.0), airfoil_bottom = DomainDivision(n(35), 1.0))
info = DomainInfo(dimension = 2, C = 8.0, L = 8.0, AoA = AoA, elements = :quad)
geo = create_geofile(ap, divs, info, BoundaryLayer(H_levels = 0.35, N_levels = n(50), G = 1.15);
                     dir = out, name = "vmsadjoint_structured")
msh = create_msh(geo)
println("structured:   ", element_counts(msh))       # 11220 quadrilaterals at meshref = 1

# 2. The unstructured triangle mesh: a boundary-layer field 0.02 chords thick, first cell 1.05e-4 (29 nodes, growth
#    1.12); size 0.005 along the airfoil, refined at the nose so that no edge turns by more than 5°; a wake box of size
#    0.03 from x = 0.9 to 3 (2 chords behind the trailing edge, 0.3 chords on each side of the wake line); 0.5 elsewhere.
#    The boundary layer does not scale with meshref.
h = 0.005 / meshref
surface_nodes(x, y) = (k = findall(≥(0.07), x); round(Int, sum(hypot.(diff(x[k]), diff(y[k]))) / h) + 1)
divs = DomainMeshDivisions(airfoil_top = DomainDivision(surface_nodes(ap.xu, ap.yu), 1.0),
                           airfoil_bottom = DomainDivision(surface_nodes(ap.xl, ap.yl), 1.0))   # 188 each at meshref = 1
info = DomainInfo(dimension = 2, C = 8.0, L = 8.0, AoA = AoA, elements = :tri, hybrid = true)
sizes = HybridSizes(farfield = 0.5 / meshref, wake = 0.03 / meshref, wake_length = 2.0, wake_width = 0.3,
                    curv_turn_deg = 5.0)
geo = create_geofile(ap, divs, info, BoundaryLayer(H_levels = 0.02, N_levels = 29, G = 1.12), sizes;
                     dir = out, name = "vmsadjoint_unstructured")
msh = create_msh(geo)
println("unstructured: ", element_counts(msh))       # about 40000 triangles at meshref = 1

# 3. Both carry the groups VMSAdjoint and SegregatedVMSSolver read: airfoil, and its sides airfoil_top and
#    airfoil_bottom (airfoil_base on a blunt trailing edge), inlet, outlet, limits, fluid.
model = GmshDiscreteModel(msh)
println("tags: ", join(get_face_labeling(model).tag_to_name, ", "))
