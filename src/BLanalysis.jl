# Boundary-layer sizing from the Reynolds number: the first cell height, the growth ratio and the number of layers

"""
    yt(h0, G, N)

The total height of `N` cells, the first `h0` high, each `G` times higher than the one below:
`h0 (1 - G^N) / (1 - G)`.
"""
yt(h0::Real, G::Real, N::Real) = G == 1 ? h0 * N : h0 * (1 - G^N) / (1 - G)

"""
    bl_height(Re, L)

An estimate of the boundary-layer thickness δ99 of a flat plate of length `L` at the Reynolds number `Re`:
- laminar, `Re < 5e5`: δ99 = 4.91 L / Re^0.5 (Blasius)
- turbulent: δ99 = 0.38 L / Re^0.2
"""
bl_height(Re::Real, L::Real) = Re < 500e3 ? 4.91 * L / Re^0.5 : 0.38 * L / Re^0.2

"""
    first_cell_height(Re, chord = 1.0)

A first cell height at the wall for y⁺ ≈ 1 at the Reynolds number `Re` (based on the chord):
`chord √74 Re^(-13/14)`.
"""
first_cell_height(Re::Real, chord::Real = 1.0) = chord * sqrt(74) * Re^(-13 / 14)

"""
    boundary_layer_characteristics(Re, H, h0, chord) -> (H_levels, N_levels, G, h0)

Cells for the band of thickness `H` at the wall: `N_levels` cells, the first `h0` high, growing by `G`, so that
their total height `H_levels` is within 1 % of `H` and at least 25 of them fit in the boundary layer ([`bl_height`](@ref)
`(Re, chord)`). `G` starts at 1.2 and is lowered by 0.01 down to 1.1, `N_levels` is searched from 30 to 150; when no `G`
works, `h0` is lowered by 10 % at a time.

`N_levels` counts cells: a [`BoundaryLayer`](@ref) needs `N_levels + 1` nodes, which `BoundaryLayer(Re, H)` sets.
"""
function boundary_layer_characteristics(Re::Real, H::Real, h0::Real, chord::Real)
    H > 0 && h0 > 0 || throw(ArgumentError("the band thickness H and the first height h0 must be positive, got H = $H, h0 = $h0"))
    δ99 = bl_height(Re, chord)
    G = 1.21
    for _ in 1:10_000
        if G > 1.1
            G = round(G - 0.01; digits = 2)
        else
            @debug "no growth ratio fits, reducing the first height" h0
            h0 -= 0.1 * h0
        end
        fits_δ = yt(h0, G, 25) < δ99
        Ns = 30:150
        N = Ns[argmin([abs(H - yt(h0, G, N)) for N in Ns])]
        if fits_δ && isapprox(yt(h0, G, N), H; rtol = 0.01)
            return yt(h0, G, N), N, G, h0
        end
    end
    throw(ArgumentError("no boundary-layer cells found for Re = $Re, H = $H: use a thicker band H or a smaller first height h0"))
end

"""
    BoundaryLayer(H_levels, N_levels, G)

The [`BoundaryLayer`](@ref) of thickness `H_levels` with `N_levels` nodes across it, growing by `G`.
"""
BoundaryLayer(H_levels::Real, N_levels::Integer, G::Real) = BoundaryLayer(H_levels = H_levels, N_levels = N_levels, G = G)

"""
    BoundaryLayer(Re, H; chord = 1.0, h0 = first_cell_height(Re, chord))

The [`BoundaryLayer`](@ref) of thickness about `H` for the Reynolds number `Re`: the first cell is `h0` high (y⁺ ≈ 1 by
default, see [`first_cell_height`](@ref)), with the growth ratio and the number of layers of
[`boundary_layer_characteristics`](@ref).
```julia
bl = BoundaryLayer(2e5, 0.05)   # a 0.05-chord band for Re = 2e5
```
"""
function BoundaryLayer(Re::Real, H::Real; chord::Real = 1.0, h0::Real = first_cell_height(Re, chord))
    H_levels, N, G, h0 = boundary_layer_characteristics(Re, H, h0, chord)
    return BoundaryLayer(H_levels = H_levels, N_levels = N + 1, G = G, Reynolds = round(Int, Re), h0 = h0)
end
