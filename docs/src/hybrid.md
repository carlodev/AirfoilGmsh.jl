# Hybrid meshes

With `DomainInfo(hybrid = true)` the mesh has a thin boundary layer at the wall, inside an unstructured far field.
Its element sizes are set by [`HybridSizes`](@ref), in chords:
- `farfield` away from the airfoil;
- `wake` in a box around the wake, `wake_length` long and `wake_width` high on each side;
- `upstream` in a box ahead of the leading edge, `upstream_length` long and `upstream_width` high on each side. The
  box is off by default (`upstream_length = 0`). It carries eddies from the inlet to the airfoil, for example with
  synthetic inflow turbulence, and where it reaches the inlet, the inlet takes its size.

On the leading edge, curvature sizing keeps every element within `curv_turn_deg` degrees of turn, so the nodes
cluster at the nose. With `curv_turn_deg = 0` the leading-edge spline has `Inlet` uniform nodes instead.

The boundary layer is set by [`BoundaryLayer`](@ref):
- `H_levels` is its thickness, typically a few percent of the chord (not the much thicker refinement band of the
  structured mesh);
- `N_levels` is the number of nodes across it;
- `G` is the growth of its cells.

The boundary layer itself is meshed in one of two ways, chosen by `bl_mesh`.

## Boundary-layer field (`bl_mesh = :field`)

The default: a Gmsh `BoundaryLayer` field grows the stretched layers from the wall, and the rest of the domain is
meshed around them. Use it with triangles (`elements = :tri`) in 2D and tetrahedra (`:tetra`) in 3D.

```julia
divs = DomainMeshDivisions(Airfoil_Top = DomainDivision(120, 1.0), Airfoil_Bottom = DomainDivision(80, 1.0))
info = DomainInfo(dimension = 2, AoA = 4.0, elements = :tri, hybrid = true)
bl = BoundaryLayer(H_levels = 0.02, N_levels = 15, G = 1.15)
sizes = HybridSizes(farfield = 0.5, wake = 0.04, upstream = 0.08, upstream_length = 6.0, upstream_width = 0.4)
_, geo = create_geofile("sd7003s.csv", divs, info, bl, sizes)
create_msh(geo)
```

![Hybrid mesh with a boundary-layer field: domain, near field, boundary layer at the nose](assets/hybrid_field.png)

!!! warning "Quadrilaterals with a boundary-layer field"
    Gmsh's recombination of a boundary-layer field into quadrilaterals always leaves a few triangles (prisms in 3D)
    at the front of the field. Their number changes from run to run, and GridapGmsh, which reads one cell type,
    cannot load such a mesh. `create_geofile` warns about this combination. Use `bl_mesh = :structured` for
    quadrilaterals and hexahedra.

## Structured band (`bl_mesh = :structured`): all quadrilaterals

The boundary layer becomes a transfinite band around the airfoil:
- the band continues as a structured wake strip, `strip_length` chords long, which widens to square cells at its
  end, where the unstructured mesh takes over;
- the rest of the domain is meshed with full-quad recombination, with an even number of edges on every curve.

The result has only quadrilaterals (hexahedra in 3D), for sharp and blunt trailing edges alike.

```julia
info = DomainInfo(dimension = 2, AoA = 4.0, elements = :quad, hybrid = true, bl_mesh = :structured)
sizes = HybridSizes(farfield = 0.5, wake = 0.04, wake_width = 0.15, strip_length = 0.5)
_, geo = create_geofile("sd7003s.csv", divs, info, bl, sizes)
element_counts(create_msh(geo))      # Dict("Quadrilateral" => ...)
```

## Structured upstream strip (`upstream_mesh = :structured`)

With `upstream_mesh = :structured` the upstream box becomes a structured strip:
- it runs from the inlet to `upstream_gap` chords ahead of the leading edge, with cells `upstream` long;
- the box must reach the inlet, so `upstream_length` must be at least the distance from the leading edge to the
  inlet.

With `bl_mesh = :structured`, a structured block joins the strip to the band around the leading edge, so the mesh
is structured from the inlet to the airfoil, C-mesh style.

```julia
info = DomainInfo(dimension = 2, AoA = 4.0, elements = :quad, hybrid = true, bl_mesh = :structured,
                  upstream_mesh = :structured, inlet_shape = :straight, inlet_corner = (-3.0, 2.0))
sizes = HybridSizes(farfield = 0.5, wake = 0.04, wake_width = 0.15, upstream = 0.04, upstream_length = 3.0)
create_geofile("sd7003s.csv", divs, info, bl, sizes)
```

![All-quad hybrid mesh: structured band, wake strip and upstream strip fused at the leading edge](assets/hybrid_band.png)

## 3D

With `dimension = 3` the hybrid mesh is extruded over the span like the structured one: hexahedra from
`bl_mesh = :structured`, tetrahedra from triangles, periodic in z.

```julia
info3 = DomainInfo(info; dimension = 3, Hz = 0.2, elements = :hex)
create_geofile("sd7003s.csv", DomainMeshDivisions(divs; Nz = DomainDivision(4, 1.0)), info3, bl, sizes)
```

## Checks

The hybrid options are checked before anything is written. For example, `create_geofile` rejects:
- a band too thick for the concave part of the airfoil;
- a band or wake strip that crosses itself or leaves the domain;
- an upstream strip that cannot reach the inlet.

It warns when `H_levels` looks like the refinement band of a structured mesh rather than a boundary layer.
