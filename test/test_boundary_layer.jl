# Boundary-layer sizing from the Reynolds number

using AirfoilGmsh: yt

@testset "formulas" begin
    @test yt(1e-3, 1.1, 10) ≈ sum(1e-3 * 1.1^k for k in 0:9)
    @test yt(1e-3, 1.0, 10) ≈ 1e-2
    @test bl_height(1e5, 1.0) ≈ 4.91 / sqrt(1e5)    # laminar
    @test bl_height(1e6, 2.0) ≈ 0.38 * 2 / 1e6^0.2  # turbulent
    @test first_cell_height(1e6) ≈ sqrt(74) * 1e6^(-13 / 14)
    @test first_cell_height(1e6, 2.0) ≈ 2first_cell_height(1e6)
end

@testset "boundary_layer_characteristics" begin
    for Re in (5e4, 2e5, 1e6, 5e6)
        H = 0.05
        H_levels, N, G, h0 = boundary_layer_characteristics(Re, H, first_cell_height(Re), 1.0)
        @test isapprox(H_levels, H; rtol = 0.01)
        @test 30 <= N <= 150 && N isa Integer
        @test 1.1 <= G <= 1.2
        @test h0 <= first_cell_height(Re)
        @test yt(h0, G, 25) < bl_height(Re, 1.0)   # at least 25 cells in the boundary layer
        @test H_levels ≈ yt(h0, G, N)
    end
    @test_throws ArgumentError boundary_layer_characteristics(1e6, -0.05, 1e-5, 1.0)
end

@testset "BoundaryLayer(Re, H)" begin
    bl = BoundaryLayer(2e5, 0.05)
    @test bl.Reynolds == 200_000
    @test isapprox(bl.H_levels, 0.05; rtol = 0.01)
    # N_levels nodes, N_levels - 1 cells: the first height of the mesh is h0
    @test bl.H_levels * (bl.G - 1) / (bl.G^(bl.N_levels - 1) - 1) ≈ bl.h0
    bl2 = BoundaryLayer(2e5, 0.05; h0 = 2e-5)
    @test bl2.h0 <= 2e-5
    bl3 = BoundaryLayer(0.02, 29, 1.12)
    @test (bl3.H_levels, bl3.N_levels, bl3.G) == (0.02, 29, 1.12)
end
