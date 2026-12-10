# Example 4: the hybrid mesh. A boundary layer grown by a Gmsh BoundaryLayer field inside an unstructured far field,
# refined in a box around the wake and in a box from the inlet to the leading edge; triangles in 2D, tetrahedra in 3D.
#
#   julia --project=examples examples/04_hybrid_mesh.jl

using AirfoilGmsh
using Gridap, GridapGmsh

out = mkpath(joinpath(@__DIR__, "output"))
csv = cp(joinpath(pkgdir(AirfoilGmsh), "data", "sd7003s.csv"), joinpath(out, "sd7003s.csv"); force = true)

# 1. The boundary layer: H_levels thick, N_levels nodes across, growing by G from the wall. In the hybrid mesh it is
#    the layer of stretched cells at the wall, a few percent of the chord thick.
bl = BoundaryLayer(H_levels = 0.02, N_levels = 15, G = 1.15)

# 2. The sizes of the unstructured mesh, in chords:
#    - farfield: away from the airfoil and the boxes (and on the far-field boundary)
#    - wake, wake_length, wake_width: the box behind the trailing edge
#    - upstream, upstream_length, upstream_width: the box ahead of the leading edge, for eddies entering at the inlet
#      (synthetic turbulence). upstream_length = 6 = C reaches the inlet, which then takes the upstream size there;
#      0 (the default) switches the box off.
#    - curv_turn_deg: on the leading-edge spline no element turns through more than this angle, so the nodes cluster
#      at the nose (0 switches it off: Inlet uniform nodes)
sizes = HybridSizes(farfield = 0.5, wake = 0.04, wake_length = 2.0, wake_width = 0.3,
                    upstream = 0.08, upstream_length = 6.0, upstream_width = 0.4, curv_turn_deg = 5.0)

# 3. Nodes on the airfoil, as in the structured mesh (Vertical and Shear are not used).
divs = DomainMeshDivisions(Airfoil_Top = DomainDivision(120, 1.0), Airfoil_Bottom = DomainDivision(80, 1.0),
                           Nz = DomainDivision(5, 1.0))

# 4. 2D, triangles. With quadrilaterals the boundary-layer field leaves a few triangles, which GridapGmsh cannot
#    read: use the structured band of example 5 for all-quad meshes.
info = DomainInfo(dimension = 2, AoA = 4.0, elements = :tri, hybrid = true)
_, geo = create_geofile(csv, divs, info, bl, sizes)              # -> output/sd7003s_2D_hybrid.geo
msh = create_msh(geo)
println(basename(msh), ": ", element_counts(msh))

# 5. The same with a straight inlet, the rectangle [-4, 6] × [-3, 3]: the box then reaches it at upstream_length = 4.
info_s = DomainInfo(dimension = 2, AoA = 4.0, elements = :tri, hybrid = true, inlet_shape = :straight, inlet_corner = (-4.0, 3.0))
_, geo_s = create_geofile(csv, divs, info_s, bl, HybridSizes(sizes; upstream_length = 4.0))
println(basename(create_msh(geo_s; output = joinpath(out, "sd7003s_2D_hybrid_straight.msh"))))

# 6. 3D: tetrahedra, periodic in z.
info3 = DomainInfo(dimension = 3, AoA = 4.0, Hz = 0.2, elements = :tetra, hybrid = true)
_, geo3 = create_geofile(csv, divs, info3, bl, sizes)            # -> output/sd7003s_3D_hybrid.geo
msh3 = create_msh(geo3)
model = GmshDiscreteModel(msh3)
println(basename(msh3), ": ", element_counts(msh3), ", tags ", get_face_labeling(model).tag_to_name)
