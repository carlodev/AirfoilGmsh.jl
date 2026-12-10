using Documenter, AirfoilGmsh

DocMeta.setdocmeta!(AirfoilGmsh, :DocTestSetup, :(using AirfoilGmsh); recursive = true)

makedocs(
    sitename = "AirfoilGmsh.jl",
    authors = "Carlo Brunelli",
    modules = [AirfoilGmsh],
    format = Documenter.HTML(
        prettyurls = get(ENV, "CI", "false") == "true",
        canonical = "https://carlodev.github.io/AirfoilGmsh.jl",
        assets = ["assets/favicon.ico"],
        sidebar_sitename = false,   # the logo shows the name
    ),
    pages = [
        "Home" => "index.md",
        "Airfoil coordinates" => "airfoils.md",
        "Structured C-mesh" => "structured.md",
        "Hybrid meshes" => "hybrid.md",
        "Meshing, parameters and Gridap" => "meshing.md",
        "Boundary-layer sizing" => "boundary_layer.md",
        "Export to STAR-CCM+" => "export.md",
        "API reference" => "api.md",
        "Internals" => "internals.md",
    ],
)

deploydocs(
    repo = "github.com/carlodev/AirfoilGmsh.jl",
    devbranch = "master",
    push_preview = true,
)
