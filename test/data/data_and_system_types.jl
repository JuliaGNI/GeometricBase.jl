using GeometricBase
using Test

import GeometricBase: AbstractSystem, AbstractDataType, GeometricData

@test typeof(LagrangianSystem()) <: AbstractSystem
@test typeof(LagrangianSystem()) <: DynamicalSystem
@test typeof(HamiltonianSystem()) <: AbstractSystem
@test typeof(HamiltonianSystem()) <: DynamicalSystem

@test typeof(RegularLagrangianSystem()) <: LagrangianSystem
@test typeof(DegenerateLagrangianSystem()) <: LagrangianSystem

@test typeof(CanonicalHamiltonianSystem()) <: HamiltonianSystem
@test typeof(NoncanonicalHamiltonianSystem()) <: HamiltonianSystem
@test typeof(PoissonSystem()) <: HamiltonianSystem

@test typeof(ObservableData()) <: AbstractDataType
@test typeof(StateData()) <: AbstractDataType
@test typeof(VectorFieldData()) <: AbstractDataType
@test typeof(TangentVectorData()) <: AbstractDataType

@test isempty(state_symbols(ObservableData(), LagrangianSystem()))
@test isempty(state_symbols(ObservableData(), HamiltonianSystem()))

@test state_symbols(StateData(), LagrangianSystem()) == (:q, :q̇)
@test state_symbols(VectorFieldData(), LagrangianSystem()) == (:q̇, :q̈)
@test state_symbols(TangentVectorData(), LagrangianSystem()) == (:q, :q̇, :q̈)

@test state_symbols(StateData(), DegenerateLagrangianSystem()) == (:q,)
@test state_symbols(VectorFieldData(), DegenerateLagrangianSystem()) == (:q̇,)
@test state_symbols(TangentVectorData(), DegenerateLagrangianSystem()) == (:q, :q̇)

@test state_symbols(StateData(), HamiltonianSystem()) == (:q, :p)
@test state_symbols(VectorFieldData(), HamiltonianSystem()) == (:q̇, :ṗ)
@test state_symbols(TangentVectorData(), HamiltonianSystem()) == (:q, :p, :q̇, :ṗ)

@test state_symbols(StateData(), NoncanonicalHamiltonianSystem()) == (:z,)
@test state_symbols(VectorFieldData(), NoncanonicalHamiltonianSystem()) == (:ż,)
@test state_symbols(TangentVectorData(), NoncanonicalHamiltonianSystem()) == (:z, :ż)

@test state_symbols(StateData(), PoissonSystem()) == (:z,)
@test state_symbols(VectorFieldData(), PoissonSystem()) == (:ż,)
@test state_symbols(TangentVectorData(), PoissonSystem()) == (:z, :ż)

@testset "$(rpad("GeometricData",80))" begin
    nt = (q = [1.0, 2.0], p = [3.0, 4.0])
    d = GeometricData{StateData, CanonicalHamiltonianSystem, typeof(nt)}(nt)

    @test d isa GeometricData{StateData, CanonicalHamiltonianSystem, typeof(nt)}
    @test hasproperty(d, :q)
    @test hasproperty(d, :p)
    @test hasproperty(d, :data)
    @test !hasproperty(d, :missing_key)

    @test d.q === nt.q
    @test d.p === nt.p
    @test d.data === nt
    @test_throws r"^FieldError: type (?:GeometricBase\.)?GeometricData has no field `?missing_key`?" d.missing_key

    # A key in `data` named `:data` shadows the struct field.
    nt_shadow = (data = [5.0, 6.0],)
    d_shadow = GeometricData{StateData, RegularLagrangianSystem, typeof(nt_shadow)}(
        nt_shadow)
    @test hasproperty(d_shadow, :data)
    @test d_shadow.data === nt_shadow.data
    @test getfield(d_shadow, :data) === nt_shadow
end
