# The option structs: defaults, keyword constructors, element shapes, printing

@testset "defaults" begin
    info = DomainInfo()
    @test info.AoA == 0 && info.chord == 1 && info.C == 6 && info.L == 6
    @test info.dimension == 3 && info.elements isa QUAD && !info.hybrid
    @test info.inlet_shape == :curved && info.inlet_corner === nothing
    @test info.bl_mesh == :field && info.upstream_mesh == :unstructured
    # C and L default to 6 chords
    @test DomainInfo(chord = 2.0).C == 12 && DomainInfo(chord = 2.0).L == 12

    divs = DomainMeshDivisions()
    @test divs.Airfoil_Top.numdiv == 200 && divs.Vertical.progression == 1.1
    @test DomainMeshDivisions(Nz = DomainDivision(4, 1.0)).Nz.numdiv == 4

    bl = BoundaryLayer()
    @test bl.H_levels == 0.35 && bl.N_levels == 80 && bl.G == 1.12
    s = HybridSizes()
    @test s.farfield == 0.5 && s.upstream_length == 0 && s.curv_turn_deg == 5
end

@testset "element shapes" begin
    @test DomainInfo(elements = TRI()).elements isa TRI
    for (sym, T) in ((:quad, QUAD), (:tri, TRI), (:hex, HEX), (:tetra, TETRA))
        @test DomainInfo(elements = sym).elements isa T
        @test T() isa ElementShape
    end
    @test_throws ArgumentError DomainInfo(elements = :prism)
    info = DomainInfo()
    info.elements = :tri   # mutable, converted on assignment too
    @test info.elements isa TRI
end

@testset "copies with changes" begin
    info = DomainInfo(dimension = 2, AoA = 4.0)
    info8 = DomainInfo(info; AoA = 8.0, elements = :tri)
    @test info8.AoA == 8 && info8.dimension == 2 && info8.elements isa TRI && info.AoA == 4
    @test HybridSizes(HybridSizes(wake = 0.02); upstream_length = 3.0).wake == 0.02
    @test BoundaryLayer(BoundaryLayer(); G = 1.2).H_levels == 0.35
    @test DomainMeshDivisions(DomainMeshDivisions(); Nz = DomainDivision(4, 1.0)).Nz.numdiv == 4
end

@testset "printing" begin
    @test startswith(sprint(show, DomainInfo()), "DomainInfo(AoA = 0.0, chord = 1.0")
    @test occursin("H_levels = 0.35", sprint(show, BoundaryLayer()))
    @test occursin("Nz = DomainDivision(16, 1.0)", sprint(show, DomainMeshDivisions()))
    @test occursin("strip_length = 0.5", sprint(show, HybridSizes()))
end
