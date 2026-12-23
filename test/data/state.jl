using GeometricBase
using Test

using GeometricBase: StateWithError, TimeVariable, VectorfieldVariable
using GeometricBase: periodic, value, statekeys, solutionkeys, vectorfieldkeys
using GeometricBase: _strip_symbol, _strip_bar, _strip_dot, _add_symbol, _add_bar, _add_dot
using GeometricBase: _state, _vectorfield

using Random

include("../helpers/allocations.jl")

Random.seed!(1234)

@testset "$(rpad("State Helper Functions",80))" begin
    x = rand(3)

    @test _strip_symbol(:q̄, Char(0x0304)) == :q
    @test _strip_symbol(:q̇, Char(0x0307)) == :q

    @test _strip_bar(:q̄) == :q
    @test _strip_dot(:q̇) == :q
    @test _add_bar(_strip_bar(_add_bar(:q̄))) == _add_bar(:q̄)
    @test _strip_bar(:q) == :q

    @test _add_symbol(:q, Char(0x0304)) == :q̄
    @test _add_symbol(:q, Char(0x0307)) == :q̇

    @test _add_bar(:q) == :q̄
    @test _add_dot(:q) == :q̇

    @test _state(TimeVariable(1.0)) == TimeVariable(0.0)
    @test _state(StateVariable(x)) == StateWithError(StateVariable(zero(x)))

    # @test ismissing(_vectorfield(1))
    @test ismissing(_vectorfield(TimeVariable(1.0)))
    @test ismissing(_vectorfield(AlgebraicVariable(x)))
    @test ismissing(_vectorfield(VectorfieldVariable(StateVariable(x))))

    @test _vectorfield(StateVariable(x)) == VectorfieldVariable(zero(x))
    @test _vectorfield(StateWithError(StateVariable(x))) == VectorfieldVariable(zero(x))
end

@testset "$(rpad("State Constructor and Access Functions",80))" begin
    initialtime = 1.0

    data = (
        q = StateVariable(rand(3)),
        p = StateVariable(rand(3)),
        λ = AlgebraicVariable(rand(2))
    )

    st = State(initialtime, data; initialize = false)

    @test state(st) == st.state
    @test solution(st) == st.solution
    @test vectorfield(st) == st.vectorfield

    @test eachindex(st) == 1:length(st)
    @test firstindex(st) == 1
    @test lastindex(st) == length(st)
    @test nextind(st, 1) == 2
    @test prevind(st, 2) == 1

    @test keys(st) == keys(state(st))
    @test statekeys(st) == Val.(keys(state(st)))
    @test solutionkeys(st) == Val.(keys(solution(st)))
    @test vectorfieldkeys(st) == Val.(keys(vectorfield(st)))

    @test iterate(st) == (st[1], 2)
    @test iterate(st, 1) == (st[1], 2)
    @test iterate(st, 8) === nothing

    @test !isnan(st)

    @inferred state(st)
    @inferred solution(st)
    @inferred vectorfield(st)

    @inferred eachindex(st)
    # @inferred iterate(st)
    @inferred keys(st)

    test_symbol(state, s) = state[s]

    @inferred test_symbol(st, Val(:q))
    @inferred test_symbol(st, Val(:p))

    @test st.q ≠ data.q
    @test st.p ≠ data.p
    @test st.λ ≠ data.λ

    @test st.t == zero(initialtime)
    @test st.q == zero(data.q)
    @test st.p == zero(data.p)
    @test st.λ == zero(data.λ)

    st = State(initialtime, data; initialize = true)

    @test st.t == initialtime
    @test st.q == data.q
    @test st.p == data.p
    @test st.λ == data.λ

    @test hasproperty(st, :t)
    @test hasproperty(st, :q)
    @test hasproperty(st, :p)
    @test hasproperty(st, :λ)
    @test hasproperty(st, :q̇)
    @test hasproperty(st, :ṗ)

    @test haskey(st, :q)
    @test haskey(st, :p)
    @test haskey(st, :λ)
    @test haskey(st, :q̇)
    @test haskey(st, :ṗ)

    @test :q ∈ keys(st)
    @test :p ∈ keys(st)
    @test :λ ∈ keys(st)
    @test :q̇ ∈ keys(st)
    @test :ṗ ∈ keys(st)

    @test Val(:q) ∈ statekeys(st)
    @test Val(:p) ∈ statekeys(st)
    @test Val(:λ) ∈ statekeys(st)
    @test Val(:q̇) ∈ statekeys(st)
    @test Val(:ṗ) ∈ statekeys(st)

    @test Val(:t) ∉ solutionkeys(st)
    @test Val(:q) ∈ solutionkeys(st)
    @test Val(:p) ∈ solutionkeys(st)
    @test Val(:λ) ∈ solutionkeys(st)

    @test :t ∉ keys(solution(st))
    @test :q ∈ keys(solution(st))
    @test :p ∈ keys(solution(st))
    @test :λ ∈ keys(solution(st))

    @test :t ∉ keys(vectorfield(st))
    @test :q ∈ keys(vectorfield(st))
    @test :p ∈ keys(vectorfield(st))
    @test :λ ∉ keys(vectorfield(st))

    @test Val(:t) ∉ vectorfieldkeys(st)
    @test Val(:q) ∈ vectorfieldkeys(st)
    @test Val(:p) ∈ vectorfieldkeys(st)
    @test Val(:λ) ∉ vectorfieldkeys(st)

    @test !isnan(st)

    cst = copy(st)

    @test cst.t == st.t
    @test cst.q == st.q
    @test cst.p == st.p
    @test cst.λ == st.λ

    @test keys(cst) == keys(st)
    @test statekeys(cst) == statekeys(st)
    @test solutionkeys(cst) == solutionkeys(st)
    @test vectorfieldkeys(cst) == vectorfieldkeys(st)

    @test state(cst) == state(st)
    @test solution(cst) == solution(st)
    @test vectorfield(cst) == vectorfield(st)

    data = (
        q = StateVariable([1.0, NaN, 2.0]),
        p = StateVariable(rand(3)),
        λ = AlgebraicVariable(rand(2))
    )

    st = State(initialtime, data; initialize = true)

    @test isnan(st)
