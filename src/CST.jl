# CST (class-shape transformation) airfoils: coordinates from weights, and weights fitted to coordinates
#
# Each surface is y(x) = C(x) S(x) ± x dz, with the class function C(x) = x^N1 (1 - x)^N2 (N1 = 0.5, N2 = 1 for a
# round nose and a sharp trailing edge) and the shape function S(x) = Σ wᵢ Bᵢ(x), Bᵢ the Bernstein polynomials of
# degree n - 1 for n weights. dz is half the thickness of the trailing edge, + on the upper and - on the lower surface.
# The code is inspired by P. S. Palar, "Airfoil generation using CST parameterization method", MATLAB Central File
# Exchange (2023).

"""
    ClassFunction(x, N1, N2)

The CST class function x^N1 (1 - x)^N2 at the points `x` (0 ≤ x ≤ 1).
"""
function ClassFunction(x::AbstractVector{<:Real}, N1::Real, N2::Real)
    N1 > 0 && N2 > 0 || throw(ArgumentError("the class function exponents must be positive, got N1 = $N1, N2 = $N2"))
    return [xi^N1 * (1 - xi)^N2 for xi in x]
end

"The Bernstein basis of degree n - 1 at the points `x`, one column per weight."
bernstein_basis(x::AbstractVector{<:Real}, n::Integer) = [binomial(n - 1, j) * xi^j * (1 - xi)^(n - 1 - j) for xi in x, j in 0:n-1]

"""
    ShapeFunction(w, x)

The CST shape function Σ wᵢ Bᵢ(x) at the points `x`, with the Bernstein polynomials Bᵢ of degree `length(w) - 1`.
"""
ShapeFunction(w::AbstractVector{<:Real}, x::AbstractVector{<:Real}) = bernstein_basis(x, length(w)) * w

"y of one CST surface with weights `w` at the points `x`; `dz` is signed (+ upper, - lower)."
compute_airfoil_y(w::AbstractVector, x::AbstractVector, N1::Real, N2::Real, dz::Real) =
    ClassFunction(x, N1, N2) .* ShapeFunction(w, x) .+ x .* dz

"""
    CST_airfoil(wl, wu, dz, N; N1 = 0.5, N2 = 1) -> (x, y)

The coordinates of the CST airfoil with lower weights `wl`, upper weights `wu` and trailing edge `2dz` thick:
`N + 1` points (`N` even), cosine-clustered at both edges, in Selig order (from the trailing edge over the upper
surface to the leading edge and back along the lower surface), chord 1. With `dz = 0` the first and last points
coincide, the trailing edge is sharp.
```julia
x, y = CST_airfoil([-0.17, -0.10, -0.12, -0.05], [0.17, 0.20, 0.22, 0.18, 0.20, 0.15], 0.0, 200)
```
"""
function CST_airfoil(wl::AbstractVector, wu::AbstractVector, dz::Real, N::Integer; N1 = 0.5, N2 = 1)
    (N >= 4 && iseven(N)) || throw(ArgumentError("CST_airfoil: N must be even and at least 4, got $N"))
    ζ = [2π / N * (i - 1) for i in 1:N+1]
    x = [0.5 * (cos(z) + 1) for z in ζ]
    zerind = N ÷ 2 + 1   # the leading edge, x = 0
    x[zerind] = 0.0
    xu = x[1:zerind-1]   # upper surface, from the trailing edge
    xl = x[zerind:end]   # lower surface, from the leading edge
    return CST_airfoil(wl, wu, dz, xl, xu; N1, N2)
end

"""
    CST_airfoil(wl, wu, dz, xl, xu; N1 = 0.5, N2 = 1) -> (x, y)

The CST airfoil at the given points: `xu` on the upper and `xl` on the lower surface. Returns `x = [xu; xl]` and
`y = [yu; yl]`.
"""
function CST_airfoil(wl::AbstractVector, wu::AbstractVector, dz::Real, xl::AbstractVector, xu::AbstractVector; N1 = 0.5, N2 = 1)
    yl = compute_airfoil_y(wl, xl, N1, N2, -dz)
    yu = compute_airfoil_y(wu, xu, N1, N2, dz)
    return [xu; xl], [yu; yl]
end

