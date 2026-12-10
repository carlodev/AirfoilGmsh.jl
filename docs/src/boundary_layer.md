# Boundary-layer sizing

`BoundaryLayer(Re, H)` sizes the cells at the wall from the Reynolds number `Re` (based on the chord) for a band
`H` chords thick:

1. The first cell is placed at y⁺ ≈ 1, `h0 = first_cell_height(Re) = √74 Re^(-13/14)` chords.
2. A growth ratio `G` between 1.2 and 1.1 and a number of cells are chosen so that the cells fill the band within 1 %.
   At least 25 of them must fit inside the boundary-layer thickness δ99, see [`bl_height`](@ref).
3. When no growth ratio works, `h0` is lowered by 10 % at a time.

```julia
bl = BoundaryLayer(2e5, 0.25)
# BoundaryLayer(H_levels = 0.2504, N_levels = 62.0, G = 1.1, Reynolds = 200000, h0 = 7.5e-5)  (rounded here)
create_geofile("naca4412.csv", DomainMeshDivisions(), DomainInfo(dimension = 2), bl)
```

For a band 0.25 chords thick, enough for the refinement band of a structured mesh around most airfoils:

| Re | h0 at y⁺ = 1 | h0 used | G | N_levels | δ99 |
|---|---|---|---|---|---|
| 5e4 | 3.73e-4 | 1.78e-4 | 1.10 | 53 | 0.0220 |
| 2e5 | 1.03e-4 | 7.50e-5 | 1.10 | 62 | 0.0110 |
| 1e6 | 2.31e-5 | 1.23e-5 | 1.10 | 81 | 0.0240 |
| 5e6 | 5.18e-6 | 5.18e-6 | 1.10 | 90 | 0.0174 |

For the boundary layer of a hybrid mesh, a few percent of the chord thick, use a smaller `H`, e.g.
`BoundaryLayer(2e5, 0.05)`.

`N_levels` counts nodes, one more than the cells, so the first cell of the mesh, `H_levels (G - 1) / (G^(N_levels - 1) - 1)`,
is `h0`. A different first height can be given: `BoundaryLayer(Re, H; h0 = 1e-5)`.

The functions behind it are [`first_cell_height`](@ref), [`bl_height`](@ref) and
[`boundary_layer_characteristics`](@ref).
