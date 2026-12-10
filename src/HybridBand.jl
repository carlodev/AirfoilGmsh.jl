# Structured boundary-layer band of the hybrid mesh (DomainInfo(hybrid = true, bl_mesh = :structured)): the spacing
# along it, the airfoil geometry it is offset from, and the band itself

# Unwrap an angle sequence so that consecutive values differ by less than π
function unwrap_angles(a::Vector{Float64})
    b = copy(a)
    for k in 2:length(b)
        b[k] -= 2π * round((b[k] - b[k-1]) / 2π)
    end
    return b
end

# Linear interpolation of y(x) on increasing samples x
function interp_linear(x::Vector{Float64}, y::Vector{Float64}, xq::Float64)
    xq <= x[1] && return y[1]
    xq >= x[end] && return y[end]
    k = searchsortedlast(x, xq)
    t = (xq - x[k]) / (x[k+1] - x[k])
    return (1 - t) * y[k] + t * y[k+1]
end

# Ratio r of the sizes h1 r^k, k = 0..n-1 (the first one is h1), that add up to L
function progression_from_start(n::Int, h1::Float64, L::Float64)
    f(lr) = h1 * sum(exp(k * lr) for k in 0:n-1) - L
    lo, hi = -5.0, 5.0
    for _ in 1:200
        mid = (lo + hi) / 2
        f(mid) < 0 ? (lo = mid) : (hi = mid)
    end
    return exp((lo + hi) / 2)
end

# Largest turn of an element when n elements of sizes a q^k (k = 0..n-1) cover the half from the nose
function band_max_turn(s::Vector{Float64}, φ::Vector{Float64}, a::Float64, q::Float64, n::Int)
    S, t = 0.0, 0.0
    for k in 0:n-1
        S1 = S + a * q^k
        t = max(t, abs(interp_linear(s, φ, S1) - interp_linear(s, φ, S)))
        S = S1
    end
    return t
end

const BAND_MAX_GROWTH = 1.2   # largest size ratio between neighbouring elements on the leading edge
# Growth of the unstructured mesh away from the band and strip edges: size + 0.2 × distance, about 1.2 per
# element. Without it the fine spacing at the offset nose (about 1e-3) met the upstream box (0.03) in one
# step, a fan of thin quads in front of the leading edge.
const BAND_EDGE_GROWTH = 0.2

"""
    band_leading_edge(s, φ, h_end, θ, even) -> (n, q, a)

Elements on one half of the leading-edge spline, from the nose (arclength `s = 0`, tangent angle `φ`)
to its far end: `n` sizes `a q^k` growing from the nose. No element turns through more than `θ`
radians (the criterion of `curv_turn_deg`), the last one is not coarser than `h_end` (the spacing of
the neighbouring curve) and `q` ≤ $(BAND_MAX_GROWTH). For the smallest such `n` (even if `even`) the
largest such `q` is taken, which brings the last element closest to `h_end`.

The criterion is met through `q`, not `n`: with many elements the sizes tend to `(q - 1)` times the
distance from the nose, whatever `n`.
"""
function band_leading_edge(s::Vector{Float64}, φ::Vector{Float64}, h_end::Float64, θ::Float64, even::Bool)
    L = s[end]
    qs = range(1.0, BAND_MAX_GROWTH, length = 101)
    n = max(2, ceil(Int, L / h_end))
    even && isodd(n) && (n += 1)
    while n <= 3000
        best = nothing
        for q in qs   # for a given n the last element grows with q
            a = q == 1 ? L / n : L * (q - 1) / (q^n - 1)
            a * q^(n - 1) <= h_end * (1 + 1e-9) || break
            band_max_turn(s, φ, a, q, n) <= θ && (best = (n, q, a))
        end
        best === nothing || return best
        n += even ? 2 : 1
    end
    error("Structured band: no leading-edge spacing of up to 3000 elements meets curv_turn_deg; " *
          "increase curv_turn_deg or set it to 0 (N_inlet uniform nodes)")
end

