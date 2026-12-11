# Export to STAR-CCM+

Simcenter STAR-CCM+, like many finite-volume codes, reads meshes in the CGNS format. [`export_cgns`](@ref) writes
a mesh of AirfoilGmsh as a CGNS file. Each physical group becomes one boundary with the group's name: `inlet`,
`outlet`, `limits`, `zm` and `zp`, and the airfoil as its sides `airfoil_top`, `airfoil_bottom` and `airfoil_base`.
A face can be in one boundary only, so with `side_groups = false` the airfoil is one boundary, `airfoil`, instead.
The cells form the region `fluid`.

```julia
using AirfoilGmsh, HDF5

msh = create_msh(geo)                                                         # a 3D mesh, see below
export_cgns(msh; gmsh_exe = "C:/gmsh-4.15.1-Windows64/gmsh.exe")              # -> the same name, .cgns
```

## What you need

- **A Gmsh executable built with CGNS.** The Gmsh library that comes with the package is built without CGNS, so
  `export_cgns` has a Gmsh executable write the file. The official builds from [gmsh.info](https://gmsh.info) have
  CGNS. Download Gmsh, unzip it, and give the path of `gmsh` (`gmsh.exe` on Windows) as `gmsh_exe`. You can also set
  it once per session:
  ```julia
  ENV["AIRFOILGMSH_GMSH"] = "C:/gmsh-4.15.1-Windows64/gmsh.exe"
  ```
  `export_cgns` checks that the executable lists `Cgns` among its build options (`gmsh -info`), and tells you
  what to do if it does not.
- **HDF5.jl**, to name the boundaries after the groups: `Pkg.add("HDF5")`, then `using HDF5` before calling
  `export_cgns`. Loading HDF5 loads an extension of AirfoilGmsh that renames the nodes of the CGNS file. Without it,
  the boundaries keep the names Gmsh gives them (see [Without HDF5](@ref cgns-without-hdf5)).

## Step by step

### 1. Mesh in 3D

STAR-CCM+ imports volume meshes, so mesh with `dimension = 3`.

- **For a 3D case**, extrude over the span as usual:
  ```julia
  csv = write_airfoil_csv("naca4412.csv", naca4("4412")...)
  geo = create_geofile(csv, DomainMeshDivisions(nz = DomainDivision(8, 1.0)),
                          DomainInfo(dimension = 3, AoA = 4.0, elements = :hex, Hz = 0.2),
                          BoundaryLayer(H_levels = 0.2, N_levels = 40, G = 1.12))
  msh = create_msh(geo)
  ```
- **For a 2D case**, mesh one cell thick: STAR-CCM+ makes 2D meshes from 3D meshes with *Mesh > Convert to 2D*.
  It uses the boundary in the plane z = 0, which is `zm`. Here is the all-quadrilateral hybrid mesh as an example:
  ```julia
  geo = create_geofile(csv, DomainMeshDivisions(nz = DomainDivision(1, 1.0)),
                          DomainInfo(dimension = 3, AoA = 4.0, elements = :hex, Hz = 0.01,
                                     hybrid = true, bl_mesh = :structured),
                          BoundaryLayer(H_levels = 0.02, N_levels = 15, G = 1.15))
  msh = create_msh(geo; output = "naca4412_one_layer.msh")
  ```

Use hexahedra (`elements = :hex`) or tetrahedra (`:tetra`): both export.

### 2. Export

```julia
using HDF5
cgns = export_cgns(msh)                                       # with ENV["AIRFOILGMSH_GMSH"] set
cgns = export_cgns(msh; output = "case.cgns", gmsh_exe = "/opt/gmsh/bin/gmsh")
```

The CGNS file is written next to the `.msh` with the extension `.cgns`, or at `output`. An old file of the same
name is replaced.

### 3. Import in STAR-CCM+

*File > Import > Import Volume Mesh*, then select the `.cgns` file. The new region has one boundary per group.

### 4. Set up the boundaries

| Boundary | Where | Usual STAR-CCM+ type |
|---|---|---|
| `airfoil` | the airfoil wall | Wall |
| `inlet` | the curved or straight inlet | Velocity Inlet, or Free Stream |
| `outlet` | x = L | Pressure Outlet |
| `limits` | y = ±C (or ±y of `inlet_corner`) | Free Stream, Symmetry Plane or Velocity Inlet |
| `zm`, `zp` | z = 0 and z = Hz | in 3D, a periodic interface or two symmetry planes; in 2D, used by *Convert to 2D* |

The types are suggestions: the right choice depends on the case. The faces `zm` and `zp` of a mesh extruded by
AirfoilGmsh match node for node, a translation by `Hz` along z apart, so STAR-CCM+ can join them in a periodic
interface. The CGNS file does not carry the periodicity itself.

## Why not export from Gmsh directly?

Gmsh can save CGNS from its GUI, but it writes one boundary per *entity* of the mesh, not per physical group. The
physical group only appears as a family name inside each entity. Every boundary of an AirfoilGmsh mesh is made of
many entities (the blocks of the C-mesh, the pieces of the far field), so STAR-CCM+ shows dozens of boundaries,
`S_1`, `S_2`, ..., instead of `airfoil`, `inlet`, .... No Gmsh option changes this.

`export_cgns` therefore does three things:
1. it writes the mesh again with one entity per physical group;
2. it has the Gmsh executable save that mesh as CGNS, which then has one boundary per group;
3. with HDF5 loaded, it names the families, boundary conditions and element sections of the file after the groups
   ([`AirfoilGmsh.name_cgns_boundaries!`](@ref)).

## [Without HDF5](@id cgns-without-hdf5)

Without HDF5 loaded, the file still has one boundary per group, but with Gmsh's names, from the dimension and tag
of each group. `export_cgns` prints them:

| Group | 3D mesh | 2D mesh |
|---|---|---|
| `airfoil` (`side_groups = false`) | `S_1` | `L_1` |
| `inlet` | `S_2` | `L_2` |
| `outlet` | `S_3` | `L_3` |
| `limits` | `S_4` | `L_4` |
| `zm`, `zp` | `S_5`, `S_6` | |
| `airfoil_top`, `airfoil_bottom`, `airfoil_base` | `S_7`, `S_8`, `S_9` | `L_7`, `L_8`, `L_9` |
| `fluid` (cells) | `V_100` | `S_100` |

The boundaries can be renamed in STAR-CCM+, or later in Julia with `using HDF5` and
`AirfoilGmsh.name_cgns_boundaries!("case.cgns")`.

A 2D mesh exports too, for solvers that read 2D CGNS meshes. For STAR-CCM+, use the
one-layer 3D mesh and *Convert to 2D*.

## Meshes changed or made elsewhere

`export_cgns` works on any `.msh` file whose cells are in a physical group and whose boundary faces are each in
exactly one group (the sides of the airfoil aside, see `side_groups`), for example a mesh of AirfoilGmsh opened in the Gmsh GUI, changed and saved again. Boundary
faces that are in no group are left out of the file.

## Other formats

[`create_msh`](@ref) writes other formats from the extension of `output`, e.g. `.unv`, `.bdf` (Nastran), `.inp`
(Abaqus) and `.su2`. These formats keep the entities of the mesh as they are.

## Example

[`examples/08_export_starccm.jl`](https://github.com/carlodev/AirfoilGmsh.jl/blob/master/examples/08_export_starccm.jl)
exports a 3D structured mesh and a one-layer all-quadrilateral hybrid mesh for a 2D case:

```
julia --project=examples examples/08_export_starccm.jl C:/path/to/gmsh.exe
```
