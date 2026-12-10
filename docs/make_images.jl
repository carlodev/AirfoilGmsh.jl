# Render the mesh pictures of the README and the documentation into docs/src/assets.
#
#   julia --project=docs docs/make_images.jl
#
# Each mesh is written with the options shown in the README, meshed with create_msh, read back through the Gmsh API
# and drawn edge by edge with Plots.

ENV["GKSwstype"] = "100"   # GR without a window
using AirfoilGmsh, Plots
using AirfoilGmsh: gmsh, with_gmsh, MeshAirfoil
using AirfoilTools: AirfoilPoints, CSTDesign, selig

const ASSETS = joinpath(@__DIR__, "src", "assets")
const DATA = joinpath(@__DIR__, "..", "data")
const WORK = mktempdir()

# Colours: mesh edges recessive, the airfoil in the text ink, the far-field groups in the first three slots of the
# categorical palette (validated all-pairs for colour-vision deficiency)
const INK, MESH, AXIS = "#191919", "#8c8c8c", "#666666"
const GROUP_COLORS = Dict("airfoil" => INK, "inlet" => "#257de0", "limits" => "#f47230", "outlet" => "#00b894")
const GROUP_ORDER = ["airfoil", "inlet", "limits", "outlet"]

default(fontfamily = "sans-serif", framestyle = :box, grid = false, foreground_color_axis = AXIS,
        foreground_color_border = AXIS, foreground_color_text = AXIS, tickfontsize = 7, titlefontsize = 10,
        legendfontsize = 8, background_color = :white, dpi = 150)

"Copy an airfoil of data/ into the work folder (the .geo is written next to it)."
airfoil(name) = cp(joinpath(DATA, "$name.csv"), joinpath(WORK, "$name.csv"); force = true)
naca(code) = write_airfoil_csv(joinpath(WORK, "naca$code.csv"), naca4(code)...)

"""
The edges of the 2D cells of `msh` (of the surfaces in the physical group `surface_group`, all of them if `nothing`),
and the boundary segments of each 1D physical group, as (x1, y1, z1, x2, y2, z2).
"""
function mesh_lines(msh; surface_group = nothing)
    with_gmsh() do
        gmsh.open(msh)
        tags, xyz, _ = gmsh.model.mesh.getNodes()
        idx = Dict(t => i for (i, t) in enumerate(tags))
        node(t) = (xyz[3idx[t]-2], xyz[3idx[t]-1], xyz[3idx[t]])
        function segments(dim, entities)
            seen = Set{Tuple{UInt64,UInt64}}()
            for e in entities
                types, _, nodes = gmsh.model.mesh.getElements(dim, e)
                for (t, nd) in zip(types, nodes)
                    name, _, _, nn = gmsh.model.mesh.getElementProperties(t)
                    nv = dim == 1 ? 2 : startswith(name, "Quadrilateral") ? 4 : 3   # corner nodes
                    for k in 0:length(nd)÷nn-1
                        c = nd[k*nn+1:k*nn+nv]
                        for j in 1:(dim == 1 ? 1 : nv)
                            a, b = c[j], c[mod1(j + 1, nv)]
                            push!(seen, a < b ? (a, b) : (b, a))
                        end
                    end
                end
            end
            return [(node(a)..., node(b)...) for (a, b) in seen]
        end
        group_entities(dim, name) = begin
            tag = only(t for (d, t) in gmsh.model.getPhysicalGroups(dim) if gmsh.model.getPhysicalName(d, t) == name)
            gmsh.model.getEntitiesForPhysicalGroup(dim, tag)
        end
        surfaces = surface_group === nothing ? [t for (_, t) in gmsh.model.getEntities(2)] : group_entities(2, surface_group)
        cells = segments(2, surfaces)
        d = gmsh.model.getDimension()
        groups = Dict(name => segments(d - 1, group_entities(d - 1, name)) for name in GROUP_ORDER if d == 2)
        (; cells, groups)
    end
end