end

# Function barriers for the allocation tests below. `DYNAMIC` hides the type of the state, so
# that `dynamic_settime!` calls `setproperty!` through dynamic dispatch, without a constant key.
# The times are boxed already, so the call itself boxes nothing.
const DYNAMIC = Ref{Any}()
const TIMES = Any[1.5, 2.5, 3.5]
dynamic_settime!(i) = (DYNAMIC[].t = TIMES[i]; nothing)
dynamic_setq!(q) = (DYNAMIC[].q = q; nothing)

function length_of_variables(st, ks)
    n = 0
    for k in ks
        n += length(parent(st[k]))
    end
    return n
end

zero_state(st) = zero(st)

function zero_variables(st)
    (zero(timevariable(st)), map(_state, solution(st)), map(zero, vectorfield(st)))
end

@testset "$(rpad("State Allocations",80))" begin
    data = (t = TimeVariable(0.0), q = StateVariable(rand(3)), p = StateVariable(rand(3)),
        λ = AlgebraicVariable(rand(2)))
    st = State(0.0, data)
    q = rand(3)

    DYNAMIC[] = st
    @test min_allocated(collect, q) > 0
    @test min_allocated(dynamic_settime!, 2) == 0
    @test min_allocated(dynamic_setq!, q) == 0
    @test value(st.t) == 2.5
    @test parent(st.q) == q

    # a `Symbol` known only at runtime: every variable is of one type, so nothing is boxed
    alg = State(0.0, (λ = AlgebraicVariable(rand(2)), μ = AlgebraicVariable(rand(4))))
    ks = (:λ, :μ)
    @test length_of_variables(alg, ks) == 6
    @test min_allocated(length_of_variables, alg, ks) == 0

    # without a variable `t`, `st.t = x` sets the time of the state
    DYNAMIC[] = alg
    @test min_allocated(dynamic_settime!, 3) == 0
    @test time(alg) == 3.5

    # `zero` allocates its variables and the `State`, and nothing else
    zst = zero_state(st)
    @test keys(zst) == keys(st)
    @test value(zst.t) == 0
    @test all(k -> all(iszero, parent(zst[k])), keys(zst))
    @test min_allocated(zero_state, st) - min_allocated(zero_variables, st) ≤ 64

    # the initial conditions, of several types, are copied without boxing one of them
    @test min_allocated(copy!, st, data) == 0
    @test min_allocated(copy!, st, (λ = data.λ,)) == 0
    copy!(st, (λ = AlgebraicVariable([1.0, 2.0]), q = StateVariable([3.0, 4.0, 5.0])))
    @test (parent(st.λ), parent(st.q)) == ([1.0, 2.0], [3.0, 4.0, 5.0])
    @test_throws r"^AssertionError: keys\(sol\) ⊆ keys\(st\)" copy!(st, (x = data.q,))

    hst = HistoryState(st)
    @test keys(zero(hst)) == keys(hst)
    @inferred zero(st)
    @inferred zero(hst)

    # a solution key equal to a dotted vector-field key merges with it
    mst = State(0.0, (q = StateVariable(rand(3)), q̇ = VectorfieldVariable(rand(3))))
    @test keys(mst) == (:q, :q̇)
    @test keys(zero(mst)) == keys(mst)
    @test keys(copy(mst)) == keys(mst)
    @test parent(copy(mst).q) == parent(mst.q)

    # a history state of a key that carries its own bar
    hb = HistoryState(State(0.0, (q̄ = StateVariable(rand(3)),)))
    @test keys(zero(hb)) == keys(hb)
    @test keys(copy(hb)) == keys(hb)
    @inferred zero(hb)

    # a state built with its keys reordered: each key gets the zero of its own variable
    a = State(0.0, (q = StateVariable(rand(3)),))
    r = State(timevariable(a), (q̇ = a.q̇, q = a.q), solution(a), vectorfield(a))
    zr = zero(r)
    @test zr.q isa typeof(r.q)
    @test zr.q̇ isa typeof(r.q̇)
    @test state(zr).q === solution(zr).q
    @test all(iszero, parent(zr.q))
