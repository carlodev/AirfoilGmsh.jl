<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/src/assets/logo-dark.svg">
    <img src="docs/src/assets/logo.svg" width="520" alt="AirfoilGmsh.jl">
  </picture>
</p>

<p align="center">
  <a href="https://github.com/carlodev/AirfoilGmsh.jl/actions/workflows/CI.yml?query=branch%3Amaster"><img src="https://github.com/carlodev/AirfoilGmsh.jl/actions/workflows/CI.yml/badge.svg?branch=master" alt="CI"></a>
  <a href="https://carlodev.github.io/AirfoilGmsh.jl/stable/"><img src="https://img.shields.io/badge/docs-stable-blue.svg" alt="Docs stable"></a>
  <a href="https://carlodev.github.io/AirfoilGmsh.jl/dev/"><img src="https://img.shields.io/badge/docs-dev-blue.svg" alt="Docs dev"></a>
  <a href="https://codecov.io/gh/carlodev/AirfoilGmsh.jl"><img src="https://codecov.io/gh/carlodev/AirfoilGmsh.jl/branch/master/graph/badge.svg" alt="Coverage"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-green.svg" alt="MIT license"></a>
</p>

**Parametric Gmsh meshes around airfoils, ready for finite-element and finite-volume solvers.**
From the coordinates of an airfoil, AirfoilGmsh writes a Gmsh `.geo` file for a structured C-mesh or a hybrid
boundary-layer mesh, in 2D or 3D, with named boundaries. It then meshes the file with the Gmsh library that comes
with the package. The meshes follow the conventions of [Gridap](https://github.com/gridap/Gridap.jl) and
[GridapGmsh](https://github.com/gridap/GridapGmsh.jl): one cell type, every boundary entity tagged, periodic span in 3D.

![Three meshes around the leading edge: structured C-mesh, hybrid mesh with a boundary-layer field, hybrid mesh with a structured band](docs/src/assets/hero.png)

## Features

- **Airfoil coordinates from anywhere**: CSV files, Selig and Lednicer `.dat` files (local or downloaded from the
  UIUC database or airfoiltools.com), NACA 4-digit codes, and CST weights. A CST least-squares fit smooths and
  refines coarse data.
- **Structured C-mesh** of transfinite blocks, with a refinement band around the airfoil and its wake.
- **Hybrid mesh**: a boundary layer inside an unstructured far field, refined in a box around the wake and, for
  inflow turbulence, in a box from the inlet to the leading edge. Curvature sizing clusters nodes at the nose.
- **All-quadrilateral hybrid meshes**: a structured boundary-layer band with a wake strip, and a structured upstream
  strip fused with the band at the leading edge.
- **Far field**: a curved (C-shaped) or straight inlet, with any rectangular domain.
- **Sharp and blunt trailing edges**, detected automatically.
- **2D and 3D**: quadrilaterals or triangles; hexahedra or tetrahedra extruded over the span, periodic in z.
- **Parametric `.geo`**: angle of attack, domain, node counts and sizes are Gmsh GUI parameters. They can be changed in
  Gmsh or at meshing time, without writing the file again.
- **Ready for Gridap**: physical groups `airfoil`, `inlet`, `outlet`, `limits`, `zm`, `zp` and `fluid`, with every
  boundary vertex in exactly one group, and the sides of the airfoil, `airfoil_top`, `airfoil_bottom` and
  `airfoil_base`.
- **No Gmsh installation needed**: meshing runs through the Gmsh library of [Gmsh.jl](https://github.com/JuliaFEM/Gmsh.jl).
- **Export to STAR-CCM+** and other solvers that read CGNS, with one named boundary per physical group. See
  [Export to STAR-CCM+](#export-to-star-ccm).
- **Boundary-layer sizing** from the Reynolds number.

## Installation

```julia
using Pkg
Pkg.add("AirfoilGmsh")
```

To use the latest development version instead, add `Pkg.add(url = "https://github.com/carlodev/AirfoilGmsh.jl")`.
AirfoilGmsh requires Julia 1.12 or later. Gmsh does not need to be installed: the package meshes with the Gmsh 4.15
library of Gmsh.jl. To open the `.geo` files in the Gmsh GUI, use [Gmsh](https://gmsh.info) itself, or `gmsh_jll`: `using gmsh_jll; run(`$(gmsh_jll.gmsh()) file.geo`)`.

## Quick start

```julia
using AirfoilGmsh

csv = write_airfoil_csv("naca0012.csv", naca4("0012")...)   # or any airfoil CSV, see below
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

> [!NOTE]
> Gridap also exports `QUAD`, `TRI`, `HEX` and `TETRA`. With both packages loaded, choose the cell type with a
> symbol (`elements = :quad`, `:tri`, `:hex`, `:tetra`) or write `AirfoilGmsh.QUAD()`.

## Feature tour

The full scripts are in [`examples/`](examples), and the images below are made by
[`docs/make_images.jl`](docs/make_images.jl).

### Airfoil coordinates

`create_geofile` reads a CSV file of x, y (and z) columns, with or without a header and with any separator. The
points must run in Selig order, from the trailing edge over the upper surface to the leading edge and back along the
lower surface; a clockwise file is reversed automatically. The coordinates are read by
[AirfoilTools](https://github.com/carlodev/AirfoilTools.jl), which finds the trailing edge (sharp, or blunt: the two
corners of a base) and the leading edge. A closed outline, whose last point repeats the first, is fine too.
AirfoilGmsh re-exports the airfoil type `AirfoilPoints` and the coordinate functions of AirfoilTools:

```julia
from_url_to_csv("https://m-selig.ae.illinois.edu/ads/coord/e387.dat")                 # -> "e387.csv"
from_url_to_csv("http://airfoiltools.com/airfoil/lednicerdatfile?airfoil=naca2412-il")  # Lednicer format too
dat_to_csv("my_airfoil.dat")                                                          # a local .dat file
write_airfoil_csv("naca4412.csv", naca4("4412"; n = 100)...)                          # NACA 4-digit, 201 points
```

CST airfoils are AirfoilTools' `CSTDesign` (the upper weights first). Coarse or noisy data makes a poor spline:
`CSTDesign(ap, nu, nl)` fits CST weights to the data, and `CSTDesign(d, N)` resamples the fitted airfoil. The fit is
linear in the weights, so it is solved exactly by least squares:

```julia
using AirfoilTools
d = CSTDesign([0.17, 0.20, 0.22, 0.18, 0.20, 0.15], [-0.17, -0.10, -0.12, -0.05], 200; dz = 0.002)
write_airfoil_csv("design_CST.csv", d.ap)                                    # CST weights, blunt trailing edge
fit = CSTDesign(AirfoilPoints(read_airfoil("coarse.csv")...), 6, 4; dz = 0)  # 6 upper, 4 lower weights
write_airfoil_csv("coarse_CST.csv", CSTDesign(fit, 300).ap)                  # 301 points
```

![CST fit of a coarse NACA 2412](docs/src/assets/cst.png)

The package ships a few airfoils in `joinpath(pkgdir(AirfoilGmsh), "data")`: SD7003, E387, NACA 6422 (blunt),
NACA 0012, NACA 0009, C-141A, E1098 and DU89.

### Structured C-mesh

The default mesh is a C-mesh of transfinite blocks. A refinement band `H_levels` thick wraps the airfoil and runs
along its wake to the outlet, with `N_levels` nodes across it, growing by `G` from the wall. The far-field blocks
grow outward by the `vertical` progression and downstream by the `shear` one.

The band's edge is an arc of radius `H_levels` around the leading edge, then a straight line to `H_levels` above
and below the trailing edge. A thick or cambered airfoil therefore needs a thicker band. `create_geofile` checks
that the band clears the airfoil and suggests a value if it does not. The default, 0.35 chords, clears every
airfoil in `data/`.

```julia
divs = DomainMeshDivisions(inlet = DomainDivision(40, 1.0),        # around the leading edge (x < 0.07 chords)
                           vertical = DomainDivision(35, 1.12),    # band -> far field, growing outward
                           shear = DomainDivision(50, 1.08),       # along the wake, growing downstream
                           airfoil_top = DomainDivision(100, 1.0), airfoil_bottom = DomainDivision(70, 1.0))
create_geofile("naca4412.csv", divs, DomainInfo(dimension = 2, AoA = 4.0),
               BoundaryLayer(H_levels = 0.2, N_levels = 30, G = 1.12))
```

![Structured C-mesh: domain with its physical groups, near field and leading edge](docs/src/assets/structured.png)

### Far field: curved or straight inlet

The inlet is a half circle of radius `C` by default; the limits are y = ±C and the outlet is x = L. With
`inlet_shape = :straight` the far field is the rectangle [-C, L] × [-C, C]. Add `inlet_corner = (x, y)` for the
rectangle [x, L] × [-y, y]. A blunt trailing edge gets one more block behind its base, with `edge` nodes across it.

```julia
create_geofile("NACA6422.csv", divs, DomainInfo(dimension = 2, inlet_shape = :straight, inlet_corner = (-3.0, 2.0)),
               BoundaryLayer(H_levels = 0.3, N_levels = 30, G = 1.12))
```

![Structured mesh with a straight inlet and a blunt trailing edge](docs/src/assets/structured_straight.png)

### 3D: extruded over the span, periodic in z

With `dimension = 3` the 2D mesh is extruded over the span `Hz` (in chords) in `nz` layers. Quadrilaterals become
hexahedra, and triangles become prisms split into tetrahedra. Each face at z = Hz is the periodic copy of its face at
z = 0, so GridapGmsh glues the two (periodic in z), the usual set-up for wall-resolved LES of an airfoil section.

```julia
create_geofile("E387.csv", DomainMeshDivisions(nz = DomainDivision(8, 1.0)),
               DomainInfo(dimension = 3, AoA = 6.0, Hz = 0.5, elements = :hex), BoundaryLayer())
```

![3D hexahedral mesh around the E387, periodic in z](docs/src/assets/mesh_3d.png)

### Hybrid mesh: boundary-layer field in an unstructured far field

With `hybrid = true` a Gmsh `BoundaryLayer` field grows `N_levels` stretched layers over `H_levels`, growing by `G`,
and the rest of the domain is unstructured. `HybridSizes` sets the sizes, in chords:

- the far field;
- a box around the wake;
- optionally, a box from the leading edge `upstream_length` chords upstream, to carry eddies from the inlet to the
  airfoil (synthetic turbulence). Where the box reaches the inlet, the inlet takes its size.

On the leading edge no element turns through more than `curv_turn_deg` degrees, so the nodes cluster at the nose.

```julia
create_geofile("sd7003s.csv", DomainMeshDivisions(airfoil_top = DomainDivision(120, 1.0), airfoil_bottom = DomainDivision(80, 1.0)),
               DomainInfo(dimension = 2, AoA = 4.0, elements = :tri, hybrid = true),
               BoundaryLayer(H_levels = 0.02, N_levels = 15, G = 1.15),
               HybridSizes(farfield = 0.5, wake = 0.04, upstream = 0.08, upstream_length = 6.0, upstream_width = 0.4))
```

![Hybrid mesh with a boundary-layer field: domain, near field, boundary layer at the nose](docs/src/assets/hybrid_field.png)

### All-quadrilateral hybrid meshes

GridapGmsh reads a single cell type per dimension. A boundary-layer field recombined into quadrilaterals always
leaves a few triangles at its front, so `create_geofile` warns about that combination. For quadrilaterals and
hexahedra, use `bl_mesh = :structured`:

- the boundary layer becomes a transfinite band around the airfoil;
- the band continues as a structured wake strip `strip_length` chords long, which widens to square cells where the
  unstructured mesh takes over;
- the unstructured part uses full-quad recombination with even edge counts on every curve, and comes out all quads,
  for sharp and blunt trailing edges alike.

With `upstream_mesh = :structured` the upstream box becomes a structured strip from the inlet. A structured block
joins it to the band around the leading edge, so the mesh is structured from the inlet to the airfoil, C-mesh style.

```julia
create_geofile("sd7003s.csv", divs,
               DomainInfo(dimension = 2, AoA = 4.0, elements = :quad, hybrid = true, bl_mesh = :structured,
                          upstream_mesh = :structured, inlet_shape = :straight, inlet_corner = (-3.0, 2.0)),
               BoundaryLayer(H_levels = 0.02, N_levels = 15, G = 1.15),
               HybridSizes(farfield = 0.5, wake = 0.04, wake_width = 0.15, upstream = 0.04, upstream_length = 3.0))
```

![All-quad hybrid mesh: structured band, wake strip and upstream strip fused at the leading edge](docs/src/assets/hybrid_band.png)

### A parametric `.geo`

Every value the mesh uses is a parameter of the `.geo`, listed under *Parameters* in the Gmsh GUI. Only the values
the mesh uses are written. `create_msh` overrides them at meshing time, so one `.geo` serves a whole angle-of-attack
sweep or a mesh-convergence study:

```julia
geo = create_geofile("naca0012.csv", DomainInfo(dimension = 2))
for α in 0:2:12
    create_msh(geo; params = Dict("AoA" => α), output = "naca0012_AoA$α.msh")
end
create_msh(geo; params = Dict("N_airfoil_top" => 400, "N_refinement" => 120), output = "fine.msh")
```

| Option | `.geo` parameter |
|---|---|
| `DomainInfo`: `AoA`, `C`, `L`, `inlet_corner`, `Hz` | `AoA`, `C`, `L`, `X_inlet` and `Y_limits`, `Hz` |
| `DomainMeshDivisions`: `airfoil_top`, `airfoil_bottom`, `edge`, `inlet`, `nz` | `N_airfoil_top`, `N_airfoil_bottom`, `N_edge`, `N_inlet`, `Nz` |
| `DomainMeshDivisions`: `vertical`, `shear` (structured) | `N_vertical`, `P_vertical`, `N_shear`, `P_shear` |
| `BoundaryLayer`: `H_levels`, `N_levels`, `G` | `Refinement_offset`, `N_refinement`, `P_refinement` |
| `HybridSizes` (hybrid) | `Size_farfield`, `Size_wake`, `Wake_length`, `Wake_width`, `Size_upstream`, `Upstream_length`, `Upstream_width`, `Upstream_gap`, `Strip_length`, `Curv_turn_deg` |

Some node counts of the hybrid mesh are computed by AirfoilGmsh when it writes the file: those of the structured
band, its wake strip and the upstream strip. Changing `Strip_length`, `Upstream_gap` or `Curv_turn_deg` in the GUI
moves the geometry but does not update those counts. Call `create_geofile` again for them.

### Physical groups and Gridap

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

The boundary is sorted by bounding box, so the groups stay right when the angle of attack or the domain is changed
in the GUI. Every boundary curve and point belongs to exactly one of `airfoil`, `inlet`, `outlet`, `limits`, `zm`
and `zp`, as Gridap needs to set Dirichlet conditions consistently; the corners shared by the inlet or outlet and
the limits belong to `limits`. In 3D, `zp` holds surfaces only: its curves and points are glued to their `zm` copies.

The sides of the airfoil, `airfoil_top`, `airfoil_bottom` and `airfoil_base`, split `airfoil` at the leading
edge of AirfoilTools (the point farthest from the trailing edge): each face of `airfoil` is in exactly one of
them, the leading edge is in `airfoil_top` and `airfoil_bottom`, and each corner of a blunt base is in its side
and in `airfoil_base`. They overlap `airfoil`, which GridapGmsh allows, so a solver can set its wall condition
on `airfoil` and take the pressure or the shape sensitivity per side. The split is the same on every mesh of
the same points, with no geometric rule: it is the leading edge of the points.

[`examples/07_gridap_potential_flow.jl`](examples/07_gridap_potential_flow.jl) solves potential flow around an
airfoil with these tags as boundary conditions.

### Boundary layer from the Reynolds number

```julia
bl = BoundaryLayer(2e5, 0.25)   # Re = 2e5, a band 0.25 chords thick
# BoundaryLayer(H_levels = 0.2504, N_levels = 62, G = 1.1, Reynolds = 200000.0, h0 = 7.5e-5)  (rounded here)
```

The first cell is placed at y⁺ ≈ 1 (`first_cell_height(Re) = √74 Re^(-13/14)` chords). A growth ratio between 1.1
and 1.2 and a number of layers are then chosen to fill the band, with at least 25 cells inside the boundary-layer
thickness `bl_height(Re, chord)`. See `boundary_layer_characteristics`.

### The meshes of VMSAdjoint

VMSAdjoint built two meshes with its own Gmsh code. These options make the same meshes with AirfoilGmsh, for its
default `meshref = 1`:

| | structured C-mesh, `elements = :quad` | unstructured triangles, `elements = :tri, hybrid = true` |
|---|---|---|
| `DomainInfo` | `C = 8.0, L = 8.0` | `C = 8.0, L = 8.0` |
| `BoundaryLayer` | `H_levels = 0.35, N_levels = 50, G = 1.15` | `H_levels = 0.02, N_levels = 29, G = 1.12` (first cell 1.05e-4) |
| `inlet` | `DomainDivision(25, 1.0)` | |
| `vertical` | `DomainDivision(20, 1.15)` | |
| `shear` | `DomainDivision(25, 1.1)` | |
| `airfoil_top`, `airfoil_bottom` | `DomainDivision(60, 1.0)`, `DomainDivision(35, 1.0)` | spacing 0.005: the surface length from x = 0.07 to the trailing edge / 0.005 + 1 (188 for a NACA 0012) |
| `HybridSizes` | | `farfield = 0.5, wake = 0.03, wake_length = 2.0, wake_width = 0.3, curv_turn_deg = 5.0` |

For `meshref ≠ 1`, multiply every node count except `vertical`'s 20 by `meshref` (structured), or divide the
spacing 0.005 and the sizes `farfield` and `wake` by it (unstructured); the boundary layer stays.

With VMSAdjoint's NACA 0012 and Gmsh 4.15.2, the structured mesh has 11220 quadrilaterals in both, and the smallest
angle is 54° here against 31°–35° in VMSAdjoint's mesh. The unstructured mesh has about 40000 triangles in both
(within 2%), with the smallest angle 1.2° against 1.1°, and the same mean quality. The geometry differs in
small ways: here the trailing edge is the one of the points, not (1, 0); the leading-edge block ends at x = 0.07
instead of 0.065; the corners of the C-mesh's band are above and below the trailing edge, not 0.5 chords behind
it; and the wake box is centred on the trailing edge (±0.3), not from y = −0.25 to 0.35.
[`examples/09_vmsadjoint_meshes.jl`](examples/09_vmsadjoint_meshes.jl) makes both meshes from points in memory, as
VMSAdjoint does.

## Export to STAR-CCM+

`export_cgns` writes a mesh as a CGNS file for Simcenter STAR-CCM+ and other solvers that read CGNS. Each physical
group becomes one boundary with the group's name: `inlet`, `outlet`, `limits`, `zm`, `zp`, and the airfoil as its
sides `airfoil_top`, `airfoil_bottom`, `airfoil_base` (or as one boundary `airfoil`, with `side_groups = false`).
The cells form the region `fluid`.

You need:
- **a Gmsh executable built with CGNS**, such as the official build from [gmsh.info](https://gmsh.info): download
  it, unzip it, and give the path of `gmsh` (`gmsh.exe` on Windows). The Gmsh library that comes with the package
  is built without CGNS;
- **HDF5.jl** (`using HDF5`), to name the boundaries after the groups. Without it, they keep Gmsh's names, `S_1` to
  `S_6`, and `export_cgns` prints which is which.

STAR-CCM+ imports volume meshes, so mesh in 3D. For a 2D case, mesh one cell thick and let STAR-CCM+ convert it:

```julia
using AirfoilGmsh, HDF5
ENV["AIRFOILGMSH_GMSH"] = "C:/gmsh-4.15.1-Windows64/gmsh.exe"      # or export_cgns(msh; gmsh_exe = "...")
csv = write_airfoil_csv("naca4412.csv", naca4("4412")...)

# 3D: hexahedra over a span of 0.2 chords
geo = create_geofile(csv, DomainMeshDivisions(nz = DomainDivision(8, 1.0)),
                        DomainInfo(dimension = 3, AoA = 4.0, elements = :hex, Hz = 0.2),
                        BoundaryLayer(H_levels = 0.2, N_levels = 40, G = 1.12))
export_cgns(create_msh(geo))                                        # -> naca4412_3D.cgns

# 2D: the all-quad hybrid mesh, one cell thick
geo = create_geofile(csv, DomainMeshDivisions(nz = DomainDivision(1, 1.0)),
                        DomainInfo(dimension = 3, AoA = 4.0, elements = :hex, Hz = 0.01,
                                   hybrid = true, bl_mesh = :structured),
                        BoundaryLayer(H_levels = 0.02, N_levels = 15, G = 1.15))
export_cgns(create_msh(geo))                                        # -> naca4412_3D_hybrid.cgns
```

Then, in STAR-CCM+:
1. *File > Import > Import Volume Mesh*, and select the `.cgns` file;
2. for a 2D case, *Mesh > Convert to 2D*, which uses `zm`, the face z = 0;
3. set the boundary types, for example: `airfoil` Wall, `inlet` Velocity Inlet, `outlet` Pressure Outlet, `limits`
   Free Stream or Symmetry Plane. In 3D, `zm` and `zp` match node for node and can be joined in a periodic
   interface.

Exporting CGNS from Gmsh itself gives one boundary per *entity* of the mesh: STAR-CCM+ then shows dozens of
boundaries, `S_1`, `S_2`, ..., instead of one per group. `export_cgns` writes the mesh again with one entity per
group before saving it as CGNS, then names the boundaries. The
[documentation](https://carlodev.github.io/AirfoilGmsh.jl/dev/export/) covers the details, and
[`examples/08_export_starccm.jl`](examples/08_export_starccm.jl) runs both cases.

## Options

`create_geofile(airfoil, divisions, domain, boundary_layer, [sizes]; dir, name)` takes the airfoil (a CSV file, an
`AirfoilPoints` or an AirfoilTools design) and the option sets below, `HybridSizes` only for a hybrid mesh, and
returns the path of the `.geo`: next to the CSV file, or in the current folder, unless `dir` and `name` say
otherwise. A single option set also works, e.g. `create_geofile(csv, domain)`; the
others keep their defaults. The option sets are immutable: each has a keyword constructor and a copy-with-changes
constructor, e.g. `DomainInfo(info; AoA = 8.0)`.

**`DomainInfo`**: the domain and the kind of mesh

| Field | Default | Meaning |
|---|---|---|
| `AoA` | `0.0` | angle of attack in degrees; the free stream is along +x |
| `chord` | `1.0` | chord of the airfoil in the CSV file (trailing edge at x = chord) |
| `C`, `L` | `6chord` | inlet radius and limits y = ±C; outlet x = L |
| `dimension` | `3` | 2 or 3 |
| `elements` | `QUAD()` | `QUAD()`/`TRI()` in 2D, `HEX()`/`TETRA()` in 3D (or `:quad`, `:tri`, `:hex`, `:tetra`) |
| `Hz` | `0.2` | span in chords (3D) |
| `hybrid` | `false` | structured C-mesh, or hybrid mesh |
| `inlet_shape` | `:curved` | `:curved` or `:straight` |
| `inlet_corner` | `nothing` | top inlet corner `(x, y)` of a straight inlet |
| `bl_mesh` | `:field` | hybrid boundary layer: Gmsh `:field`, or `:structured` band (all quads) |
| `upstream_mesh` | `:unstructured` | hybrid upstream box: `:unstructured`, or `:structured` strip from the inlet |

**`DomainMeshDivisions`**: nodes per family of curves, `DomainDivision(nodes, progression)`

| Field | Default | Curves |
|---|---|---|
| `airfoil_top`, `airfoil_bottom` | `(200, 1.0)`, `(50, 1.0)` | upper and lower surface, x = 0.07 chords to the trailing edge |
| `inlet` | `(30, 1.0)` | leading-edge spline (x < 0.07); in the structured mesh also the band arc and the inlet |
| `edge` | `(7, 1.0)` | base of a blunt trailing edge |
| `vertical` | `(30, 1.1)` | structured: band → far field, growing outward |
| `shear` | `(30, 1.2)` | structured: along the wake, growing downstream |
| `nz` | `(16, 1.0)` | layers across the span (3D) |

**`BoundaryLayer`**: `H_levels = 0.35` thick, `N_levels = 80` nodes across, growth `G = 1.12`. In the structured
mesh it is the refinement band; in the hybrid mesh it is the wall layer, typically a few percent of the chord.

**`HybridSizes`** (hybrid only, lengths in chords)

| Field | Default | Meaning |
|---|---|---|
| `farfield` | `0.5` | size away from the airfoil and the boxes |
| `wake`, `wake_length`, `wake_width` | `0.03`, `2.0`, `0.3` | size, length and half-height of the wake box |
| `upstream`, `upstream_length`, `upstream_width` | `0.03`, `0.0`, `0.3` | the same for the upstream box (`upstream_length = 0` switches it off) |
| `upstream_gap` | `0.5` | structured upstream strip: where it ends, ahead of the leading edge |
| `strip_length` | `0.5` | structured band: length of its wake strip |
| `curv_turn_deg` | `5.0` | largest turn of a leading-edge element, degrees (0: `inlet` uniform nodes) |

Every option is checked before anything is written. A clear `ArgumentError` names the option to change, for example
when the band does not fit in the domain or the upstream strip cannot reach the inlet.

## Examples

| Script | Shows |
|---|---|
| [`01_quickstart.jl`](examples/01_quickstart.jl) | NACA 0012 → `.geo` → `.msh` → Gridap model; an angle-of-attack sweep |
| [`02_airfoil_coordinates.jl`](examples/02_airfoil_coordinates.jl) | CSV, `.dat` from the web, NACA 4-digit, CST design and CST fit |
| [`03_structured_mesh.jl`](examples/03_structured_mesh.jl) | Structured C-mesh: node counts, band, inlets, blunt trailing edge, 3D |
| [`04_hybrid_mesh.jl`](examples/04_hybrid_mesh.jl) | Hybrid mesh with a boundary-layer field, wake and upstream boxes |
| [`05_hybrid_all_quad.jl`](examples/05_hybrid_all_quad.jl) | All-quad hybrid meshes: structured band, upstream strip, hexahedra |
| [`06_boundary_layer_sizing.jl`](examples/06_boundary_layer_sizing.jl) | Boundary layer from the Reynolds number |
| [`07_gridap_potential_flow.jl`](examples/07_gridap_potential_flow.jl) | Potential flow in Gridap with the physical groups |
| [`08_export_starccm.jl`](examples/08_export_starccm.jl) | CGNS files for STAR-CCM+: a 3D mesh, and a one-layer mesh for 2D |
| [`09_vmsadjoint_meshes.jl`](examples/09_vmsadjoint_meshes.jl) | VMSAdjoint's structured and unstructured meshes, from points in memory |

```bash
julia --project=examples -e 'using Pkg; Pkg.develop(path = "."); Pkg.instantiate()'
julia --project=examples examples/01_quickstart.jl
```

[`examples/meshes/`](examples/meshes) holds two small sample meshes with their `.geo` files.

## Tests

```julia
using Pkg; Pkg.test("AirfoilGmsh")
```

The suite covers the options, coordinate files, airfoil features, CST, boundary-layer sizing and the `.geo` writer.
It also meshes structured and hybrid cases in 2D and 3D and loads every mesh in Gridap. It then checks:

- the cell type;
- the physical groups;
- the domain area and the airfoil perimeter;
- that every boundary vertex is in exactly one group, through the Dirichlet DOF counts;
- periodicity in z.

## Upgrading from 0.2

Version 0.3 builds on AirfoilTools, which now reads the coordinates and finds the trailing and leading edge.
`AirfoilParams` and the other airfoil-feature functions are gone, and the CST helpers are deprecated in favour of
AirfoilTools' `CSTDesign`. `create_geofile` returns only the path of the `.geo`. The options are immutable (copy
them with changes: `DomainInfo(info; AoA = 8.0)`), and the node counts are in snake_case:
`DomainMeshDivisions(airfoil_top = ..., inlet = ...)`. The old names still work, with a deprecation warning.
See [NEWS.md](NEWS.md).

## Upgrading from 0.1

Version 0.2 is a rewrite. See [NEWS.md](NEWS.md) for the full list of changes. The main ones are:

- hybrid meshes;
- straight inlets;
- `create_msh` and `element_counts`;
- `naca4`, `dat_to_csv` and `cst_fit`;
- a much lighter dependency set: no Gridap, Plots or Optimization at load time.

## Related packages

- [AirfoilTools](https://github.com/carlodev/AirfoilTools.jl): the airfoil geometry AirfoilGmsh is built on
  (coordinates, NACA airfoils, CST and other parametrizations).
- [SegregatedVMSSolver](https://github.com/carlodev/SegregatedVMSSolver.jl): a flow solver on Gridap. Its boundary
  conditions read the physical groups of AirfoilGmsh by name (`airfoil`, `inlet`, `outlet`, `limits`).
- [VMSAdjoint](https://github.com/carlodev/VMSAdjoint.jl): adjoint-based shape optimization on SegregatedVMSSolver,
  which meshes each design with AirfoilGmsh.

SegregatedVMSSolver's README lists all of them
([Ecosystem](https://github.com/carlodev/SegregatedVMSSolver.jl#ecosystem)).

## Acknowledgments

The CST implementation of version 0.2 (now in AirfoilTools) was inspired by P. S. Palar, *Airfoil generation using
CST parameterization method*, MATLAB Central File Exchange (2023). Airfoil coordinates in `data/` come from the
[UIUC Airfoil Coordinates Database](https://m-selig.ae.illinois.edu/ads/coord_database.html).

## License

[MIT](LICENSE) © Carlo Brunelli
