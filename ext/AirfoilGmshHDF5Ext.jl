# With HDF5.jl loaded: name the boundaries of a CGNS file written by Gmsh after the physical groups

module AirfoilGmshHDF5Ext

using AirfoilGmsh
using HDF5
const API = HDF5.API

# A CGNS file in HDF5: every node is a group with the attributes name (a 33-byte string), label, type and flags, and
# its value is the dataset " data". Gmsh writes one family per entity, e.g. S_1, whose FamilyName child names its
# physical group, e.g. airfoil; one boundary condition (BC_t) per entity, with the family as FamilyName; and one
# element section per entity, e.g. 4_S_1.

label(g) = g isa HDF5.Group && haskey(attributes(g), "label") ? read(attributes(g)["label"]) : ""
children(g, l) = [k for k in keys(g) if label(g[k]) == l]

"Rewrite the name attribute of the node `g`: a null-terminated string of 33 bytes."
function set_name!(g, name)
    ncodeunits(name) <= 32 || throw(ArgumentError("CGNS names have at most 32 characters, got \"$name\""))
    HDF5.delete_attribute(g, "name")
    t = HDF5.Datatype(API.h5t_copy(API.H5T_C_S1))
    API.h5t_set_size(t, 33)
    API.h5t_set_strpad(t, API.H5T_STR_NULLTERM)
    space = HDF5.dataspace(())
    a = HDF5.create_attribute(g, "name", t, space)
    buffer = zeros(UInt8, 33)
    copyto!(buffer, codeunits(name))
    API.h5a_write(a, t, buffer)
    close(a); close(space); close(t)
end

"Rename the child `old` of `parent` to `new`."
function rename!(parent, old, new)
    old == new && return
    haskey(parent, new) && throw(ArgumentError("cannot rename the CGNS node $old: $new exists"))
    HDF5.move_link(parent, old, parent, new)
    set_name!(parent[new], new)
end

"Set the value of the character node `g` (CGNS type C1) to `str`."
function set_chars!(g, str)
    HDF5.delete_object(g, " data")
    g[" data"] = Int8.(collect(codeunits(str)))
end

function AirfoilGmsh.name_cgns_boundaries!(cgnsfile::AbstractString)
    isfile(cgnsfile) || throw(ArgumentError("no such CGNS file: $cgnsfile"))
    h5open(cgnsfile, "r+") do f
        for b in children(f, "CGNSBase_t")
            base = f[b]
            # the families of the entities and the names of their groups
            group = Dict{String,String}()
            for k in children(base, "Family_t")
                names = children(base[k], "FamilyName_t")
                length(names) == 1 && (group[k] = names[1])
            end
            length(Set(values(group))) == length(group) ||
                throw(ArgumentError("$cgnsfile has several entities in the same physical group: write it with export_cgns, " *
                                    "which first makes one entity per group"))
            # the cells: the entities of the highest dimension (V in 3D, S in 2D)
            letters = Set(first(k) for k in keys(group))
            cell = first(l for l in ('V', 'S', 'L', 'P') if l in letters)
            for (k, name) in group
                HDF5.delete_object(base[k], name)   # the family is the group itself now
                rename!(base, k, name)
            end
            for z in children(base, "Zone_t")
                zone = base[z]
                if haskey(zone, "ZoneBC")
                    bcs = zone["ZoneBC"]
                    for k in children(bcs, "BC_t")
                        haskey(group, k) || continue
                        if first(k) == cell
                            HDF5.delete_object(bcs, k)   # a boundary condition on the cells
                        else
                            haskey(bcs[k], "FamilyName") && set_chars!(bcs[k]["FamilyName"], group[k])
                            rename!(bcs, k, group[k])
                        end
                    end
                end
                for k in children(zone, "Elements_t")
                    m = match(r"^\d+_([A-Z]_\d+)$", k)
                    m === nothing || !haskey(group, m[1]) || rename!(zone, k, group[m[1]])
                end
            end
        end
    end
    return cgnsfile
end

end # module
