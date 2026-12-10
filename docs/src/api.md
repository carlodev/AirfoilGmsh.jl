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

```@docs
read_airfoil
write_airfoil_csv
dat_to_csv
from_url_to_csv
naca4
```

## Airfoil features

```@docs
AirfoilParams
AirfoilPoints
get_airfoil_features
get_coordinates
is_sharp
get_airfoil_name
```

## Boundary layer from the Reynolds number

```@docs
first_cell_height
bl_height
boundary_layer_characteristics
```

## CST airfoils

```@docs
CST_airfoil
cst2csv
cst_fit
increase_resolution_airfoil
get_airfoil_coordinates
get_airfoil_coordinates_
```

The functions that are not exported are documented in [Internals](internals.md).
