# The structured C-mesh: transfinite blocks around the airfoil, its refinement band and its wake

"""
    write_structured!(g, m) -> airfoil curves (see write_airfoil!)

The structured mesh: ten transfinite blocks, eleven behind a blunt trailing edge.

The refinement band is `Refinement_offset` (`H_levels`) thick around the airfoil. Around the leading edge it is an
arc of that radius around the origin, and behind the trailing edge it goes on along the wake line to the outlet. It
has `N_refinement` nodes across, growing by `P_refinement` from the wall and from the wake line. Outside the band,
the far-field blocks reach the limits y = ±Y_limits, the inlet and the outlet x = L, with `N_vertical` nodes
growing by `P_vertical` outward. Along the airfoil the blocks are split at x = 0.07 chords, which makes the
leading-edge spline (`N_inlet` nodes), and at the trailing edge (`N_airfoil_top`, `N_airfoil_bottom`). Behind the
trailing edge the wake blocks have `N_shear` nodes growing by `P_shear` downstream.

The leading-edge spline is two curves, split at the leading edge of AirfoilTools (the boundary of `airfoil_top` and
`airfoil_bottom`, see [`write_airfoil!`](@ref)). Its block keeps its four corners, as one transfinite block of five
curves, and its `N_inlet` nodes are shared by length between the two halves (`N_le_top + N_le_bottom - 1 =
N_inlet`, see [`write_le_nodes!`](@ref)): the same blocks, node counts and cells as with one curve, except that a
node sits exactly on the leading edge. (Splitting the block in two along a line from the leading edge to the band arc
would have put a node on the arc too, and given the far-field block ahead of it two blocks as well, for nothing.)

The inlet is the half circle of radius `C` from (0, -C) to (0, C), or the line x = X_inlet. With the straight inlet
the far-field side of the leading-edge block is the polyline (0, Y_limits) → (X_inlet, Y_limits) →
(X_inlet, -Y_limits) → (0, -Y_limits). The block keeps its four corners (it is transfinite with six curves), and its
`N_inlet` nodes are spread over the three pieces by length. The grid lines of the block come from the small band
arc, so they reach the inlet corners almost radially. The cells there have angles down to about
atan(min(|X_inlet|, Y_limits) / max(|X_inlet|, Y_limits)): 45° for a square, 34° for (-3, 2).
"""
function write_structured!(g::GeoFile, m::MeshSetup)
    a = m.airfoil
    P = a.P
    sharp = is_sharp(a)
    te1, te2 = a.te[1], a.te[end]   # te2 == te1 for a sharp trailing edge
    le1, le2 = a.le_spline
    af = write_airfoil!(g, a)

    section(g, "Blocks")
    # y of the wake line through the trailing-edge point i at x = s (the chord line turned by AoA, scaled by s/chord)
    wake_y(i, s) = "$s/chord*(" * rot_y(P[i, 1], P[i, 2]) * ")"
    # Far field: the limits are split at x = 0, chord and L (F0, F1, F2); W1, W2 end the wake line(s) at the outlet
    F0t, F0b = point!(g, 0, "Y_limits"), point!(g, 0, "-Y_limits")
    F1t, F1b = point!(g, "chord", "Y_limits"), point!(g, "chord", "-Y_limits")
    F2t, F2b = point!(g, "L", "Y_limits"), point!(g, "L", "-Y_limits")
    W1 = point!(g, "L", wake_y(te1, "L"))
    W2 = sharp ? W1 : point!(g, "L", wake_y(te2, "L"))
    O = point!(g, 0, 0)
    # Refinement band: its edge at the arc (R0), above and below the trailing edge (R1) and at the outlet (R2)
    R0t = point!(g, "Refinement_offset*Sin(AoA)", "Refinement_offset*Cos(AoA)")
    R0b = point!(g, "-Refinement_offset*Sin(AoA)", "-Refinement_offset*Cos(AoA)")
    R1t = point!(g, "chord*Cos(AoA)", wake_y(te1, "chord") * " + Refinement_offset")
    R1b = point!(g, "chord*Cos(AoA)", wake_y(te2, "chord") * " - Refinement_offset")
    R2t = point!(g, "L", wake_y(te1, "L") * " + Refinement_offset")
    R2b = point!(g, "L", wake_y(te2, "L") * " - Refinement_offset")

    # Curves, each in the direction its nodes grow
    if m.curved
        inlet = circle!(g, F0b, O, F0t)
    else
        It, Ib = point!(g, "X_inlet", "Y_limits"), point!(g, "X_inlet", "-Y_limits")
        inlet = line!(g, Ib, It)
        front = [line!(g, F0t, It), line!(g, F0b, Ib)]   # the limits ahead of x = 0
    end
    arc = circle!(g, R0b, O, R0t)
    along_top = [line!(g, F0t, F1t), line!(g, R0t, R1t), af.top]
    along_bottom = [line!(g, F0b, F1b), line!(g, R0b, R1b), af.bottom]
    wake = [line!(g, F1t, F2t), line!(g, R1t, R2t), line!(g, te1, W1)]
    sharp || push!(wake, line!(g, te2, W2))
    append!(wake, [line!(g, R1b, R2b), line!(g, F1b, F2b)])
    across_band = [line!(g, le1, R0t), line!(g, le2, R0b), line!(g, te1, R1t), line!(g, te2, R1b), line!(g, W1, R2t), line!(g, W2, R2b)]
    to_far_field = [line!(g, R0t, F0t), line!(g, R0b, F0b), line!(g, R1t, F1t), line!(g, R1b, F1b), line!(g, R2t, F2t), line!(g, R2b, F2b)]
    base = sharp ? nothing : line!(g, W1, W2)   # the wake behind a blunt base, at the outlet

    # Blocks, by their corners (the curves between them are found)
    blocks = [m.curved ? [F0t, R0t, R0b, F0b] : [F0t, R0t, R0b, F0b, Ib, It],   # leading edge, far field
              [F0t, F1t, R1t, R0t], [F0b, F1b, R1b, R0b],                       # upper and lower surface, far field
              [F1t, F2t, R2t, R1t], [F1b, F2b, R2b, R1b],                       # wake, far field
              nothing,                                                          # leading edge, band (below)
              [R0t, R1t, te1, le1], [R0b, R1b, te2, le2],                       # upper and lower surface, band
              [R1t, R2t, W1, te1], [R1b, R2b, W2, te2]]                         # wake, band
    sharp || push!(blocks, [W1, W2, te2, te1])                                   # behind the blunt base
    # the leading-edge block of the band: its airfoil side is the two halves of the leading-edge spline
    le_block = [-curve(g, le1, R0t), af.le_top, af.le_bottom, curve(g, le2, R0b), curve(g, R0b, R0t)]
    surfaces = [b === nothing ? surface!(g, le_block) : surface!(g, loop_through(g, b)) for b in blocks]

    section(g, "Node distributions")
    transfinite_curves!(g, m.curved ? [inlet, arc] : [arc], "N_inlet")
    write_le_nodes!(g, m)
    transfinite_curves!(g, [af.le_top], "N_le_top")
    transfinite_curves!(g, [af.le_bottom], "N_le_bottom")
    if !m.curved
        emit(g, """
        // Straight inlet: the N_inlet nodes of the leading-edge block are spread by length over the limits ahead of
        // x = 0 (N_inlet_side each) and the inlet (N_inlet_front)
        N_inlet_side = Max(2, Round((N_inlet - 1)*(-X_inlet)/(2*(-X_inlet) + 2*Y_limits)) + 1);
        N_inlet_front = N_inlet - 2*(N_inlet_side - 1);
        If (N_inlet_front < 2)
          Error("AirfoilGmsh: N_inlet = %g is too small for the straight inlet (%g nodes left for it)", N_inlet, N_inlet_front);
        EndIf
        """)
        transfinite_curves!(g, front, "N_inlet_side")
        transfinite_curves!(g, [inlet], "N_inlet_front")
    end
    transfinite_curves!(g, along_top, "N_airfoil_top")
    transfinite_curves!(g, along_bottom, "N_airfoil_bottom")
    transfinite_curves!(g, across_band, "N_refinement", "P_refinement")
    transfinite_curves!(g, to_far_field, "N_vertical", "P_vertical")
    transfinite_curves!(g, wake, "N_shear", "P_shear")
    sharp || transfinite_curves!(g, [af.te, base], "N_edge")
    for (k, s) in enumerate(surfaces)
        # blocks with more than four curves get their corners: the far-field leading-edge block of the straight inlet
        # (six curves) and the leading-edge block of the band (five: the leading edge is two curves)
        corners = k == 1 && !m.curved ? [F0t, R0t, R0b, F0b] : k == 6 ? [R0t, le1, le2, R0b] : nothing
        transfinite_surface!(g, s; corners)
    end
    m.quad && recombine!(g, surfaces)
    return af
