# What every mesh shares: the checked options, the parameters at the top of the .geo, and the airfoil

"""
    MeshSetup(airfoil, name, divs, info, bl, sizes)

The options of one mesh, checked, with the airfoil (a [`GeoAirfoil`](@ref AirfoilGmsh.GeoAirfoil) named `name`, from
the CSV file or the `AirfoilPoints` `airfoil`) and the choices that follow from them.
`sizes` is `nothing` for the structured mesh and a `HybridSizes` for the hybrid one.
"""
struct MeshSetup
    airfoil::GeoAirfoil
    info::DomainInfo
    divs::DomainMeshDivisions
    bl::BoundaryLayer
    sizes::Union{Nothing,HybridSizes}
    hybrid::Bool
    quad::Bool      # QUAD()/HEX(): quadrilaterals, hexahedra in 3D
    curved::Bool    # the inlet is the half circle of radius C
    band::Bool      # hybrid, bl_mesh = :structured
    strip::Bool     # hybrid, upstream_mesh = :structured
    box::Bool       # hybrid, with the upstream box (upstream_length > 0)
end

function MeshSetup(source::AirfoilSource, name::String, divs::DomainMeshDivisions, info::DomainInfo, bl::BoundaryLayer,
                   sizes::Union{Nothing,HybridSizes})
    hybrid = sizes !== nothing
    check_options(info, bl, sizes)
    airfoil = GeoAirfoil(source, info.chord, name)
    m = MeshSetup(airfoil, info, divs, bl, sizes, hybrid, info.elements isa Union{QUAD,HEX}, info.inlet_shape == :curved,
                  hybrid && info.bl_mesh == :structured, hybrid && info.upstream_mesh == :structured,
                  hybrid && sizes.upstream_length > 0)
    if hybrid && !m.band && sizes.curv_turn_deg == 0 && divs.inlet.numdiv < 3
        throw(ArgumentError("Hybrid mesh with curv_turn_deg = 0: inlet = $(divs.inlet.numdiv) nodes: the leading-edge spline is " *
                            "split at the leading edge, so it needs at least 3"))
    end
    if !hybrid
        check_structured_far_field(m)
    elseif m.quad && !m.band
        @warn "Quad hybrid mesh with bl_mesh = :field: Gmsh's recombination usually leaves a few triangles (prisms in 3D) " *
              "on the front of the boundary-layer field$(is_sharp(airfoil) ? "" : ", and more behind the base of a blunt trailing edge"). " *
              "Their number changes from run to run, and GridapGmsh cannot read such a mesh. Use DomainInfo(bl_mesh = :structured), " *
              "which is all quadrilaterals, or TRI()/TETRA(), or check the element types after meshing."
    end
    return m
end

"""
    check_options(info, bl, sizes)

Check the options that do not depend on the airfoil. `sizes === nothing` for the structured mesh.
"""
function check_options(info::DomainInfo, bl::BoundaryLayer, sizes::Union{Nothing,HybridSizes})
    info.dimension in (2, 3) || throw(ArgumentError("dimension must be 2 or 3, got $(info.dimension)"))
    check_inlet(info)
    if sizes === nothing
        info.bl_mesh == :field ||
            throw(ArgumentError("bl_mesh = :$(info.bl_mesh) is only available for hybrid meshes (DomainInfo(hybrid = true)): " *
                                "the structured mesh has its own refinement band"))
        info.upstream_mesh == :unstructured ||
            throw(ArgumentError("upstream_mesh = :$(info.upstream_mesh) is only available for hybrid meshes (DomainInfo(hybrid = true)): " *
                                "the structured mesh is structured everywhere"))
        return nothing
    end
    info.bl_mesh in (:field, :structured) || throw(ArgumentError("bl_mesh must be :field or :structured, got :$(info.bl_mesh)"))
    info.upstream_mesh in (:unstructured, :structured) ||
        throw(ArgumentError("upstream_mesh must be :unstructured or :structured, got :$(info.upstream_mesh)"))
    sizes.curv_turn_deg >= 0 || throw(ArgumentError("HybridSizes: curv_turn_deg must be ≥ 0 (0 switches curvature sizing off), got $(sizes.curv_turn_deg)"))
    0 <= sizes.upstream_length < Inf ||
        throw(ArgumentError("HybridSizes: upstream_length must be finite and ≥ 0 (0 switches the upstream box off), got $(sizes.upstream_length)"))
    if sizes.upstream_length > 0
        sizes.upstream > 0 || throw(ArgumentError("HybridSizes: upstream must be > 0, got $(sizes.upstream)"))
        sizes.upstream_width > 0 || throw(ArgumentError("HybridSizes: upstream_width must be > 0, got $(sizes.upstream_width)"))
    end
    if info.upstream_mesh == :structured
        sizes.upstream_length > 0 || throw(ArgumentError("upstream_mesh = :structured fills the upstream box with a structured strip from the " *
                                                         "inlet: set HybridSizes(upstream_length) to at least the distance from the leading edge to the inlet"))
        sizes.upstream_gap * info.chord > bl.H_levels ||
            throw(ArgumentError("HybridSizes: upstream_gap = $(sizes.upstream_gap) must be larger than H_levels = $(bl.H_levels): " *
                                "the structured upstream strip ends ahead of the boundary layer"))
    end
    info.bl_mesh == :structured && (sizes.strip_length > 0 ||
        throw(ArgumentError("HybridSizes: strip_length must be > 0, got $(sizes.strip_length)")))
    if bl.H_levels > 0.1 * info.chord
        @warn "Hybrid mesh: the boundary layer is H_levels = $(bl.H_levels) thick. In hybrid mode this is the " *
              "thickness of the stretched-element layer, not of the refinement band of the structured mesh; a few percent of the chord is typical, " *
              "e.g. BoundaryLayer(H_levels = 0.02, N_levels = 29, G = 1.12)."
    end
    return nothing
