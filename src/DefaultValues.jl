# Options of create_geofile: element type, node counts, domain, boundary layer and hybrid sizes

"""
    ElementShape

The cell type of the mesh: [`QUAD`](@ref) or [`TRI`](@ref) in 2D, [`HEX`](@ref) or [`TETRA`](@ref) in 3D.
`DomainInfo(elements = ...)` also takes the symbols `:quad`, `:tri`, `:hex` and `:tetra`: Gridap exports
`QUAD`, `TRI`, `HEX` and `TETRA` too, so with both packages loaded write `AirfoilGmsh.QUAD()` or `:quad`.
"""
abstract type ElementShape end
"Quadrilaterals (2D), the default."
struct QUAD <: ElementShape end
"Triangles (2D)."
struct TRI <: ElementShape end
"Hexahedra (3D): quadrilaterals extruded in z."
struct HEX <: ElementShape end
"Tetrahedra (3D): triangles extruded in z, each prism split into tetrahedra."
struct TETRA <: ElementShape end

const ELEMENT_SYMBOLS = Dict(:quad => QUAD(), :tri => TRI(), :hex => HEX(), :tetra => TETRA())

function Base.convert(::Type{ElementShape}, s::Symbol)
    haskey(ELEMENT_SYMBOLS, s) ||
        throw(ArgumentError("elements must be one of $(join(repr.(sort!(collect(keys(ELEMENT_SYMBOLS)))), ", ")) " *
                            "(or QUAD(), TRI(), HEX(), TETRA()), got $(repr(s))"))
    return ELEMENT_SYMBOLS[s]
end


"""
    DomainDivision(numdiv, progression)

`numdiv` nodes along a family of curves, with neighbouring elements growing by `progression` (1 is uniform).
"""
struct DomainDivision
    numdiv::Int64
    progression::Float64
end

"""
    DomainMeshDivisions(; inlet, vertical, shear, airfoil_top, airfoil_bottom, edge, nz)

Node counts (`DomainDivision`s). Used by both meshes:
- `airfoil_top`, `airfoil_bottom`: the upper and lower surface, from x = 0.07 chords to the trailing edge
- `edge`: the base of a blunt trailing edge
- `nz`: element layers across the span, in 3D
- `inlet`: the leading-edge spline (x < 0.07 chords). In the structured mesh it sets the whole leading-edge
  block: also the arc of the refinement band around it, and the inlet. In the hybrid mesh it is used only
  with `HybridSizes(curv_turn_deg = 0)`.
Used by the structured mesh only:
- `vertical`: from the refinement band out to the limits and the inlet, growing by its progression
- `shear`: along the wake, from the trailing edge to the outlet, growing by its progression
Only the `vertical` and `shear` progressions are used; the other curves have uniform nodes.

The names of AirfoilGmsh 0.2 (`Inlet`, `Airfoil_Top`, ...) still work, with a deprecation warning.
"""
struct DomainMeshDivisions
    inlet::DomainDivision
    vertical::DomainDivision
    shear::DomainDivision
    airfoil_top::DomainDivision
    airfoil_bottom::DomainDivision
    edge::DomainDivision
    nz::DomainDivision
end

const DIVISION_DEFAULTS = (inlet = DomainDivision(30, 1.0), vertical = DomainDivision(30, 1.1),
                           shear = DomainDivision(30, 1.2), airfoil_top = DomainDivision(200, 1.0),
                           airfoil_bottom = DomainDivision(50, 1.0), edge = DomainDivision(7, 1.0),
                           nz = DomainDivision(16, 1.0))

function DomainMeshDivisions(; kw...)
    d = Dict{Symbol,Any}(pairs(DIVISION_DEFAULTS))
    for (k, v) in kw
        k = renamed_division(k)   # the names of 0.2, deprecated
        haskey(d, k) || throw(ArgumentError("DomainMeshDivisions has no option `$k`: the options are " *
                                            join(keys(DIVISION_DEFAULTS), ", ")))
        d[k] = v
    end
    return DomainMeshDivisions((d[f] for f in fieldnames(DomainMeshDivisions))...)
