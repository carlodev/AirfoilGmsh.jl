# Airfoil coordinates in and out: CSV files, Selig/Lednicer .dat files (local or on the web), NACA 4-digit airfoils

"""
    read_coordinates(filename) -> Matrix{Float64}

The points of an airfoil CSV file as an N × 3 matrix (x, y, z). Columns may be separated by commas, semicolons, tabs
or spaces; z is optional (0 when missing). Lines before the first row of numbers (a header such as `x,y,z`, a byte
order mark) are skipped.
"""
function read_coordinates(filename::AbstractString)
    isfile(filename) || throw(ArgumentError("airfoil file not found: $filename"))
    rows = NTuple{3,Float64}[]
    open(filename) do io   # closed on errors too
        for (k, line) in enumerate(eachline(io))
            s = strip(lstrip(line, '﻿'))
            isempty(s) && continue
            vals = tryparse.(Float64, split(s, r"[,;\s]+"; keepempty = false))
            if length(vals) >= 2 && vals[1] !== nothing && vals[2] !== nothing
                push!(rows, (vals[1], vals[2], length(vals) >= 3 && vals[3] !== nothing ? vals[3] : 0.0))
            elseif !isempty(rows)
                throw(ArgumentError("$filename, line $k: expected the numbers x, y (, z), got \"$line\""))
            end
        end
    end
    length(rows) >= 5 || throw(ArgumentError("$filename: an airfoil needs at least 5 points, found $(length(rows))"))
    return [r[j] for r in rows, j in 1:3]
end

"""
    read_airfoil(filename) -> (x, y)

The coordinates of the airfoil in the CSV file `filename`, as two vectors in the order of the file.
"""
function read_airfoil(filename::AbstractString)
    P = read_coordinates(filename)
    return P[:, 1], P[:, 2]
end

"""
    write_airfoil_csv(filename, x, y) -> filename

Write the airfoil coordinates `x`, `y` as the CSV file that [`create_geofile`](@ref) reads: a header `x,y,z`, then
one point per line, z = 0. `create_geofile` expects the Selig order: from the trailing edge over the upper surface to
the leading edge and back along the lower surface.
"""
function write_airfoil_csv(filename::AbstractString, x::AbstractVector{<:Real}, y::AbstractVector{<:Real})
    length(x) == length(y) || throw(DimensionMismatch("x has $(length(x)) points, y has $(length(y))"))
    open(filename, "w") do io
        println(io, "x,y,z")
        for (xi, yi) in zip(x, y)
            println(io, Float64(xi), ",", Float64(yi), ",", 0.0)
        end
    end
    return filename
end

"""
    parse_dat(text) -> Matrix{Float64}

The points of an airfoil `.dat` file (the text, not its name) as an N × 2 matrix in Selig order: from the trailing
edge over the upper surface to the leading edge and back along the lower surface. Both formats of the UIUC airfoil
database are read:
- Selig: a title line, then the points in Selig order;
- Lednicer: a title line, the numbers of upper and lower points (e.g. `61. 61.`), then the upper and the lower
  surface, each from the leading edge to the trailing edge.

A data line holds exactly two numbers; any other line (title, blank lines) is skipped.
"""
function parse_dat(text::AbstractString)
    pts = NTuple{2,Float64}[]
    for line in eachline(IOBuffer(text))
        tokens = split(strip(lstrip(line, '﻿')), r"[,;\s]+"; keepempty = false)
        length(tokens) == 2 || continue
        v = tryparse.(Float64, tokens)
        any(isnothing, v) && continue
        push!(pts, (v[1], v[2]))
    end
    isempty(pts) && throw(ArgumentError("no airfoil coordinates found in the .dat text"))
    nu, nl = pts[1]
    if nu >= 2 && nl >= 2 && isinteger(nu) && isinteger(nl)   # Lednicer: the point counts come first
        nu, nl = Int(nu), Int(nl)
        length(pts) == 1 + nu + nl ||
            throw(ArgumentError("Lednicer .dat file: expected $nu upper and $nl lower points, found $(length(pts) - 1) points"))
        upper, lower = pts[2:nu+1], pts[nu+2:end]
        lower[1] == upper[1] && (lower = lower[2:end])   # the leading edge, listed in both
        pts = [reverse(upper); lower]
    end
    length(pts) >= 5 || throw(ArgumentError("an airfoil needs at least 5 points, found $(length(pts))"))
    return [p[j] for p in pts, j in 1:2]
end

