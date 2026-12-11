# The hybrid mesh: a boundary layer around the airfoil inside an unstructured far field

"""
    write_hybrid!(g, m) -> airfoil curves

The hybrid mesh. Around the airfoil is a boundary layer of stretched elements. The rest of the far field is one
unstructured surface, refined in a box around the wake and, optionally, in a box between the inlet and the
leading edge (for eddies entering at the inlet). On the leading-edge spline the surface spacing is limited by
curvature, as in VMSAdjoint: no element turns through more than `curv_turn_deg` degrees.

The boundary layer is built in one of two ways (`DomainInfo(bl_mesh = ...)`):
- `:field` (default): grown by a Gmsh `BoundaryLayer` field inside the unstructured surface. Its first height is
  `H_levels (G - 1) / (G^(N_levels - 1) - 1)`, the same wall-normal spacing as the structured mesh.
- `:structured`: a transfinite band, see [`write_band!`](@ref) and [`band_plan`](@ref). The band and its wake strip
  are a hole in the unstructured surface, whose size grows away from their edges by $(BAND_EDGE_GROWTH) per unit length (an
  `Extend` field) up to the boxes and the far field. Without it the ~1e-3 spacing at the offset nose met the upstream
  box in one step, a fan of thin quads in front of the leading edge.

With `DomainInfo(upstream_mesh = :structured)` the upstream box is structured too, see [`upstream_strip`](@ref): a
transfinite strip y = y_LE ± `upstream_width` from the inlet to `upstream_gap` chords ahead of the leading edge.
With `bl_mesh = :structured` it is fused with the band at the leading edge, as the wake strip is at the trailing
edge, so the mesh is structured from the inlet to the airfoil (C-mesh style around the nose). With `:field` the
unstructured mesh fills the gap. The inlet beside the strip is transfinite too, graded from `upstream` at the strip
edges up to `farfield`: left free, those pieces got an odd number of edges whenever Gmsh 4.15 filtered a node out of
the steep size gradient, and the full-quad recombination needs an even one.

Where the upstream box reaches the inlet, the inlet takes the box size. The straight inlet is sized like the domain
next to it. The curved arc is pinned to the far-field size (curvature sizing, a global option, would otherwise
refine it), so AirfoilGmsh cuts it around the box and leaves that piece free, sized from the two points where the box
meets the arc by `upstream` + $(BAND_EDGE_GROWTH) × distance (see [`upstream_inlet_arc`](@ref)). Across the box `Thickness` alone the
size went back to `farfield` in two or three elements along the arc, and with quads Blossom left a pair of triangles.

Quadrilaterals (`QUAD()`/`HEX()`). GridapGmsh reads one cell type per dimension and no prisms, so the mesh must be all
quadrilaterals. Blossom recombination is all-quad only with an even number of boundary edges. Gmsh meshes free
curves with an even number itself, so every transfinite count is made odd (`nodes`). With the structured band the
unstructured surface uses the full-quad recombination (`Mesh.RecombinationAlgorithm = 3`): Blossom alone still left
a pair of triangles on the band edge in some cases. That needs an even number of edges on every curve of the surface,
so `N_refinement` is raised to odd too, and the mesh is all quads (hexahedra in 3D), blunt trailing edge included.
With `bl_mesh = :field` a few pairs of triangles (about 14-22 on sd7003s, varying from run to run) can be left on
the boundary-layer front: merged, each pair would be a flat quad with a 180° corner. Behind a blunt base more can be
left (prisms in 3D), so `create_geofile` warns.

The node counts of the band and the strips, and the cuts of the arc, are computed by AirfoilGmsh from the parameters:
changing them in the GUI moves the geometry but does not update the counts.
"""
function write_hybrid!(g::GeoFile, m::MeshSetup)
    info, s, a = m.info, m.sizes, m.airfoil
    chord = info.chord
    P = a.P
    te = a.te
    af = write_airfoil!(g, a)

    # The trailing edge (the middle of a blunt base), where the wake box and strip start, and the most upstream
    # airfoil point at this AoA, where the upstream box and strip end
    x_te, y_te = sum(P[i, 1] for i in te) / length(te), sum(P[i, 2] for i in te) / length(te)
    variable(g, "x_TE", rot_x(x_te, y_te))
    variable(g, "y_TE", rot_y(x_te, y_te))
    xr(i) = P[i, 1] * cosd(info.AoA) + P[i, 2] * sind(info.AoA)
    yr(i) = -P[i, 1] * sind(info.AoA) + P[i, 2] * cosd(info.AoA)
    nose = argmin(xr, 1:a.num)
    le_xy = (xr(nose), yr(nose))
    if m.box
        variable(g, "x_LE", rot_x(P[nose, 1], P[nose, 2]))
        variable(g, "y_LE", rot_y(P[nose, 1], P[nose, 2]))
    end
    inlet = inlet_plan(m, le_xy)
    if m.strip
        comment(g, "The upstream strip, y_up_bot < y < y_up_top, from the inlet to x = x_up_cap")
        variable(g, "y_up_bot", "y_LE - Upstream_width*chord")
        variable(g, "y_up_top", "y_LE + Upstream_width*chord")
        variable(g, "x_up_cap", "x_LE - Upstream_gap*chord")
    end
    # the upstream strip, as the band fuses with it
    fuse = m.strip && m.band ? (; n_min = inlet.strip.n_across, h = s.upstream * chord, x_cap = le_xy[1] - s.upstream_gap * chord,
                                 ys = (le_xy[2] - s.upstream_width * chord, le_xy[2] + s.upstream_width * chord)) : nothing
    band = m.band ? (geom = band_geometry(a); (; geom, plan = band_plan(m, geom; fuse))) : nothing

    far = write_far_field!(g, m, inlet)

    if m.band
        bnd = write_band!(g, m, band.geom, band.plan, af, far.loop;
                          fuse = fuse === nothing ? nothing : (; far.strip.cap, far.strip.cap_bot, far.strip.cap_top))
        surfaces = bnd.surfaces
    else
        section(g, "Far-field surface")
        surfaces = [surface!(g, far.loop, airfoil_loop(af))]
    end
    curves = airfoil_curves(af)
    if m.strip
        section(g, "Structured upstream strip")
        st = far.strip
        n_across = m.band ? bnd.n_le : inlet.strip.n_across   # fused: the leading-edge elements
        comment(g, "$(inlet.strip.n_along) elements along, $n_across across")
        push!(surfaces, surface!(g, [st.side, st.rail_top, -st.cap, -st.rail_bot]))
        transfinite_curves!(g, [st.rail_bot, st.rail_top], inlet.strip.n_along + 1)
        transfinite_curves!(g, [st.side, st.cap], n_across + 1)
        transfinite_surface!(g, surfaces[end])
    end

    section(g, "Node distributions")
    m.quad && comment(g, "Quads: the recombination is all-quad only with an even number of boundary edges, so every\n" *
                         "transfinite curve gets an odd number of nodes (Gmsh already does it for the free curves)")
    transfinite_curves!(g, [af.top], nodes(m, "N_airfoil_top"))
    transfinite_curves!(g, [af.bottom], nodes(m, "N_airfoil_bottom"))
    af.te === nothing || transfinite_curves!(g, [af.te], nodes(m, "N_edge"))
    m.band || write_leading_edge!(g, m, af)
    # the inlet: pinned pieces of the arc (at the far-field size), and the pieces beside the upstream strip
    for (c, p) in zip(far.inlet_curves, inlet.pieces)
        if p.kind == :arc
            transfinite_curves!(g, [c], nodes(m, "Round(C*$(p.dφ)/(Size_farfield*chord)) + 1"))
        elseif p.kind in (:graded, :uniform)
            transfinite_curves!(g, [c], p.n + 1, p.r)
        end
    end

    section(g, "Size fields")
    m.band || write_bl_field!(g, m, af, curves)
    comment(g, "Wake box: from the trailing edge Wake_length chords downstream, ±Wake_width across")
    background = [field!(g, "Box", "VIn" => "Size_wake*chord", "VOut" => "Size_farfield*chord",
                         "XMin" => "x_TE", "XMax" => "x_TE + Wake_length*chord",
                         "YMin" => "y_TE - Wake_width*chord", "YMax" => "y_TE + Wake_width*chord", "Thickness" => "Wake_width*chord")]
    if m.box
        comment(g, "Upstream box, for eddies entering at the inlet: from Upstream_length chords ahead of the leading edge\n" *
                   "(the most upstream airfoil point) to it, ±Upstream_width across")
        push!(background, field!(g, "Box", "VIn" => "Size_upstream*chord", "VOut" => "Size_farfield*chord",
                                 "XMin" => "x_LE - Upstream_length*chord", "XMax" => "x_LE",
                                 "YMin" => "y_LE - Upstream_width*chord", "YMax" => "y_LE + Upstream_width*chord",
                                 "Thickness" => "Upstream_width*chord"))
        if inlet.core !== nothing
            comment(g, "Curved inlet: from the two points where the box meets the arc the size grows from Size_upstream by\n" *
                       "$(BAND_EDGE_GROWTH) per unit length (about $(1 + BAND_EDGE_GROWTH) per element), instead of across the box Thickness")
            for φ in inlet.core
                push!(background, field!(g, "MathEval", "F" => "Sprintf(\"%.12g + $(BAND_EDGE_GROWTH)*Sqrt((x - (%.12g))^2 + (y - (%.12g))^2)\", " *
                                                               "Size_upstream*chord, C*Cos($φ), C*Sin($φ))"))
            end
        end
    end
    # Structured blocks: the unstructured mesh grows away from their edges
    edges = m.band ? copy(bnd.edge_curves) : Int[]
    m.strip && append!(edges, m.band ? [far.strip.rail_bot, far.strip.rail_top] : [far.strip.rail_bot, far.strip.rail_top, far.strip.cap])
    if !isempty(edges)
        comment(g, "Away from the edges of the structured blocks the unstructured mesh grows from their spacing by $(BAND_EDGE_GROWTH) per unit\n" *
                   "length (about $(1 + BAND_EDGE_GROWTH) per element) up to Size_farfield")
        push!(background, field!(g, "Extend", "CurvesList" => "{$(join(edges, ", "))}", "SizeMax" => "Size_farfield*chord",
                                 "DistMax" => "Size_farfield*chord/$(BAND_EDGE_GROWTH)", "Power" => 1))
    end
    comment(g, "The background size is the smallest of these")
    emit(g, "Background Field = $(field!(g, "Min", "FieldsList" => "{$(join(background, ", "))}"));\n")

    if m.quad
        section(g, "Recombination into quadrilaterals")
        if m.band
            comment(g, "Full-quad on the unstructured surface (the structured blocks keep their nodes), so no triangle is left next to the band")
            emit(g, "Mesh.RecombinationAlgorithm = 3;\n")
        end
        recombine!(g, surfaces)
    end
    return af
