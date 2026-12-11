"""
    create_geofile(airfoil, [domain_mesh_divisions], [domain_info], [boundary_layer], [sizes::HybridSizes]; dir, name) -> geo

Write the Gmsh `.geo` file of a mesh around `airfoil` and return its path. `airfoil` is one of:
- the name of a CSV file (columns x, y, z, in Selig order, from the trailing edge over the upper surface;
  `from_url_to_csv` writes one), read with AirfoilTools;
- an `AirfoilPoints`, e.g. `AirfoilPoints(naca4("0012")...)`: nothing is read or written but the `.geo`;
- an AirfoilTools design (`AirfoilTools.AirfoilDesign`, such as a `CSTDesign`): its `airfoil_points`.

The `.geo` is written in the folder `dir`, made if needed, named `<name>_<dim>D.geo`, or `<name>_<dim>D_hybrid.geo`
for a hybrid mesh. For a file, `dir` is its folder and `name` its name without `.csv`, so the `.geo` lands next to it.
For points and designs, `dir` is the current folder and `name` the airfoil name (`airfoil_name`), or `"airfoil"` if
it has none. The options default to the values in `DefaultValues.jl`.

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
(z = 0) and `zp` (z = Hz). Every boundary curve and point is in exactly one of them; the far-field corners belong to
`limits`. On top of them, the sides of the airfoil split `airfoil` at the leading edge of AirfoilTools: `airfoil_top`,
`airfoil_bottom` and, for a blunt trailing edge, `airfoil_base`.

The parameters the mesh uses (AoA, sizes, node counts, ...) are GUI parameters of the `.geo` (`Parameters/...`): they
can be changed in Gmsh, or when meshing with [`create_msh`](@ref)`(geo; params = Dict("AoA" => 8.0))`.
```julia
    geo = create_geofile("naca0012.csv")                                   # naca0012_3D.geo, next to the CSV
    msh = create_msh(geo)
    geo = create_geofile(AirfoilPoints(naca4("0012")...), DomainInfo(dimension = 2); dir = "meshes", name = "naca0012")
    create_geofile("naca0012.csv", DomainInfo(dimension = 3, elements = HEX(), inlet_shape = :straight, inlet_corner = (-3.0, 2.0)))
    create_geofile("naca0012.csv", DomainMeshDivisions(), DomainInfo(dimension = 2, elements = TRI(), hybrid = true),
                   BoundaryLayer(H_levels = 0.02, N_levels = 29, G = 1.12), HybridSizes(wake = 0.02))
```
"""
function create_geofile(airfoil::AirfoilSource, domain_mesh_divisions::DomainMeshDivisions, domain_info::DomainInfo,
                        boundary_layer::BoundaryLayer; dir::AbstractString = default_dir(airfoil),
                        name::AbstractString = default_name(airfoil))
    sizes = domain_info.hybrid ? HybridSizes() : nothing
    return write_geofile(airfoil, domain_mesh_divisions, domain_info, boundary_layer, sizes; dir, name)
end

function create_geofile(airfoil::AirfoilSource, domain_mesh_divisions::DomainMeshDivisions, domain_info::DomainInfo,
                        boundary_layer::BoundaryLayer, sizes::HybridSizes; dir::AbstractString = default_dir(airfoil),
                        name::AbstractString = default_name(airfoil))
    domain_info.hybrid || throw(ArgumentError("HybridSizes only applies to hybrid meshes: set DomainInfo(hybrid = true)"))
    return write_geofile(airfoil, domain_mesh_divisions, domain_info, boundary_layer, sizes; dir, name)
end

create_geofile(airfoil::AirfoilSource; kw...) = create_geofile(airfoil, DomainMeshDivisions(), DomainInfo(), BoundaryLayer(); kw...)
create_geofile(airfoil::AirfoilSource, domain_mesh_divisions::DomainMeshDivisions; kw...) =
    create_geofile(airfoil, domain_mesh_divisions, DomainInfo(), BoundaryLayer(); kw...)
create_geofile(airfoil::AirfoilSource, domain_info::DomainInfo; kw...) =
    create_geofile(airfoil, DomainMeshDivisions(), domain_info, BoundaryLayer(); kw...)
create_geofile(airfoil::AirfoilSource, boundary_layer::BoundaryLayer; kw...) =
    create_geofile(airfoil, DomainMeshDivisions(), DomainInfo(), boundary_layer; kw...)

# A design is meshed from its points
create_geofile(design::AirfoilDesign, args...; kw...) = create_geofile(airfoil_points(design), args...; kw...)

# Where the .geo goes by default: next to the CSV file, or in the current folder, named after the airfoil
default_dir(filename::AbstractString) = dirname(filename)
default_dir(::AirfoilPoints) = pwd()
default_name(filename::AbstractString) = get_airfoil_name(filename)
default_name(ap::AirfoilPoints) = isempty(airfoil_name(ap)) ? "airfoil" : airfoil_name(ap)

# Check everything, write the .geo in memory, and only then the file: an error leaves no partial file behind
function write_geofile(airfoil::AirfoilSource, divs::DomainMeshDivisions, info::DomainInfo, bl::BoundaryLayer,
                       sizes::Union{Nothing,HybridSizes}; dir::AbstractString, name::AbstractString)
    isempty(name) && throw(ArgumentError("the name of the .geo file is empty"))
    m = MeshSetup(airfoil, String(name), divs, info, bl, sizes)
    g = GeoFile()
    write_header!(g, m)
    curves = m.hybrid ? write_hybrid!(g, m) : write_structured!(g, m)
    write_boundaries!(g, m, curves)
    isempty(dir) || mkpath(dir)
    return save(g, joinpath(dir, "$(name)_$(info.dimension)D$(m.hybrid ? "_hybrid" : "").geo"))
end
