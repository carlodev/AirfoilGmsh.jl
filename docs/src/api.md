# API reference

```@meta
CurrentModule = AirfoilGmsh
```

```@docs
AirfoilGmsh
```

## Meshes

```@docs
create_geofile
create_msh
element_counts
export_cgns
```

## Options

```@docs
DomainInfo
DomainMeshDivisions
DomainDivision
BoundaryLayer
HybridSizes
ElementShape
QUAD
TRI
HEX
TETRA
```

## Coordinate files

These functions come from [AirfoilTools](https://github.com/carlodev/AirfoilTools.jl), re-exported, and are
documented there. See [Airfoil coordinates](airfoils.md).

| Name | What it is |
|:-----|:-----------|
| `AirfoilPoints(x, y)`, `AirfoilPoints(xu, yu, xl, yl)` | the airfoil type: the upper and the lower surface, from the leading edge |
| `read_airfoil(filename) -> (x, y)` | the points of a CSV file |
| `write_airfoil_csv(filename, x, y)`, `write_airfoil_csv(filename, ap)` | the CSV file that `create_geofile` reads |
| `dat_to_csv(datfile, [csvfile])` | a Selig or Lednicer `.dat` file to CSV |
| `from_url_to_csv(url, [output])` | the same, for a `.dat` file on the web |
| `naca4(code; n = 100) -> (x, y)` | a NACA 4-digit airfoil, `2n + 1` points in Selig order |
| `cst_fit(x, y, n; dz = 0, N1 = 0.5, N2 = 1) -> w` | the `n` CST weights of one surface, fitted by least squares |

## Boundary layer from the Reynolds number

```@docs
first_cell_height
bl_height
boundary_layer_characteristics
```

## Deprecated

The CST helpers of 0.2. CST airfoils are AirfoilTools' `CSTDesign` now.

```@docs
CST_airfoil
cst2csv
increase_resolution_airfoil
```

The functions that are not exported are documented in [Internals](internals.md).
