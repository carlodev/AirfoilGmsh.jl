# AirfoilGmsh.jl

*Parametric Gmsh meshes around airfoils, ready for finite-element and finite-volume solvers.*

From the coordinates of an airfoil, AirfoilGmsh writes a Gmsh `.geo` file for a structured C-mesh or a hybrid
boundary-layer mesh, in 2D or 3D, with named boundaries. It then meshes the file with the Gmsh library that comes
with the package. The meshes follow the conventions of [Gridap](https://github.com/gridap/Gridap.jl) and
[GridapGmsh](https://github.com/gridap/GridapGmsh.jl): one cell type, every boundary entity tagged, periodic span
in 3D.

![Three meshes around the leading edge: structured C-mesh, hybrid mesh with a boundary-layer field, hybrid mesh with a structured band](assets/hero.png)

## Features

- **Airfoil coordinates from anywhere**: CSV files, Selig and Lednicer `.dat` files (local or downloaded), NACA
  4-digit codes, and CST weights. A CST least-squares fit smooths and refines coarse data. See
  [Airfoil coordinates](airfoils.md).
- **Structured C-mesh** of transfinite blocks, with a refinement band around the airfoil and its wake. See
  [Structured C-mesh](structured.md).
- **Hybrid mesh**: a boundary layer inside an unstructured far field, refined around the wake and upstream of the
  leading edge. The boundary layer is either a Gmsh field or a structured band that keeps the mesh all
  quadrilaterals. See [Hybrid meshes](hybrid.md).
- **Curved or straight inlet**, **sharp or blunt trailing edge** (detected automatically).
- **2D and 3D**: quadrilaterals or triangles; hexahedra or tetrahedra extruded over the span, periodic in z.
- **Parametric `.geo`**: the angle of attack, the domain, node counts and sizes are Gmsh GUI parameters, which
  [`create_msh`](@ref) can also override. See [Meshing, parameters and Gridap](meshing.md).
- **Ready for Gridap**: physical groups `airfoil`, `inlet`, `outlet`, `limits`, `zm`, `zp` and `fluid`, and the
  sides of the airfoil, `airfoil_top`, `airfoil_bottom` and `airfoil_base`.
- **No Gmsh installation needed**: meshing runs through the Gmsh library of
  [Gmsh.jl](https://github.com/JuliaFEM/Gmsh.jl).
- **Boundary-layer sizing** from the Reynolds number. See [Boundary-layer sizing](boundary_layer.md).
- **Export to STAR-CCM+**: CGNS files with one named boundary per physical group. See
  [Export to STAR-CCM+](export.md).

## Installation

```julia
using Pkg
Pkg.add("AirfoilGmsh")
```

AirfoilGmsh requires Julia 1.12 or later. It meshes with the Gmsh 4.15 library of Gmsh.jl, so Gmsh does not need
to be installed.

## Quick start

```julia
using AirfoilGmsh

csv = write_airfoil_csv("naca0012.csv", naca4("0012")...)              # or any airfoil CSV
geo = create_geofile(csv, DomainInfo(dimension = 2, AoA = 4.0))     # -> naca0012_2D.geo
msh = create_msh(geo)                                                  # -> naca0012_2D.msh
element_counts(msh)                                                    # Dict("Quadrilateral" => 36180)
```

The mesh loads directly in Gridap, with the physical groups as tags:

```julia
using Gridap, GridapGmsh
model = GmshDiscreteModel(msh)
Γ = BoundaryTriangulation(model, tags = "airfoil")
sum(∫(1)Measure(Γ, 2))                                                 # 2.039, the perimeter of the NACA 0012
```

!!! note "Name clash with Gridap"
    Gridap also exports `QUAD`, `TRI`, `HEX` and `TETRA`. With both packages loaded, choose the cell type with a
    symbol (`elements = :quad`, `:tri`, `:hex`, `:tetra`) or write `AirfoilGmsh.QUAD()`.

## How it works

1. The airfoil CSV file is read with [AirfoilTools](https://github.com/carlodev/AirfoilTools.jl), which finds its
   leading and trailing edges ([`GeoAirfoil`](@ref AirfoilGmsh.GeoAirfoil)).
2. [`create_geofile`](@ref) writes the points, splines and blocks of the mesh as a `.geo` script, together with
   its options as GUI parameters. Options are checked before anything is written.
3. [`create_msh`](@ref) opens the `.geo` in the bundled Gmsh, optionally overriding some parameters, and writes the
   `.msh` file. The `.geo` can also be opened in the Gmsh GUI and changed there.

`create_geofile` takes the airfoil CSV file followed by either one option set, or `DomainMeshDivisions`,
`DomainInfo` and `BoundaryLayer` in this order, plus `HybridSizes` for a hybrid mesh. Options left out keep their
defaults.

| Options | What they set |
|---|---|
| [`DomainInfo`](@ref) | the domain (angle of attack, size, inlet), the dimension, the cell type, structured or hybrid |
| [`DomainMeshDivisions`](@ref) | node counts and progressions on each family of curves |
| [`BoundaryLayer`](@ref) | the refinement band (structured) or the wall layer (hybrid) |
| [`HybridSizes`](@ref) | element sizes of the hybrid mesh: far field, wake box, upstream box |

## Examples

The repository has commented scripts in
[`examples/`](https://github.com/carlodev/AirfoilGmsh.jl/tree/master/examples), from a quick start to a potential
flow solved in Gridap with the physical groups as boundary conditions.

## Related packages

- [AirfoilTools](https://github.com/carlodev/AirfoilTools.jl): the airfoil geometry AirfoilGmsh is built on
  (coordinates, NACA airfoils, CST and other parametrizations).
- [SegregatedVMSSolver](https://github.com/carlodev/SegregatedVMSSolver.jl): a flow solver on Gridap. Its boundary
  conditions read the physical groups of AirfoilGmsh by name (`airfoil`, `inlet`, `outlet`, `limits`).
- [VMSAdjoint](https://github.com/carlodev/VMSAdjoint.jl): adjoint-based shape optimization on SegregatedVMSSolver,
  which meshes each design with AirfoilGmsh.

SegregatedVMSSolver's README lists all of them
([Ecosystem](https://github.com/carlodev/SegregatedVMSSolver.jl#ecosystem)).
