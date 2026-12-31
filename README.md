# GeometricBase

[![Stable Docs](https://img.shields.io/badge/docs-stable-blue.svg)](https://JuliaGNI.github.io/GeometricBase.jl/stable)
[![Latest Docs](https://img.shields.io/badge/docs-latest-blue.svg)](https://JuliaGNI.github.io/GeometricBase.jl/latest)
[![License](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE.md)
[![Build Status](https://github.com/JuliaGNI/GeometricBase.jl/actions/workflows/CI.yml/badge.svg)](https://github.com/JuliaGNI/GeometricBase.jl/actions/workflows/CI.yml)
[![Coverage](https://codecov.io/gh/JuliaGNI/GeometricBase.jl/branch/main/graph/badge.svg)](https://codecov.io/gh/JuliaGNI/GeometricBase.jl)

`GeometricBase.jl` is the lightweight base interface package for the
[JuliaGNI](https://github.com/JuliaGNI) geometric numerical integration ecosystem. It provides the
shared abstract type hierarchy, generic function interface, contract checks, typed state and
dynamical-system containers, sentinel types, and core utility submodules (`Config` and `Utils`).
Its only hard dependency is the `Unicode` standard library, with an optional `HDF5` package
extension for file-path serialization.

## Installation

`GeometricBase.jl` requires Julia 1.12 or newer. Install it from the Julia REPL:

```julia
using Pkg
Pkg.add("GeometricBase")
```

To enable file-path dispatch for `GeometricBase.h5save` and `GeometricBase.h5load`, install and
load `HDF5` (`0.17`), which activates the `GeometricBaseHDF5Ext` package extension.

## Core Abstractions and Utilities

### Abstract Types and Contract Checks

`GeometricBase` defines the abstract types shared across downstream JuliaGNI packages together with
their predicates and core entry points:

- `AbstractProblem` (`isAbstractProblem`)
- `AbstractMethod` (`isAbstractMethod`)
- `AbstractIntegrator` (`isAbstractIntegrator`, `integrate`, `integrate!`)
- `AbstractSolution` (`isAbstractSolution`)
- `AbstractSolver` (`isAbstractSolver`), `SolverMethod` (`isSolverMethod`), `NoSolver`
- `AbstractSolverState` (`isAbstractSolverState`, `SolverState`)
- `AbstractStochasticProcess`

`GeometricBase.interface_violations(method; include_missing = false)` inspects the ten-property
`AbstractMethod` contract (`isexplicit`, `isimplicit`, `issymmetric`, `issymplectic`,
`isenergypreserving`, `isstifflyaccurate`, `order`, `name`, `description`, and `reference`),
returning a `Vector` of `(; f, kind, detail)` named tuples. By default (`include_missing = false`),
it reports only `:shadowed`, `:throws`, and `:type` violations, so an `AbstractMethod` with
unimplemented properties can return an empty vector even though `isAbstractMethod(method)` is
`false`; pass `include_missing = true` to also check for `:missing` properties.

### Shared Generic API and Sentinel Types

`GeometricBase` exports the type accessors `datatype`, `timetype`, `arrtype`, and `equtype`, and
declares public generic functions extended by downstream packages:

- **Evaluation and stepping**: `evaluate`, `evaluate!`, `solutionstep!`, `update!`
- **Time and discretisation**: `timespan`, `timestep`, `timesteps`, `initialtime`, `finaltime`,
  `ntime`, `nsave`, `nstore`, `nsteps`, `nsamples`, `nconstraints`, `nnodes`, `noisedims`,
  `eachsample`, `eachtimestep`
- **Equations, methods, and quadrature**: `equation`, `equations`, `functions`, `solutions`,
  `initialstate`, `initialguess`, `invariants`, `parameters`, `periodicity`, `noise`, `order`,
  `degree`, `coefficients`, `tableau`, `basis`, `nbasis`, `nodes`, `weights`, `name`,
  `description`, `reference`, `variables`
- **HDF5 serialization**: `h5save`, `h5load`

For optional equation and problem metadata, `GeometricBase` exports the sentinel structs
`NullInvariants`, `NullParameters`, and `NullPeriodicity`, the `AbstractData` union, and the
`Optional*` union aliases (`OptionalAbstractArray`, `OptionalArray`, `OptionalCallable`,
`OptionalFunction`, `OptionalNamedTuple`, `OptionalTuple`, `OptionalInvariants`,
`OptionalParameters`, and `OptionalPeriodicity`).

### Dynamical Systems and State Containers

`GeometricBase` provides system and data-category tags, typed variable wrappers, and composite
state containers:

- **System hierarchy**: `DynamicalSystem`, `LagrangianSystem` (`RegularLagrangianSystem`,
  `DegenerateLagrangianSystem`), and `HamiltonianSystem` (`CanonicalHamiltonianSystem`,
  `NoncanonicalHamiltonianSystem`, `PoissonSystem`)
- **Data categories**: `ObservableData`, `StateData`, `VectorFieldData`, and `TangentVectorData`,
  with `state_symbols(data_type, system)` and the `GeometricBase.GeometricData` wrapper
- **Typed variable wrappers**: `TimeVariable`, `StateVariable`, `VectorfieldVariable`,
  `AlgebraicVariable`, `Increment`, `StateWithError`, `StateVariableWithError`, and `StateVector`
- **State containers**: `State` (bundling time, solution variables with compensated-summation
  error storage, and vector fields) and `HistoryState` (bar-decorated state keys)

```julia
using GeometricBase

# Query state variable symbols for a canonical Hamiltonian system
state_symbols(StateData(), CanonicalHamiltonianSystem())  # (:q, :p)

# Construct a single-step state and its bar-decorated history state
st = State(0.0, (q = StateVariable([1.0, 0.0]), p = StateVariable([0.0, 1.0])))
hst = HistoryState(st)
```

### Utility Submodules

Two submodules provide shared helpers for JuliaGNI packages:

- `GeometricBase.Config`: global configuration dictionary helpers (`add_config`, `get_config`,
  `set_config`, `get_config_dictionary`)
- `GeometricBase.Utils`: convenience macros (`@define`, `@big`), compensated summation
  (`compensated_summation`, `compensated_summation!`), and norms (`L2norm`, `l2norm`, `maxnorm`)

### Optional HDF5 Serialization

`GeometricBase.h5save` and `GeometricBase.h5load` establish a single HDF5 persistence interface
across JuliaGNI packages. Downstream packages implement methods taking an `HDF5.H5DataStore`; when
`HDF5` is loaded, `GeometricBaseHDF5Ext` provides the file-path methods
`h5save(fpath::AbstractString, x, args...; mode = "w", kwargs...)` and
`h5load(T::Type, fpath::AbstractString, args...; kwargs...)`.

## Documentation

API reference documentation is hosted at the
[stable documentation](https://JuliaGNI.github.io/GeometricBase.jl/stable) and the
[latest documentation](https://JuliaGNI.github.io/GeometricBase.jl/latest).

## Contributing

Contributions are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md) for development setup and git
hooks.