end

"Check `inlet_shape` and `inlet_corner`."
function check_inlet(info::DomainInfo)
    (; inlet_shape, inlet_corner) = info
    inlet_shape in (:curved, :straight) || throw(ArgumentError("inlet_shape must be :curved or :straight, got :$inlet_shape"))
    if inlet_corner !== nothing
        inlet_shape == :straight || throw(ArgumentError("inlet_corner only applies to inlet_shape = :straight, got :$inlet_shape"))
        inlet_corner[1] < 0 < inlet_corner[2] || throw(ArgumentError("inlet_corner = $inlet_corner is the top inlet corner (x, y): it must be " *
                                                                     "ahead of and above the airfoil, x < 0 < y"))
    end
    return nothing
end

"The far field: the inlet x = X_inlet (the leftmost point of the arc when curved) and the limits y = ±Y_limits."
far_field_box(info::DomainInfo) = info.inlet_corner === nothing ? (-info.C, info.C) : info.inlet_corner

"Node count `n` (a .geo expression), raised to an odd number when the hybrid mesh needs it (see `write_hybrid!`)."
nodes(m::MeshSetup, n) = m.hybrid && m.quad ? "(2*Floor(($(fmt(n)))/2) + 1)" : fmt(n)

# The point (x, y) of the airfoil rotated by AoA, as .geo expressions (x and y can be expressions too)
rot_x(x, y) = "($(fmt(x)))*Cos(AoA) + ($(fmt(y)))*Sin(AoA)"
rot_y(x, y) = "-($(fmt(x)))*Sin(AoA) + ($(fmt(y)))*Cos(AoA)"

"The airfoil points of the lower spline, from the lower end of the leading-edge spline to the trailing edge."
function bottom_points(a::GeoAirfoil)
    te, le = a.te, a.le_spline
    return is_sharp(a) ? [collect(le[2]:a.num); te[1]] : collect(le[2]:te[2])
end

