# Physical groups of every mesh, and in 3D the extrusion over the span, periodic in z

# Physical tags: the groups are numbered in this order, the fluid is 100
const BOUNDARY_GROUPS = ["airfoil", "inlet", "outlet", "limits", "zm", "zp", "airfoil_top", "airfoil_bottom", "airfoil_base"]
# A curve or point on two boundaries belongs to the first of these (the side groups refine `airfoil`, see below)
const BOUNDARY_PRIORITY = ["airfoil", "limits", "inlet", "outlet", "zm", "zp"]
# The sides of the airfoil, as airfoil_sides names them, and their groups
const SIDE_GROUPS = [:top => "airfoil_top", :bottom => "airfoil_bottom", :base => "airfoil_base"]

"""
    write_boundaries!(g, m, af)

The physical groups, the same for every mesh, and in 3D the extrusion before them. `af` are the airfoil curves of
[`write_airfoil!`](@ref).

3D: every surface is extruded over `Hz` in `Nz` layers, into hexahedra from quadrilaterals (`Recombine`) or
tetrahedra from triangles. Each z = Hz surface is made the periodic copy of the z = 0 surface with the same
bounding box in x and y, so GridapGmsh glues the two faces of the span (periodic in z).

The boundary (curves in 2D, surfaces in 3D) is sorted by bounding box, so the groups do not depend on how
OpenCASCADE numbers the entities, and still hold when AoA or the far field is changed in the GUI. Inside the box of
the airfoil curves is the airfoil; at x = L the outlet; at y = ±Y_limits the limits; in 3D at z = 0 `zm` and at z = Hz
`zp`; the rest is the inlet. Every curve and point on the boundary is then put in exactly one of these groups: the
first of airfoil, limits, inlet, outlet, zm, zp that it bounds. So the far-field corners belong to the limits.
GridapGmsh labels every vertex and edge with its own entity, so every one of them needs its group. In 3D every curve
and point on z = Hz is the periodic copy of one on z = 0, and GridapGmsh glues the two, keeping the label of the last
element it reads. So `zp` holds surfaces only, and a glued vertex or edge keeps the label of its z = 0 copy (or the
same lateral group).

The sides of the airfoil refine `airfoil`: `airfoil_top` (the upper surface, from the trailing edge to the leading
edge of AirfoilTools), `airfoil_bottom` (the lower surface) and, for a blunt trailing edge, `airfoil_base`, each with
its curves and points (in 3D: its surfaces, extruded from the curves, with their curves and points). They are in
`airfoil` too: a physical group of GridapGmsh is a list of entities, so groups may overlap. The leading edge (a line
along the span in 3D) is in `airfoil_top` and `airfoil_bottom`, and each corner of a blunt base is in its side and
in `airfoil_base`. Their union is `airfoil`, and each face of `airfoil` is in one of them.
"""
function write_boundaries!(g::GeoFile, m::MeshSetup, af)
    d = m.info.dimension
    airfoil_curves = AirfoilGmsh.airfoil_curves(af)
    if d == 3
        section(g, "3D: extrusion over the span, periodic in z")
        emit(g, """
        // $(m.quad ? "Quadrilaterals extruded into hexahedra (Recombine)" : "Triangles extruded into prisms, split into tetrahedra")
        ext_src[] = Surface{:};
        ext_out[] = Extrude {0, 0, Hz} { Surface{ext_src[]}; Layers{Nz}; $(m.quad ? "Recombine; " : "")};
        // Each z = Hz surface is the copy of the z = 0 surface with the same bounding box in x and y
        ext_tol = 1e-3*chord;
        For ext_i In {0:#ext_src[]-1}
          ext_b0[] = BoundingBox Surface{ext_src[ext_i]};
          ext_top[] = Surface In BoundingBox{ext_b0[0] - ext_tol, ext_b0[1] - ext_tol, Hz - ext_tol, ext_b0[3] + ext_tol, ext_b0[4] + ext_tol, Hz + ext_tol};
          ext_n = 0;
          For ext_j In {0:#ext_top[]-1}
            ext_b1[] = BoundingBox Surface{ext_top[ext_j]};
            If (Fabs(ext_b1[0] - ext_b0[0]) < ext_tol && Fabs(ext_b1[1] - ext_b0[1]) < ext_tol && Fabs(ext_b1[3] - ext_b0[3]) < ext_tol && Fabs(ext_b1[4] - ext_b0[4]) < ext_tol)
              Periodic Surface {ext_top[ext_j]} = {ext_src[ext_i]} Translate {0, 0, Hz};
              ext_n += 1;
            EndIf
          EndFor
          If (ext_n != 1)
            Error("AirfoilGmsh: found %g z = Hz copies of surface %g", ext_n, ext_src[ext_i]);
          EndIf
        EndFor
        """)
    end

    section(g, "Physical groups")
    # entity kinds from the boundary down: surfaces in 3D, then curves, then points
    kinds = d == 3 ? ["Surface", "Curve", "Point"] : ["Curve", "Point"]
    names = d == 3 ? BOUNDARY_PRIORITY : filter(n -> !(n in ("zm", "zp")), BOUNDARY_PRIORITY)
    v(kind, n; full = false) = "bnd_$(lowercase(kind[1:1]))$(full ? "f" : "")_$n"
    top = kinds[1]
    # (test on the bounding box bnd_bb[] = {xmin, ymin, zmin, xmax, ymax, zmax}, group), the first that holds wins
    tests = [("bnd_bb[0] > bnd_box[0] - bnd_tol && bnd_bb[3] < bnd_box[3] + bnd_tol && " *
              "bnd_bb[1] > bnd_box[1] - bnd_tol && bnd_bb[4] < bnd_box[4] + bnd_tol", "airfoil"),
             ("bnd_bb[0] > L - bnd_tol", "outlet"),
             ("bnd_bb[1] > Y_limits - bnd_tol || bnd_bb[4] < -Y_limits + bnd_tol", "limits")]
    d == 3 && pushfirst!(tests, ("bnd_bb[5] < bnd_tol", "zm"), ("bnd_bb[2] > Hz - bnd_tol", "zp"))
    chain = join(["  $(k == 1 ? "If" : "ElseIf") ($t)\n    $(v(top, n))[] += bnd_all[bnd_i];\n" for (k, (t, n)) in enumerate(tests)]) *
            "  Else\n    $(v(top, "inlet"))[] += bnd_all[bnd_i];\n  EndIf\n"
    emit(g, """
    // The boundary $(lowercase(top))s are sorted by bounding box: inside the box of the airfoil curves is the airfoil,
    // at x = L the outlet, at y = ±Y_limits the limits$(d == 3 ? ", at z = 0 zm, at z = Hz zp" : ""), and the rest is the inlet
    bnd_tol = 1e-3*chord;
    bnd_af[] = {$(join(fmt.(string.(airfoil_curves)), ", "))};
    bnd_box[] = BoundingBox Curve{Abs(bnd_af[0])};
    For bnd_i In {1:#bnd_af[]-1}
      bnd_bb[] = BoundingBox Curve{Abs(bnd_af[bnd_i])};
      bnd_box[0] = Min(bnd_box[0], bnd_bb[0]);
      bnd_box[1] = Min(bnd_box[1], bnd_bb[1]);
      bnd_box[3] = Max(bnd_box[3], bnd_bb[3]);
      bnd_box[4] = Max(bnd_box[4], bnd_bb[4]);
    EndFor
    bnd_all[] = Abs(CombinedBoundary{ $(d == 3 ? "Volume" : "Surface"){:}; });
    $(join(["$(v(top, n))[] = {};" for n in names], " "))
    For bnd_i In {0:#bnd_all[]-1}
      bnd_bb[] = BoundingBox $top{bnd_all[bnd_i]};
    $(chain)EndFor
    If ($(join(["#$(v(top, n))[] == 0" for n in names], " || ")))
      Error("AirfoilGmsh: a boundary group is empty: the far field or the airfoil was not found");
    EndIf
    // Lower dimensions: each curve and point goes to the first of $(join(names, ", ")) that it bounds
    """)
    for n in names
        emit(g, "$(v(top, n; full = true))[] = $(v(top, n))[];\n")
    end
    for (k, kind) in enumerate(kinds[2:end])
        above = kinds[k]
        for (i, n) in enumerate(names)
            emit(g, "$(v(kind, n; full = true))[] = Unique(Abs(Boundary{ $above{$(v(above, n; full = true))[]}; }));\n")
            emit(g, "$(v(kind, n))[] = $(v(kind, n; full = true))[];\n")
            for h in names[1:i-1]
                emit(g, "$(v(kind, n))[] -= $(v(kind, h; full = true))[];\n")
            end
        end
    end

    emit(g, "Physical $(d == 3 ? "Volume" : "Surface")(\"fluid\", 100) = {$(d == 3 ? "Volume" : "Surface"){:}};\n")
    for n in names
        id = findfirst(==(n), BOUNDARY_GROUPS)
        emit(g, "Physical $top(\"$n\", $id) = {$(v(top, n))[]};\n")
        n == "zp" && continue   # surfaces only, see above
        for kind in kinds[2:end]
            emit(g, "If (#$(v(kind, n))[] > 0)\n  Physical $kind(\"$n\", $id) = {$(v(kind, n))[]};\nEndIf\n")
        end
    end
    write_side_groups!(g, af, d)
    return nothing