"""
    band_from_nose(s, φ, a, h_end, θ, even) -> (n, q) or nothing

As [`band_leading_edge`](@ref), with the first element fixed to `a`, so that both halves meet at the
nose with the same spacing: the smallest `n` whose `q` (from the length) meets all three conditions.
"""
function band_from_nose(s::Vector{Float64}, φ::Vector{Float64}, a::Float64, h_end::Float64, θ::Float64, even::Bool)
    L = s[end]
    n = 2
    even && isodd(n) && (n += 1)
    while n * a < L
        q = progression_from_start(n, a, L)
        if q <= BAND_MAX_GROWTH && a * q^(n - 1) <= h_end * (1 + 1e-9) && band_max_turn(s, φ, a, q, n) <= θ
            return n, q
        end
        n += even ? 2 : 1
    end
    return nothing
end

"""
    band_strip(L, h1, h2, even) -> (n, r)

Elements on a wake-strip segment of length `L`: sizes `h1 r^k` that grow from `h1` towards `h2`.
"""
function band_strip(L::Float64, h1::Float64, h2::Float64, even::Bool)
    if h2 <= h1 * (1 + 1e-6) || L <= h1 + h2
        n = max(1, ceil(Int, L / min(h1, h2)))
        even && isodd(n) && (n += 1)
        return n, 1.0
    end
    r = (L - h1) / (L - h2)
    n = max(1, round(Int, 1 + log(h2 / h1) / log(r)))
    even && isodd(n) && (n += 1)
    return n, progression_from_start(n, h1, L)
end

"""
    band_geometry(Airfoil) -> NamedTuple

Evaluate the airfoil splines as the .geo builds them (OpenCASCADE, with the Gmsh library of
GridapGmsh) in airfoil coordinates: the outward unit normal at every data point, the nose (the data
point with the smallest x, where the leading-edge spline is split), arclength and tangent angle on
both halves of the leading-edge spline, the length of the upper and lower splines, and the largest
concave curvature (an offset further than its radius would fold).
"""
function band_geometry(Airfoil::AirfoilParams)
    P = get_coordinates(Airfoil)
    num = Airfoil.points.num
    te, le = Airfoil.points.trailing_edge, Airfoil.points.leading_edge
    bottom_idx = is_sharp(Airfoil) ? [collect(le[2]:num); te[1]] : collect(le[2]:te[2])
    nose = le[1] - 1 + argmin(P[le[1]:le[2], 1])
    area = sum(P[i, 1] * P[mod1(i + 1, num), 2] - P[mod1(i + 1, num), 1] * P[i, 2] for i in 1:num) / 2
    sgn = area > 0 ? 1.0 : -1.0   # counterclockwise points: the outward normal is the tangent turned clockwise

    was_init = gmsh.isInitialized() == 1
    was_init || gmsh.initialize()
    prev_model = was_init ? gmsh.model.getCurrent() : ""
    terminal = gmsh.option.getNumber("General.Terminal")
    gmsh.option.setNumber("General.Terminal", 0)
    gmsh.model.add("AirfoilGmsh_band")
    try
        occ = gmsh.model.occ
        pt = [occ.addPoint(P[i, 1], P[i, 2], 0.0) for i in 1:num]
        c_top = occ.addSpline(pt[te[1]:le[1]])
        c_le = occ.addSpline(pt[le[1]:le[2]])
        c_bot = occ.addSpline(pt[bottom_idx])
        occ.synchronize()

        par(c, i) = gmsh.model.getParametrization(1, c, [P[i, 1], P[i, 2], 0.0])[1]
        function outward(c, u)
            d = gmsh.model.getDerivative(1, c, [u])
            return sgn .* [d[2], -d[1]] ./ hypot(d[1], d[2])
        end
        # arclength and unwrapped tangent angle from u0 to u1
        function sample(c, u0, u1; m = 4001)
            us = collect(range(u0, u1, length = m))
            d = gmsh.model.getDerivative(1, c, us)
            dx, dy = d[1:3:end], d[2:3:end]
            sp = hypot.(dx, dy)
            s = [0.0; cumsum((sp[1:end-1] .+ sp[2:end]) ./ 2 .* abs.(diff(us)))]
            return s, unwrap_angles(atan.(dy, dx))
        end
        bounds(c) = (b = gmsh.model.getParametrizationBounds(1, c); (b[1][1], b[2][1]))

        # normals at the data points; LE1 and LE2 average the two splines that meet there
        nrm = [zeros(2) for _ in 1:num]
        for (c, idx) in ((c_top, collect(te[1]:le[1])), (c_le, collect(le[1]:le[2])), (c_bot, bottom_idx))
            for i in idx
                nrm[i] .+= outward(c, par(c, i))
            end
        end
        nrm = [v ./ hypot(v[1], v[2]) for v in nrm]
        n_te_top = outward(c_top, par(c_top, te[1]))
        n_te_bot = outward(c_bot, par(c_bot, bottom_idx[end]))

        # leading-edge halves, both measured from the nose
        u1, un, u2 = par(c_le, le[1]), par(c_le, nose), par(c_le, le[2])
        sA, φA = sample(c_le, un, u1)
        sB, φB = sample(c_le, un, u2)

        # upper and lower splines: length and the strongest concave curvature (and where it is)
        κ_concave, concave_at = 0.0, (0.0, 0.0)
        lens = Float64[]
        for c in (c_top, c_bot)
            u0, u1 = bounds(c)
            s, φ = sample(c, u0, u1)
            push!(lens, s[end])
            κ = -sgn .* diff(φ) ./ diff(s)
            k = argmax(κ)
            if κ[k] > κ_concave
                κ_concave = κ[k]
                xyz = gmsh.model.getValue(1, c, [u0 + (u1 - u0) * (k - 0.5) / (length(s) - 1)])
                concave_at = (xyz[1], xyz[2])
            end
        end
        return (; nrm, n_te_top, n_te_bot, nose, sA, φA, sB, φB, L_top = lens[1], L_bot = lens[2],
                  κ_concave, concave_at, bottom_idx)
    finally
        gmsh.model.remove()
        gmsh.option.setNumber("General.Terminal", terminal)
        if !was_init
            gmsh.finalize()
        elseif !isempty(prev_model)
            gmsh.model.setCurrent(prev_model)
        end
    end