end

"""
    DomainInfo(; AoA, chord, C, L, Hz, dimension, elements, hybrid, inlet_shape, inlet_corner, bl_mesh, upstream_mesh)

The domain and the kind of mesh.
- `AoA`: angle of attack in degrees. The airfoil is rotated, the free stream is along +x.
- `chord`: the chord of the airfoil in the CSV file (its leading edge at the origin, its trailing edge at x = `chord`);
  the chord of the points must match it within 1 %
- `C`: radius of the curved inlet, and the limits y = ±C; `L`: the outlet x = L
- `Hz`: span in chords, `dimension`: 2 or 3 (3D meshes are extruded over the span and periodic in z)
- `elements`: `QUAD()` or `TRI()` in 2D, `HEX()` or `TETRA()` in 3D (or `:quad`, `:tri`, `:hex`, `:tetra`)
- `hybrid`: `false` for the structured C-mesh, `true` for a boundary layer inside an unstructured far field
  (see `create_geofile`, and `HybridSizes` for its sizes)
- `inlet_shape`: `:curved`, a half circle of radius `C` around the leading edge, or `:straight`, the line
  x = -C, which makes the far field the rectangle [-C, L] × [-C, C]
- `inlet_corner`: with `:straight` only, the top inlet corner (x, y) instead of (-C, C), with x < 0 < y. The far
  field is then [x, L] × [-y, y].
- `bl_mesh` (hybrid only): `:field`, a Gmsh BoundaryLayer field, or `:structured`, a transfinite band around the
  airfoil continued by a short wake strip, so that `QUAD()`/`HEX()` give all quadrilaterals/hexahedra (with `:field`
  Gmsh's recombination leaves a few triangles, which GridapGmsh cannot read: use `TRI()`/`TETRA()` there)
- `upstream_mesh` (hybrid only): `:unstructured`, or `:structured`, a transfinite strip in the upstream box from
  the inlet towards the leading edge (fused with the band when `bl_mesh = :structured`)
"""
Base.@kwdef struct DomainInfo
    AoA::Float64 = 0.0
    chord::Float64 = 1.0
    C::Float64 = 6.0*chord
    L::Float64 = 6.0*chord
    Hz::Float64 = 0.2
    dimension::Int64 = 3
    elements::ElementShape = QUAD()
    hybrid::Bool = false
    inlet_shape::Symbol = :curved
    inlet_corner::Union{Nothing,NTuple{2,Float64}} = nothing
    bl_mesh::Symbol = :field
    upstream_mesh::Symbol = :unstructured
end

