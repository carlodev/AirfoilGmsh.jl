# Meshing, parameters and Gridap

## From `.geo` to `.msh`

[`create_geofile`](@ref) writes the `.geo` next to the CSV file and returns its name. The name records the
dimension and the kind of mesh, for example `naca0012_2D.geo` or `sd7003s_3D_hybrid.geo`.

[`create_msh`](@ref) meshes it with the Gmsh library that comes with the package and writes the mesh in the Gmsh 4
format that GridapGmsh reads:

```julia
_, geo = create_geofile("naca0012.csv", DomainInfo(dimension = 2))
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
| `DomainMeshDivisions`: `Airfoil_Top`, `Airfoil_Bottom`, `Edge`, `Inlet`, `Nz` | `N_airfoil_top`, `N_airfoil_bottom`, `N_edge`, `N_inlet`, `Nz` |
| `DomainMeshDivisions`: `Vertical`, `Shear` (structured) | `N_vertical`, `P_vertical`, `N_shear`, `P_shear` |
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
| `fluid` | domain | 100 | every cell |

The boundary entities are sorted into groups by their bounding boxes. The groups therefore stay right when the
angle of attack or the domain is changed in the GUI or through `params`.

Every boundary curve and point belongs to exactly one group, so Dirichlet conditions are set consistently. The
corners shared by the inlet or the outlet and the limits belong to `limits`. In 3D, `zp` holds surfaces only: its
curves and points are glued to their `zm` copies by the periodicity.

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

## Exporting to STAR-CCM+ and other solvers (CGNS)

[`export_cgns`](@ref) writes a mesh as a CGNS file with one boundary per physical group, which Simcenter STAR-CCM+
reads with *File > Import > Import Volume Mesh*.

Two things stand in the way of writing CGNS with Gmsh directly:
- the Gmsh library of the package is built without CGNS;
- Gmsh writes one boundary per entity of the mesh, so a mesh exported as it is shows dozens of boundaries, `S_1`,
  `S_2`, ..., instead of `airfoil`, `inlet`, ...

`export_cgns` therefore does three things:
1. it writes the mesh again with one entity per physical group;
2. it has a Gmsh executable built with CGNS write the file, for example the official build from
   [gmsh.info](https://gmsh.info);
3. with HDF5.jl loaded, it names the boundaries, families and element sections after the groups.

```julia
using AirfoilGmsh, HDF5   # HDF5 names the boundaries after the groups

_, geo = create_geofile("naca0012.csv", DomainMeshDivisions(Nz = DomainDivision(1, 1.0)),
                        DomainInfo(dimension = 3, elements = :hex, Hz = 0.01), BoundaryLayer())
export_cgns(create_msh(geo); gmsh_exe = "C:/gmsh-4.15.1-Windows64/gmsh.exe")   # -> naca0012_3D.cgns
```

The file has the boundaries `airfoil`, `inlet`, `outlet`, `limits`, `zm` and `zp`, and the cells are the section
`fluid`. Instead of `gmsh_exe`, the path of Gmsh can be set once with `ENV["AIRFOILGMSH_GMSH"]`. Without HDF5 the
boundaries keep Gmsh's names, `S_1` to `S_6`, in the order above.

!!! tip "2D cases in STAR-CCM+"
    STAR-CCM+ makes a 2D mesh from a 3D mesh one cell thick, with its *Convert to 2D* tool. The mesh above has one
    layer of hexahedra (`Nz = DomainDivision(1, 1.0)`), with the face z = 0 as the boundary `zm`.

`create_msh` also writes other formats from the extension of `output`, e.g. `.unv`, `.bdf` (Nastran), `.inp`
(Abaqus) and `.su2`. These keep the entities of the mesh as they are.