end

@testset "$(rpad("State Constructor Inference",80))" begin
    q = StateVariable(rand(3))
    λ = AlgebraicVariable(rand(2))
    # empty, with and without variables that have no vector field, only such variables, an extra
    # bar, and a key equal to the dotted key of another variable
    for (ics, ks) in (
        (NamedTuple(), ()),
        ((q = q,), (:q, :q̇)),
        ((t = TimeVariable(1.0), q = q, λ = λ, p = q), (:t, :q, :λ, :p, :q̇, :ṗ)),
        ((λ = λ,), (:λ,)),
        ((q̄ = q,), (:q̄, _add_dot(:q̄))),
        ((q = q, q̇ = VectorfieldVariable(rand(3))), (:q, :q̇)))
        st = @inferred State(0.5, ics)
        @test keys(st) == ks
        @test time(st) == 0.5
        @test all(k -> parent(st[k]) == parent(ics[k]), keys(ics))
        @inferred State(TimeVariable(0.5), ics)
        @inferred State(st)

        st0 = @inferred State(0.5, ics; initialize = false)
        @test keys(st0) == ks
        @test time(st0) == 0.0
        @test all(k -> all(iszero, parent(st0[k])), ks)

        hst = @inferred HistoryState(st)
        @test min_allocated(HistoryState, st) == 0
        @test keys(hst) == map(_add_bar, ks)
        @test keys(solution(hst)) == map(_add_bar, keys(solution(st)))
        @test keys(vectorfield(hst)) == map(_add_bar, keys(vectorfield(st)))
        @test all(k -> hst[_add_bar(k)] === st[k], ks)
        @test timevariable(hst) === timevariable(st)
    end
end

@testset "$(rpad("State of an Empty or Scalar State Variable",80))" begin
    # A vector field mirrors the shape of its state variable, so a state variable with a zero
    # extent keeps its field. `all(ismissing, x)` is true of every empty array, and dropping the
    # `q̇` of a `6 × 0` state leaves it without a vector field.
    for q in (zeros(6, 0), zeros(0), zeros(3, 0, 2), fill(1.0))
        st = State(0.0, (q = StateVariable(q),))
        @test :q̇ ∈ keys(st)
        @test size(st.q̇) == size(st.q)
    end

    # a field is still dropped where `_vectorfield` returns `missing`
    st = State(0.0, (t = TimeVariable(1.0), q = StateVariable(zeros(6, 0)),
        λ = AlgebraicVariable(zeros(0))))
    @test :q̇ ∈ keys(st)
    @test :q ∈ keys(vectorfield(st))
    @test length(vectorfield(st)) == 1
end

@testset "min_allocated" begin
    mutable struct _AllocProbe{N}
        calls::Int
        spike_calls::NTuple{N, Int}
    end
    function (p::_AllocProbe)(sink; extra::Bool = false)
        p.calls += 1
        if p.calls in p.spike_calls || extra
            sink[] = Vector{Float64}(undef, 16)
        end
        return nothing
    end

    sink = Ref(Float64[])
    @test min_allocated(collect, 1:16) > 0
    @test min_allocated(3, collect, 1:16) > 0

    rejected = _AllocProbe(0, (1,))
    @test_throws r"^ArgumentError: min_allocated requires n >= 1" min_allocated(
        0, rejected, sink)
    @test_throws r"^ArgumentError: min_allocated requires n >= 1" min_allocated(
        -1, rejected, sink)
    @test rejected.calls == 0

    warmup = _AllocProbe(0, (1,))
    @test min_allocated(1, warmup, sink) == 0
    @test warmup.calls == 2

    spiked = _AllocProbe(0, (1, 2, 6))
    @test min_allocated(spiked, sink) == 0
    @test spiked.calls == 6

    kwprobe = _AllocProbe(0, ())
    @test min_allocated(3, kwprobe, sink; extra = true) > 0
    @test kwprobe.calls == 4
end
