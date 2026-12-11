# Meshing, parameters and Gridap

## From `.geo` to `.msh`

[`create_geofile`](@ref) writes the `.geo` next to the CSV file and returns its path. The name records the
dimension and the kind of mesh, for example `naca0012_2D.geo` or `sd7003s_3D_hybrid.geo`. The keywords `dir` and
`name` put it elsewhere: `create_geofile(csv, info; dir = "meshes", name = "wing")` writes `meshes/wing_2D.geo`.

The airfoil can also be given in memory, as AirfoilTools' `AirfoilPoints` or an AirfoilTools design (a
`CSTDesign`, for example): nothing is read or written but the `.geo`, which goes to the current folder (or `dir`),
named after the airfoil (or `name`). The mesh is the one of the same points read from a CSV file:

```julia
ap = AirfoilPoints(naca4("0012")...)
geo = create_geofile(ap, DomainInfo(dimension = 2); dir = "work", name = "naca0012")   # work/naca0012_2D.geo
```

[`create_msh`](@ref) meshes it with the Gmsh library that comes with the package and writes the mesh in the Gmsh 4
format that GridapGmsh reads:

```julia
geo = create_geofile("naca0012.csv", DomainInfo(dimension = 2))
msh = create_msh(geo)                          # naca0012_2D.msh
element_counts(msh)                            # Dict("Quadrilateral" => ...)
```

[`element_counts`](@ref) counts the elements of each type. GridapGmsh reads a single cell type per dimension, so
a mesh for Gridap has one entry.