end

"""
    check_structured_far_field(m)

The refinement band must clear the airfoil (see [`band_clearance`](@ref)), and the far field must contain it:
`Refinement_offset` around the leading edge, and above and below the trailing edge and the wake up to the outlet.
With the straight inlet `inlet` must also have enough nodes for the three pieces of the polyline, and a warning
tells when its corners give skewed cells (see `write_structured!`).
"""
function check_structured_far_field(m::MeshSetup)
    info, a = m.info, m.airfoil
    x_in, y_lim = far_field_box(info)
    ro = m.bl.H_levels
    ro > 0 || throw(ArgumentError("Structured mesh: H_levels must be positive, got $ro"))
    m.divs.inlet.numdiv >= 3 || throw(ArgumentError("Structured mesh: inlet = $(m.divs.inlet.numdiv) nodes: the leading-edge spline " *
                                                    "is split at the leading edge, so it needs at least 3"))
    gap = band_clearance(a, info.AoA, ro)
    if gap < MIN_BAND_CLEARANCE * ro
        h = ceil(ro; digits = 2)
        while band_clearance(a, info.AoA, h) < 0.25h && h < info.C
            h += 0.01
        end
        what = gap <= 0 ? "cuts through the airfoil" : "comes within $(round(gap, sigdigits = 2)) of the airfoil"
        throw(ArgumentError("Structured mesh: the refinement band, H_levels = $ro thick, $what (at AoA = $(info.AoA)). Its edge is " *
                            "an arc of radius H_levels around the leading edge, then a straight line to H_levels above and below " *
                            "the trailing edge, so it must clear the thickest part of the airfoil: use a thicker band, e.g. " *
                            "BoundaryLayer(H_levels = $(round(h, digits = 2)), ...)"))
    end
    x_in < -ro || throw(ArgumentError("Structured mesh: the inlet x = $x_in must be ahead of the refinement arc around the leading edge " *
                                      "(radius Refinement_offset = H_levels = $ro): move inlet_corner upstream"))
    # heights of the band edge as the .geo writes them (the arc, and the wake line at x = chord and x = L)
    P = a.P
    y_at(i, s) = s / info.chord * (-P[i, 1] * sind(info.AoA) + P[i, 2] * cosd(info.AoA))
    te1, te2 = a.te[1], a.te[end]
    ys = [ro * cosd(info.AoA), -ro * cosd(info.AoA), y_at(te1, info.chord) + ro, y_at(te1, info.L) + ro,
          y_at(te2, info.chord) - ro, y_at(te2, info.L) - ro]
    maximum(abs, ys) < y_lim ||
        throw(ArgumentError("Structured mesh: the limits y = ±$y_lim must enclose the refinement band, which reaches y = " *
                            "$(round(minimum(ys), digits = 3)) to $(round(maximum(ys), digits = 3)) (H_levels = $ro around the airfoil " *
                            "and its wake up to the outlet x = L = $(info.L), at AoA = $(info.AoA)): use a larger $(m.curved ? "C" : "inlet_corner y")"))
    m.curved && return nothing
    # the N_inlet nodes are spread by length as the .geo does (Gmsh's Round rounds halves away from zero)
    n = m.divs.inlet.numdiv
    n_side = max(2, round(Int, (n - 1) * -x_in / (2 * -x_in + 2 * y_lim), RoundNearestTiesAway) + 1)
    n_front = n - 2 * (n_side - 1)
    n_front >= 2 || throw(ArgumentError("Structured mesh with a straight inlet: inlet = $n nodes are spread by length over the " *
                                        "polyline ahead of x = 0 ($n_side on each limit piece), which leaves $n_front for the inlet: " *
                                        "use more `inlet` nodes"))
    skew = atand(min(-x_in, y_lim), max(-x_in, y_lim))
    skew < 30 && @warn "Structured mesh with a straight inlet: the far field ahead of x = 0 is $(-x_in) long and $(2y_lim) high, so " *
                       "the cells on the grid lines from the inlet corners to the leading edge have angles down to about " *
                       "$(round(Int, skew))°. A corner with |x| closer to y gives better cells (45° for |x| = y)."
    return nothing