end

"""
    write_leading_edge!(g, m, af)

The two halves of the leading-edge spline of the field boundary layer: with `curv_turn_deg > 0` no element turns
through more than `Curv_turn_deg` degrees (Gmsh: 360/Curv_turn_deg elements per 2π of turning), as in VMSAdjoint;
its ends take the spacing of the neighbouring transfinite curves, so the size blends into them, and Gmsh takes the
smallest size source, so the curvature only ever refines. The leading edge, where the halves meet, takes the size
the whole spline had there, interpolated by length between its ends. With 0, `N_inlet` uniform nodes, shared by
length between the halves (see [`write_le_nodes!`](@ref)).
"""
function write_leading_edge!(g::GeoFile, m::MeshSetup, af)
    if m.sizes.curv_turn_deg == 0
        write_le_nodes!(g, m)
        transfinite_curves!(g, [af.le_top], "N_le_top")
        transfinite_curves!(g, [af.le_bottom], "N_le_bottom")
        return
    end
    a = m.airfoil
    P = a.P
    te, le = a.te, a.le_spline
    polyline(idx) = sum(hypot(P[idx[k+1], 1] - P[idx[k], 1], P[idx[k+1], 2] - P[idx[k], 2]) for k in 1:length(idx)-1)
    f = le_split_fraction(a)
    comment(g, "Leading edge: sized by curvature (Curv_turn_deg degrees per element at most), blending into the airfoil spacing")
    emit(g, """
    h_top = $(polyline(collect(te[1]:le[1])))/($(nodes(m, "N_airfoil_top")) - 1);
    h_bottom = $(polyline(bottom_points(a)))/($(nodes(m, "N_airfoil_bottom")) - 1);
    MeshSize{$(le[1])} = h_top;
    MeshSize{$(a.i_le)} = h_top + $f*(h_bottom - h_top);
    MeshSize{$(le[2])} = h_bottom;
    Mesh.MeshSizeFromCurvature = 360/Curv_turn_deg;
    Mesh.MeshSizeMin = Min(h_top, h_bottom)/32;
    """)
