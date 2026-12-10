using AirfoilGmsh
using Test

const DATA = joinpath(@__DIR__, "..", "data")

"Copy the airfoil `name` from data/ into `dir` (the .geo is written next to the CSV) and return its path."
copy_airfoil(name, dir) = cp(joinpath(DATA, "$name.csv"), joinpath(dir, "$name.csv"); force = true)

@testset "AirfoilGmsh.jl" begin
    @testset "Options" include("test_options.jl")
    @testset "Airfoil files" include("test_airfoil_io.jl")
    @testset "Airfoil features" include("test_airfoil.jl")
    @testset "CST" include("test_cst.jl")
    @testset "Boundary-layer sizing" include("test_boundary_layer.jl")
    @testset ".geo writer" include("test_geowriter.jl")
    @testset "Option checks" include("test_checks.jl")
    @testset "Meshes" include("test_meshes.jl")
    @testset "Export" include("test_export.jl")
end