end

# The band must leave at least this fraction of its thickness between its edge and the airfoil
const MIN_BAND_CLEARANCE = 0.1

"""
    band_clearance(airfoil, AoA, H) -> distance

The smallest distance between the airfoil and the edge of the refinement band of the structured mesh, `H` thick, as
`write_structured!` draws it:
- the arc of radius `H` around the origin, which must enclose the leading-edge spline;
- the straight lines from the ends of that arc to the points `H` above and below the trailing edge, which must pass
  above the upper and below the lower surface.

Negative when the band edge cuts through the airfoil. `create_geofile` requires at least
`$(MIN_BAND_CLEARANCE) H`. A thin or strongly cambered airfoil needs a band thicker than its height above the chord
line.
"""
function band_clearance(a::GeoAirfoil, AoA::Real, H::Real)
    P = a.P
    s, c = sind(AoA), cosd(AoA)
    p(i) = (P[i, 1] * c + P[i, 2] * s, -P[i, 1] * s + P[i, 2] * c)   # the point i turned by AoA, as in the .geo
    te1, te2 = a.te[1], a.te[end]
    le1, le2 = a.le_spline
    # signed distance of q from the line through A and B, positive on its left
    left(q, A, B) = ((B[1] - A[1]) * (q[2] - A[2]) - (B[2] - A[2]) * (q[1] - A[1])) / hypot(B[1] - A[1], B[2] - A[2])
    top = minimum(left(p(i), (a.chord * c, p(te1)[2] + H), (H * s, H * c)) for i in te1:le1)
    bottom = minimum(left(p(i), (-H * s, -H * c), (a.chord * c, p(te2)[2] - H)) for i in bottom_points(a))
    nose = minimum(H - hypot(p(i)...) for i in le1:le2)
    return min(top, bottom, nose)
end
