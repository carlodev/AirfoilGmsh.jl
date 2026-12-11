# Release notes

## v0.3.0 (unreleased)

AirfoilGmsh is now meshing only, built on [AirfoilTools](https://github.com/carlodev/AirfoilTools.jl). AirfoilTools
reads and writes the coordinates, finds the trailing and leading edge, and holds the CST airfoils.

### New

- **Meshing from memory.** `create_geofile` takes an `AirfoilPoints` or an AirfoilTools design (`CSTDesign`, ...)
  as well as a CSV file: nothing is read or written but the `.geo`. Its mesh is the mesh of the same points read
  from a CSV file.
- `create_geofile(...; dir, name)` writes `<dir>/<name>_2D.geo` (and so on). For a CSV file the defaults are its
  folder and its name, as before; for points and designs the current folder and the airfoil name (`"airfoil"` if it
  has none). `dir` is made if needed.
- **The sides of the airfoil** as physical groups, on top of `airfoil`: `airfoil_top` (tag 7), `airfoil_bottom` (8)
  and, for a blunt trailing edge, `airfoil_base` (9), each with its curves and their end points (in 3D: the surfaces
  extruded from them, with their curves and points). They split `airfoil` at the leading edge of AirfoilTools: each
  face of `airfoil` is in one of them, the leading edge (a line along the span in 3D) is in both `airfoil_top` and
  `airfoil_bottom`, and each corner of a blunt base in its side and in the base. The other
  groups are unchanged.
- `export_cgns(...; side_groups = true)`: the airfoil is exported as its sides (default) or, with `false`, as one
  boundary `airfoil`. A face can be in one CGNS boundary only.
- **Reading on several processes** is tested: GridapGmsh reads a structured and two hybrid meshes on 4 parts, with
  every group on every part (documented in "Meshing, parameters and Gridap").
- **The options that give VMSAdjoint's two meshes** (its structured C-mesh and its unstructured triangles) are in
  the README and the docs, with `examples/09_vmsadjoint_meshes.jl`: the same node and element counts for the
  structured mesh, within 2 % for the triangles.

### Changed

- **The airfoil is read by AirfoilTools** (`AirfoilPoints`).
  - The trailing edge is found from the geometry, with tolerances, instead of from the points at exactly x = chord.
    A blunt trailing edge is two end points across the chord. A closing point within 0.5 % of the chord is dropped,
    as before.
  - The exact check that the file starts or ends at x = chord is gone. Instead, the chord of the points (leading
    edge to trailing edge) must match `DomainInfo(chord = ...)` within 1 %.
  - The `.geo` files have the same points, in the same order, as in 0.2.
- **The leading-edge spline is split at the leading edge** into two curves (the boundary of `airfoil_top` and
  `airfoil_bottom`), with OpenCASCADE `BooleanFragments`, so it is the same curve as before. The structured mesh keeps
  its blocks and node counts: the `N_inlet` nodes of the spline are shared by length between its halves, with a node
  on the leading edge. With `HybridSizes(curv_turn_deg = 0)` the hybrid mesh does the same (each half rounded to an
  odd count for quadrilaterals). The structured band of the hybrid mesh is split at the leading edge of AirfoilTools
  (before: the point of the spline with the smallest x, the same point for every airfoil in `data/`).
  `DomainMeshDivisions(inlet = ...)` needs at least 3 nodes where it is used.
- `read_airfoil`, `write_airfoil_csv`, `dat_to_csv`, `from_url_to_csv`, `naca4` and `cst_fit` are AirfoilTools'
  functions, re-exported, so scripts that use them keep working. `write_airfoil_csv(filename, ap)` also writes an
  `AirfoilPoints`.
- `AirfoilPoints` is now AirfoilTools' airfoil type, re-exported: the upper and the lower surface from the leading
  edge (`xu`, `yu`, `xl`, `yl`), built with `AirfoilPoints(read_airfoil(file)...)` or `AirfoilPoints(naca4("0012")...)`.
  It is the airfoil type of AirfoilTools, AirfoilGmsh and VMSAdjoint.
- Dependencies: AirfoilTools and Gmsh (HDF5 stays a weak dependency). Downloads and LinearAlgebra are gone.
- **Gmsh 4.15**: the Gmsh library that comes with Gmsh.jl (`gmsh_jll`) must be a 4.15 release, set in `[compat]`
  through a weak dependency on `gmsh_jll` (no new dependency). Splitting the leading-edge spline fails on 4.13,
  and keeping one minor version keeps the meshes the same from one installation to the next.
- Julia 1.12 or later.

### Breaking changes

- `create_geofile` returns the path of the `.geo` file, instead of the closed stream it was written with and the
  path: `_, geo = create_geofile(...)` becomes `geo = create_geofile(...)`.
- The curve tags of the `.geo` after the airfoil change (the leading edge is two curves). The physical groups do not
  depend on them.
- `export_cgns` exports the airfoil as its sides by default; `side_groups = false` gives the single
  boundary `airfoil` of 0.2.
- AirfoilGmsh's own `AirfoilPoints` (a Selig matrix with leading- and trailing-edge indices) is replaced by
  AirfoilTools' type of the same name, see above. Its fields `coordinates`, `num`, `leading_edge` and
  `trailing_edge` are gone.
- Removed `AirfoilParams`, `get_airfoil_features`, `get_coordinates`, `is_sharp` and `get_airfoil_name`. Use
  AirfoilTools: `ap = AirfoilPoints(read_airfoil(file)...)`, then `is_sharp(ap)`, `trailing_edge(ap)`, `selig(ap)`,
  `chord(ap)`. The mesh uses an internal `GeoAirfoil`.
- Removed `get_airfoil_coordinates` and `get_airfoil_coordinates_`. Use `AirfoilPoints(read_airfoil(file)...)`:
  its fields `xu`, `yu`, `xl`, `yl` are the two surfaces, from the leading edge.
- **The options are immutable**: `DomainInfo`, `DomainMeshDivisions`, `DomainDivision`, `BoundaryLayer` and
  `HybridSizes`. Instead of `info.AoA = 8.0`, make a copy with changes: `info = DomainInfo(info; AoA = 8.0)`.
- **`DomainMeshDivisions` fields in snake_case**: `inlet`, `vertical`, `shear`, `airfoil_top`, `airfoil_bottom`,
  `edge`, `nz` (were `Inlet`, `Vertical`, `Shear`, `Airfoil_Top`, `Airfoil_Bottom`, `Edge`, `Nz`). The old keywords
  still work, with a deprecation warning; reading a field needs the new name (`divs.airfoil_top`). An unknown
  keyword is an `ArgumentError`. The `.geo` parameters keep their names (`N_airfoil_top`, `Nz`, ...).
- `BoundaryLayer`: `N_levels` (a number of nodes) is an `Int`, `G` and `Reynolds` are `Float64`s.
  `BoundaryLayer(N_levels = 40.5)` is an error.

### Deprecated

- The keywords of `DomainMeshDivisions` in 0.2 (`Inlet`, `Airfoil_Top`, ...): use `inlet`, `airfoil_top`, ...

- `CST_airfoil`, `cst2csv` and `increase_resolution_airfoil` are now thin wrappers on AirfoilTools' `CSTDesign`
  (which takes the upper weights first), and will be removed:
  - `CST_airfoil(wl, wu, dz, N)` → `selig(CSTDesign(wu, wl, N; dz).ap)[1:2]`;
  - `cst2csv(wl, wu, dz, N; airfoil_name)` → `write_airfoil_csv("$(airfoil_name)_CST.csv", CSTDesign(wu, wl, N; dz).ap)`;
  - `increase_resolution_airfoil(file, N; n_upper, n_lower)` →
    `CSTDesign(CSTDesign(AirfoilPoints(read_airfoil(file)...), n_upper, n_lower; dz = 0), N)`. The fit is now done
    in the design frame of the airfoil (unit chord), so its weights differ slightly from those of 0.2.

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
