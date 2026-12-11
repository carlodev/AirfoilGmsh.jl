# The airfoil as the .geo file writes it: the points of an AirfoilTools.AirfoilPoints in Selig order (the .geo points
# 1 to num), its trailing and leading edge, and the ends of the leading-edge spline

# The chord of the points (AirfoilTools.chord: LE to TE midpoint) must match DomainInfo(chord = ...) within this
const CHORD_RTOL = 1e-2

# What create_geofile meshes: a CSV file, or the points themselves (a design is meshed from its points)
const AirfoilSource = Union{AbstractString,AirfoilPoints}

"""
    GeoAirfoil(ap::AirfoilPoints, chord, name = airfoil_name(ap))
    GeoAirfoil(filename, chord, name = <file name without .csv>)

The airfoil as the `.geo` file writes it (internal), as [`GeoFile`](@ref AirfoilGmsh.GeoFile) is the `.geo` file. It
is built from the points `ap` of AirfoilTools, which finds the orientation and the trailing and leading edge;
`filename` is a CSV file read with `read_airfoil`. Its points are the `.geo` points 1 to `num`. Fields:
- `P::Matrix{Float64}`: the points, one per row (x, y), in Selig order (`AirfoilTools.selig`): from the trailing
  edge over the upper surface to the leading edge and back along the lower surface. A sharp trailing edge is listed
  once, as the first point;
- `num::Int`: the number of points;
- `te::Vector{Int}`: the trailing edge: `[1]` if it is sharp, `[1, num]` (the corners of the base) if it is blunt;
- `i_le::Int`: the leading edge of AirfoilTools, the only split into the upper and the lower surface;
- `le_spline::Vector{Int}`: the two points, upper then lower, nearest to x = 0.07 `chord`, which bound the
  leading-edge spline of the mesh, see [`findLE`](@ref);
- `name::String`: the airfoil name, which the `.geo` file is named after (for a file: its name without `.csv`);
- `chord::Float64`: the chord, `DomainInfo(chord = ...)`. The chord of `ap` must match it within 1 %.
"""
struct GeoAirfoil
    P::Matrix{Float64}
    num::Int
    te::Vector{Int}
    i_le::Int
    le_spline::Vector{Int}
    name::String
    chord::Float64
end

function GeoAirfoil(ap::AirfoilPoints, chord::Real, name::AbstractString = airfoil_name(ap))
    c = Float64(chord)
    isapprox(AirfoilTools.chord(ap), c; rtol = CHORD_RTOL) ||
        throw(ArgumentError("the airfoil$(isempty(name) ? "" : " $(basename(name))") has a chord of " *
                            "$(AirfoilTools.chord(ap)) (leading edge to trailing edge), but DomainInfo(chord = $c): " *
                            "set DomainInfo(chord = ...) to the chord of the points"))
    x, y, i_le = selig(ap)
    sharp = AirfoilTools.is_sharp(ap)
    num = length(x) - sharp   # a sharp trailing edge closes the contour: its last point is the first one
    P = Float64[x[1:num] y[1:num]]
    return GeoAirfoil(P, num, sharp ? [1] : [1, num], i_le, findLE(c, P), String(name), c)
end

GeoAirfoil(filename::AbstractString, chord::Real, name::AbstractString = get_airfoil_name(filename)) =
    GeoAirfoil(AirfoilPoints(read_airfoil(filename)...), chord, name)

"Whether the trailing edge of the mesh airfoil is sharp (one point) rather than blunt (two points)."
is_sharp(a::GeoAirfoil) = length(a.te) == 1

"""
    get_airfoil_name(filename)

The name of the airfoil in the CSV file `filename`: the file name without its folder and its `.csv` extension.
"""
function get_airfoil_name(filename::AbstractString)
    endswith(filename, ".csv") || throw(ArgumentError("the airfoil file must be a .csv file, got \"$filename\""))
    return String(basename(filename)[1:end-4])
end

"""
    findLE(chord, P)

The indices of the two points, one on each surface, at x = 0.07 `chord`, which bound the leading-edge spline: the
points within a tolerance that doubles from 1e-5 until exactly two are found (neighbouring indices count once). This
is a meshing detail: the split into the upper and the lower surface is the leading edge of AirfoilTools.
"""
function findLE(c::Float64, P::Matrix{Float64})
    leading_edge_points = Int[]
    atol = 1e-5
    d = 0.07 * c
    while length(leading_edge_points) != 2
        atol > c && throw(ArgumentError("cannot find the two points near x = 0.07 chord that bound the leading-edge " *
                                        "spline: the airfoil needs points on both surfaces around x = $d"))
        leading_edge_points = findall(x -> isapprox(x, d; atol = atol), P[:, 1])
        atol *= 2
        if length(leading_edge_points) > 2
            neighbours = findall(==(1), abs.(diff(leading_edge_points)))
            deleteat!(leading_edge_points, neighbours)
        end
    end
    return sort(leading_edge_points)
end
