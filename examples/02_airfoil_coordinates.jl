# Example 2: where the airfoil comes from. CSV files, .dat files from the web, NACA 4-digit airfoils, CST weights, and
# a CST fit that smooths and refines coarse data.
#
#   julia --project=examples examples/02_airfoil_coordinates.jl

using AirfoilGmsh
using AirfoilTools   # AirfoilPoints, CSTDesign, selig: the airfoil geometry
using Plots

out = mkpath(joinpath(@__DIR__, "output"))
data = joinpath(pkgdir(AirfoilGmsh), "data")   # a few airfoils come with the package

# 1. A CSV file: columns x, y (and z), any separator, with or without a header. AirfoilTools finds the trailing edge
#    (sharp, or blunt: the two corners of a base) and the leading edge, where the two surfaces meet.
for name in ("sd7003s", "E387", "NACA6422")
    println(rpad(name, 9), AirfoilPoints(read_airfoil(joinpath(data, "$name.csv"))...))
end

# 2. A .dat file from the UIUC airfoil database or airfoiltools.com, Selig or Lednicer format, downloaded and
#    converted (dat_to_csv does the same for a local file).
csv = from_url_to_csv("https://m-selig.ae.illinois.edu/ads/coord/e387.dat"; output = joinpath(out, "e387.csv"))
csv2 = from_url_to_csv("http://airfoiltools.com/airfoil/lednicerdatfile?airfoil=naca2412-il";
                       output = joinpath(out, "naca2412-il.csv"))
println("downloaded ", basename(csv), " and ", basename(csv2))

# 3. A NACA 4-digit airfoil: 2n + 1 cosine-clustered points, closed trailing edge.
x, y = naca4("4412"; n = 100)
write_airfoil_csv(joinpath(out, "naca4412.csv"), x, y)

# 4. CST (class-shape transformation): each surface is y = √x (1 - x) Σ wᵢ Bᵢ(x) ± x dz, with the Bernstein
#    polynomials Bᵢ. A few weights make a smooth airfoil, as in shape optimisation. dz is half the trailing-edge
#    thickness: a base thicker than 0.5 % of the chord is meshed as a blunt trailing edge.
wu = [0.17, 0.20, 0.22, 0.18, 0.20, 0.15]   # upper surface
wl = [-0.17, -0.10, -0.12, -0.05]           # lower surface
design = CSTDesign(wu, wl, 200; dz = 0.004)
write_airfoil_csv(joinpath(out, "design_CST.csv"), design.ap)
xc, yc, _ = selig(design.ap)
println("CST design: ", design.ap)

# 5. Coarse or noisy data gives a poor spline in the mesh. CSTDesign(ap, nu, nl) fits CST weights to it (a linear
#    least-squares fit, exact and instant), and CSTDesign(fit, N) resamples the fitted airfoil: 31 points become 301.
coarse = write_airfoil_csv(joinpath(out, "naca2412_coarse.csv"), naca4("2412"; n = 15)...)
fit = CSTDesign(AirfoilPoints(read_airfoil(coarse)...), 6, 4; dz = 0)   # 6 upper, 4 lower weights
write_airfoil_csv(joinpath(out, "naca2412_coarse_CST.csv"), CSTDesign(fit, 300).ap)
xf, yf, _ = selig(CSTDesign(fit, 300).ap)
exact = AirfoilPoints(naca4("2412"; n = 80)...)
at_exact = CSTDesign(fit.wu, fit.wl, exact.xu, exact.xl).ap               # the fit at the exact stations
println("CST fit of 31 points: largest deviation from the exact NACA 2412 ",
        round(100maximum(abs.([at_exact.yu - exact.yu; at_exact.yl - exact.yl])), digits = 2), " % of the chord")

plot(xc, yc; aspect_ratio = :equal, label = "CST design (blunt)", xlabel = "x/c", ylabel = "y/c")
plot!(xf, yf; label = "CST fit of a coarse NACA 2412")
scatter!(read_airfoil(coarse)...; ms = 3, msw = 0, label = "coarse input")
savefig(joinpath(out, "airfoils.png"))

# Every one of them meshes the same way
_, geo = create_geofile(joinpath(out, "naca2412_coarse_CST.csv"), DomainInfo(dimension = 2))
println("meshed ", basename(create_msh(geo)))
