"""
    AirfoilGmsh

Gmsh meshes around airfoils, ready for finite-element and finite-volume solvers (Gridap in particular).

From the coordinates of an airfoil (a CSV file, a Selig/Lednicer `.dat` file, a NACA 4-digit code or CST weights, read
with [AirfoilTools](https://github.com/carlodev/AirfoilTools.jl)), [`create_geofile`](@ref) writes a parametric Gmsh
`.geo` file:
- a structured C-mesh of transfinite blocks, or
- a hybrid mesh: a boundary layer (a Gmsh field, or a structured band that keeps the mesh all-quad) inside an
  unstructured far field refined around the wake and, optionally, upstream of the leading edge,

in 2D (quadrilaterals or triangles) or 3D (hexahedra or tetrahedra, extruded over the span and periodic in z), with
the physical groups `airfoil`, `inlet`, `outlet`, `limits` (and `zm`, `zp` in 3D) and `fluid`, and the sides of the
airfoil, `airfoil_top`, `airfoil_bottom` and `airfoil_base`, split at the leading edge of AirfoilTools.
[`create_msh`](@ref) meshes it with the Gmsh library bundled with the package, so Gmsh need not be installed.
"""
module AirfoilGmsh

using AirfoilTools: AirfoilTools, AirfoilPoints, AirfoilDesign, CSTDesign, airfoil_name, airfoil_points, cst_basis, selig
using Gmsh: gmsh

# Options of create_geofile
export ElementShape, QUAD, TRI, HEX, TETRA
export DomainDivision, DomainMeshDivisions, DomainInfo, BoundaryLayer, HybridSizes
include("DefaultValues.jl")

# The airfoil, from AirfoilTools: its points (AirfoilPoints, the airfoil type of AirfoilTools, AirfoilGmsh and
# VMSAdjoint), and its coordinates: files, the web, NACA 4-digit, the CST fit
using AirfoilTools: read_airfoil, write_airfoil_csv, dat_to_csv, from_url_to_csv, naca4, cst_fit
export AirfoilPoints, read_airfoil, write_airfoil_csv, dat_to_csv, from_url_to_csv, naca4, cst_fit
# The airfoil as the .geo writes it, built from an AirfoilPoints (internal)
include("GeoAirfoil.jl")

# Meshes: the .geo writer, what every mesh shares, the structured and the hybrid mesh, their boundaries
include("GeoWriter.jl")
include("Domain.jl")
include("Boundaries.jl")
include("StructuredMesh.jl")
include("HybridBand.jl")
include("HybridMesh.jl")
export create_geofile
include("CreateGeoFile.jl")

# Meshing the .geo with the bundled Gmsh library
export create_msh, element_counts
include("Meshing.jl")

# Exporting meshes to other solvers (CGNS, e.g. for STAR-CCM+)
export export_cgns
include("Export.jl")

# Boundary-layer sizing from the Reynolds number
export boundary_layer_characteristics, bl_height, first_cell_height
include("BLanalysis.jl")

# The CST helpers of 0.2, deprecated: AirfoilTools.CSTDesign replaces them
export CST_airfoil, cst2csv, increase_resolution_airfoil
include("Deprecated.jl")

end # module AirfoilGmsh
