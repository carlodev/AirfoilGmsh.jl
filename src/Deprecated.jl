# The CST helpers of AirfoilGmsh 0.2, deprecated: CST airfoils are AirfoilTools.CSTDesign now. Each is a thin
# wrapper on AirfoilTools, see the table "Coming from AirfoilGmsh" in its CST documentation.

"""
    CST_airfoil(wl, wu, dz, N; N1 = 0.5, N2 = 1) -> (x, y)
    CST_airfoil(wl, wu, dz, xl, xu; N1 = 0.5, N2 = 1) -> (x, y)

Deprecated: use `selig(CSTDesign(wu, wl, N; dz).ap)[1:2]` from AirfoilTools (the upper weights first). The first
method gives `N + 1` points in Selig order, the second the points `[xu; xl]`.
"""
function CST_airfoil(wl::AbstractVector, wu::AbstractVector, dz::Real, N::Integer; N1 = 0.5, N2 = 1)
    Base.depwarn("`CST_airfoil(wl, wu, dz, N)` is deprecated: use `selig(CSTDesign(wu, wl, N; dz).ap)[1:2]` " *
                 "from AirfoilTools (the upper weights first)", :CST_airfoil)
    return selig(CSTDesign(wu, wl, N; dz, N1, N2).ap)[1:2]
end

function CST_airfoil(wl::AbstractVector, wu::AbstractVector, dz::Real, xl::AbstractVector, xu::AbstractVector; N1 = 0.5, N2 = 1)
    Base.depwarn("`CST_airfoil(wl, wu, dz, xl, xu)` is deprecated: use `CSTDesign(wu, wl, xu, xl; dz)` from " *
                 "AirfoilTools (the upper weights first)", :CST_airfoil)
    yu = cst_basis(xu, length(wu), N1, N2) * wu .+ dz .* xu
    yl = cst_basis(xl, length(wl), N1, N2) * wl .- dz .* xl
    return [xu; xl], [yu; yl]
end

"""
    cst2csv(wl, wu, dz, N; airfoil_name = "Airfoil") -> (x, y)

Deprecated: use `write_airfoil_csv("\$(airfoil_name)_CST.csv", CSTDesign(wu, wl, N; dz).ap)` from AirfoilTools.
"""
function cst2csv(wl::AbstractVector, wu::AbstractVector, dz::Real, N::Integer; airfoil_name::AbstractString = "Airfoil")
    Base.depwarn("`cst2csv(wl, wu, dz, N; airfoil_name)` is deprecated: use " *
                 "`write_airfoil_csv(\"\$(airfoil_name)_CST.csv\", CSTDesign(wu, wl, N; dz).ap)` from AirfoilTools", :cst2csv)
    ap = CSTDesign(wu, wl, N; dz).ap
    write_airfoil_csv("$(airfoil_name)_CST.csv", ap)
    return selig(ap)[1:2]
end

"""
    increase_resolution_airfoil(filename, N; dz = 0.0, n_lower = 4, n_upper = 6, N1 = 0.5, N2 = 1, write_cst = false)
        -> (x, y, wl, wu)

Deprecated: use `CSTDesign(CSTDesign(AirfoilPoints(read_airfoil(filename)...), n_upper, n_lower; dz), N)` from
AirfoilTools, and `write_airfoil_csv` for the file.
"""
function increase_resolution_airfoil(filename::AbstractString, N::Integer; dz::Real = 0.0, n_lower::Integer = 4,
                                     n_upper::Integer = 6, N1 = 0.5, N2 = 1, write_cst::Bool = false)
    Base.depwarn("`increase_resolution_airfoil(filename, N; n_upper, n_lower)` is deprecated: use " *
                 "`CSTDesign(CSTDesign(AirfoilPoints(read_airfoil(filename)...), n_upper, n_lower; dz = 0), N)` " *
                 "from AirfoilTools", :increase_resolution_airfoil)
    fit = CSTDesign(AirfoilPoints(read_airfoil(filename)...), n_upper, n_lower; dz, N1, N2)
    d = CSTDesign(fit, N)
    write_cst && write_airfoil_csv(joinpath(dirname(filename), "$(get_airfoil_name(filename))_CST.csv"), d.ap)
    x, y, _ = selig(d.ap)
    return x, y, d.wl, d.wu
end

# The keywords of DomainMeshDivisions in 0.2, renamed to snake_case in 0.3
const DIVISION_NAMES_0_2 = Dict(:Inlet => :inlet, :Vertical => :vertical, :Shear => :shear, :Airfoil_Top => :airfoil_top,
                                :Airfoil_Bottom => :airfoil_bottom, :Edge => :edge, :Nz => :nz)

"The keyword `k` of `DomainMeshDivisions`, renamed if it is a name of 0.2 (with a deprecation warning)."
function renamed_division(k::Symbol)
    new = get(DIVISION_NAMES_0_2, k, nothing)
    new === nothing && return k
    Base.depwarn("`DomainMeshDivisions($k = ...)` is deprecated: use `$new`", :DomainMeshDivisions)
    return new
end