"""
    HybridSizes(; farfield, wake, wake_length, wake_width, upstream, upstream_length, upstream_width, upstream_gap,
                strip_length, curv_turn_deg)

Element sizes for the hybrid mesh (`DomainInfo(hybrid = true)`), in chord lengths.

- `farfield`: size away from the airfoil, the wake and the upstream box, including the far-field boundary
- `wake`: size inside the wake box
- `wake_length`: how far the wake box extends behind the trailing edge
- `wake_width`: half-height of the wake box, centred on the trailing edge
- `upstream`: size inside the upstream box, which is built like the wake box but lies ahead of the
  leading edge, so that the mesh resolves eddies entering at the inlet (synthetic turbulence) all the
  way to the airfoil
- `upstream_length`: how far the upstream box extends ahead of the leading edge (the most upstream
  point of the airfoil). To reach the inlet, use at least the distance to it: `C` for the default far
  field, `-x` for `inlet_corner = (x, y)`. The domain clips a longer box. Where the box reaches the
  inlet, the inlet takes its size too, and the far-field size elsewhere (curved inlet included). 0 (the
  default) switches the box off.
- `upstream_width`: half-height of the upstream box, centred on the leading edge
- `upstream_gap`: with `DomainInfo(upstream_mesh = :structured)`, the distance from the leading edge
  back to the end of the structured upstream strip, whose cells are `upstream` long from the inlet to
  there. With `bl_mesh = :structured` a structured block fills the gap, from the band around the
  leading-edge spline to the strip, its cells growing from the outer layer of the band to `upstream`.
  The block fans out from the nose, and a short one fans out steeply: 0.5 (the default) gives smooth
  cells, 0.2 still works. With `bl_mesh = :field` the unstructured mesh fills the gap instead, so
  `upstream_gap` must exceed `H_levels`; there the size grows from the nose spacing by 0.2 per unit
  length, so `(upstream - nose spacing) / 0.2` (about 0.15 for 0.03) avoids a jump.
- `strip_length`: with `DomainInfo(bl_mesh = :structured)`, length of the structured wake strip
  behind the trailing edge, along the free stream. The strip widens from `H_levels` to square cells of
  the airfoil spacing at its end (kept inside the wake box), where the unstructured mesh takes over; a
  warning says when it widens by more than 20° per side.
- `curv_turn_deg`: largest angle, in degrees, through which one airfoil surface element on the
  leading-edge spline (x < 0.07 chords) may turn, as in VMSAdjoint. Nodes cluster at the nose, where
  the curvature is highest, and towards the ends of the spline the spacing blends into the
  `airfoil_top` and `airfoil_bottom` spacing. The node count follows from the angle, so `inlet` is
  not used. 0 switches it off: `inlet` nodes, uniformly spaced.

In the .geo every size the mesh uses is a GUI parameter (`Size_farfield`, `Upstream_gap`, `Strip_length`, ...).
The node counts of the structured band and strips are computed by AirfoilGmsh, though: changing `Strip_length`,
`Upstream_gap`, `Curv_turn_deg` or the box there moves the geometry but does not update them.
"""
Base.@kwdef struct HybridSizes
    farfield::Float64 = 0.5
    wake::Float64 = 0.03
    wake_length::Float64 = 2.0
    wake_width::Float64 = 0.3
    upstream::Float64 = 0.03
    upstream_length::Float64 = 0.0
    upstream_width::Float64 = 0.3
    upstream_gap::Float64 = 0.5
    strip_length::Float64 = 0.5
    curv_turn_deg::Float64 = 5.0
end

"""
    BoundaryLayer(; H_levels, N_levels, G, Reynolds, h0)

The layer of stretched cells at the wall: thickness `H_levels` (chords), `N_levels` nodes across it, growing
by `G` from the wall, so the first height is `H_levels (G - 1) / (G^(N_levels - 1) - 1)`. In the structured mesh
it is the refinement band around the airfoil and its wake. That band's edge is straight from the leading edge to
the trailing edge, so `H_levels` must exceed the height of the airfoil above (and below) its chord line:
`create_geofile` checks it and suggests a value. The default 0.35 clears every airfoil in `data/`. In the hybrid
mesh it is the boundary layer (field or band), a few percent of the chord. `Reynolds` and `h0` are not used by
`create_geofile`: they record the values a `BoundaryLayer` was sized from, see `BoundaryLayer(Re, H)` and
[`boundary_layer_characteristics`](@ref).
"""
Base.@kwdef struct BoundaryLayer
    H_levels::Float64 = 0.35
    N_levels::Int64 = 80
    G::Float64 = 1.12
    Reynolds::Float64 = 1e6
    h0::Float64 = 1e-4
end

# The options are immutable: a copy with some options changed is e.g. DomainInfo(info; AoA = 8.0). They print as
# their keyword constructors.
for T in (:DomainMeshDivisions, :DomainInfo, :HybridSizes, :BoundaryLayer)
    @eval $T(x::$T; changes...) = $T(; (f => getfield(x, f) for f in fieldnames($T))..., changes...)
    @eval function Base.show(io::IO, x::$T)
        print(io, $(string(T)), "(")
        join(io, ("$f = $(repr(getfield(x, f)))" for f in fieldnames($T)), ", ")
        print(io, ")")
    end
end
Base.show(io::IO, d::DomainDivision) = print(io, "DomainDivision(", d.numdiv, ", ", d.progression, ")")