"""
    write_header!(g, m)

The start of the .geo: a summary, then every parameter the mesh uses, as a GUI parameter (`Parameters/...`), and
nothing it does not use. Lengths are in chords.
"""
function write_header!(g::GeoFile, m::MeshSetup)
    info, divs, bl, s = m.info, m.divs, m.bl, m.sizes
    corner = info.inlet_corner
    blunt = !is_sharp(m.airfoil)
    elements = info.dimension == 3 ? (m.quad ? "hexahedra" : "tetrahedra") : (m.quad ? "quadrilaterals" : "triangles")
    parts = ["$(info.dimension)D", elements, "$(m.curved ? "curved" : "straight") inlet"]
    if m.hybrid
        push!(parts, "boundary layer: $(m.band ? "structured band" : "Gmsh field")")
        m.box && push!(parts, "upstream box$(m.strip ? " with a structured strip" : "")")
    end
    emit(g, "SetFactory(\"OpenCASCADE\");\n")
    comment(g, """
    AirfoilGmsh: $(m.hybrid ? "hybrid mesh" : "structured C-mesh") of $(basename(m.airfoil.name)): $(join(parts, ", ")).
    Written by AirfoilGmsh.create_geofile. The parameters below can be changed in the Gmsh GUI (Parameters/...).""")

    section(g, "Parameters (lengths in chords)")
    parameter(g, "AoA_deg", info.AoA; label = "AoA", doc = "angle of attack in degrees; the free stream is along +x")
    variable(g, "AoA", "AoA_deg*Pi/180")
    variable(g, "chord", info.chord)
    if m.curved || corner === nothing
        parameter(g, "C", info.C; doc = m.curved ? "inlet: half circle of radius C; limits y = ±C" : "inlet x = -C, limits y = ±C")
    end
    parameter(g, "L", info.L; doc = "outlet x = L")
    if corner === nothing
        variable(g, "X_inlet", "-C")
        variable(g, "Y_limits", "C")
    else
        parameter(g, "X_inlet", corner[1]; doc = "inlet x = X_inlet")
        parameter(g, "Y_limits", corner[2]; doc = "limits y = ±Y_limits")
    end
    if info.dimension == 3
        parameter(g, "Hz", info.chord * info.Hz; doc = "span; periodic in z")
        parameter(g, "Nz", divs.nz.numdiv; doc = "element layers across the span")
    end
    parameter(g, "N_airfoil_top", divs.airfoil_top.numdiv; doc = "nodes on the upper surface, x = 0.07 to the trailing edge")
    parameter(g, "N_airfoil_bottom", divs.airfoil_bottom.numdiv; doc = "nodes on the lower surface")
    blunt && parameter(g, "N_edge", divs.edge.numdiv; doc = "nodes on the base of the trailing edge")
    if !m.hybrid || (!m.band && s.curv_turn_deg == 0)
        parameter(g, "N_inlet", divs.inlet.numdiv; doc = m.hybrid ? "nodes on the leading-edge spline (x < 0.07)" :
                                                         "nodes around the leading edge: its spline, the band arc and the inlet")
    end
    parameter(g, "Refinement_offset", bl.H_levels; doc = m.hybrid ? "boundary-layer thickness" : "thickness of the refinement band")
    parameter(g, "N_refinement", bl.N_levels; doc = "nodes across it")
    parameter(g, "P_refinement", bl.G; doc = "growth ratio across it, from the wall")
    if !m.hybrid
        parameter(g, "N_vertical", divs.vertical.numdiv; doc = "nodes from the band to the limits and the inlet")
        parameter(g, "P_vertical", divs.vertical.progression; doc = "growth ratio, outward")
        parameter(g, "N_shear", divs.shear.numdiv; doc = "nodes along the wake, trailing edge to outlet")
        parameter(g, "P_shear", divs.shear.progression; doc = "growth ratio, downstream")
        return
    end
    parameter(g, "Size_farfield", s.farfield; doc = "element size away from the airfoil and the boxes")
    parameter(g, "Size_wake", s.wake; doc = "element size in the wake box")
    parameter(g, "Wake_length", s.wake_length; doc = "wake box: from the trailing edge downstream")
    parameter(g, "Wake_width", s.wake_width; doc = "wake box: half-height")
    if m.box
        parameter(g, "Size_upstream", s.upstream; doc = "element size in the upstream box")
        parameter(g, "Upstream_length", s.upstream_length; doc = "upstream box: from the leading edge upstream")
        parameter(g, "Upstream_width", s.upstream_width; doc = "upstream box: half-height")
    end
    m.strip && parameter(g, "Upstream_gap", s.upstream_gap; doc = "the upstream strip ends this far ahead of the leading edge")
    m.band && parameter(g, "Strip_length", s.strip_length; doc = "length of the wake strip of the band")
    !m.band && s.curv_turn_deg > 0 && parameter(g, "Curv_turn_deg", s.curv_turn_deg; doc = "largest turn of a leading-edge element, degrees")
    return
end