"Polyline vectors (NaN separated) of the segments inside the window, projected by `proj`."
function polyline(segs, window; proj = (x, y, z) -> (x, y))
    xs, ys = Float64[], Float64[]
    x0, x1, y0, y1 = window
    dx, dy = 0.05(x1 - x0), 0.05(y1 - y0)
    for s in segs
        a, b = proj(s[1], s[2], s[3]), proj(s[4], s[5], s[6])
        inside(p) = x0 - dx <= p[1] <= x1 + dx && y0 - dy <= p[2] <= y1 + dy
        (inside(a) || inside(b)) || continue
        push!(xs, a[1], b[1], NaN)
        push!(ys, a[2], b[2], NaN)
    end
    return xs, ys
end

"One panel: the mesh in the window (x0, x1, y0, y1), with the boundary groups coloured when `groups`."
function panel(m, window; title = "", groups = false, lw = 0.35, legend = false)
    x0, x1, y0, y1 = window
    p = plot(polyline(m.cells, window)...; color = MESH, lw = lw, label = false, title = title, aspect_ratio = :equal,
             xlims = (x0, x1), ylims = (y0, y1), legend = legend ? :outerright : false)
    if groups
        for name in GROUP_ORDER
            haskey(m.groups, name) || continue
            plot!(p, polyline(m.groups[name], window)...; color = GROUP_COLORS[name], lw = name == "airfoil" ? 1.5 : 2.5,
                  label = name)
        end
    elseif haskey(m.groups, "airfoil")
        plot!(p, polyline(m.groups["airfoil"], window)...; color = INK, lw = 1.2, label = false)
    end
    return p
end

save(p, name) = (savefig(p, joinpath(ASSETS, name)); println("wrote ", name, " (", filesize(joinpath(ASSETS, name)) ÷ 1000, " kB)"))

# ---- the meshes, with the options of the README

# Structured C-mesh, NACA 4412 at 4°
divs = DomainMeshDivisions(Inlet = DomainDivision(40, 1.0), Vertical = DomainDivision(35, 1.12), Shear = DomainDivision(50, 1.08),
                           Airfoil_Top = DomainDivision(100, 1.0), Airfoil_Bottom = DomainDivision(70, 1.0))
_, geo = create_geofile(naca("4412"), divs, DomainInfo(dimension = 2, AoA = 4.0), BoundaryLayer(H_levels = 0.2, N_levels = 30, G = 1.12))
structured = mesh_lines(create_msh(geo))

# Structured, straight inlet, blunt trailing edge
divs_b = DomainMeshDivisions(Inlet = DomainDivision(60, 1.0), Vertical = DomainDivision(30, 1.12), Shear = DomainDivision(40, 1.08),
                             Airfoil_Top = DomainDivision(100, 1.0), Airfoil_Bottom = DomainDivision(70, 1.0), Edge = DomainDivision(9, 1.0))
_, geo = create_geofile(airfoil("NACA6422"), divs_b,
                        DomainInfo(dimension = 2, inlet_shape = :straight, inlet_corner = (-3.0, 2.0)),
                        BoundaryLayer(H_levels = 0.3, N_levels = 30, G = 1.12))
straight = mesh_lines(create_msh(geo))

# Hybrid: Gmsh boundary-layer field, triangles, upstream box to the curved inlet
hdivs = DomainMeshDivisions(Airfoil_Top = DomainDivision(120, 1.0), Airfoil_Bottom = DomainDivision(80, 1.0))
_, geo = create_geofile(airfoil("sd7003s"), hdivs, DomainInfo(dimension = 2, AoA = 4.0, elements = TRI(), hybrid = true),
                        BoundaryLayer(H_levels = 0.02, N_levels = 15, G = 1.15),
                        HybridSizes(farfield = 0.5, wake = 0.04, upstream = 0.08, upstream_length = 6.0, upstream_width = 0.4))
field = mesh_lines(create_msh(geo))

# Hybrid: structured band (all quadrilaterals), structured upstream strip fused with it, straight inlet
_, geo = create_geofile(airfoil("sd7003s"), hdivs,
                        DomainInfo(dimension = 2, AoA = 4.0, elements = QUAD(), hybrid = true, bl_mesh = :structured,
                                   upstream_mesh = :structured, inlet_shape = :straight, inlet_corner = (-3.0, 2.0)),
                        BoundaryLayer(H_levels = 0.02, N_levels = 15, G = 1.15),
                        HybridSizes(farfield = 0.5, wake = 0.04, wake_width = 0.15, upstream = 0.04, upstream_length = 3.0,
                                    upstream_width = 0.3))
band = mesh_lines(create_msh(geo))

