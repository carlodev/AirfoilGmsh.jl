"""
    create_geofile(filename, [domain_mesh_divisions], [domain_info], [boundary_layer], [sizes::HybridSizes]) -> (io, geo)

Write the Gmsh `.geo` file of a mesh around the airfoil in the CSV file `filename` (columns x, y, z, in Selig order,
from the trailing edge over the upper surface; [`from_url_to_csv`](@ref) writes one). The `.geo` is written next to it,
named `<airfoil>_<dim>D.geo`, or `<airfoil>_<dim>D_hybrid.geo` for a hybrid mesh. It returns the closed stream it
was written with and its name. The options default to the values in `DefaultValues.jl`.

Two meshes, chosen with `DomainInfo(hybrid = ...)`:
- structured (default): a C-mesh of transfinite blocks, with a refinement band of `BoundaryLayer` around the airfoil
  and its wake, see [`write_structured!`](@ref)
- hybrid: a boundary layer (a Gmsh field, or a structured band) inside an unstructured far field refined in boxes
  around the wake and ahead of the leading edge, sized by [`HybridSizes`](@ref), see [`write_hybrid!`](@ref)

Both have the same far field: the inlet, curved (a half circle of radius `C`) or straight (`inlet_shape = :straight`,
the line x = -C, or `inlet_corner = (x, y)`), the limits y = ±C (±y) and the outlet x = L. Both are made of
quadrilaterals (`QUAD()`, hexahedra `HEX()` in 3D) or triangles (`TRI()`, tetrahedra `TETRA()` in 3D): one cell type,
as GridapGmsh needs. In 3D the 2D mesh is extruded over the span `Hz` in `Nz` layers and is periodic in z.

Physical groups (see [`write_boundaries!`](@ref)): `fluid`, `airfoil`, `inlet`, `outlet`, `limits`, and in 3D `zm`
(z = 0) and `zp` (z = Hz). Every boundary curve and point is in exactly one group; the far-field corners belong to
`limits`.

The parameters the mesh uses (AoA, sizes, node counts, ...) are GUI parameters of the `.geo` (`Parameters/...`): they
can be changed in Gmsh, or when meshing with [`create_msh`](@ref)`(geo; params = Dict("AoA" => 8.0))`.
```julia
    _, geo = create_geofile("naca0012.csv")
    msh = create_msh(geo)
    create_geofile("naca0012.csv", DomainInfo(dimension = 3, elements = HEX(), inlet_shape = :straight, inlet_corner = (-3.0, 2.0)))
    create_geofile("naca0012.csv", DomainMeshDivisions(), DomainInfo(dimension = 2, elements = TRI(), hybrid = true),
                   BoundaryLayer(H_levels = 0.02, N_levels = 29, G = 1.12), HybridSizes(wake = 0.02))
```
"""
function create_geofile(filename::AbstractString, domain_mesh_divisions::DomainMeshDivisions, domain_info::DomainInfo, boundary_layer::BoundaryLayer)
    sizes = domain_info.hybrid ? HybridSizes() : nothing
    return write_geofile(filename, domain_mesh_divisions, domain_info, boundary_layer, sizes)
end

function create_geofile(filename::AbstractString, domain_mesh_divisions::DomainMeshDivisions, domain_info::DomainInfo, boundary_layer::BoundaryLayer, sizes::HybridSizes)
    domain_info.hybrid || throw(ArgumentError("HybridSizes only applies to hybrid meshes: set DomainInfo(hybrid = true)"))
    return write_geofile(filename, domain_mesh_divisions, domain_info, boundary_layer, sizes)
end

create_geofile(filename::AbstractString) = create_geofile(filename, DomainMeshDivisions(), DomainInfo(), BoundaryLayer())
create_geofile(filename::AbstractString, domain_mesh_divisions::DomainMeshDivisions) =
    create_geofile(filename, domain_mesh_divisions, DomainInfo(), BoundaryLayer())
create_geofile(filename::AbstractString, domain_info::DomainInfo) = create_geofile(filename, DomainMeshDivisions(), domain_info, BoundaryLayer())
create_geofile(filename::AbstractString, boundary_layer::BoundaryLayer) = create_geofile(filename, DomainMeshDivisions(), DomainInfo(), boundary_layer)

# Check everything, write the .geo in memory, and only then the file: an error leaves no partial file behind
function write_geofile(filename::AbstractString, divs::DomainMeshDivisions, info::DomainInfo, bl::BoundaryLayer,
                       sizes::Union{Nothing,HybridSizes})
    m = MeshSetup(String(filename), divs, info, bl, sizes)
    g = GeoFile()
    write_header!(g, m)
    curves = m.hybrid ? write_hybrid!(g, m) : write_structured!(g, m)
    write_boundaries!(g, m, curves)
    geo = "$(m.airfoil.name)_$(info.dimension)D$(m.hybrid ? "_hybrid" : "").geo"
    return save(g, geo), geo
end
