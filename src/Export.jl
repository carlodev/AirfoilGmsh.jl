# Exporting a mesh to other solvers: one entity per physical group, and CGNS through an external Gmsh

const ENTITY_LETTERS = ('P', 'L', 'S', 'V')   # how Gmsh's CGNS writer names the entities of dimension 0 to 3

"""
    group_physical_entities(mshfile, output; side_groups = true) -> labels

Write the mesh `mshfile` again as `output`, with one entity per physical group: the entities of each group of the
cells or of the boundary (dimension d and d - 1) become one discrete entity, with the group's tag and name. The groups
of lower dimension (the curves and points that Gridap needs in 3D) are left out. A format that writes one boundary per
entity, such as CGNS, then writes one boundary per group.

The groups of the sides of the airfoil (`airfoil_top`, `airfoil_bottom`, `airfoil_base`) overlap `airfoil`, and an
element can be in one entity only. So the airfoil is written either as its sides (`side_groups = true`, when the mesh
has them) or as `airfoil` (`side_groups = false`), and each boundary element is in one group.

Returns the names Gmsh's CGNS writer gives the new entities, with the names of their groups, e.g.
`["S_2" => "inlet", ..., "S_7" => "airfoil_top", ..., "V_100" => "fluid"]`. Apart from these, each boundary entity
must be in a single group, as in every mesh of AirfoilGmsh.
"""
function group_physical_entities(mshfile::AbstractString, output::AbstractString; side_groups::Bool = true)
    isfile(mshfile) || throw(ArgumentError("no such mesh file: $mshfile"))
    sides = last.(SIDE_GROUPS)
    return with_gmsh() do
        gmsh.open(mshfile)
        d = gmsh.model.getDimension()
        nodes, coords, _ = gmsh.model.mesh.getNodes()
        physical = [(dim, tag) for (dim, tag) in gmsh.model.getPhysicalGroups() if dim >= d - 1]
        name(dim, tag) = gmsh.model.getPhysicalName(dim, tag)
        # the airfoil once: as its sides, or whole
        skip = side_groups && any(name(dim, tag) in sides for (dim, tag) in physical) ? ["airfoil"] : sides
        groups = []
        for (dim, tag) in physical
            name(dim, tag) in skip && continue
            types, elements, connectivity = Int32[], Vector{Csize_t}[], Vector{Csize_t}[]
            for e in gmsh.model.getEntitiesForPhysicalGroup(dim, tag)
                for (t, el, nd) in zip(gmsh.model.mesh.getElements(dim, e)...)
                    k = findfirst(==(t), types)
                    if k === nothing
                        push!(types, t); push!(elements, copy(el)); push!(connectivity, copy(nd))
                    else
                        append!(elements[k], el); append!(connectivity[k], nd)
                    end
                end
            end
            push!(groups, (; dim, tag, name = gmsh.model.getPhysicalName(dim, tag), types, elements, connectivity))
        end
        cells = findfirst(g -> g.dim == d, groups)
        cells === nothing && throw(ArgumentError("$(basename(mshfile)) has no physical group of its $(d)D cells"))
        gmsh.clear()
        gmsh.model.add(splitext(basename(output))[1])
        for g in groups
            gmsh.model.addDiscreteEntity(g.dim, g.tag)
        end
        gmsh.model.mesh.addNodes(d, groups[cells].tag, nodes, coords)
        for g in groups
            gmsh.model.mesh.addElements(g.dim, g.tag, g.types, g.elements, g.connectivity)
            gmsh.model.addPhysicalGroup(g.dim, [g.tag], g.tag, g.name)
        end
        gmsh.option.setNumber("Mesh.Binary", 0)
        gmsh.write(output)
        ["$(ENTITY_LETTERS[g.dim + 1])_$(g.tag)" => g.name for g in groups]
    end
end

