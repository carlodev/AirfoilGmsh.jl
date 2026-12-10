# Structured C-mesh

The default mesh (`DomainInfo(hybrid = false)`) is a C-mesh of transfinite blocks:
- a refinement band wraps the airfoil and runs along its wake to the outlet;
- far-field blocks fill the rest of the domain.

In 2D the cells are all quadrilaterals, or all triangles with `elements = :tri`. In 3D they are hexahedra or
tetrahedra.

![Structured C-mesh: domain with its physical groups, near field and leading edge](assets/structured.png)

## Node counts and growth

[`DomainMeshDivisions`](@ref) sets the nodes on each family of curves with
[`DomainDivision`](@ref)`(nodes, progression)`:

| Field | Curves | Progression |
|---|---|---|
| `Airfoil_Top`, `Airfoil_Bottom` | upper and lower surface, from x = 0.07 chords to the trailing edge | – |
| `Inlet` | the leading-edge spline (x < 0.07), the band arc around it and the inlet arc | – |
| `Edge` | across a blunt trailing edge | – |
| `Vertical` | from the refinement band out to the far field | growing outward |
| `Shear` | along the wake, from the trailing edge to the outlet | growing downstream |
| `Nz` | layers across the span (3D) | – |

The refinement band is set by [`BoundaryLayer`](@ref):
- it is `H_levels` thick (in chords);
- it has `N_levels` nodes across;
- its cells grow by `G` from the wall, so the first cell is `H_levels (G - 1) / (G^(N_levels - 1) - 1)` high.

The band's edge is an arc of radius `H_levels` around the leading edge, then a straight line to `H_levels` above
and below the trailing edge. A thick or cambered airfoil therefore needs a thicker band: the NACA 6422 below needs
at least 0.19 chords, the NACA 4412 0.11. `create_geofile` checks that the band clears the airfoil by at least 10 % of
its thickness, and suggests a value when it does not. The default, 0.35 chords, clears every airfoil in `data/`
from -10° to 15°.

```julia
divs = DomainMeshDivisions(
    Inlet          = DomainDivision(40, 1.0),
    Vertical       = DomainDivision(35, 1.12),
    Shear          = DomainDivision(50, 1.08),
    Airfoil_Top    = DomainDivision(100, 1.0),
    Airfoil_Bottom = DomainDivision(70, 1.0),
)
bl = BoundaryLayer(H_levels = 0.2, N_levels = 30, G = 1.12)
_, geo = create_geofile("naca4412.csv", divs, DomainInfo(dimension = 2, AoA = 4.0), bl)
create_msh(geo)
```

The angle of attack `AoA` (degrees) rotates the airfoil inside the domain, so the free stream stays along +x. The
refinement band behind the trailing edge follows the chord line to the outlet.

## Far field: curved or straight inlet

By default the inlet is a half circle of radius `C` around the leading edge, the limits are y = ±C and the outlet
is x = L (all in chords, 6 by default).

With `inlet_shape = :straight` the far field is the rectangle [-C, L] × [-C, C]. Add `inlet_corner = (x, y)`, the
top inlet corner, for the rectangle [x, L] × [-y, y].

## Blunt trailing edges

When the airfoil has two points at x = chord, the trailing edge is blunt. A block behind its base carries the band
down the wake, with `Edge` nodes across it.

```julia
info = DomainInfo(dimension = 2, inlet_shape = :straight, inlet_corner = (-3.0, 2.0))
create_geofile("NACA6422.csv", divs, info, BoundaryLayer(H_levels = 0.3, N_levels = 30, G = 1.12))
```

![Structured mesh with a straight inlet and a blunt trailing edge](assets/structured_straight.png)

## 3D: extruded over the span, periodic in z

With `dimension = 3` the 2D mesh is extruded over the span `Hz` (in chords) in `Nz` layers. Quadrilaterals become
hexahedra, and triangles become prisms split into tetrahedra. Each face at z = Hz is the periodic copy of its face
at z = 0, so GridapGmsh glues the two and the model is periodic in z.

```julia
create_geofile("E387.csv", DomainMeshDivisions(Nz = DomainDivision(8, 1.0)),
               DomainInfo(dimension = 3, AoA = 6.0, Hz = 0.5, elements = :hex), BoundaryLayer())
```

![3D hexahedral mesh around the E387, periodic in z](assets/mesh_3d.png)

## Checks

[`create_geofile`](@ref) checks the options before it writes anything, and an `ArgumentError` names the option to
change. It rejects, for example:
- a refinement band that cuts through the airfoil, or nearly touches it;
- limits that do not enclose the refinement band at the given angle of attack;
- an inlet too close to the band around the leading edge;
- an `inlet_corner` that is not ahead of and above the airfoil;
- options of the hybrid mesh, such as [`HybridSizes`](@ref).

It warns when a straight inlet makes the far-field cells ahead of the airfoil very skewed.