end

"""
    write_bl_field!(g, m, af, curves) -> field

The Gmsh boundary layer of `bl_mesh = :field`: `N_refinement - 1` layers growing by `P_refinement` over
`Refinement_offset`. It is applied as a boundary layer only, never as a background size. Its elements stay
triangles (`Quads = 0`): GridapGmsh reads one cell type per dimension, and for quads the layer is recombined with
the rest of the surface. Fans wrap the layers around the trailing edge, except at the two right-angle corners of a
blunt base with quads: with fans there Blossom finds no perfect matching and leaves ~1400 triangles. Without them
Gmsh grows one column along each corner bisector, as in an O-grid.
"""
function write_bl_field!(g::GeoFile, m::MeshSetup, af, curves)
    comment(g, "Boundary layer: N_refinement - 1 layers growing by P_refinement over Refinement_offset")
    variable(g, "BL_h0", "(P_refinement == 1) ? Refinement_offset/(N_refinement - 1) : " *
                         "Refinement_offset*(P_refinement - 1)/(P_refinement^(N_refinement - 1) - 1)")
    fans = m.quad && af.te !== nothing ? () : ("FanPointsList" => "{$(join(m.airfoil.te, ", "))}",)
    k = field!(g, "BoundaryLayer", "CurvesList" => "{$(join(curves, ", "))}", "Size" => "BL_h0", "Ratio" => "P_refinement",
               "Thickness" => "Refinement_offset", "SizeFar" => "Size_farfield*chord", "Quads" => 0, fans...)
    emit(g, "BoundaryLayer Field = $k;\n")
    return k