"""
    export_cgns(mshfile; output = <mshfile with .cgns>, gmsh_exe = <ENV["AIRFOILGMSH_GMSH"] or "gmsh">, side_groups = true) -> output

Write the mesh `mshfile` (from [`create_msh`](@ref)) as a CGNS file with one boundary per physical group, for
solvers that read CGNS, such as Simcenter STAR-CCM+ (*File > Import > Import Volume Mesh*).

The Gmsh library of the package is built without CGNS, so the file is written by a Gmsh executable that has it, such
as the official build from [gmsh.info](https://gmsh.info): give its path as `gmsh_exe`, or set
`ENV["AIRFOILGMSH_GMSH"]`.

Gmsh writes one boundary per entity of the mesh, and the mesh of every boundary is made of many entities. So the mesh
is first written with one entity per physical group (see `group_physical_entities`), which gives one boundary per
group: `inlet`, `outlet`, `limits`, in 3D `zm`, `zp`, and the airfoil. Gmsh names them after the entity tags, e.g.
`S_2` for the inlet in 3D, `L_2` in 2D. With HDF5.jl loaded (`using HDF5`), they are renamed after the groups, see
[`name_cgns_boundaries!`](@ref). The cells are the section `fluid`.

A boundary face can be in one boundary only, so the airfoil is exported either as its sides, `airfoil_top`,
`airfoil_bottom` and (blunt trailing edge) `airfoil_base` (`side_groups = true`, the default, when the mesh has
them), or as one boundary, `airfoil` (`side_groups = false`).

For a 2D case, STAR-CCM+ expects a 3D mesh one cell thick, which it converts to 2D: mesh with
`DomainInfo(dimension = 3, Hz = ...)` and `DomainMeshDivisions(Nz = DomainDivision(1, 1.0))`.
```julia
using AirfoilGmsh, HDF5
geo = create_geofile("naca0012.csv", DomainMeshDivisions(Nz = DomainDivision(1, 1.0)),
                        DomainInfo(dimension = 3, elements = :hex, Hz = 0.01), BoundaryLayer())
export_cgns(create_msh(geo); gmsh_exe = "C:/gmsh-4.15.1-Windows64/gmsh.exe")   # naca0012_3D.cgns
```
"""
function export_cgns(mshfile::AbstractString; output::AbstractString = splitext(mshfile)[1] * ".cgns",
                     gmsh_exe::AbstractString = get(ENV, "AIRFOILGMSH_GMSH", "gmsh"), side_groups::Bool = true)
    isfile(mshfile) || throw(ArgumentError("no such mesh file: $mshfile"))
    exe = cgns_gmsh(gmsh_exe)
    output = abspath(output)
    rm(output; force = true)
    labels = mktempdir() do dir
        grouped = joinpath(dir, basename(splitext(mshfile)[1]) * ".msh")   # its name becomes the name of the CGNS zone
        labels = group_physical_entities(mshfile, grouped; side_groups)
        log = IOBuffer()
        ok = success(pipeline(`$exe $grouped -save -o $output`; stdout = log, stderr = log))
        (ok && isfile(output)) || error("$exe could not write $output:\n$(String(take!(log)))")
        labels
    end
    if Base.get_extension(@__MODULE__, :AirfoilGmshHDF5Ext) === nothing
        @info "$(basename(output)): one boundary per physical group, named after its entity: " *
              join(("$k = $v" for (k, v) in labels), ", ") * ". Load HDF5 (using HDF5) before export_cgns to name them after the groups."
    else
        name_cgns_boundaries!(output)
    end
    return output
end

"The path of the Gmsh executable `gmsh_exe`, checked to be built with CGNS."
function cgns_gmsh(gmsh_exe::AbstractString)
    how = "Download Gmsh from https://gmsh.info and give its path, export_cgns(msh; gmsh_exe = \"/path/to/gmsh\"), " *
          "or set ENV[\"AIRFOILGMSH_GMSH\"]."
    exe = isfile(gmsh_exe) ? gmsh_exe : Sys.which(gmsh_exe)
    exe === nothing && throw(ArgumentError("no Gmsh executable \"$gmsh_exe\": the Gmsh library of AirfoilGmsh is built " *
                                           "without CGNS, so the CGNS file is written by a Gmsh executable. $how"))
    info = try
        read(`$exe -info`, String)
    catch e
        throw(ArgumentError("cannot run $exe -info ($(sprint(showerror, e))). $how"))
    end
    occursin("Cgns", info) || throw(ArgumentError("$exe is built without CGNS (no Cgns in its build options). $how"))
    return exe
end

"""
    name_cgns_boundaries!(cgnsfile) -> cgnsfile

Name the boundaries of a CGNS file that Gmsh wrote from a mesh with one entity per physical group (see
[`export_cgns`](@ref)) after the groups:
- each family `S_1`, `S_2`, ... becomes the family of its group, `airfoil`, `inlet`, ...;
- each boundary condition becomes the boundary condition of the group, with the same name;
- each element section takes the name of the group too.

The family of the cells is named after its group (`fluid`), and its boundary condition, which Gmsh writes for the
cells too, is removed.

Needs HDF5.jl: `using HDF5` loads this method.
"""
function name_cgns_boundaries! end
