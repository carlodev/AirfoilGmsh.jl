# The airfoil read from a CSV file: its points, trailing edge (sharp or blunt) and the ends of the leading-edge spline

"""
    AirfoilPoints

The points of an airfoil.
- `coordinates::Matrix{Float64}`: the points, one per row (x, y, z), in Selig order (trailing edge, upper surface,
  leading edge, lower surface)
- `num::Int64`: the number of points
- `leading_edge::Vector{Int64}`: the indices of the two points at x = 0.07 chords, upper then lower, that bound the
  leading-edge spline
- `trailing_edge::Vector{Int64}`: the indices of the trailing-edge points, one if it is sharp, two if it is blunt
"""
struct AirfoilPoints
    coordinates::Matrix{Float64}
    num::Int64
    leading_edge::Vector{Int64}
    trailing_edge::Vector{Int64}
end

"""
    AirfoilParams

An airfoil read from a CSV file, see `AirfoilParams(filename, chord)`.
- `name::String`: the file name without the `.csv` extension
- `points::AirfoilPoints`
- `chord::Float64`: the chord length (the trailing edge is at x = `chord`)
- `sharp_end::Bool`: whether the trailing edge is sharp
- `sharp_idx::Int64`: 1 if the trailing edge is sharp, 2 if it is blunt (the number of trailing-edge points)
"""
struct AirfoilParams
    name::String
    points::AirfoilPoints
    chord::Float64
    sharp_end::Bool
    sharp_idx::Int64
end

"The airfoil points, one per row (x, y, z)."
get_coordinates(ap::AirfoilParams) = get_coordinates(ap.points)
get_coordinates(ap::AirfoilPoints) = ap.coordinates

"Whether the trailing edge of the airfoil is sharp (one point) rather than blunt (two points)."
is_sharp(ap::AirfoilParams) = ap.sharp_end

"""
    get_airfoil_name(filename)

The name of the airfoil in the CSV file `filename`: the file name without its `.csv` extension (and with its folder).
"""
function get_airfoil_name(filename::AbstractString)
    endswith(filename, ".csv") || throw(ArgumentError("the airfoil file must be a .csv file, got \"$filename\""))
    return String(filename[1:end-4])
end

"""
    AirfoilParams(filename, chord = 1.0, trailing_edge_points = Int[], leading_edge_points = Int[])

Read the airfoil in the CSV file `filename` (see [`create_geofile`](@ref) for the format) and find its trailing and
leading edge, see [`get_airfoil_features`](@ref). Empty index vectors are found automatically.
"""
function AirfoilParams(filename::AbstractString, chord::Real = 1.0, trailing_edge_points = Int64[], leading_edge_points = Int64[])
    name = get_airfoil_name(filename)
    P, sharp_end, sharp_idx, te, le = get_airfoil_features(filename, Float64(chord), trailing_edge_points, leading_edge_points)
    return AirfoilParams(name, AirfoilPoints(P, size(P, 1), le, te), Float64(chord), sharp_end, sharp_idx)
end

"""
    get_airfoil_features(filename, chord, trailing_edge_points, leading_edge_points)
        -> (points, sharp_end, sharp_idx, trailing_edge_points, leading_edge_points)

Read the points of the airfoil in `filename` and find its features:
- the points are put in counterclockwise (Selig) order: reversed when they run clockwise;
- the file must start or end at the trailing edge, a point at x = `chord`;
- a last point within 0.5 % of the chord of the first closes the outline and is dropped;
- the trailing edge is the point (sharp) or the two points (blunt) at x = `chord`, see `findTE`;
- the leading-edge spline is bounded by the two points nearest to x = 0.07 `chord`, see `findLE`.
"""
function get_airfoil_features(filename::AbstractString, c::Float64, trailing_edge_points, leading_edge_points)
    P = read_coordinates(filename)
    formatting_airfoil_points!(P, c)
    trailing_edge_points, P = findTE(trailing_edge_points, c, P)
    sharp_end, sharp_idx = detect_end(trailing_edge_points)
    leading_edge_points = findLE(leading_edge_points, c, P)
    return P, sharp_end, sharp_idx, trailing_edge_points, leading_edge_points
end

"""
    formatting_airfoil_points!(P, chord)

Put the points `P` in counterclockwise (Selig) order, in place, and check that the outline starts or ends at the
trailing edge, a point at x = `chord`. Clockwise points (from the trailing edge along the lower surface first) are
reversed: all of them when the last point is at the trailing edge, else all but the first one (the trailing edge).
"""
function formatting_airfoil_points!(P::Matrix{Float64}, c::Float64)
    (P[1, 1] == c || P[end, 1] == c) ||
        throw(ArgumentError("the airfoil points must start at the trailing edge, a point at x = chord = $c (found x = " *
                            "$(P[1, 1]) first and x = $(P[end, 1]) last): order them from the trailing edge over the upper " *
                            "surface to the leading edge and back along the lower surface, or set DomainInfo(chord = ...)"))
    if is_clockwise(P)
        n = size(P, 1)
        P .= P[end, 1] == c ? P[n:-1:1, :] : P[[1; n:-1:2], :]
    end
    return P
end

"""
    is_clockwise(P)

Whether the closed outline through the points `P` runs clockwise (negative signed area): from the trailing edge
along the lower surface first.
"""
function is_clockwise(P::Matrix{Float64})
    n = size(P, 1)
    return sum(P[i, 1] * P[mod1(i + 1, n), 2] - P[mod1(i + 1, n), 1] * P[i, 2] for i in 1:n) < 0
end

"""
    findTE(trailing_edge_points, chord, P) -> (trailing_edge_points, P)

The indices of the trailing-edge points: the points at x = `chord`, within a tolerance that doubles from 1e-6 until
one is found (unless `trailing_edge_points` is given). A last point within 0.5 % of the chord of the first closes the
outline and is dropped first, so a gap thinner than that makes a sharp trailing edge.
"""
function findTE(trailing_edge_points, c::Float64, P::Matrix{Float64})
    if hypot(P[1, 1] - P[end, 1], P[1, 2] - P[end, 2]) < 0.5e-2 * c
        P = P[1:end-1, :]
    end
    atol = 1e-6
    while isempty(trailing_edge_points)
        trailing_edge_points = findall(x -> isapprox(x, c; atol = atol), P[:, 1])
        atol *= 2
    end
    return sort(trailing_edge_points), P
end

"""
    detect_end(trailing_edge_points) -> (sharp_end, sharp_idx)

A sharp trailing edge has one point, a blunt one two.
"""
function detect_end(trailing_edge_points::AbstractVector{<:Integer})
    n = length(trailing_edge_points)
    if n == 1
        @debug "sharp trailing edge"
        return true, 1
    elseif n == 2
        @debug "blunt trailing edge"
        return false, 2
    end
    throw(ArgumentError("cannot determine the trailing edge: $n points at x = chord (indices $trailing_edge_points), " *
                        "a sharp trailing edge has one point and a blunt one two"))
end

"""
    findLE(leading_edge_points, chord, P)

The indices of the two points, one on each surface, at x = 0.07 `chord`, which bound the leading-edge spline: the
points within a tolerance that doubles from 1e-5 until exactly two are found (neighbouring indices count once).
"""
function findLE(leading_edge_points, c::Float64, P::Matrix{Float64})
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