The `.geo` also opens in the Gmsh GUI, from [gmsh.info](https://gmsh.info) or from `gmsh_jll`:

```julia
using gmsh_jll
run(`$(gmsh_jll.gmsh()) naca0012_2D.geo`)
```

## A parametric `.geo`

Every value the mesh uses is a parameter of the `.geo`, listed under *Parameters* in the Gmsh GUI: change it there
and the mesh is rebuilt. Only the parameters a mesh uses are written.

| Option | `.geo` parameter |
|---|---|
| `DomainInfo`: `AoA`, `C`, `L`, `inlet_corner`, `Hz` | `AoA`, `C`, `L`, `X_inlet` and `Y_limits`, `Hz` |
| `DomainMeshDivisions`: `airfoil_top`, `airfoil_bottom`, `edge`, `inlet`, `nz` | `N_airfoil_top`, `N_airfoil_bottom`, `N_edge`, `N_inlet`, `Nz` |
| `DomainMeshDivisions`: `vertical`, `shear` (structured) | `N_vertical`, `P_vertical`, `N_shear`, `P_shear` |
| `BoundaryLayer`: `H_levels`, `N_levels`, `G` | `Refinement_offset`, `N_refinement`, `P_refinement` |
| `HybridSizes` (hybrid) | `Size_farfield`, `Size_wake`, `Wake_length`, `Wake_width`, `Size_upstream`, `Upstream_length`, `Upstream_width`, `Upstream_gap`, `Strip_length`, `Curv_turn_deg` |

`create_msh` overrides the parameters at meshing time, so one `.geo` serves a whole angle-of-attack sweep or a
mesh-convergence study:

```julia
for α in 0:2:12
    create_msh(geo; params = Dict("AoA" => α), output = "naca0012_AoA$α.msh")
end
create_msh(geo; params = Dict("N_airfoil_top" => 400, "N_refinement" => 120), output = "fine.msh")
```

A key the `.geo` does not define is an error, which lists the parameters it does define. Each call starts from a
clean Gmsh session, so a parameter set for one mesh never leaks into the next.

!!! note "Node counts of the hybrid strips"
    AirfoilGmsh computes some node counts of the hybrid mesh when it writes the file: those of the structured band,
    its wake strip and the upstream strip. Changing `Strip_length`, `Upstream_gap` or `Curv_turn_deg` moves the
    geometry but does not update those counts. Call `create_geofile` again for them.

## Physical groups

| Group | Dimension | Tag | Where |
|---|---|---|---|
| `airfoil` | boundary | 1 | the airfoil wall |
| `inlet` | boundary | 2 | the curved or straight inlet |
| `outlet` | boundary | 3 | x = L |
| `limits` | boundary | 4 | y = ±C (or ±y of `inlet_corner`), including the far-field corners |
| `zm`, `zp` | boundary, 3D | 5, 6 | the faces z = 0 and z = Hz (periodic) |
| `airfoil_top` | boundary | 7 | the upper surface, from the trailing edge to the leading edge (in `airfoil` too) |
| `airfoil_bottom` | boundary | 8 | the lower surface, from the leading edge to the trailing edge (in `airfoil` too) |
| `airfoil_base` | boundary | 9 | the base of a blunt trailing edge (in `airfoil` too) |
| `fluid` | domain | 100 | every cell |

The boundary entities are sorted into groups by their bounding boxes. The groups therefore stay right when the
angle of attack or the domain is changed in the GUI or through `params`.

Every boundary curve and point belongs to exactly one of `airfoil`, `inlet`, `outlet`, `limits`, `zm` and `zp`, so
Dirichlet conditions are set consistently. The corners shared by the inlet or the outlet and the limits belong to
`limits`. In 3D, `zp` holds surfaces only: its curves and points are glued to their `zm` copies by the periodicity.

The sides of the airfoil, `airfoil_top`, `airfoil_bottom` and `airfoil_base`, split `airfoil` at the leading
edge of AirfoilTools (the point farthest from the trailing edge): each face of `airfoil` is in exactly one of
them, the leading edge is in `airfoil_top` and `airfoil_bottom`, and each corner of a blunt base is in its side
and in `airfoil_base`. They overlap `airfoil`, which GridapGmsh allows, so a solver can set its wall condition
on `airfoil` and take the pressure or the shape sensitivity per side. The split is the same on every mesh of
the same points, with no geometric rule: it is the leading edge of the points.

## Using the mesh in Gridap

```julia
using AirfoilGmsh, Gridap, GridapGmsh

model = GmshDiscreteModel("naca0012_2D.msh")
Ω = Triangulation(model)
Γ = BoundaryTriangulation(model, tags = "airfoil")

V = TestFESpace(model, ReferenceFE(lagrangian, Float64, 1); dirichlet_tags = ["inlet", "limits"])
```

The example
[`07_gridap_potential_flow.jl`](https://github.com/carlodev/AirfoilGmsh.jl/blob/master/examples/07_gridap_potential_flow.jl)
solves potential flow around an airfoil with these tags, and checks that the force on the airfoil vanishes, as
d'Alembert's paradox predicts.

In 3D, `GmshDiscreteModel` reads the periodicity from the mesh: the faces z = 0 and z = Hz are glued, so no
boundary condition is set on `zm` and `zp`.

The surface of each side of the airfoil is a triangulation of its own, for pressure or skin-friction coefficients
per side:

```julia
Γtop = BoundaryTriangulation(model, tags = "airfoil_top")
Γbottom = BoundaryTriangulation(model, tags = "airfoil_bottom")
```

### On several processes

GridapGmsh reads a mesh on several parts, partitioned with METIS, as GridapDistributed needs (SegregatedVMSSolver
partitions on one process with the same METIS call):

```julia
using AirfoilGmsh, Gridap, GridapGmsh, GridapDistributed, PartitionedArrays

with_mpi() do distribute               # or with_debug, for several parts in one process
    ranks = distribute(LinearIndices((4,)))
    model = GmshDiscreteModel(ranks, "naca0012_2D.msh")
    Γ = BoundaryTriangulation(model, tags = "airfoil_top")
end
```

Every physical group is a tag on every part, and the parts together have the faces of the serial mesh: the tests
read a structured and two hybrid meshes on 4 parts and check both. The mesh must have a single cell type, as for one
process: a hybrid mesh with `bl_mesh = :field` and `QUAD()` keeps a few triangles from Gmsh's recombination, which
GridapGmsh cannot read (`create_geofile` warns about it). Use `bl_mesh = :structured` for quadrilaterals, or `TRI()`.

## The meshes of VMSAdjoint

VMSAdjoint built two meshes with its own Gmsh code. These options make the same meshes, for its default
`meshref = 1`:

```julia
# structured C-mesh: 11220 quadrilaterals, as VMSAdjoint's
divs = DomainMeshDivisions(inlet = DomainDivision(25, 1.0), vertical = DomainDivision(20, 1.15),
                           shear = DomainDivision(25, 1.1),
                           airfoil_top = DomainDivision(60, 1.0), airfoil_bottom = DomainDivision(35, 1.0))
geo = create_geofile(ap, divs, DomainInfo(dimension = 2, C = 8.0, L = 8.0, AoA = AoA),
                     BoundaryLayer(H_levels = 0.35, N_levels = 50, G = 1.15); dir, name)

# unstructured triangles: about 40000, as VMSAdjoint's (within 2%)
n = 188   # spacing 0.005: the surface length from x = 0.07 to the trailing edge / 0.005 + 1, for a NACA 0012
divs = DomainMeshDivisions(airfoil_top = DomainDivision(n, 1.0), airfoil_bottom = DomainDivision(n, 1.0))
geo = create_geofile(ap, divs, DomainInfo(dimension = 2, C = 8.0, L = 8.0, AoA = AoA, elements = :tri, hybrid = true),
                     BoundaryLayer(H_levels = 0.02, N_levels = 29, G = 1.12),
                     HybridSizes(farfield = 0.5, wake = 0.03, wake_length = 2.0, wake_width = 0.3, curv_turn_deg = 5.0);
                     dir, name)
```

For `meshref ≠ 1`, multiply every node count except `vertical`'s 20 by `meshref` (structured), or divide the
spacing 0.005 and the sizes `farfield` and `wake` by it (unstructured); the boundary layer stays. The smallest
angle of the structured mesh is 54° here against 31°–35° in VMSAdjoint's; the triangles have the same smallest
angle (1.2° against 1.1°) and mean quality. The README lists the small differences in geometry, and
[`examples/09_vmsadjoint_meshes.jl`](https://github.com/carlodev/AirfoilGmsh.jl/blob/master/examples/09_vmsadjoint_meshes.jl)
makes both meshes.

## Other solvers

[`export_cgns`](@ref) writes a mesh as a CGNS file with one boundary per physical group, for Simcenter STAR-CCM+
and other solvers that read CGNS. See [Export to STAR-CCM+](export.md).

`create_msh` also writes other formats from the extension of `output`, e.g. `.unv`, `.bdf` (Nastran), `.inp`
(Abaqus) and `.su2`. These keep the entities of the mesh as they are.
