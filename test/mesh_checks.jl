# Whether a mesh intersects itself, from its nodes and elements alone (used by test_meshes.jl, and on any .msh file)

using AirfoilGmsh: gmsh, with_gmsh

orient(p, q, r) = (q[1] - p[1]) * (r[2] - p[2]) - (q[2] - p[2]) * (r[1] - p[1])   # > 0: r left of p → q
in_box(p, q, r) = min(p[1], q[1]) <= r[1] <= max(p[1], q[1]) && min(p[2], q[2]) <= r[2] <= max(p[2], q[2])

"Whether the segments p1p2 and p3p4 cross or touch."
function segments_meet(p1, p2, p3, p4)
    d1, d2, d3, d4 = orient(p3, p4, p1), orient(p3, p4, p2), orient(p1, p2, p3), orient(p1, p2, p4)
    d1 * d2 < 0 && d3 * d4 < 0 && return true
    return (d1 == 0 && in_box(p3, p4, p1)) || (d2 == 0 && in_box(p3, p4, p2)) ||
           (d3 == 0 && in_box(p1, p2, p3)) || (d4 == 0 && in_box(p1, p2, p4))
end

"""
    mesh_defects(msh) -> Vector{String}

What makes the 2D mesh in the file `msh` intersect itself; for a 3D mesh, its face `zm` (z = 0), which the mesh
extrudes over the span. The list is empty when:
1. every element is convex, with a nonzero area (each one is then taken counterclockwise);
2. every edge is in one element (a boundary edge) or in two, which run along it in opposite directions, so they lie on
   both sides of it;
3. the boundary edges form closed loops, which neither cross nor touch each other;
4. exactly one loop (the far field) runs counterclockwise, the others (the airfoil) clockwise.

Then every point is covered by as many elements as the boundary winds around it: once in the fluid, never inside the
airfoil. The elements tile the domain without overlapping.
"""
function mesh_defects(msh::AbstractString)
    xy, cells = with_gmsh() do
        gmsh.open(msh)
        entities = if gmsh.model.getDimension() == 2
            [e for (_, e) in gmsh.model.getEntities(2)]
        else
            zm = only(t for (_, t) in gmsh.model.getPhysicalGroups(2) if gmsh.model.getPhysicalName(2, t) == "zm")
            gmsh.model.getEntitiesForPhysicalGroup(2, zm)
        end
        tags, coords, _ = gmsh.model.mesh.getNodes()
        xy = Dict(t => (coords[3i-2], coords[3i-1]) for (i, t) in enumerate(tags))
        cells = Vector{Vector{UInt64}}()
        for e in entities
            types, _, nodes = gmsh.model.mesh.getElements(2, e)
            for (type, nd) in zip(types, nodes)
                props = gmsh.model.mesh.getElementProperties(type)
                n, corners = props[4], props[6]   # nodes per element, corner nodes first
                append!(cells, [nd[j:j+corners-1] for j in 1:n:length(nd)])
            end
        end
        xy, cells
    end
    defects = String[]
    report(msg) = length(defects) < 20 && push!(defects, msg)

    # 1. convex elements, counterclockwise
    for c in cells
        m = length(c)
        corner(i) = orient(xy[c[mod1(i - 1, m)]], xy[c[i]], xy[c[mod1(i + 1, m)]])
        s = [corner(i) for i in 1:m]
        if all(>(0), s)
        elseif all(<(0), s)
            reverse!(c)
        else
            report("element $(Int.(c)) is degenerate or not convex")
        end
    end

    # 2. edges: an interior edge is in two elements, on both sides of it
    directed = Dict{Tuple{UInt64,UInt64},Int}()
    for c in cells, i in eachindex(c)
        e = (c[i], c[mod1(i + 1, length(c))])
        directed[e] = get(directed, e, 0) + 1
    end
    for (e, k) in directed
        k > 1 && report("$k elements on the same side of the edge $(Int.(e))")
    end
    boundary = [e for e in keys(directed) if !haskey(directed, reverse(e))]

    # 3. closed loops of boundary edges
    next = Dict{UInt64,UInt64}()
    for (a, b) in boundary
        haskey(next, a) && report("the boundary passes twice through node $(Int(a))")
        next[a] = b
    end
    length(Set(values(next))) == length(next) || report("a boundary node ends two boundary edges")
    loops, seen = Vector{Vector{UInt64}}(), Set{UInt64}()
    for start in keys(next)
        start in seen && continue
        loop, a = UInt64[], start
        while !(a in seen) && haskey(next, a)
            push!(seen, a); push!(loop, a); a = next[a]
        end
        a == start ? push!(loops, loop) : report("the boundary through node $(Int(start)) is not closed")
    end

    # 3. boundary edges that cross or touch, except two consecutive ones at their common node
    segs = sort([(xy[a], xy[b], a, b) for (a, b) in boundary]; by = s -> min(s[1][1], s[2][1]))
    for i in eachindex(segs)
        p1, p2, a1, b1 = segs[i]
        xmax = max(p1[1], p2[1])
        for j in i+1:length(segs)
            p3, p4, a2, b2 = segs[j]
            min(p3[1], p4[1]) > xmax && break
            (max(p1[2], p2[2]) < min(p3[2], p4[2]) || max(p3[2], p4[2]) < min(p1[2], p2[2])) && continue
            if b1 == a2 || b2 == a1   # consecutive: they overlap when they leave their common node s the same way
                s, u, v = b1 == a2 ? (p2, p1, p4) : (p1, p2, p3)
                su, sv = (u[1] - s[1], u[2] - s[2]), (v[1] - s[1], v[2] - s[2])
                abs(orient(s, u, v)) <= 1e-12 * hypot(su...) * hypot(sv...) && su[1] * sv[1] + su[2] * sv[2] > 0 &&
                    report("consecutive boundary edges $(Int.((a1, b1))) and $(Int.((a2, b2))) overlap")
            elseif segments_meet(p1, p2, p3, p4)
                report("boundary edges $(Int.((a1, b1))) and $(Int.((a2, b2))) cross")
            end
        end
    end

    # 4. one counterclockwise loop
    area(loop) = sum(orient((0.0, 0.0), xy[loop[i]], xy[loop[mod1(i + 1, length(loop))]]) for i in eachindex(loop)) / 2
    ccw = count(l -> area(l) > 0, loops)
    ccw == 1 || report("$ccw counterclockwise boundary loops, of $(length(loops)): expected one, the far field")
    return defects
end