end



# Do segments p1-p2 and q1-q2 cross (touching at a shared end point does not count)?
function segments_cross(p1, p2, q1, q2)
    orient(a, b, c) = (b[1] - a[1]) * (c[2] - a[2]) - (b[2] - a[2]) * (c[1] - a[1])
    d1, d2 = orient(q1, q2, p1), orient(q1, q2, p2)
    d3, d4 = orient(p1, p2, q1), orient(p1, p2, q2)
    return d1 * d2 < 0 && d3 * d4 < 0
end

# First crossing between the closed polygon `poly` and itself, or between `poly` and the polyline `other`
function polygon_crossing(poly::Vector{NTuple{2,Float64}}, other::Vector{NTuple{2,Float64}})
    n = length(poly)
    for i in 1:n, j in i+2:n
        (i == 1 && j == n) && continue
        segments_cross(poly[i], poly[mod1(i + 1, n)], poly[j], poly[mod1(j + 1, n)]) && return poly[i]
    end
    for i in 1:n, j in 1:length(other)-1
        segments_cross(poly[i], poly[mod1(i + 1, n)], other[j], other[j+1]) && return poly[i]
    end
    return nothing
end


"""
    band_plan(m, geom; fuse = nothing) -> NamedTuple

The numbers of the structured band (`DomainInfo(bl_mesh = :structured)`), checked before anything is written:
`N_refinement` (raised to odd for quads), the two halves of the leading edge (`nA`, `nB` elements from the nose,
growing by `qA`, `qB`), the wake strip (`n_s` elements growing by `r_s`, rails ending `rail_dy` from y_TE at the cap,
whose cells are `h_cap` across) and, fused with the upstream strip, its block (`n_f` elements growing by `r_f`).
`geom` is [`band_geometry`](@ref). `fuse = (; n_min, h, x_cap, ys)`: the upstream strip ends at x = `x_cap`, between
y = `ys`, in cells `h` long, and has at least `n_min` elements across.

The criteria: on the leading edge no element turns through more than `curv_turn_deg` and neighbours grow by at
most $(BAND_MAX_GROWTH), as in [`band_leading_edge`](@ref). The strip widens linearly so that its end, the cap, has square
cells of the airfoil spacing at the trailing edge (kept inside the wake box). The band cannot be thicker than half
the smallest concave radius of the airfoil, the band and strip outline must cross neither itself nor the airfoil and
must fit in the far field, and the fused block must not cross the band and must be at least two cells long.
"""
function band_plan(m::MeshSetup, geom; fuse = nothing)
    info, bl, sizes, divs, a = m.info, m.bl, m.sizes, m.divs, m.airfoil
    chord, L, quad = info.chord, info.L, m.quad
    H = bl.H_levels
    # with quads every curve of the unstructured surface needs an even number of edges (full-quad), the
    # strip cap included, so N_refinement is raised to an odd count there, as the airfoil node counts are
    N_ref = quad ? 2 * fld(round(Int, bl.N_levels), 2) + 1 : round(Int, bl.N_levels)
    P = get_coordinates(a)
    num = a.points.num
    te, le = a.points.trailing_edge, a.points.leading_edge
    sharp = is_sharp(a)
    te_last = te[end]
    α = deg2rad(info.AoA)
    rx(X, Y) = X * cos(α) + Y * sin(α)
    ry(X, Y) = -X * sin(α) + Y * cos(α)

    H * geom.κ_concave < 0.5 || throw(ArgumentError("Structured band: H_levels = $H is too thick for the concave part of the airfoil " *
                                                     "at (x, y) = $(round.(geom.concave_at, digits = 4)) (radius of curvature " *
                                                     "$(round(1 / geom.κ_concave, sigdigits = 3))): the offset would fold. " *
                                                     "Use H_levels < $(round(0.5 / geom.κ_concave, sigdigits = 3)), or smooth the airfoil there."))

    # Spacing on the upper and lower splines (odd node counts for quads, as nodes() writes them)
    odd(n) = quad ? 2 * fld(n, 2) + 1 : n
    h_top = geom.L_top / (odd(divs.Airfoil_Top.numdiv) - 1)
    h_bot = geom.L_bot / (odd(divs.Airfoil_Bottom.numdiv) - 1)

    # Leading-edge halves: geometric from the nose, curv_turn_deg as in VMSAdjoint (or N_inlet uniform nodes)
    θ = deg2rad(sizes.curv_turn_deg)
    if θ > 0
        nA, qA, aA = band_leading_edge(geom.sA, geom.φA, h_top, θ, quad)
        nB, qB, aB = band_leading_edge(geom.sB, geom.φB, h_bot, θ, quad)
        # the same first element on both sides of the nose: refit the half that starts coarser
        h_nose = min(aA, aB)
        if aA > h_nose * (1 + 1e-6)
            fit = band_from_nose(geom.sA, geom.φA, h_nose, h_top, θ, quad)
            fit === nothing || ((nA, qA) = fit)
        elseif aB > h_nose * (1 + 1e-6)
            fit = band_from_nose(geom.sB, geom.φB, h_nose, h_bot, θ, quad)
            fit === nothing || ((nB, qB) = fit)
        end
    else
        nt = max(2, divs.Inlet.numdiv - 1)
        nA = max(1, round(Int, nt * geom.sA[end] / (geom.sA[end] + geom.sB[end])))
        nB = max(1, nt - nA)
        quad && isodd(nA) && (nA += 1)
        quad && isodd(nB) && (nB += 1)
        qA = qB = 1.0
        h_nose = min(geom.sA[end] / nA, geom.sB[end] / nB)
    end
    # The upstream strip fused with the band has the leading-edge elements across: at least n_min of them, so
    # that its cells are not coarser than `upstream` across. Extra elements keep the spacing at the nose, the
    # halves then grow more slowly (uniform where that is finer still).
    if fuse !== nothing && nA + nB < fuse.n_min
        extra = fuse.n_min - nA - nB
        dA = round(Int, extra * geom.sA[end] / (geom.sA[end] + geom.sB[end]))
        nA += quad && isodd(dA) ? dA + 1 : dA
        nB = max(nB, fuse.n_min - nA)
        quad && isodd(nB) && (nB += 1)
        refit(n, L) = θ > 0 && n * h_nose < L ? progression_from_start(n, h_nose, L) : 1.0
        qA, qB = refit(nA, geom.sA[end]), refit(nB, geom.sB[end])
        θ > 0 || (h_nose = min(geom.sA[end] / nA, geom.sB[end] / nB))
    end

    # Offset points (airfoil coordinates): every data point moved by H along its outward normal
    offs = [(P[i, 1] + H * geom.nrm[i][1], P[i, 2] + H * geom.nrm[i][2]) for i in 1:num]
    o_top_xy = (P[te[1], 1] + H * geom.n_te_top[1], P[te[1], 2] + H * geom.n_te_top[2])
    o_bot_xy = (P[te_last, 1] + H * geom.n_te_bot[1], P[te_last, 2] + H * geom.n_te_bot[2])

    # Wake strip, in the frame of the free stream, from the trailing edge to the cap at x_TE + strip_length.
    # Rails from the top edge down: (origin point in airfoil coordinates, y offset of its cap point from y_TE)
    x_te = sum(P[i, 1] for i in te) / length(te)
    y_te = sum(P[i, 2] for i in te) / length(te)
    x_TE, y_TE = rx(x_te, y_te), ry(x_te, y_te)
    ℓ = sizes.strip_length * chord
    h_strip = min(h_top, h_bot)                      # along the strip, and across its cap
    N_edge = odd(divs.Edge.numdiv)
    W = (N_ref - 1) * h_strip                        # height of a band block at the cap
    W_mid = sharp ? 0.0 : (N_edge - 1) * h_strip     # height of the block behind a blunt base
    if W_mid / 2 + W > sizes.wake_width * chord
        # keep the strip inside the wake box: smaller (no longer square) cells across the cap
        s = sizes.wake_width * chord / (W_mid / 2 + W)
        W, W_mid = W * s, W_mid * s
    end
    h_cap = W / (N_ref - 1)
    n_s, r_s = band_strip(ℓ, h_strip, h_cap, quad)
    rail_xy = [o_top_xy, (P[te[1], 1], P[te[1], 2])]
    rail_dy = [W_mid / 2 + W, W_mid / 2]
    if !sharp
        push!(rail_xy, (P[te[2], 1], P[te[2], 2]))
        push!(rail_dy, -W_mid / 2)
    end
    push!(rail_xy, o_bot_xy)
    push!(rail_dy, -W_mid / 2 - W)
    # how much the strip widens: the top edge from H to W over ℓ
    spread = maximum(atan(abs(rail_dy[k] - (ry(rail_xy[k]...) - y_TE)), ℓ) for k in (1, length(rail_xy)))
    if rad2deg(spread) > 20
        @warn "Structured band: the wake strip widens by $(round(rad2deg(spread), digits = 1))° on each side (from " *
              "H_levels at the trailing edge to $(round(W, sigdigits = 3)) at its end). Lengthen strip_length for smoother cells."
    end

    # The band and strip outline must be a simple polygon around the airfoil, inside the far field
    outline = [(rx(p...), ry(p...)) for p in [o_top_xy; offs[te[1]+1:le[2]]; offs[geom.bottom_idx[2:end-1]]; o_bot_xy]]
    append!(outline, [(x_TE + ℓ, y_TE + dy) for dy in reverse(rail_dy)])
    wall = [(rx(P[i, 1], P[i, 2]), ry(P[i, 1], P[i, 2])) for i in [collect(1:num); 1]]
    hit = polygon_crossing(outline, wall)
    hit === nothing || throw(ArgumentError("Structured band: the band or its wake strip crosses itself or the airfoil near " *
                                           "(x, y) = $(round.(hit, digits = 4)). Use a thinner H_levels, or smooth the airfoil there."))
    x_in, y_lim = far_field_box(info)
    xs, ys = first.(outline), last.(outline)
    (maximum(xs) < L && minimum(xs) > x_in && maximum(abs.(ys)) < y_lim) ||
        throw(ArgumentError("Structured band: the band and its wake strip (x up to $(round(maximum(xs), digits = 3))) do not fit " *
                            "inside the far field [$x_in, $L] × [-$y_lim, $y_lim]: shorten strip_length."))

    # Upstream strip fused with the band: a block from the strip end (the cap, x = x_cap, y = ys[1] to ys[2] in
    # the frame of the free stream) to the band edge around the leading-edge spline. Its sides are straight
    # rails from the cap corners to the band edge at the ends of the spline.
    n_f, r_f, h_f = 0, 1.0, 0.0
    if fuse !== nothing
        o_le = [(rx(offs[i]...), ry(offs[i]...)) for i in (le[1], le[2])]   # top, bottom
        corners = [(fuse.x_cap, fuse.ys[2]), (fuse.x_cap, fuse.ys[1])]
        fuse.x_cap < minimum(xs) ||
            throw(ArgumentError("Upstream strip fused with the band: its end, upstream_gap = $(sizes.upstream_gap) ahead of the leading edge, " *
                                "is inside the band (H_levels = $H): use a larger upstream_gap"))
        n_out = length(outline)
        for k in 1:2, j in 1:n_out
            segments_cross(o_le[k], corners[k], outline[j], outline[mod1(j + 1, n_out)]) &&
                throw(ArgumentError("Upstream strip fused with the band: the side from the strip end at (x, y) = " *
                                    "$(round.(corners[k], digits = 3)) to the band at $(round.(o_le[k], digits = 3)) crosses the band. " *
                                    "Use a larger upstream_gap or upstream_width."))
        end
        # Along the block the cells grow from the outer layer of the band (times G) to `upstream` at the cap. Its node
        # lines run from the band to the cap, so the cells along it scale with its length, shorter in the middle
        # (from the nose) than along the rails: the progression is set for the middle, where the flow arrives.
        G = bl.G
        h_out = G == 1 ? H / (N_ref - 1) : H * (G - 1) * G^(N_ref - 2) / (G^(N_ref - 1) - 1)
        o_nose = (rx(offs[geom.nose]...), ry(offs[geom.nose]...))
        L_mid = hypot(fuse.x_cap - o_nose[1], (fuse.ys[1] + fuse.ys[2]) / 2 - o_nose[2])
        h_f = min(G * h_out, fuse.h)
        # one element along (the cap 0.001 ahead of the band nose) gave inverted cells
        L_mid >= 2h_f || throw(ArgumentError("Upstream strip fused with the band: its end is only $(round(L_mid, sigdigits = 2)) ahead of the band, " *
                                             "less than two cells of the block ($(round(2h_f, sigdigits = 2))): use upstream_gap ≥ " *
                                             "$(ceil((sizes.upstream_gap * chord + 2h_f - L_mid) / chord, digits = 3)) (0.5 gives a smooth fan)"))
        n_f, r_f = band_strip(L_mid, h_f, fuse.h, quad)
    end
    return (; nA, qA, nB, qB, h_nose, h_cap, n_s, r_s, rail_dy, n_f, r_f, h_f)
