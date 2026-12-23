using Unicode: normalize

export HistoryState, State
export solution, state, timevariable, vectorfield

# The `_state` function returns an appropriate empty state for a given state variable.
# _state(x::Number) = ScalarVariable(x)
_state(x::TimeVariable) = zero(x)
_state(x::StateVariable) = StateWithError(zero(x))
_state(x::VectorfieldVariable) = zero(x)
_state(x::AlgebraicVariable) = zero(x)
_state(x::StateWithError) = zero(x)

# The `_vectorfield` function returns an appropriate empty vectorfield for a given state variable.
# _vectorfield(x::Number) = missing
_vectorfield(x::TimeVariable) = missing
_vectorfield(x::StateVariable) = VectorfieldVariable(x)
_vectorfield(x::VectorfieldVariable) = missing
_vectorfield(x::AlgebraicVariable) = missing
_vectorfield(x::StateWithError) = _vectorfield(state(x))

# Adds a dot or bar to a symbol, indicating a time derivative or vector field, or a previous solution.
_add_symbol(s::Symbol, c::Char) = Symbol(normalize("$(s)$(c)"))
_add_bar(s::Symbol) = _add_symbol(s, Char(0x0304))
_add_dot(s::Symbol) = _add_symbol(s, Char(0x0307))

# Removes the last dot or bar from a symbol.
function _strip_symbol(s::Symbol, c::Char)
    d = normalize(String(s); decompose = true)
    Symbol(endswith(d, c) ? chop(d) : d)
end
_strip_bar(s::Symbol) = _strip_symbol(s, Char(0x0304))
_strip_dot(s::Symbol) = _strip_symbol(s, Char(0x0307))

# q̄ = Symbol(join([Char('q'), Char(0x0304)]))
# q̇ = Symbol(join([Char('q'), Char(0x0307)]))
# q = Symbol(strip(String(:q̄), Char(0x0304)))
# q = Symbol(strip(String(:q̇), Char(0x0307)))

"""
Holds the solution of a geometric equation at a single time step.

It stores all the information that is required to uniquely determine the state of a systen,
in particular all state variables and their corresponding vector fields.
"""
struct State{
    timeType <: TimeVariable,
    stateType <: NamedTuple,
    solutionType <: NamedTuple,
    vectorfieldType <: NamedTuple,
    stateKeys,
    solutionKeys,
    vectorfieldKeys
}
    time::timeType
    state::stateType
    solution::solutionType
    vectorfield::vectorfieldType

    function State(time, state, solution, vectorfield)
        stateKeys = Val.(keys(state))
        solutionKeys = Val.(keys(solution))
        vectorfieldKeys = Val.(keys(vectorfield))

        new{typeof(time), typeof(state), typeof(solution),
            typeof(vectorfield), stateKeys, solutionKeys, vectorfieldKeys}(
            time, state, solution, vectorfield)
    end
end

# The keys of a `State` follow from the type of its initial conditions. Both functions compute them
# when the method is generated, so that the type of the `State` is inferred.
@generated function _drop_missing(nt::NamedTuple)
    ks = filter(k -> fieldtype(nt, k) !== Missing, fieldnames(nt))
    return :(NamedTuple{$ks}(nt))
end
@generated function _dot_keys(nt::NamedTuple)
    return :(NamedTuple{$(map(_add_dot, fieldnames(nt)))}(values(nt)))
end

function State(initialtime::Real, ics::NamedTuple; initialize = true)
    # create time variable
    time = TimeVariable(zero(initialtime))

    # create solution tuple for all variables in ics
    solution = map(x -> _state(x), ics)

    # create vectorfield vector for all state variables in ics
    vectorfield = map(x -> _vectorfield(x), ics)

    # remove all fields that are missing, i.e., that correspond to a variable without vectorfield.
    # A field is dropped only where `_vectorfield` returns `missing`, which it does for a time,
    # algebraic or vector-field variable and nowhere else. A vector field mirrors the shape of its
    # state variable, so an empty state variable keeps its field: `all(ismissing, x)` is true of
    # every empty array, which would drop the vector field of a `6 × 0` state.
    vectorfield_filtered = _drop_missing(vectorfield)

    # create vector field symbols with dotted solution symbols
    vectorfield_dots = _dot_keys(vectorfield_filtered)

    # create state by merging solution fields with filtered vector fields
    state_fields = merge(solution, vectorfield_dots)

    # create state
    state = State(time, state_fields, solution, vectorfield_filtered)

    # copy initial conditions to state if initialize == true
    initialize && copy!(time, initialtime)
    initialize && copy!(state, ics)

    return state