# ---- pictures

near = (-0.35, 1.45, -0.45, 0.45)
save(plot(panel(structured, (-6.5, 6.5, -6.5, 6.5); title = "domain and physical groups", groups = true, legend = true),
          panel(structured, near; title = "around the airfoil"),
          panel(structured, (-0.04, 0.16, -0.07, 0.07); title = "leading edge", lw = 0.5);
          layout = @layout([a{0.38w} b c]), size = (1700, 520), left_margin = 3Plots.mm, bottom_margin = 3Plots.mm),
     "structured.png")

save(plot(panel(straight, (-3.4, 6.4, -2.4, 2.4); title = "straight inlet, corner (-3, 2)", groups = true, legend = true),
          panel(straight, near; title = "NACA 6422"),
          panel(straight, (0.9, 1.1, -0.07, 0.07); title = "blunt trailing edge", lw = 0.5);
          layout = @layout([a{0.42w} b c]), size = (1700, 480), left_margin = 3Plots.mm, bottom_margin = 3Plots.mm),
     "structured_straight.png")

save(plot(panel(field, (-6.5, 6.5, -6.5, 6.5); title = "wake box, upstream box to the inlet", groups = true, legend = true),
          panel(field, near; title = "around the airfoil"),
          panel(field, (-0.02, 0.06, -0.03, 0.03); title = "boundary layer at the nose", lw = 0.5);
          layout = @layout([a{0.38w} b c]), size = (1700, 520), left_margin = 3Plots.mm, bottom_margin = 3Plots.mm),
     "hybrid_field.png")

save(plot(panel(band, (-3.4, 6.4, -2.4, 2.4); title = "structured upstream strip", groups = true, legend = true),
          panel(band, (-0.6, 1.7, -0.45, 0.45); title = "band, wake strip, fused upstream strip"),
          panel(band, (-0.15, 0.1, -0.09, 0.09); title = "leading edge", lw = 0.5);
          layout = @layout([a{0.42w} b c]), size = (1700, 480), left_margin = 3Plots.mm, bottom_margin = 3Plots.mm),
     "hybrid_band.png")

hero = (-0.12, 0.5, -0.16, 0.16)
save(plot(panel(structured, hero; title = "structured C-mesh"),
          panel(field, hero; title = "hybrid, boundary-layer field (triangles)"),
          panel(band, hero; title = "hybrid, structured band (all quads)");
          layout = (1, 3), size = (1800, 420), left_margin = 3Plots.mm, bottom_margin = 3Plots.mm),
     "hero.png")

# ---- 3D: the structured hexahedral mesh, periodic in z, seen at an angle
divs3 = DomainMeshDivisions(Inlet = DomainDivision(30, 1.0), Vertical = DomainDivision(25, 1.15), Shear = DomainDivision(30, 1.1),
                            Airfoil_Top = DomainDivision(60, 1.0), Airfoil_Bottom = DomainDivision(40, 1.0), Nz = DomainDivision(8, 1.0))
_, geo = create_geofile(airfoil("E387"), divs3, DomainInfo(dimension = 3, AoA = 6.0, Hz = 0.5, elements = HEX()),
                        BoundaryLayer(H_levels = 0.2, N_levels = 20, G = 1.12))
msh3 = create_msh(geo)

"The corners of the 2D elements of the surfaces in the physical group `name`, one vector per surface."
function group_faces(msh, name)
    with_gmsh() do
        gmsh.open(msh)
        tag = only(t for (d, t) in gmsh.model.getPhysicalGroups(2) if gmsh.model.getPhysicalName(d, t) == name)
        map(gmsh.model.getEntitiesForPhysicalGroup(2, tag)) do e
            faces = Vector{NTuple{3,Float64}}[]
            types, _, nodes = gmsh.model.mesh.getElements(2, e)
            for (t, nd) in zip(types, nodes)
                nn = gmsh.model.mesh.getElementProperties(t)[4]
                for k in 0:length(nd)÷nn-1
                    push!(faces, [Tuple(gmsh.model.mesh.getNode(n)[1]) for n in nd[k*nn+1:k*nn+nn]])
                end
            end
            faces
        end
    end
end

