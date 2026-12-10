# Example 6: size the boundary layer from the Reynolds number.
#
# BoundaryLayer(Re, H) puts the first cell at y⁺ ≈ 1 (first_cell_height(Re) = √74 Re^(-13/14) chords) and finds a
# growth ratio G (1.1 to 1.2) and a number of cells that fill a band H thick, with at least 25 cells inside the
# boundary-layer thickness δ99 (bl_height). When no G fits, the first height is lowered by 10 % at a time.
#
#   julia --project=examples examples/06_boundary_layer_sizing.jl

using AirfoilGmsh
using Printf

out = mkpath(joinpath(@__DIR__, "output"))

H = 0.25   # band thickness, chords: the refinement band of the structured mesh must clear the airfoil
@printf("%8s %10s %10s %6s %8s %8s\n", "Re", "y+=1 h0", "h0 used", "G", "N_levels", "δ99")
for Re in (5e4, 2e5, 1e6, 5e6)
    bl = BoundaryLayer(Re, H)
    @printf("%8.0e %10.2e %10.2e %6.2f %8d %8.4f\n", Re, first_cell_height(Re), bl.h0, bl.G, bl.N_levels, bl_height(Re, 1.0))
end

# The Re = 2e5 band around a NACA 4412: its first cell, H (G - 1) / (G^(N - 1) - 1), is the h0 above.
bl = BoundaryLayer(2e5, H)
csv = write_airfoil_csv(joinpath(out, "naca4412.csv"), naca4("4412")...)
_, geo = create_geofile(csv, DomainMeshDivisions(), DomainInfo(dimension = 2), bl)
println(bl)
println("meshed ", basename(create_msh(geo)))