end

function State(initialtime::TimeVariable, ics::NamedTuple; kwargs...)
    State(value(initialtime), ics; kwargs...)
end
State(st::State; kwargs...) = State(time(st), solution(st); kwargs...)
State(st::StateWithError; kwargs...) = State(state(st); kwargs...)

"""
    keys(st::State)

Return the keys of all the state variables in the `State`.
"""
Base.keys(st::State) = keys(state(st))

function statekeys(::State{TT, stT, solT, vecT, stKeys, solKeys,
        vecKeys}) where {TT, stT, solT, vecT, stKeys, solKeys, vecKeys}
    stKeys
end
function solutionkeys(::State{TT, stT, solT, vecT, stKeys, solKeys,
        vecKeys}) where {TT, stT, solT, vecT, stKeys, solKeys, vecKeys}
    solKeys
end
function vectorfieldkeys(::State{TT, stT, solT, vecT, stKeys, solKeys,
        vecKeys}) where {TT, stT, solT, vecT, stKeys, solKeys, vecKeys}
    vecKeys
end

"""
    haskey(st::State, ::Val{s})
    haskey(st::State, s::Symbol)

Checks if `s` is a valid state variable in the `State`.
"""
# Base.haskey(st::State, s::Val) = s ∈ keys(st)
# Base.haskey(st::State, s::Symbol) = haskey(st, Val(s))
Base.haskey(st::State, s::Symbol) = haskey(state(st), s)

function Base.hasproperty(st::State, s::Symbol)
    s === :t || haskey(st, s) || hasfield(State, s)
end

function Base.getproperty(st::State, s::Symbol)
    if haskey(getfield(st, :state), s)
        return getfield(st, :state)[s]
    elseif s === :t
        return value(getfield(st, :time))
    else
        return getfield(st, s)
    end
end

# One branch per state key, so that a `Symbol` known only at runtime selects its variable without
# a dynamic `getfield`, which boxes the variable.
@generated function Base.setproperty!(st::State, s::Symbol, x)
    ex = :(s === :t ? copy!(getfield(st, :time), x) : setfield!(st, s, x))
    for k in reverse(fieldnames(fieldtype(st, :state)))
        ex = :(s === $(QuoteNode(k)) ?
               copy!(getfield(getfield(st, :state), $(QuoteNode(k))), x) : $ex)
    end
    return :($ex; return x)
end

timevariable(st::State) = st.time
Base.time(st::State) = value(timevariable(st))
state(st::State) = st.state
solution(st::State) = st.solution
vectorfield(st::State) = st.vectorfield
variables(st::State) = values(state(st))

"""
    getindex(st::State, args...)

Passes `getindex` on to the state in `State`.
"""
Base.getindex(st::State, ::Val{s}) where {s} = getindex(state(st), s)
# One branch per key, as in `setproperty!`.
@generated function Base.getindex(st::State, s::Symbol)
    ex = :(getindex(state(st), s))
    for k in reverse(fieldnames(fieldtype(st, :state)))
        ex = :(s === $(QuoteNode(k)) ? getindex(st, $(Val(k))) : $ex)
    end
    return ex
end
@generated function Base.getindex(st::State, i::Int)
    ks = fieldnames(fieldtype(st, :state))
    ex = :(throw(BoundsError(st, i)))
    for j in length(ks):-1:1
        ex = :(i === $j ? getindex(st, $(Val(ks[j]))) : $ex)
    end
    return ex
end