end

"""
    InletPiece(kind, n, r, dφ)

One piece of the inlet, between two of its cut points, from the bottom up, and how its nodes are set:
- `:free`: by the background size (the straight inlet; the piece of the arc in the upstream box)
- `:arc`: a piece of the curved inlet `dφ` radians long, at the far-field size
- `:strip`: the side of the structured upstream strip
- `:graded`, `:uniform`: beside the strip, `n` elements growing by `r` from the bottom up
"""
struct InletPiece
    kind::Symbol
    n::Int
    r::Float64
    dφ::Float64
end

"""
    inlet_plan(m, le) -> (; points, pieces, core, strip)

The inlet from its bottom corner to its top corner: the cut `points` between its `pieces` (.geo expressions, from
the bottom up), `core`, the angles at which the upstream box meets a curved inlet (where the size grows from, or
`nothing`), and `strip`, the [`upstream_strip`](@ref) (or `nothing`). `le` is the leading edge in the frame of the
free stream.
"""
function inlet_plan(m::MeshSetup, le::NTuple{2,Float64})
    info, s = m.info, m.sizes
    chord = info.chord
    if m.strip
        st = upstream_strip(m, le)
        return (; points = st.inlet_points, pieces = st.inlet_pieces, core = m.curved ? (st.φ[2], st.φ[1]) : nothing, strip = st)
    elseif !m.curved
        return (; points = Tuple{String,String}[], pieces = [InletPiece(:free, 0, 1.0, 0.0)], core = nothing, strip = nothing)
    end
    whole = (; points = Tuple{String,String}[], pieces = [InletPiece(:arc, 0, 1.0, π)], core = nothing, strip = nothing)
    m.box || return whole
    w = s.upstream_width * chord
    box = (le[1] - s.upstream_length * chord, le[1], le[2] - w, le[2] + w)
    ref = upstream_inlet_arc(info.C, box, w, s.upstream * chord, s.farfield * chord)
    ref === nothing && return whole
    # cut the arc around the box: the piece in it is free, the far-field pieces beyond it pinned
    cuts = filter(φ -> π / 2 < φ < 3π / 2, [ref.free[2], ref.free[1]])
    angles = [3π / 2; cuts; π / 2]
    pieces = map(1:length(angles)-1) do k
        mid = (angles[k] + angles[k+1]) / 2
        InletPiece(ref.free[1] < mid < ref.free[2] ? :free : :arc, 0, 1.0, angles[k] - angles[k+1])
    end
    return (; points = [("C*Cos($φ)", "C*Sin($φ)") for φ in cuts], pieces, core = ref.core, strip = nothing)
