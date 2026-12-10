# Example 7: use the mesh in Gridap. Potential flow around an airfoil, with the physical groups as boundary tags.
#
#   Δφ = 0 in the fluid,   φ = x (free stream U = 1 along +x) on inlet, outlet and limits,   ∂φ/∂n = 0 on the airfoil
#
# The velocity is u = ∇φ and the pressure coefficient Cp = 1 - |u|². Without circulation (no Kutta condition) the
# flow exerts no force on the airfoil (d'Alembert's paradox): the computed force is close to zero, and so is the
# lift, while the suction peak at the nose is resolved by the mesh.
#
#   julia --project=examples examples/07_gridap_potential_flow.jl

using AirfoilGmsh
using Gridap, GridapGmsh

out = mkpath(joinpath(@__DIR__, "output"))
csv = write_airfoil_csv(joinpath(out, "naca0012.csv"), naca4("0012"; n = 150)...)

divs = DomainMeshDivisions(Inlet = DomainDivision(60, 1.0), Vertical = DomainDivision(60, 1.08), Shear = DomainDivision(60, 1.06),
                           Airfoil_Top = DomainDivision(150, 1.0), Airfoil_Bottom = DomainDivision(150, 1.0))
info = DomainInfo(dimension = 2, AoA = 0.0, C = 20.0, L = 20.0, elements = :quad)
_, geo = create_geofile(csv, divs, info, BoundaryLayer(H_levels = 0.2, N_levels = 30, G = 1.1))
model = GmshDiscreteModel(create_msh(geo))

Ω = Triangulation(model)
dΩ = Measure(Ω, 2)
Γ = BoundaryTriangulation(model, tags = "airfoil")
dΓ = Measure(Γ, 2)
nΓ = get_normal_vector(Γ)   # out of the fluid, into the airfoil

reffe = ReferenceFE(lagrangian, Float64, 1)
V = TestFESpace(model, reffe; dirichlet_tags = ["inlet", "outlet", "limits"])
U = TrialFESpace(V, x -> x[1])
op = AffineFEOperator((φ, v) -> ∫(∇(φ) ⋅ ∇(v))dΩ, v -> ∫(0 * v)dΩ, U, V)
φh = solve(op)

u = ∇(φh)
cp = 1 - u ⋅ u
force = sum(∫(cp * nΓ)dΓ)   # the pressure force on the airfoil, per unit span, in units of ½ρU²c
println("force coefficients (cx, cy) = ", round.(Tuple(force), digits = 4), "   (d'Alembert: 0)")
println("mean Cp on the airfoil      = ", round(sum(∫(cp)dΓ) / sum(∫(1)dΓ), digits = 3))

writevtk(Ω, joinpath(out, "potential_flow"), cellfields = ["phi" => φh, "u" => u, "cp" => cp])
writevtk(Γ, joinpath(out, "potential_flow_airfoil"), cellfields = ["cp" => cp])
println("wrote potential_flow.vtu: open it in ParaView")
