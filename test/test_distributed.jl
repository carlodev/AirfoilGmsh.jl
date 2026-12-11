# Distributed read: a mesh of AirfoilGmsh on 4 parts, as SegregatedVMSSolver reads it (GridapGmsh's METIS partition
# of the cells, each part with its own cells and one layer of neighbours), in PartitionedArrays' debug mode

using Gridap, GridapGmsh, GridapDistributed, PartitionedArrays
using Gridap.Geometry: get_grid_topology, get_faces, get_face_mask

const NPARTS = 4
const DIST_DIVS = DomainMeshDivisions(Inlet = DomainDivision(20, 1.0), Vertical = DomainDivision(15, 1.15),
                                      Shear = DomainDivision(15, 1.1), Airfoil_Top = DomainDivision(40, 1.0),
                                      Airfoil_Bottom = DomainDivision(30, 1.0), Edge = DomainDivision(5, 1.0))
const DIST_BL_HYBRID = BoundaryLayer(H_levels = 0.02, N_levels = 10, G = 1.15)
const DIST_SIZES = HybridSizes(farfield = 1.0, wake = 0.1, wake_width = 0.2)

"""
    check_distributed(msh, groups)

Read the 2D mesh `msh` on $NPARTS parts and check that the cells are shared out once each, that every group of
`groups` is a tag on every part, and that its faces on the parts add up to the serial ones: each boundary face is
counted on the part that owns the cell next to it. Every group lies on at least one part.
"""
function check_distributed(msh, groups)
    serial = GmshDiscreteModel(msh)
    D = num_cell_dims(serial)
    serial_faces(tag) = count(get_face_mask(get_face_labeling(serial), [tag], D - 1))
    with_debug() do distribute
        ranks = distribute(LinearIndices((NPARTS,)))
        model = GmshDiscreteModel(ranks, msh)
        gids = get_cell_gids(model)
        @test sum(collect(map(own_length, partition(gids)))) == num_cells(serial)
        for tag in groups
            faces = map(local_views(model), partition(gids)) do lmodel, indices
                labels = get_face_labeling(lmodel)
                tag in labels.tag_to_name || return -1
                mask = get_face_mask(labels, [tag], D - 1)
                face_to_cells = get_faces(get_grid_topology(lmodel), D - 1, D)
                owner = local_to_owner(indices)
                count(f -> mask[f] && owner[face_to_cells[f][1]] == part_id(indices), eachindex(mask))
            end
            n = collect(faces)
            @test all(>=(0), n)                       # a tag on every part
            @test sum(n) == serial_faces(tag) > 0     # the faces of the parts are the serial ones
            @test count(>(0), n) >= 1
        end
    end
end

mktempdir() do dir
    sides(sharp) = sharp ? ["airfoil_top", "airfoil_bottom"] : ["airfoil_top", "airfoil_bottom", "airfoil_base"]
    far = ["airfoil", "inlet", "outlet", "limits"]
    @testset "structured, on $NPARTS parts" begin
        geo = create_geofile(copy_airfoil("sd7003s", dir), DIST_DIVS, DomainInfo(dimension = 2, elements = :quad),
                             BoundaryLayer(H_levels = 0.3, N_levels = 10, G = 1.1))
        check_distributed(create_msh(geo), [far; sides(true)])
    end
    @testset "hybrid, band, blunt, on $NPARTS parts" begin
        geo = create_geofile(copy_airfoil("NACA6422", dir), DIST_DIVS,
                             DomainInfo(dimension = 2, elements = :quad, hybrid = true, bl_mesh = :structured), DIST_BL_HYBRID, DIST_SIZES)
        check_distributed(create_msh(geo), [far; sides(false)])
    end
    @testset "hybrid, field, on $NPARTS parts" begin
        geo = create_geofile(copy_airfoil("sd7003s", dir), DIST_DIVS, DomainInfo(dimension = 2, elements = :tri, hybrid = true),
                             DIST_BL_HYBRID, DIST_SIZES)
        check_distributed(create_msh(geo), [far; sides(true)])
    end
end