end

"""
    write_far_field!(g, m, inlet) -> (; loop, inlet_curves, strip)

The far field: the inlet pieces from the bottom corner up (arcs around the origin, or lines x = X_inlet), the
limits y = ±Y_limits and the outlet x = L. With the upstream strip its rails and cap replace the strip side in the
loop, so the unstructured surface goes around the strip. `loop` is the closed far-field loop (signed curves).
"""
function write_far_field!(g::GeoFile, m::MeshSetup, inlet)
    section(g, "Far field")
    x0 = m.curved ? 0 : "X_inlet"
    in_top, in_bot = point!(g, x0, "Y_limits"), point!(g, x0, "-Y_limits")
    out_top, out_bot = point!(g, "L", "Y_limits"), point!(g, "L", "-Y_limits")
    center = m.curved ? point!(g, 0, 0) : 0
    ends = [in_bot; [point!(g, x, y) for (x, y) in inlet.points]; in_top]
    inlet_curves = [m.curved ? circle!(g, ends[k], center, ends[k+1]) : line!(g, ends[k], ends[k+1]) for k in 1:length(ends)-1]
    limits_top, outlet, limits_bot = line!(g, in_top, out_top), line!(g, out_top, out_bot), line!(g, out_bot, in_bot)
    inlet_loop, strip = inlet_curves, nothing
    if m.strip
        k = findfirst(p -> p.kind == :strip, inlet.pieces)
        cap_bot, cap_top = point!(g, "x_up_cap", "y_up_bot"), point!(g, "x_up_cap", "y_up_top")
        rail_bot, rail_top = line!(g, ends[k], cap_bot), line!(g, ends[k+1], cap_top)
        cap = line!(g, cap_bot, cap_top)
        inlet_loop = [inlet_curves[1:k-1]; rail_bot; cap; -rail_top; inlet_curves[k+1:end]]
        strip = (; side = inlet_curves[k], rail_bot, rail_top, cap, cap_bot, cap_top)
    end
    return (; loop = [inlet_loop; limits_top; outlet; limits_bot], inlet_curves, strip)
end