# Orthographic view from above, the span towards the viewer: z = 0 (zm) is the back face
θ, φ = deg2rad(30), deg2rad(20)
proj(x, y, z) = (x * cos(θ) - z * sin(θ), y * cos(φ) - (x * sin(θ) + z * cos(θ)) * sin(φ))
view = (sin(θ) * cos(φ), sin(φ), cos(θ) * cos(φ))   # towards the viewer
near_airfoil(s) = hypot((s[1] + s[4]) / 2 - 0.45, (s[2] + s[5]) / 2) < 0.75
back = filter(near_airfoil, mesh_lines(msh3; surface_group = "zm").cells)
# the airfoil faces that face the viewer (normals oriented away from the inside of the airfoil)
outline = let P = MeshAirfoil(joinpath(WORK, "E387.csv"), 1.0).P
    [(x * cosd(6) + y * sind(6), -x * sind(6) + y * cosd(6)) for (x, y) in zip(P[:, 1], P[:, 2])]
end
function inside_outline(p)   # ray casting
    c, n = false, length(outline)
    for i in 1:n
        a, b = outline[i], outline[mod1(i + 1, n)]
        ((a[2] > p[2]) != (b[2] > p[2])) && p[1] < a[1] + (p[2] - a[2]) * (b[1] - a[1]) / (b[2] - a[2]) && (c = !c)
    end
    return c
end
function normal(f)
    a, b, c = f[1], f[2], f[3]
    return ((b[2] - a[2]) * (c[3] - a[3]) - (b[3] - a[3]) * (c[2] - a[2]),
            (b[3] - a[3]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[3] - a[3]),
            (b[1] - a[1]) * (c[2] - a[2]) - (b[2] - a[2]) * (c[1] - a[1]))
end
# does the normal of face f point out of the airfoil? (a step of 2e-3 off the face, in or out of the outline)
function points_out(f)
    n = normal(f)
    m = (sum(p[1] for p in f) / length(f), sum(p[2] for p in f) / length(f))
    h = 2e-3 / hypot(n[1], n[2])
    return !inside_outline((m[1] + h * n[1], m[2] + h * n[2]))
end
visible = Tuple{Float64,Float64,Float64,Float64,Float64,Float64}[]
for faces in group_faces(msh3, "airfoil")
    # the elements of one surface are oriented alike: decide outward for all of them by majority
    out = count(points_out, faces) >= length(faces) / 2 ? 1 : -1
    for f in faces
        n = normal(f)
        out * (n[1] * view[1] + n[2] * view[2] + n[3] * view[3]) > 0 || continue
        for j in eachindex(f)
            p, q = f[j], f[mod1(j + 1, length(f))]
            push!(visible, (p..., q...))
        end
    end
end
w3 = (-0.6, 1.05, -0.62, 0.42)
p3 = plot(polyline(back, w3; proj)...; color = MESH, lw = 0.3, label = "z = 0 (zm), the back of the span", aspect_ratio = :equal,
          xlims = w3[1:2], ylims = w3[3:4], axis = false, ticks = false, title = "3D: hexahedra, extruded over the span, periodic in z")
plot!(p3, polyline(visible, w3; proj)...; color = "#257de0", lw = 0.6, label = "airfoil surface", legend = :bottomright)
save(plot(p3; size = (1100, 640)), "mesh_3d.png")

# ---- CST: a coarse NACA 2412 (31 points) refitted and resampled
coarse = write_airfoil_csv(joinpath(WORK, "naca2412_coarse.csv"), naca4("2412"; n = 15)...)
fit = CSTDesign(AirfoilPoints(read_airfoil(coarse)...), 6, 4; dz = 0)   # 6 upper, 4 lower weights
x, y, _ = selig(CSTDesign(fit, 300).ap)
x0, y0 = read_airfoil(coarse)
pc = plot(naca4("2412"; n = 200)...; color = MESH, lw = 3, label = "exact NACA 2412", aspect_ratio = :equal,
          xlabel = "x/c", ylabel = "y/c", legend = :topright, size = (1100, 380), ylims = (-0.1, 0.16),
          left_margin = 4Plots.mm, bottom_margin = 5Plots.mm, title = "CSTDesign: CST fit of coarse data")
plot!(pc, x, y; color = "#257de0", lw = 1.5, label = "CST fit, 301 points")
scatter!(pc, x0, y0; color = "#f47230", ms = 4, msw = 0, label = "input, 31 points")
save(pc, "cst.png")