end

"""
    write_band!(g, m, geom, plan, af, far_loop; fuse = nothing) -> (; surfaces, edge_curves, airfoil_curves, n_le)

Write the structured band of [`band_plan`](@ref), its wake strip and the unstructured surface around them, which
`far_loop` (signed curves) closes on the outside. `af` are the airfoil curves. Returns all the surfaces (the
unstructured one first), the curves on the outline of the band and strip (the edges of the unstructured surface
inside the far field), the airfoil curves (the leading-edge spline is split at the nose into `le_A` and `le_B`), and
the number of leading-edge elements.

The band is the airfoil offset outward by `Refinement_offset`, in four transfinite blocks: upper surface, the two
halves of the leading-edge spline (split at the nose with OCC `BooleanFragments`: two independent splines kinked by
up to 22° on sparse data), lower surface. Behind the trailing edge it continues as the wake strip, `Strip_length`
chords long along the free stream: two blocks (three behind a blunt base) with the same nodes across.

`fuse = (; cap, cap_bot, cap_top)` fuses the upstream strip with the band: a transfinite block from the strip end,
the curve `cap` of `far_loop` from `cap_bot` to `cap_top`, to the band edge around the leading-edge spline. The
unstructured surface then goes around the band from `cap_bot` back to `cap_top` instead of along `cap`, one loop
without a hole.
"""
function write_band!(g::GeoFile, m::MeshSetup, geom, p, af, far_loop::Vector; fuse = nothing)
    a = m.airfoil
    P = get_coordinates(a)
    num = a.points.num
    te, le = a.points.trailing_edge, a.points.leading_edge
    sharp = is_sharp(a)
    te_last = te[end]
    nose = geom.nose

    section(g, "Structured boundary layer")
    comment(g, """
    A band of thickness Refinement_offset around the airfoil (transfinite, N_refinement nodes across growing by
    P_refinement from the wall), continued behind the trailing edge as a wake strip Strip_length chords long, which
    widens to square cells of $(round(p.h_cap, sigdigits = 3)) at its end; the rest of the far field is unstructured. The node counts
    below are computed by AirfoilGmsh: changing Strip_length or the airfoil nodes in the GUI does not update them.
    Leading edge, split at the nose: $(p.nA) + $(p.nB) elements, $(round(p.h_nose, sigdigits = 3)) at the nose ($(round(m.sizes.curv_turn_deg, sigdigits = 3))
    degrees per element at most); wake strip: $(p.n_s) elements""")
    emit(g, """
    band_le[] = BooleanFragments{ Curve{$(af.le)}; Delete; }{ Point{$nose}; Delete; };
    band_b[] = Abs(Boundary{ Curve{band_le[0]}; });
    If (band_b[0] == $(le[1]) || band_b[1] == $(le[1]))
      le_A = band_le[0]; le_B = band_le[1];
    Else
      le_A = band_le[1]; le_B = band_le[0];
    EndIf
    band_b[] = Abs(Boundary{ Curve{le_A}; });
    If (band_b[0] != $(le[1]))
      le_A = -le_A;
    EndIf
    band_b[] = Abs(Boundary{ Curve{le_B}; });
    If (band_b[0] != $nose)
      le_B = -le_B;
    EndIf
    """)
    skip_curves!(g, 2)   # the two fragments

    # Offset points, written so that they follow AoA and Refinement_offset
    offset(i, n) = point!(g, rot_x("$(P[i, 1]) + Refinement_offset*($(n[1]))", "$(P[i, 2]) + Refinement_offset*($(n[2]))"),
                          rot_y("$(P[i, 1]) + Refinement_offset*($(n[1]))", "$(P[i, 2]) + Refinement_offset*($(n[2]))"))
    off = zeros(Int, num)
    for i in 1:num
        i in te || (off[i] = offset(i, geom.nrm[i]))
    end
    o_top = offset(te[1], geom.n_te_top)
    o_bot = offset(te_last, geom.n_te_bot)

    # Wall-normal lines and offset curves
    n_le1, n_nose, n_le2 = line!(g, le[1], off[le[1]]), line!(g, nose, off[nose]), line!(g, le[2], off[le[2]])
    n_tet, n_teb = line!(g, te[1], o_top), line!(g, te_last, o_bot)
    off_top = spline!(g, [o_top; off[te[1]+1:le[1]]])
    off_A = spline!(g, off[le[1]:nose])
    off_B = spline!(g, off[nose:le[2]])
    off_bot = spline!(g, [off[geom.bottom_idx[1:end-1]]; o_bot])
    if fuse !== nothing
        fuse_top = line!(g, off[le[1]], fuse.cap_top)
        fuse_bot = line!(g, off[le[2]], fuse.cap_bot)
    end

    # Wake strip: a straight rail from each origin to its cap point, and the cap lines between them
    origins = sharp ? [o_top, te[1], o_bot] : [o_top, te[1], te[2], o_bot]
    caps = [point!(g, "x_TE + Strip_length*chord", "y_TE + ($dy)") for dy in p.rail_dy]
    rails = [line!(g, o, c) for (o, c) in zip(origins, caps)]
    # blocks between consecutive rails, the cross lines going from the inner rail (the wake line) outward:
    #   (inner rail, outer rail, upstream side oriented inner -> outer, nodes across at the cap)
    nr = length(rails)
    blocks = [(2, 1, n_tet, nodes(m, "N_refinement"))]
    sharp || push!(blocks, (2, 3, af.te, nodes(m, "N_edge")))
    push!(blocks, (nr - 1, nr, n_teb, nodes(m, "N_refinement")))
    cap_lines = [line!(g, caps[i], caps[o]) for (i, o, _, _) in blocks]

    # Surfaces: the first is the unstructured far field with the band and strip as a hole, the rest is transfinite
    hole = Any[off_top, off_A, off_B, off_bot, rails[nr]]
    for k in nr-1:-1:1   # up the cap, from the bottom rail to the top rail
        b = findfirst(bl -> Set(bl[1:2]) == Set((k, k + 1)), blocks)
        push!(hole, blocks[b][1] == k + 1 ? cap_lines[b] : -cap_lines[b])
    end
    push!(hole, -rails[1])
    if fuse === nothing
        s_outer = surface!(g, far_loop, hole)
        edge = hole
    else
        # the fused strip joins the hole to the far field: one loop, which leaves far_loop at the strip end (the
        # cap), goes around the band from the bottom end of the leading-edge spline and comes back at the top end
        edge = [hole[4:end]; hole[1]; fuse_top; fuse_bot]
        k = findfirst(==(fuse.cap), far_loop)
        s_outer = surface!(g, [far_loop[1:k-1]; -fuse_bot; hole[4:end]; hole[1]; fuse_top; far_loop[k+1:end]])
    end
    band = [surface!(g, [af.top, n_le1, -off_top, -n_tet]),
            surface!(g, ["le_A", n_nose, -off_A, -n_le1]),
            surface!(g, ["le_B", n_le2, -off_B, -n_nose]),
            surface!(g, [af.bottom, n_teb, -off_bot, -n_le2])]
    for (b, (i, o, up, _)) in enumerate(blocks)
        push!(band, surface!(g, [rails[i], cap_lines[b], -rails[o], -up]))
    end
    fuse === nothing || (s_fuse = surface!(g, [fuse.cap, -fuse_top, off_A, off_B, fuse_bot]))

    # Node distributions
    transfinite_curves!(g, [n_le1, n_nose, n_le2, n_tet, n_teb], nodes(m, "N_refinement"), "P_refinement")
    transfinite_curves!(g, [off_top], nodes(m, "N_airfoil_top"))
    transfinite_curves!(g, [off_bot], nodes(m, "N_airfoil_bottom"))
    transfinite_curves!(g, ["le_A", off_A], p.nA + 1, 1 / p.qA)
    transfinite_curves!(g, ["le_B", off_B], p.nB + 1, p.qB)
    transfinite_curves!(g, rails, p.n_s + 1, p.r_s)
    for (c, (_, _, _, ncap)) in zip(cap_lines, blocks)
        transfinite_curves!(g, [c], ncap)   # uniform across the cap
    end
    foreach(s -> transfinite_surface!(g, s), band)
    if fuse !== nothing
        comment(g, "Upstream strip fused with the band: a block from the strip end to the band around the leading-edge spline,\n" *
                   "$(p.nA + p.nB) elements across (the leading-edge ones) and $(p.n_f) along, from $(round(p.h_f, sigdigits = 3)) at the band to Size_upstream")
        transfinite_curves!(g, [fuse_top, fuse_bot], p.n_f + 1, p.r_f)
        # five sides: the band side is the two halves of the leading edge
        transfinite_surface!(g, s_fuse; corners = [fuse.cap_bot, fuse.cap_top, off[le[1]], off[le[2]]])
        push!(band, s_fuse)
    end
    af_curves = [af.top, "Abs(le_A)", "Abs(le_B)", af.bottom]
    sharp || push!(af_curves, af.te)
    return (; surfaces = [s_outer; band], edge_curves = [abs(c) for c in edge], airfoil_curves = af_curves, n_le = p.nA + p.nB)
end