"""
    upstream_inlet_arc(C, box, thickness, h_in, h_far) -> nothing or (; core, free)

Where the upstream box meets the curved inlet, the half circle (x, y) = C (cos φ, sin φ) with π/2 ≤ φ ≤ 3π/2.
`core = (φ_top, φ_bottom)` is the part of the arc inside `box = (xmin, xmax, ymin, ymax)` (`nothing` if the box
only comes within `thickness` of the arc). From its two ends the size grows from `h_in` by `BAND_EDGE_GROWTH`
per unit length. `free = (φ_top, φ_bottom)` is the part of the arc where the size is below `h_far`: within
`(h_far - h_in) / BAND_EDGE_GROWTH` of a core end, or within `thickness` (the Box transition layer) of the box.
`nothing` if the box does not reach the arc. An end of `free` closer than `h_far` to an inlet corner is moved
onto the corner, so that the far-field pieces left on either side are at least one far-field element long.
"""
function upstream_inlet_arc(C::Real, box::NTuple{4,Real}, thickness::Real, h_in::Real, h_far::Real)
    xmin, xmax, ymin, ymax = box
    φ = range(π / 2, 3π / 2, length = 20001)
    # Distance to the box in the max norm. It is never larger than the Euclidean one, so the arc found here
    # covers the Box transition layer whichever of the two Gmsh measures it with.
    dist(a) = max(xmin - C * cos(a), C * cos(a) - xmax, ymin - C * sin(a), C * sin(a) - ymax, 0)
    inside = findall(a -> dist(a) == 0, φ)
    core = isempty(inside) ? nothing : (φ[first(inside)], φ[last(inside)])
    reach = (h_far - h_in) / BAND_EDGE_GROWTH
    # the chord to a core end, the distance the graded field measures
    graded(a) = core !== nothing && min(2C * abs(sin((a - core[1]) / 2)), 2C * abs(sin((a - core[2]) / 2))) < reach
    near = findall(a -> dist(a) < thickness || graded(a), φ)
    isempty(near) && return nothing
    # one sample further out on each side, where the size is back to h_far
    a, b = φ[max(first(near) - 1, 1)], φ[min(last(near) + 1, length(φ))]
    C * (a - π / 2) < h_far && (a = π / 2)
    C * (3π / 2 - b) < h_far && (b = 3π / 2)
    return (; core, free = (a, b))
end


