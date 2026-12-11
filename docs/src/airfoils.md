# Airfoil coordinates

[`create_geofile`](@ref) reads the airfoil from a CSV file, or takes its points in memory (an `AirfoilPoints`, or an
AirfoilTools design such as a `CSTDesign`). This page shows the accepted CSV format, and how to write such a file
from a `.dat` file, a URL, a NACA 4-digit code or CST weights.

The coordinates are read and written by [AirfoilTools](https://github.com/carlodev/AirfoilTools.jl), which
AirfoilGmsh builds on. AirfoilGmsh re-exports its airfoil type `AirfoilPoints` and its functions `read_airfoil`,
`write_airfoil_csv`, `dat_to_csv`, `from_url_to_csv`, `naca4` and `cst_fit`. The rest of AirfoilTools (`selig`,
`is_sharp`, `CSTDesign`, ...) needs `using AirfoilTools`.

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

AirfoilTools (`AirfoilPoints`) finds the **trailing edge** and the **leading edge**:
- a closed outline, whose last point repeats the first (within 0.5 % of the chord), loses its last point. So a
  trailing-edge gap thinner than that is closed;
- the trailing edge is **sharp** when the outline starts and ends at the same point, and **blunt** when its two end
  points are the corners of a base across the chord. The mesh gets a block behind a blunt base;
- the leading edge, where the upper and the lower surface meet, is the point farthest from the trailing edge.

The leading edge must be at the origin and the trailing edge at x = chord. The chord of the points must match
`DomainInfo(chord = ...)` within 1 %.

The mesh splits the outline at the two points nearest to x = 0.07 chords, one on each surface. Between them, the
**leading-edge spline** gets its own node count (`Inlet` in [`DomainMeshDivisions`](@ref)). It is split again at the
leading edge, which separates the physical groups `airfoil_top` and `airfoil_bottom`: the upper and the lower surface
are those of `AirfoilPoints`, on every mesh.

`AirfoilPoints` shows what is found in a file:

```julia
using AirfoilTools
ap = AirfoilPoints(read_airfoil("NACA6422.csv")...)
is_sharp(ap)            # false: a blunt trailing edge
trailing_edge(ap)       # the two corners of its base
x, y, i_le = selig(ap)  # the points in Selig order, and the index of the leading edge
```

The package ships a few airfoils in `joinpath(pkgdir(AirfoilGmsh), "data")`: SD7003, E387, NACA 6422 (blunt),
NACA 0012, NACA 0009, C-141A, E1098 and DU89.

## From `.dat` files and the web

`dat_to_csv` converts a `.dat` file in Selig or Lednicer format. `from_url_to_csv` downloads one and
converts it. The Lednicer format is detected from its first line of point counts, and its points are put in Selig
order.

```julia
dat_to_csv("my_airfoil.dat")                                                       # -> my_airfoil.csv
from_url_to_csv("https://m-selig.ae.illinois.edu/ads/coord/e387.dat")              # -> e387.csv
from_url_to_csv("http://airfoiltools.com/airfoil/lednicerdatfile?airfoil=naca2412-il";
                output = "naca2412_lednicer.csv")
```

## NACA 4-digit airfoils

`naca4` gives the coordinates of a NACA 4-digit airfoil with a sharp trailing edge, `n` panels per surface,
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
which makes CST convenient for shape optimization. CST airfoils are AirfoilTools' `CSTDesign` (the upper weights
first):

```julia
using AirfoilTools
wu = [0.17, 0.20, 0.22, 0.18, 0.20, 0.15]
wl = [-0.17, -0.10, -0.12, -0.05]
d = CSTDesign(wu, wl, 200)                       # 201 points, sharp trailing edge
write_airfoil_csv("design_CST.csv", d.ap)
x, y, _ = selig(d.ap)
```

The CST helpers of AirfoilGmsh 0.2, [`CST_airfoil`](@ref), [`cst2csv`](@ref) and
[`increase_resolution_airfoil`](@ref), still work but are deprecated.

### Fitting coarse data

A spline through coarse or noisy coordinates is wavy, and the mesh follows it. `CSTDesign(ap, nu, nl)` fits CST
weights to the data, and `CSTDesign(d, N)` resamples the fitted airfoil with as many points as needed. The CST
surfaces are linear in their weights, so `cst_fit` solves the fit exactly by least squares.

```julia
fit = CSTDesign(AirfoilPoints(read_airfoil("coarse.csv")...), 6, 4; dz = 0)   # 6 upper, 4 lower weights
write_airfoil_csv("coarse_CST.csv", CSTDesign(fit, 300).ap)                  # 301 points
```

![CST fit of a coarse NACA 2412](assets/cst.png)

More weights follow the data more closely. Six to eight per surface are usually enough for a smooth airfoil.
