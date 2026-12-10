# Example 2: where the airfoil comes from. CSV files, .dat files from the web, NACA 4-digit airfoils, CST weights, and
# a CST fit that smooths and refines coarse data.
#
#   julia --project=examples examples/02_airfoil_coordinates.jl

using AirfoilGmsh
using Plots

out = mkpath(joinpath(@__DIR__, "output"))
data = joinpath(pkgdir(AirfoilGmsh), "data")   # a few airfoils come with the package

# 1. A CSV file: columns x, y (and z), any separator, with or without a header. AirfoilParams finds the trailing edge
#    (sharp: one point at x = chord; blunt: two) and the points at x = 0.07 chords that bound the leading-edge spline.
for name in ("sd7003s", "E387", "NACA6422")
    a = AirfoilParams(joinpath(data, "$name.csv"))
    println(rpad(name, 9), a.points.num, " points, ", is_sharp(a) ? "sharp" : "blunt", " trailing edge")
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
xc, yc = cd(() -> cst2csv(wl, wu, 0.004, 200; airfoil_name = "design"), out)   # -> output/design_CST.csv
println("CST design: ", is_sharp(AirfoilParams(joinpath(out, "design_CST.csv"))) ? "sharp" : "blunt", " trailing edge")

# 5. Coarse or noisy data gives a poor spline in the mesh. increase_resolution_airfoil fits CST weights to it (a
#    linear least-squares fit, exact and instant) and resamples the fitted airfoil: here 31 points become 301.
coarse = write_airfoil_csv(joinpath(out, "naca2412_coarse.csv"), naca4("2412"; n = 15)...)
xf, yf, wl_fit, wu_fit = increase_resolution_airfoil(coarse, 300; write_cst = true)   # -> naca2412_coarse_CST.csv
xu, xl, yu, yl = get_airfoil_coordinates(write_airfoil_csv(joinpath(out, "exact.csv"), naca4("2412"; n = 80)...))
_, yfit = CST_airfoil(wl_fit, wu_fit, 0.0, xl, xu)
println("CST fit of 31 points: largest deviation from the exact NACA 2412 ",
        round(100maximum(abs.(yfit .- [yu; yl])), digits = 2), " % of the chord")

plot(xc, yc; aspect_ratio = :equal, label = "CST design (blunt)", xlabel = "x/c", ylabel = "y/c")
plot!(xf, yf; label = "CST fit of a coarse NACA 2412")
scatter!(read_airfoil(coarse)...; ms = 3, msw = 0, label = "coarse input")
savefig(joinpath(out, "airfoils.png"))

# Every one of them meshes the same way
_, geo = create_geofile(joinpath(out, "naca2412_coarse_CST.csv"), DomainInfo(dimension = 2))
println("meshed ", basename(create_msh(geo)))