"""
    upstream_strip(m, le) -> (; n_along, n_across, φ, inlet_points, inlet_pieces)

The structured upstream strip of `DomainInfo(upstream_mesh = :structured)`, in the frame of the free stream: the
band y = y_LE ± `upstream_width` from the inlet to `upstream_gap` ahead of the leading edge `le = (x_LE, y_LE)`.
Returns its element counts along and across, for cells of about `upstream` (even for quads, so that the
unstructured surface around it can be all quads; fused with the structured band, the strip has the leading-edge
elements across instead, at least this many), `φ = (φ_bottom, φ_top)`, the angles at which its edges meet a curved
inlet (`nothing` for a straight one), and the inlet cut into pieces (`InletPiece`s from the bottom up, and the
points between them).

The strip fills the upstream box, so the box must reach the inlet: `upstream_length` at least the distance from the
leading edge to the inlet, less the box `Thickness` (`upstream_width`), within which the Box field already sizes the
inlet. The strip itself always starts at the inlet. Beside it the inlet is transfinite: from each strip edge the sizes
grow from `upstream` as the Extend field does (by `BAND_EDGE_GROWTH` per unit length) up to `farfield`, then stay
uniform up to the corner.
"""
function upstream_strip(m::MeshSetup, le::NTuple{2,Float64})
    info, sizes, quad, curved = m.info, m.sizes, m.quad, m.curved
    chord, C = info.chord, info.C
    h, w = sizes.upstream * chord, sizes.upstream_width * chord
    ys = (le[2] - w, le[2] + w)   # bottom and top edge
    x_in, y_lim = far_field_box(info)
    maximum(abs, ys) + h < y_lim ||
        throw(ArgumentError("Structured upstream strip: y = $(round(ys[1], digits = 3)) to $(round(ys[2], digits = 3)) (upstream_width = " *
                            "$(sizes.upstream_width) around the leading edge) does not fit inside the limits y = ±$y_lim: " *
                            "use a smaller upstream_width"))
    x_inlet(y) = curved ? -sqrt(C^2 - y^2) : x_in
    reach = le[1] - minimum(x_inlet, ys)   # from the leading edge to the inlet, along the edge further upstream
    sizes.upstream_length * chord + w >= reach ||
        throw(ArgumentError("upstream_mesh = :structured fills the upstream box with a structured strip from the inlet, so the box must " *
                            "reach the inlet: use upstream_length = $(round(reach / chord, digits = 3)) (from the leading edge to the inlet) " *
                            "or more, got $(sizes.upstream_length)"))
    len = (le[1] - sizes.upstream_gap * chord) .- x_inlet.(ys)   # bottom and top edge
    minimum(len) >= h ||
        throw(ArgumentError("Structured upstream strip: with upstream_gap = $(sizes.upstream_gap) it is shorter than one element " *
                            "(upstream = $(sizes.upstream)): the inlet is too close to the leading edge"))
    even(n) = quad && isodd(n) ? n + 1 : n
    n_along = even(max(1, round(Int, sum(len) / 2 / h)))
    n_across = even(max(1, round(Int, 2w / h)))
    φ = curved ? (π - asin(ys[1] / C), π - asin(ys[2] / C)) : nothing

    h_far = sizes.farfield * chord
    ℓ_g = max(0.0, (h_far - h) / BAND_EDGE_GROWTH)
    # point at distance s along the inlet from a strip edge (side = -1 below the strip, +1 above it)
    function at(side, s)
        if curved
            a = side > 0 ? φ[2] - s / C : φ[1] + s / C
            return ("C*Cos($a)", "C*Sin($a)")
        end
        return ("X_inlet", string(side > 0 ? ys[2] + s : ys[1] - s))
    end
    # (graded length, uniform length) from a strip edge to the corner `avail` away
    lengths(avail) = ℓ_g <= h ? (0.0, avail) : avail - ℓ_g < h_far ? (avail, 0.0) : (ℓ_g, avail - ℓ_g)
    uniform(L) = InletPiece(:uniform, even(max(1, round(Int, L / h_far))), 1.0, 0.0)
    # sizes growing from h at the strip edge: towards the top above the strip, towards the bottom below it
    function graded(L, side)
        n, r = band_strip(L, h, h_far, quad)
        return InletPiece(:graded, n, side > 0 ? r : 1 / r, 0.0)
    end
    avail = curved ? (C * (3π / 2 - φ[1]), C * (φ[2] - π / 2)) : (ys[1] + y_lim, y_lim - ys[2])
    points = Tuple{String,String}[]
    pieces = InletPiece[]
    g, u = lengths(avail[1])
    u > 0 && push!(pieces, uniform(u))
    u > 0 && g > 0 && push!(points, at(-1, g))
    g > 0 && push!(pieces, graded(g, -1))
    push!(points, curved ? ("-Sqrt(C^2 - y_up_bot^2)", "y_up_bot") : ("X_inlet", "y_up_bot"))
    push!(pieces, InletPiece(:strip, n_across, 1.0, 0.0))
    push!(points, curved ? ("-Sqrt(C^2 - y_up_top^2)", "y_up_top") : ("X_inlet", "y_up_top"))
    g, u = lengths(avail[2])
    g > 0 && push!(pieces, graded(g, 1))
    u > 0 && g > 0 && push!(points, at(1, g))
    u > 0 && push!(pieces, uniform(u))
    return (; n_along, n_across, φ, inlet_points = points, inlet_pieces = pieces)
end