"""
    cst_fit(x, y, n; dz = 0.0, N1 = 0.5, N2 = 1) -> w

The `n` CST weights of one surface that fit the points (`x`, `y`) best in the least-squares sense; `dz` is the
signed half-thickness of the trailing edge (+ for the upper, - for the lower surface). The surface is linear in its
weights, so the fit is exact and needs no optimizer.
```julia
xu, xl, yu, yl = get_airfoil_coordinates("naca2412.csv")
wu, wl = cst_fit(xu, yu, 6), cst_fit(xl, yl, 4)
```
"""
function cst_fit(x::AbstractVector{<:Real}, y::AbstractVector{<:Real}, n::Integer; dz::Real = 0.0, N1 = 0.5, N2 = 1)
    length(x) == length(y) || throw(DimensionMismatch("x has $(length(x)) points, y has $(length(y))"))
    n >= 1 || throw(ArgumentError("cst_fit: at least one weight, got n = $n"))
    A = ClassFunction(x, N1, N2) .* bernstein_basis(x, n)
    count(>(0), abs.(A) * ones(n)) >= n ||
        throw(ArgumentError("cst_fit: $n weights need at least $n points strictly between the leading and the trailing edge"))
    return A \ (y .- x .* dz)
end

"""
    find_lower_upper(x, y) -> (xu, xl, yu, yl)

Split the airfoil points (in either order around the outline) into the upper and lower surface at the leading edge,
the point nearest to x = 0. The leading edge goes with the surface that comes first.
"""
function find_lower_upper(x::AbstractVector{<:Real}, y::AbstractVector{<:Real})
    _, origin_idx = findmin(abs.(x))
    n = length(x)
    1 < origin_idx < n || throw(ArgumentError("the leading edge (x ≈ 0) must be inside the list of points"))
    if y[origin_idx+1] < y[origin_idx-1]
        idx_upper, idx_lower = 1:origin_idx, origin_idx+1:n
    else
        idx_upper, idx_lower = origin_idx+1:n, 1:origin_idx
    end
    return x[idx_upper], x[idx_lower], y[idx_upper], y[idx_lower]
end

"""
    get_airfoil_coordinates(filename) -> (xu, xl, yu, yl)

The points of the airfoil in the CSV file `filename`, split into the upper and the lower surface.
"""
get_airfoil_coordinates(filename::AbstractString) = find_lower_upper(read_airfoil(filename)...)

"""
    get_airfoil_coordinates_(filename) -> (x, y)

The points of the airfoil in the CSV file `filename`: the upper surface, then the lower one.
"""
function get_airfoil_coordinates_(filename::AbstractString)
    xu, xl, yu, yl = get_airfoil_coordinates(filename)
    return [xu; xl], [yu; yl]
end

"""
    compute_error(y0, y)

The root mean square of `y - y0`.
"""
compute_error(y0, y) = sqrt(sum(abs2, y0 .- y) / length(y0))

"""
    write_csv_cst(x, y, filename)

Write the CST coordinates `x`, `y` as `<airfoil>_CST.csv`, next to the airfoil CSV file `filename`. Returns its name.
"""
write_csv_cst(x::AbstractVector, y::AbstractVector, filename::AbstractString) =
    write_airfoil_csv("$(get_airfoil_name(filename))_CST.csv", x, y)

"""
    cst2csv(wl, wu, dz, N; airfoil_name = "Airfoil") -> (x, y)

Write the CST airfoil of [`CST_airfoil`](@ref)`(wl, wu, dz, N)` as the CSV file `<airfoil_name>_CST.csv`, ready for
[`create_geofile`](@ref), and return its coordinates.
"""
function cst2csv(wl::AbstractVector, wu::AbstractVector, dz::Real, N::Integer; airfoil_name::AbstractString = "Airfoil")
    x, y = CST_airfoil(wl, wu, dz, N)
    write_airfoil_csv("$(airfoil_name)_CST.csv", x, y)
    return x, y
end

"""
    increase_resolution_airfoil(filename, N; dz = 0.0, n_lower = 4, n_upper = 6, N1 = 0.5, N2 = 1, write_cst = false)
        -> (x, y, wl, wu)

Smooth and refine the airfoil in the CSV file `filename`: fit `n_lower` and `n_upper` CST weights to its lower and
upper surface ([`cst_fit`](@ref)) and resample the fitted airfoil at `N + 1` points ([`CST_airfoil`](@ref), `N` even).
`dz` is half the thickness of the trailing edge. With `write_cst = true` the points are also written as
`<airfoil>_CST.csv`, next to `filename`. Returns the new points and the weights.
```julia
x, y, wl, wu = increase_resolution_airfoil("e1098.csv", 500; write_cst = true)   # -> e1098_CST.csv
```
"""
function increase_resolution_airfoil(filename::AbstractString, N::Integer; dz::Real = 0.0, n_lower::Integer = 4,
                                     n_upper::Integer = 6, N1 = 0.5, N2 = 1, write_cst::Bool = false)
    xu, xl, yu, yl = get_airfoil_coordinates(filename)
    wl = cst_fit(xl, yl, n_lower; dz = -dz, N1, N2)
    wu = cst_fit(xu, yu, n_upper; dz = dz, N1, N2)
    x, y = CST_airfoil(wl, wu, dz, N; N1, N2)
    write_cst && write_csv_cst(x, y, filename)
    return x, y, wl, wu
end
