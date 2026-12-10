# The two sample meshes of this folder, kept coarse so that they stay small:
#   naca0012_2D.geo/.msh         structured C-mesh, quadrilaterals, NACA 0012 at 4°
#   sd7003s_2D_hybrid.geo/.msh   hybrid, structured band and upstream strip, all quadrilaterals, SD7003 at 4°
#
#   julia --project=examples examples/meshes/make_samples.jl

using AirfoilGmsh

dir = @__DIR__

csv = write_airfoil_csv(joinpath(dir, "naca0012.csv"), naca4("0012")...)
divs = DomainMeshDivisions(Inlet = DomainDivision(24, 1.0), Vertical = DomainDivision(20, 1.18), Shear = DomainDivision(30, 1.1),
                           Airfoil_Top = DomainDivision(40, 1.0), Airfoil_Bottom = DomainDivision(40, 1.0))
_, geo = create_geofile(csv, divs, DomainInfo(dimension = 2, AoA = 4.0), BoundaryLayer(H_levels = 0.1, N_levels = 18, G = 1.15))
println(create_msh(geo), " ", element_counts(joinpath(dir, "naca0012_2D.msh")))

csv = cp(joinpath(pkgdir(AirfoilGmsh), "data", "sd7003s.csv"), joinpath(dir, "sd7003s.csv"); force = true)
divs = DomainMeshDivisions(Airfoil_Top = DomainDivision(60, 1.0), Airfoil_Bottom = DomainDivision(40, 1.0))
info = DomainInfo(dimension = 2, AoA = 4.0, elements = :quad, hybrid = true, bl_mesh = :structured,
                  upstream_mesh = :structured, inlet_shape = :straight, inlet_corner = (-3.0, 2.0))
sizes = HybridSizes(farfield = 0.8, wake = 0.08, wake_width = 0.15, upstream = 0.08, upstream_length = 3.0)
_, geo = create_geofile(csv, divs, info, BoundaryLayer(H_levels = 0.02, N_levels = 10, G = 1.2), sizes)
println(create_msh(geo), " ", element_counts(joinpath(dir, "sd7003s_2D_hybrid.msh")))

rm.(joinpath.(dir, ["naca0012.csv", "sd7003s.csv"]))   # the .geo files do not need them