"""
    dat_to_csv(datfile, csvfile = <datfile with .csv>) -> csvfile

Convert an airfoil `.dat` file (Selig or Lednicer format, as in the UIUC airfoil database and airfoiltools.com) to the
CSV file that [`create_geofile`](@ref) reads.
"""
function dat_to_csv(datfile::AbstractString, csvfile::AbstractString = splitext(datfile)[1] * ".csv")
    P = parse_dat(read(datfile, String))
    return write_airfoil_csv(csvfile, P[:, 1], P[:, 2])
end

"The airfoil name in a URL: the `airfoil=` query of airfoiltools.com, or the file name."
function airfoil_name_from_url(url::AbstractString)
    m = match(r"[?&]airfoil=([^&#]+)", url)
    m === nothing || return String(m.captures[1])
    return String(splitext(basename(split(url, r"[?#]")[1]))[1])
end

"""
    from_url_to_csv(url; output = "<airfoil name>.csv") -> output
    from_url_to_csv(url, output) -> output

Download the airfoil `.dat` file at `url` and write it as the CSV file that [`create_geofile`](@ref) reads, by
default in the current folder, named after the airfoil. The name of the CSV file can be given as `output`, as a
keyword or as the second argument. Selig and Lednicer files are read, with Unix (LF) or Windows (CRLF) line ends, see
[`parse_dat`](@ref).
```julia
from_url_to_csv("https://m-selig.ae.illinois.edu/ads/coord/e387.dat")                  # -> "e387.csv"
from_url_to_csv("http://airfoiltools.com/airfoil/seligdatfile?airfoil=sd7003-il")     # -> "sd7003-il.csv"
from_url_to_csv("https://m-selig.ae.illinois.edu/ads/coord/e387.dat", "data/E387.csv") # -> "data/E387.csv"
```
"""
function from_url_to_csv(url::AbstractString; output::AbstractString = airfoil_name_from_url(url) * ".csv")
    text = String(take!(Downloads.download(url, IOBuffer())))
    P = parse_dat(text)
    return write_airfoil_csv(output, P[:, 1], P[:, 2])
end

# The CSV name as the second argument, as in from_url_to_csv(url, filename) of PR #6. An empty name keeps the default.
from_url_to_csv(url::AbstractString, output::AbstractString) =
    isempty(output) ? from_url_to_csv(url) : from_url_to_csv(url; output)

"""
    naca4(code; n = 100) -> (x, y)

Coordinates of the NACA 4-digit airfoil `code` (e.g. `"0012"`, `"2412"`), chord 1, with a closed (sharp) trailing
edge, in Selig order: from the trailing edge over the upper surface to the leading edge and back along the lower
surface. `n` is the number of panels on each surface; the points are cosine-clustered at both ends, `2n + 1` in all.
```julia
write_airfoil_csv("naca2412.csv", naca4("2412")...)
```
"""
function naca4(code::AbstractString; n::Integer = 100)
    (length(code) == 4 && all(isdigit, code)) || throw(ArgumentError("a NACA 4-digit code has four digits, got \"$code\""))
    n >= 10 || throw(ArgumentError("use at least 10 panels per surface, got n = $n"))
    m = parse(Int, code[1]) / 100      # maximum camber
    p = parse(Int, code[2]) / 10       # its position
    t = parse(Int, code[3:4]) / 100    # thickness
    (m > 0) == (p > 0) || throw(ArgumentError("NACA $code: camber and its position must be both zero or both nonzero"))
    t > 0 || throw(ArgumentError("NACA $code: the thickness must be positive"))
    x = 0.5 .* (1 .- cos.(range(0, π, length = n + 1)))
    yt = @. 5t * (0.2969 * sqrt(x) - 0.1260x - 0.3516x^2 + 0.2843x^3 - 0.1036x^4)
    yc = [p == 0 ? 0.0 : xi < p ? m / p^2 * (2p * xi - xi^2) : m / (1 - p)^2 * (1 - 2p + 2p * xi - xi^2) for xi in x]
    dyc = [p == 0 ? 0.0 : xi < p ? 2m / p^2 * (p - xi) : 2m / (1 - p)^2 * (p - xi) for xi in x]
    θ = atan.(dyc)
    xu, yu = x .- yt .* sin.(θ), yc .+ yt .* cos.(θ)
    xl, yl = x .+ yt .* sin.(θ), yc .- yt .* cos.(θ)
    return [reverse(xu); xl[2:end]], [reverse(yu); yl[2:end]]
end
