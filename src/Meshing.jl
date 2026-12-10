# Meshing a .geo file with the Gmsh library that comes with the package, and checking the result

"""
    with_gmsh(f)

Run `f()` in a clean Gmsh session: Gmsh is initialized if needed (and finalized afterwards), quiet, with no model
and an empty ONELAB database. The database matters: `DefineNumber` in a .geo takes the value a parameter already has
there, so a parameter left from an earlier file would silently override the one of the next.
"""
function with_gmsh(f)
    was_init = gmsh.isInitialized() == 1
    was_init || gmsh.initialize(String[], false)
    terminal = gmsh.option.getNumber("General.Terminal")
    try
        gmsh.option.setNumber("General.Terminal", 0)
        gmsh.clear()
        gmsh.onelab.clear()
        return f()
    finally
        if was_init
            gmsh.clear()
            gmsh.onelab.clear()
            gmsh.option.setNumber("General.Terminal", terminal)
        else
            gmsh.finalize()
        end
    end
end

"""
    create_msh(geofile; params = Dict(), output = <geofile with .msh>, dim = <dimension of the model>, binary = false) -> output

Mesh the `.geo` file written by [`create_geofile`](@ref) with the Gmsh library that comes with the package (Gmsh
does not need to be installed) and write the mesh to `output`, in the Gmsh 4 format that GridapGmsh reads.

`params` overrides the parameters of the `.geo`, the ones under `Parameters/` in the Gmsh GUI, for example
`Dict("AoA" => 8.0, "N_airfoil_top" => 300)`: the angle of attack, the domain, the node counts and the sizes can be
changed without writing the `.geo` again. Keys may be given with or without the `Parameters/` prefix; the angle of
attack is `"AoA"`. A key the `.geo` does not define is an error.
```julia
_, geo = create_geofile("naca0012.csv", DomainInfo(dimension = 2))
msh = create_msh(geo)                                                    # naca0012_2D.msh
msh8 = create_msh(geo; params = Dict("AoA" => 8.0), output = "naca0012_AoA8.msh")
```
"""
function create_msh(geofile::AbstractString; params = Dict{String,Float64}(),
                    output::AbstractString = splitext(geofile)[1] * ".msh",
                    dim::Union{Nothing,Integer} = nothing, binary::Bool = false)
    isfile(geofile) || throw(ArgumentError("no such .geo file: $geofile"))
    keys_ = [startswith(String(k), "Parameters/") ? String(k) : "Parameters/$k" for k in keys(params)]
    return with_gmsh() do
        if !isempty(keys_)
            # the parameters the .geo defines, from a first, clean read of it
            gmsh.open(geofile)
            defined = Set(gmsh.onelab.getNames("Parameters/.*"))
            unknown = filter(k -> !(k in defined), keys_)
            isempty(unknown) || throw(ArgumentError("$(basename(geofile)) has no parameter $(join(unknown, ", ")); " *
                                                    "it has $(join(sort!(collect(defined)), ", "))"))
            gmsh.clear()
            gmsh.onelab.clear()
            for (key, value) in zip(keys_, values(params))
                gmsh.onelab.setNumber(key, [Float64(value)])
            end
        end
        gmsh.open(geofile)
        gmsh.model.mesh.generate(dim === nothing ? gmsh.model.getDimension() : dim)
        gmsh.option.setNumber("Mesh.Binary", binary ? 1 : 0)
        gmsh.write(output)
        output
    end
end

"""
    element_counts(mshfile; dim = <highest dimension>) -> Dict{String,Int}

The number of elements of each type in the mesh `mshfile`, for the elements of dimension `dim`: for example
`Dict("Quadrilateral" => 24060)`. GridapGmsh reads a single cell type per dimension, so a mesh for Gridap must have
one entry.
"""
function element_counts(mshfile::AbstractString; dim::Union{Nothing,Integer} = nothing)
    isfile(mshfile) || throw(ArgumentError("no such mesh file: $mshfile"))
    return with_gmsh() do
        gmsh.open(mshfile)
        d = dim === nothing ? gmsh.model.getDimension() : dim
        types, tags, _ = gmsh.model.mesh.getElements(d)
        counts = Dict{String,Int}()
        for (t, tg) in zip(types, tags)
            name = first(split(gmsh.model.mesh.getElementProperties(t)[1]))
            counts[name] = get(counts, name, 0) + length(tg)
        end
        counts
    end
end
