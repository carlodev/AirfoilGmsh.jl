# Airfoil coordinates

[`create_geofile`](@ref) reads the airfoil from a CSV file. This page shows the accepted CSV format, and how to
write such a file from a `.dat` file, a URL, a NACA 4-digit code or CST weights.

## The CSV file

The file has two or three columns, x, y and optionally z, with or without a header. Commas, semicolons, tabs and
spaces all work as separators. Non-numeric lines before the data are skipped.

```text
x,y,z
1.0,0.0,0.0
0.99,0.0012,0.0
...
```

The points must run in **Selig order**: from the trailing edge, over the upper surface to the leading edge, then
back along the lower surface. A file in the opposite (clockwise) order is reversed automatically.

The **trailing edge** is found from the points at x = chord:
- one point makes the trailing edge **sharp**;
- two points (upper and lower) make it **blunt**, and the mesh gets a block behind its base;
- a closed outline, whose last point repeats the first (within 0.5 % of the chord), loses its last point.

The mesh splits the outline at the two points nearest to x = 0.07 chords, one on each surface. Between them, the
**leading-edge spline** gets its own node count (`Inlet` in [`DomainMeshDivisions`](@ref)).

[`AirfoilParams`](@ref) shows what AirfoilGmsh finds in a file:

```julia
airfoil = AirfoilParams("NACA6422.csv")
is_sharp(airfoil)              # false: a blunt trailing edge
airfoil.points.trailing_edge   # the indices of its two points
get_coordinates(airfoil)       # the points, one per row, in Selig order
x, y = read_airfoil("NACA6422.csv")
```

The package ships a few airfoils in `joinpath(pkgdir(AirfoilGmsh), "data")`: SD7003, E387, NACA 6422 (blunt),
NACA 0012, NACA 0009, C-141A, E1098 and DU89.

## From `.dat` files and the web

[`dat_to_csv`](@ref) converts a `.dat` file in Selig or Lednicer format. [`from_url_to_csv`](@ref) downloads one and
converts it. The Lednicer format is detected from its first line of point counts, and its points are put in Selig
order.

```julia
dat_to_csv("my_airfoil.dat")                                                       # -> my_airfoil.csv
from_url_to_csv("https://m-selig.ae.illinois.edu/ads/coord/e387.dat")              # -> e387.csv
from_url_to_csv("http://airfoiltools.com/airfoil/lednicerdatfile?airfoil=naca2412-il";
                output = "naca2412_lednicer.csv")
```

## NACA 4-digit airfoils

[`naca4`](@ref) gives the coordinates of a NACA 4-digit airfoil with a sharp trailing edge, `n` panels per surface,
cosine-clustered at both ends:

```julia
x, y = naca4("4412"; n = 100)        # 201 points, Selig order
write_airfoil_csv("naca4412.csv", x, y)
```

## CST airfoils

The class-shape transformation (CST) writes each surface as a class function times a Bernstein polynomial:

```math
y(x) = \sqrt{x}\,(1 - x) \sum_{i=0}^{n-1} w_i \binom{n-1}{i} x^i (1 - x)^{n-1-i} \pm x\,\Delta z
```

with `n` weights per surface, `+` on the upper and `-` on the lower surface. A few weights `wl`, `wu` (lower and
upper surface) and `dz`, half the thickness of the trailing edge, describe a smooth airfoil,
which makes CST convenient for shape optimization. [`CST_airfoil`](@ref) gives the coordinates, and
[`cst2csv`](@ref) writes them:

```julia
wl = [-0.17, -0.10, -0.12, -0.05]
wu = [0.17, 0.20, 0.22, 0.18, 0.20, 0.15]
x, y = CST_airfoil(wl, wu, 0.0, 200)               # 201 points, sharp trailing edge
cst2csv(wl, wu, 0.0, 200; airfoil_name = "design")  # -> design_CST.csv
```

### Fitting coarse data

A spline through coarse or noisy coordinates is wavy, and the mesh follows it. [`increase_resolution_airfoil`](@ref)
fits CST weights to the data and resamples the fitted airfoil with as many points as needed. The CST surfaces are
linear in their weights, so [`cst_fit`](@ref) solves the fit exactly by least squares.

```julia
x, y, wl, wu = increase_resolution_airfoil("coarse.csv", 300; n_lower = 4, n_upper = 6, write_cst = true)
# -> coarse_CST.csv, 300 points
```

![CST fit of a coarse NACA 2412](assets/cst.png)

More weights follow the data more closely. Six to eight per surface are usually enough for a smooth airfoil.
