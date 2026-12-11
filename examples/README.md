# AirfoilGmsh examples

Each script is a commented walk through one feature. Run them from the repository folder, in the environment of
this folder (AirfoilGmsh, Gridap, GridapGmsh, HDF5 and Plots):

```bash
julia --project=examples -e 'using Pkg; Pkg.develop(path = "."); Pkg.instantiate()'   # once
julia --project=examples examples/01_quickstart.jl
```

Every file they write goes to `examples/output/`. Meshing uses the Gmsh library that comes with AirfoilGmsh, so
Gmsh does not need to be installed. Only `08_export_starccm.jl` needs a Gmsh executable built with CGNS, such as the
official build from [gmsh.info](https://gmsh.info), to write CGNS files:

```bash
julia --project=examples examples/08_export_starccm.jl C:/path/to/gmsh.exe
```

| Script | Shows |
|---|---|
| [`01_quickstart.jl`](01_quickstart.jl) | NACA 0012 → `.geo` → `.msh` → Gridap model; an angle-of-attack sweep from one `.geo` |
| [`02_airfoil_coordinates.jl`](02_airfoil_coordinates.jl) | CSV files, `.dat` files from the web (Selig and Lednicer), NACA 4-digit airfoils, CST design, CST fit of coarse data |
| [`03_structured_mesh.jl`](03_structured_mesh.jl) | The structured C-mesh: node counts, refinement band, curved and straight inlet, blunt trailing edge, 3D periodic hexahedra |
| [`04_hybrid_mesh.jl`](04_hybrid_mesh.jl) | Hybrid mesh with a Gmsh boundary-layer field: wake box, upstream box to the inlet, curvature sizing, triangles and tetrahedra |
| [`05_hybrid_all_quad.jl`](05_hybrid_all_quad.jl) | All-quad hybrid meshes: structured band and wake strip, blunt trailing edge, structured upstream strip fused with the band, hexahedra |
| [`06_boundary_layer_sizing.jl`](06_boundary_layer_sizing.jl) | First cell height, growth ratio and layers from the Reynolds number |
| [`07_gridap_potential_flow.jl`](07_gridap_potential_flow.jl) | Potential flow around an airfoil in Gridap, with the physical groups as boundary conditions |
| [`08_export_starccm.jl`](08_export_starccm.jl) | CGNS files for STAR-CCM+, one named boundary per physical group: a 3D structured mesh, and a one-layer all-quad hybrid mesh for a 2D case |
| [`09_vmsadjoint_meshes.jl`](09_vmsadjoint_meshes.jl) | The two meshes VMSAdjoint used, made with AirfoilGmsh options from points in memory, and how they compare with VMSAdjoint's own |

`meshes/` holds two small sample meshes and their `.geo` files, to open in Gmsh without running anything: a
structured C-mesh around the NACA 0012 and an all-quad hybrid mesh around the SD7003. Both are 2D quadrilateral meshes.
[`meshes/make_samples.jl`](meshes/make_samples.jl) makes them again.