"""
    write_airfoil!(g, a) -> (; top, le_top, le_bottom, bottom, te)

The airfoil: its points (tags 1 to N, in Selig order, see [`GeoAirfoil`](@ref AirfoilGmsh.GeoAirfoil)) rotated by AoA,
and its curves, in Selig order:
- `top`: the upper surface, from the trailing edge to x = 0.07;
- `le_top`, `le_bottom`: the leading-edge spline (x < 0.07), from the upper surface to the leading edge of
  AirfoilTools (`i_le`) and on to the lower surface;
- `bottom`: the lower surface back to the trailing edge;
- `te`: the base of a blunt trailing edge, from its upper to its lower corner (`nothing` when it is sharp).

The leading-edge spline is one spline through all its points, split at `i_le` with OpenCASCADE's
`BooleanFragments`: the two halves are the two pieces of the same curve, so they meet without a kink (two splines
drawn separately kinked by up to 22° on sparse data). OpenCASCADE numbers the pieces, so `le_top` and `le_bottom`
are .geo variables (signed curve tags, oriented as above), not numbers.
"""
function write_airfoil!(g::GeoFile, a::GeoAirfoil)
    section(g, "Airfoil")
    P = a.P
    for i in 1:a.num
        point!(g, rot_x(P[i, 1], P[i, 2]), rot_y(P[i, 1], P[i, 2]))
    end
    te, le, i_le = a.te, a.le_spline, a.i_le
    top = spline!(g, collect(te[1]:le[1]))
    lec = spline!(g, collect(le[1]:le[2]))
    bottom = spline!(g, bottom_points(a))
    tec = is_sharp(a) ? nothing : line!(g, te[1], te[2])
    comment(g, "The leading-edge spline, split at the leading edge (point $i_le): le_top from point $(le[1]), le_bottom to point $(le[2])")
    emit(g, """
    af_le[] = BooleanFragments{ Curve{$lec}; Delete; }{ Point{$i_le}; Delete; };
    af_b[] = Abs(Boundary{ Curve{af_le[0]}; });
    If (af_b[0] == $(le[1]) || af_b[1] == $(le[1]))
      le_top = af_le[0]; le_bottom = af_le[1];
    Else
      le_top = af_le[1]; le_bottom = af_le[0];
    EndIf
    af_b[] = Abs(Boundary{ Curve{le_top}; });
    If (af_b[0] != $(le[1]))
      le_top = -le_top;
    EndIf
    af_b[] = Abs(Boundary{ Curve{le_bottom}; });
    If (af_b[0] != $i_le)
      le_bottom = -le_bottom;
    EndIf
    """)
    delete!(g.ends, lec)   # the spline is gone, and its pieces have no fixed tags
    skip_curves!(g, 2)     # the tags OpenCASCADE may give the pieces
    return (; top, le_top = "le_top", le_bottom = "le_bottom", bottom, te = tec)
end

"""
    airfoil_sides(af) -> (; top, bottom, base)

The airfoil curves of [`write_airfoil!`](@ref) by side, unsigned, as the physical groups take them: the upper
surface `top` (the upper surface and the upper half of the leading-edge spline), the lower surface `bottom`, and the
base of a blunt trailing edge (empty when it is sharp). The split between `top` and `bottom` is the leading edge of
AirfoilTools.
"""
airfoil_sides(af) = (; top = Any[af.top, "Abs($(af.le_top))"], bottom = Any["Abs($(af.le_bottom))", af.bottom],
                     base = af.te === nothing ? Any[] : Any[af.te])

"The airfoil curves (unsigned), in Selig order: the upper surface, the lower surface, the base."
airfoil_curves(af) = (s = airfoil_sides(af); [s.top; s.bottom; s.base])

"The closed loop of the airfoil curves (signed), from the trailing edge over the upper surface and back."
airfoil_loop(af) = af.te === nothing ? Any[af.top, af.le_top, af.le_bottom, af.bottom] :
                                       Any[af.top, af.le_top, af.le_bottom, af.bottom, -af.te]

"""
    le_split_fraction(a)

The fraction of the length of the leading-edge spline (its polyline) from its upper end to the leading edge `i_le`:
the share of the leading-edge nodes on `le_top`.
"""
function le_split_fraction(a::GeoAirfoil)
    P, (l1, l2), i = a.P, a.le_spline, a.i_le
    len(r) = sum(hypot(P[k+1, 1] - P[k, 1], P[k+1, 2] - P[k, 2]) for k in r[1:end-1]; init = 0.0)
    return len(l1:i) / len(l1:l2)
end

"""
    write_le_nodes!(g, m)

`N_le_top` and `N_le_bottom`, the nodes of the two halves of the leading-edge spline, from the `N_inlet` nodes of
the whole spline, shared by length (see [`le_split_fraction`](@ref)); each half has at least two. Without the odd
rounding of `nodes` (the structured mesh), `N_le_top + N_le_bottom - 1 = N_inlet`: the same nodes as one spline.
"""
function write_le_nodes!(g::GeoFile, m::MeshSetup)
    f = le_split_fraction(m.airfoil)
    comment(g, "The N_inlet nodes of the leading-edge spline, shared by length between its halves")
    emit(g, """
    If (N_inlet < 3)
      Error("AirfoilGmsh: N_inlet = %g: the leading-edge spline is split at the leading edge, so it needs at least 3 nodes", N_inlet);
    EndIf
    N_le_top_ = Max(2, Min(N_inlet - 1, Round((N_inlet - 1)*$f) + 1));
    """)
    variable(g, "N_le_top", nodes(m, "N_le_top_"))
    variable(g, "N_le_bottom", nodes(m, "N_inlet - N_le_top_ + 1"))
end
