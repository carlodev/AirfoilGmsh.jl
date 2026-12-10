# Writer of Gmsh .geo files: numbered entities, node distributions, size fields and parameters

"""
    GeoFile()

A .geo file being written, in memory until [`save`](@ref). Points, curves, surfaces and size fields are
numbered from 1 as they are written. The end points of every curve are kept, so that [`curve`](@ref)
finds the curve between two points.
"""
mutable struct GeoFile
    io::IOBuffer
    npoint::Int
    ncurve::Int
    nsurface::Int
    nfield::Int
    ends::Dict{Int,NTuple{2,Int}}
end
GeoFile() = GeoFile(IOBuffer(), 0, 0, 0, 0, Dict{Int,NTuple{2,Int}}())

"Write `filename` from the .geo text of `g`. Returns the (closed) stream, as `create_geofile` always has."
function save(g::GeoFile, filename::AbstractString)
    io = open(filename, "w")
    try
        write(io, take!(g.io))
    finally
        close(io)
    end
    return io
end

# A number or a .geo expression
fmt(x::AbstractString) = x
fmt(x::Real) = string(x)

"Write .geo text as it is."
emit(g::GeoFile, text::AbstractString) = (write(g.io, text); nothing)

"Write `text` as a .geo comment, one `//` per line."
function comment(g::GeoFile, text::AbstractString)
    for l in split(rstrip(text), '\n')
        emit(g, isempty(l) ? "//\n" : "// $l\n")
    end
end

"Write a section heading."
section(g::GeoFile, title::AbstractString) = emit(g, "\n// ---- $title\n")

"""
    parameter(g, name, value; label = name, doc = "")

Declare `name` as a parameter that the Gmsh GUI shows (and `gmsh.onelab.setNumber` sets) as `Parameters/label`.
"""
function parameter(g::GeoFile, name::AbstractString, value::Real; label::AbstractString = name, doc::AbstractString = "")
    emit(g, "$name = DefineNumber[ $(fmt(value)), Name \"Parameters/$label\" ];$(isempty(doc) ? "" : "   // $doc")\n")
end

"Define a .geo variable that is computed, not a GUI parameter."
variable(g::GeoFile, name::AbstractString, value) = emit(g, "$name = $(fmt(value));\n")

# Point lists with runs of consecutive tags written as a:b
function idlist(v)
    parts, k = String[], 1
    while k <= length(v)
        j = k
        if v[k] isa Integer
            while j < length(v) && v[j+1] isa Integer && v[j+1] == v[j] + 1
                j += 1
            end
        end
        push!(parts, j - k >= 2 ? "$(v[k]):$(v[j])" : join(fmt.(string.(v[k:j])), ", "))
        k = j + 1
    end
    return join(parts, ", ")
end

"`Point(n) = {x, y, 0}`; `x` and `y` are numbers or .geo expressions. Returns `n`."
function point!(g::GeoFile, x, y)
    g.npoint += 1
    emit(g, "Point($(g.npoint)) = {$(fmt(x)), $(fmt(y)), 0};\n")
    return g.npoint
end

function new_curve!(g::GeoFile, kind::AbstractString, pts, a::Int, b::Int)
    g.ncurve += 1
    emit(g, "$kind($(g.ncurve)) = {$pts};\n")
    g.ends[g.ncurve] = (a, b)
    return g.ncurve
end

"Straight line from point `a` to point `b`."
line!(g::GeoFile, a::Int, b::Int) = new_curve!(g, "Line", "$a, $b", a, b)

"Circular arc from point `a` to point `b` around point `center` (the shorter way, or the left half for a half circle)."
circle!(g::GeoFile, a::Int, center::Int, b::Int) = new_curve!(g, "Circle", "$a, $center, $b", a, b)

"Spline through the points `pts`, in order."
spline!(g::GeoFile, pts::AbstractVector{<:Integer}) = new_curve!(g, "Spline", idlist(pts), pts[1], pts[end])

"Skip `n` curve tags, which a boolean operation in the .geo takes."
skip_curves!(g::GeoFile, n::Int) = (g.ncurve += n; nothing)

"""
    curve(g, a, b)

The curve between points `a` and `b`, signed: negative if it was written from `b` to `a`.
"""
function curve(g::GeoFile, a::Int, b::Int)
    for (c, e) in g.ends
        e == (a, b) && return c
        e == (b, a) && return -c
    end
    error("AirfoilGmsh: no curve between points $a and $b")
end

"The signed curves around the closed polygon of points `pts`."
loop_through(g::GeoFile, pts::AbstractVector{<:Integer}) = [curve(g, pts[k], pts[mod1(k + 1, length(pts))]) for k in eachindex(pts)]

"""
    surface!(g, loops...)

Plane surface bounded by the curve loops `loops` (signed curves, numbers or .geo expressions): the first is the
outer boundary, the others are holes. Returns its tag.
"""
function surface!(g::GeoFile, loops::AbstractVector...)
    # OpenCASCADE gives the wires of a new surface the next free curve-loop tags, so a loop numbered here could
    # collide with them: newcl takes the next free one
    ids = map(enumerate(loops)) do (k, lp)
        emit(g, "loop$k = newcl; Curve Loop(loop$k) = {$(join(fmt.(string.(lp)), ", "))};\n")
        "loop$k"
    end
    g.nsurface += 1
    emit(g, "Plane Surface($(g.nsurface)) = {$(join(ids, ", "))};\n")
    return g.nsurface
end

"`n` nodes on each of `curves`, growing by `progression` from start to end (in the direction of a negative tag's reverse)."
function transfinite_curves!(g::GeoFile, curves::AbstractVector, n, progression = 1)
    isempty(curves) && return
    emit(g, "Transfinite Curve {$(join(fmt.(string.(curves)), ", "))} = $(fmt(n)) Using Progression $(fmt(progression));\n")
end

"Structured surface; `corners` (4 points) is needed when it has more than four curves."
function transfinite_surface!(g::GeoFile, s::Int; corners = nothing)
    emit(g, corners === nothing ? "Transfinite Surface {$s};\n" : "Transfinite Surface {$s} = {$(join(corners, ", "))};\n")
end

"Recombine the triangles of `surfaces` into quadrilaterals."
recombine!(g::GeoFile, surfaces::AbstractVector) = emit(g, "Recombine Surface {$(join(surfaces, ", "))};\n")

"""
    field!(g, type, options...)

Size field `Field[k] = type` with options `"Name" => value` (numbers or .geo expressions). Returns `k`.
"""
function field!(g::GeoFile, type::AbstractString, options::Pair...)
    g.nfield += 1
    emit(g, "Field[$(g.nfield)] = $type;\n")
    for (name, value) in options
        emit(g, "Field[$(g.nfield)].$name = $(fmt(value));\n")
    end
    return g.nfield
end
