# Release notes

## v0.2.0

A rewrite of the package. The `.geo` writer, the meshes and the API are new; the old keyword interface of
`create_geofile` is gone.

### New

- **Option sets** for `create_geofile`: `DomainInfo`, `DomainMeshDivisions` (with `DomainDivision`),
  `BoundaryLayer` and `HybridSizes`. Each has keyword defaults and a copy-with-changes constructor, e.g.
  `DomainInfo(info; AoA = 8.0)`.
- **Hybrid meshes** (`DomainInfo(hybrid = true)`): a boundary layer inside an unstructured far field.
  - The far field is refined in a box around the wake and, optionally, in a box from the inlet to the leading edge.
  - The boundary layer is either a Gmsh boundary-layer field or a structured band with a wake strip
    (`bl_mesh = :structured`). The band keeps the mesh all quadrilaterals (hexahedra in 3D).
  - An optional structured upstream strip (`upstream_mesh = :structured`) is fused with the band at the leading edge.
- **Straight inlet** (`inlet_shape = :straight`, `inlet_corner = (x, y)`) besides the curved one.
- **Blunt trailing edges** in every mesh, and in 3D both **hexahedra and tetrahedra**, periodic in z.
- **Parametric `.geo`**: the angle of attack, the domain, node counts and sizes are Gmsh GUI parameters.
- **`create_msh`**: meshes a `.geo` with the bundled Gmsh library and can override its parameters.
- **`element_counts`**: counts the elements of each type in a mesh.
- **`export_cgns`**: writes a mesh as CGNS, e.g. for STAR-CCM+, with one boundary per physical group.
  - The file is written by a Gmsh executable built with CGNS.
  - With HDF5.jl loaded (a package extension), the boundaries are named after the groups.
  - Documented in the new page *Export to STAR-CCM+* and in `examples/08_export_starccm.jl`.
- **Physical groups for Gridap**: `airfoil`, `inlet`, `outlet`, `limits`, `zm`, `zp` and `fluid`.
  - Every boundary curve and point belongs to exactly one group.
  - The groups are sorted by bounding box, so they stay right when the parameters change.
- **Airfoil coordinates**:
  - `naca4` gives NACA 4-digit airfoils, and `dat_to_csv` reads Selig and Lednicer `.dat` files.
  - `write_airfoil_csv` writes coordinates to a CSV file.
  - `from_url_to_csv` also reads the Lednicer format and Unix line ends, and takes the name of the CSV file, as
    `output = ...` or as the second argument (from PR #6 by Bart Janssens).
  - CSV files may have any separator, a header or none, and run clockwise.
- **`cst_fit`**: fits CST weights by linear least squares.
- **`BoundaryLayer(Re, H)`**: sizes the boundary layer from the Reynolds number. It joins `first_cell_height` and
  `bl_height`.
- **Errors and warnings**: the options are checked before anything is written. Bad options raise an `ArgumentError`
  that names the option to change.
  - The structured mesh checks that its refinement band clears the airfoil. The band's edge is straight from the
    leading edge to the trailing edge, so a thin band could cut through a thick or cambered airfoil. The error
    suggests a thick enough band.
- **Fixed**: the refinement band and the wake of the structured mesh for a chord other than 1.
- A test suite that loads every kind of mesh in Gridap, documentation, examples and mesh images.

### Breaking changes

- `create_geofile(filename; Reynolds, h0, chord, dimension, elements, ...)` is now
  `create_geofile(filename, divisions, domain, boundary_layer, [sizes])`. Two changes:
  - the cell type is `DomainInfo(elements = QUAD())`, or `:quad`, `:tri`, `:hex`, `:tetra`;
  - the default dimension is 3: pass `DomainInfo(dimension = 2)` for a 2D mesh.
- `increase_resolution_airfoil(filename, N; dz, n_lower, n_upper, N1, N2, write_cst)` fits the weights exactly with
  `cst_fit`, with no optimizer. The `w0`, `maxiters` and `maxtime` keywords are gone. It returns `(x, y, wl, wu)` and
  writes `<airfoil>_CST.csv` when `write_cst = true`.
- `CST_airfoil(wl, wu, dz, N)` requires an even `N` (it returns `N + 1` points).
- `refinement_parameters` is replaced by `BoundaryLayer(Re, H)` and `boundary_layer_characteristics`.
- Removed: the low-level `.geo` helpers `start_writing`, `addPoint`, `addLine`, `addSpline`, `addCirc`, `addLoop`,
  `addPlaneSurface`, `TransfiniteCurve`, `TransfiniteSurfaces`, `RecombineSurfaces`, `addPhysicalGroup`,
  `map_entities` and the like.
- Dependencies: only Downloads, Gmsh and LinearAlgebra. CSV, DataFrames, Plots, Gridap, GridapGmsh, Optimization,
  Optim, XLSX, FileIO, Chain and Parameters are no longer needed. Loading is much faster.
  - Gridap and GridapGmsh are now used only in the tests and the examples.
  - Gridap also exports `QUAD`, `TRI`, `HEX` and `TETRA`: with both loaded, write `AirfoilGmsh.QUAD()` or `:quad`.
- Julia 1.10 or later.