Base.nextind(st::State, args...) = nextind(keys(st), args...)
Base.prevind(st::State, args...) = prevind(keys(st), args...)
Base.eachindex(st::State) = eachindex(keys(st))
Base.firstindex(st::State) = firstindex(keys(st))
Base.lastindex(st::State) = lastindex(keys(st))

Base.length(st::State) = length(keys(st))
Base.iterate(st::State, i = 1) = i > length(st) ? nothing : (st[i], i + 1)
Base.isnan(st::State) = mapfoldl(isnan, |, variables(st))

"""
    copy!(st::State, sol::NamedTuple)

Copy the values from a `NamedTuple` `sol` to the `State` `st`.

The keys of `sol` must be a subset of the keys of the state.

# Arguments
- `st`: the state to copy into
- `sol`: the named tuple containing the values to copy
"""
function copy!(st::State, sol::NamedTuple)
    # @assert keys(sol) == keys(solution(st))
    # map((x, y) -> copy!(x, y), values(solution(st)), values(sol))
    # println("  keys(sol) = ", keys(sol))
    # println("  keys(st)  = ", keys(st))
    @assert keys(sol) ⊆ keys(st)
    map(k -> copy!(state(st)[k], sol[k]), keys(sol))
    return st
end

function copy!(st::State, t::Union{Real, TimeVariable}, sol::NamedTuple)
    copy!(st, sol)
    copy!(st.time, t)
    return st
end

"""
    copy!(dst::State, src::State)

Copy the values from one `State` `src` to another `State` `dst`.

The keys of `src` and `dst` must identical.

# Arguments
- `src`: the state to copy into
- `dst`: the state containing the solution values to copy
"""
function Base.copy!(dst::State, src::State)
    @assert keys(dst) == keys(src)
    copy!(dst.time, src.time)
    map((x, y) -> copy!(x, y), variables(dst), variables(src))
    return dst
end

function Base.copy(st::State)
    copy!(zero(st), st)
end

# Where the keys of the state are those of the solution followed by the dotted keys of the vector
# field, as `State` and `HistoryState` build them, `zero` keeps the keys of the state and builds no
# `Symbol` at runtime. Any other state goes through the constructor: one whose solution key equals
# a dotted vector-field key, which the constructor merges, or one built with its keys reordered.
# The check runs once per type, when the method is generated.
function _solution_then_vectorfield(stkeys::Tuple, solkeys::Tuple, veckeys::Tuple)
    length(stkeys) == length(solkeys) + length(veckeys) || return false
    stkeys[begin:length(solkeys)] == solkeys || return false
    for (i, k) in enumerate(veckeys)
        s = stkeys[length(solkeys) + i]
        s === _add_dot(k) || s === _add_bar(_add_dot(_strip_bar(k))) || return false
    end
    return true
end

@generated function _solution_then_vectorfield(st::State)
    _solution_then_vectorfield(fieldnames(fieldtype(st, :state)),
        fieldnames(fieldtype(st, :solution)), fieldnames(fieldtype(st, :vectorfield)))
end

function Base.zero(st::State)
    _solution_then_vectorfield(st) ||
        return State(time(st), solution(st); initialize = false)
    sol = map(_state, solution(st))
    vec = map(zero, vectorfield(st))
    fields = NamedTuple{keys(state(st))}((values(sol)..., values(vec)...))
    State(zero(timevariable(st)), fields, sol, vec)
end

"""
    HistoryState(st::State)

Constructs a state whose symbols are decorated by a bar to indicate a previous value of the state.
"""
function HistoryState(st::State)
    # convert state
    history_state = NamedTuple{_add_bar.(keys(state(st)))}(values(state(st)))

    # convert solution
    history_solution = NamedTuple{_add_bar.(keys(solution(st)))}(values(solution(st)))

    # convert vectorfield
    history_vectorfield = NamedTuple{_add_bar.(keys(vectorfield(st)))}(values(vectorfield(st)))

    # create history state
    State(timevariable(st), history_state, history_solution, history_vectorfield)
end