end

"""
    write_side_groups!(g, af, d)

The physical groups of the sides of the airfoil (see [`write_boundaries!`](@ref)). In 2D: each side's curves, and
their end points. In 3D: the surfaces extruded from each side's curves, their curves and their points (on z = Hz too,
as for `airfoil`: GridapGmsh glues them to their z = 0 copies). The surface of a curve is the surface of `airfoil`
with the same bounding box in x and y.
"""
function write_side_groups!(g::GeoFile, af, d::Int)
    comment(g, "The sides of the airfoil: in airfoil too, split at the leading edge (the LE $(d == 2 ? "point" : "line") is in both)")
    sides = airfoil_sides(af)
    for (side, n) in SIDE_GROUPS
        curves = getfield(sides, side)
        isempty(curves) && continue   # no base on a sharp trailing edge
        id = findfirst(==(n), BOUNDARY_GROUPS)
        list = join(fmt.(string.(curves)), ", ")
        if d == 2
            emit(g, "Physical Curve(\"$n\", $id) = {$list};\n")
            emit(g, "Physical Point(\"$n\", $id) = {Unique(Abs(Boundary{ Curve{$list}; }))};\n")
            continue
        end
        emit(g, """
        side_c[] = {$list};
        side_s[] = {};
        For side_i In {0:#side_c[]-1}
          side_cb[] = BoundingBox Curve{side_c[side_i]};
          For side_j In {0:#bnd_s_airfoil[]-1}
            side_sb[] = BoundingBox Surface{bnd_s_airfoil[side_j]};
            If (Fabs(side_sb[0] - side_cb[0]) < bnd_tol && Fabs(side_sb[1] - side_cb[1]) < bnd_tol && Fabs(side_sb[3] - side_cb[3]) < bnd_tol && Fabs(side_sb[4] - side_cb[4]) < bnd_tol)
              side_s[] += bnd_s_airfoil[side_j];
            EndIf
          EndFor
        EndFor
        If (#side_s[] != #side_c[])
          Error("AirfoilGmsh: found %g surfaces of $n, for %g curves", #side_s[], #side_c[]);
        EndIf
        side_cs[] = Unique(Abs(Boundary{ Surface{side_s[]}; }));
        Physical Surface("$n", $id) = {side_s[]};
        Physical Curve("$n", $id) = {side_cs[]};
        Physical Point("$n", $id) = {Unique(Abs(Boundary{ Curve{side_cs[]}; }))};
        """)
    end
end
