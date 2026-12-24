# Release Notes

All notable changes to GeometricBase.jl.

This package is pre-1.0, so *every* minor release is potentially breaking in the sense of
[SemVer](https://semver.org) for `0.x` versions. The sections below name what actually
changed, so that a compat-only bump can be told apart from a rename or a change in results.

This file was started on 2026-08-31 and deliberately holds no entries for what preceded it. 64
versions were released before it, the most recent `v0.14.9`, and none of them are written up
here: the record of that history is `git log` and the tags. It is named as a gap rather than
reconstructed, because a changelog assembled after the fact loses exactly the reasoning that
makes it worth keeping.

## [0.15.8] — 2026-12-24

### Changed

- **The type of `State(t, ics)` and `State(st)` is inferred.** The constructor computed the dotted
  keys of the vector fields, and dropped the variables without a vector field, at runtime, so its
  return type had unknown keys and every caller that keeps the state in a local variable dispatched
  dynamically on it. Both steps now follow from the type of `ics`, when the method is generated.
  The states, their keys and their types are unchanged. With it, `initialstate(problem)` of
  GeometricEquations is inferred. For a state of one `StateVariable` with 4 components, a
  construction goes from 22 to 8 allocations and from 1008 to 352 bytes (Julia 1.13.5, against
  `8b7326d`).
- **The type of `HistoryState(st)` is inferred, and the call allocates nothing.** It computed the
  barred keys at runtime in the same way; for a state of one `StateVariable` it made 28 allocations,
  1120 bytes. The keys, the types and the shared variables of a history state are unchanged.
- **`copy!(st::State, sol::NamedTuple)` allocates nothing.** It looked up each variable by a key
  known only at runtime, which boxed the variables of a state with several types: 1504 bytes for a
  state of `t`, `q`, `p` and `λ`. `State(t, ics)` copies its initial conditions this way.
- **Test allocation checks take the minimum of five warm readings through `min_allocated`.**
  `test/helpers/allocations.jl` defines `min_allocated([n = 5,] f, args...; kw...)`, and
  `test/data/state.jl` routes every allocation assertion through it (removing all bare
  `@allocated` calls inside `@test`) with a positive control and unit tests for the helper. Tests
  only: no source file changes.
- `test/quality/explicit_imports.jl` now enables `no_implicit_imports`, checks
  `all_explicit_imports_are_public` and `all_qualified_accesses_are_public` with ignore lists for
  `Base.Callable`, `Unicode.normalize` (not public on Julia 1.12) and `Base.broadcasted`, and checks
  `GeometricBaseHDF5Ext`.

## [0.15.7] — 2026-12-17

### Added

- **`nbasis(b)`, the number of basis functions of a basis, is a generic function here**, declared
  `public` and not exported, beside `basis`, `degree`, `nnodes` and `nodes`. It has no methods of
  its own. CompactBasisFunctions and SimpleSplines each define their own `nbasis` today; extending
  this one gives a package that loads both a single function instead of two exported names that
  clash.

## [0.15.6] — 2026-12-11

### Changed

- **`State` access by a `Symbol` known only at runtime no longer dispatches on `Val(s)`.**
  `getindex(st::State, s::Symbol)` and `setproperty!(st::State, s, x)` branch on the keys of the
  state in generated code. A dynamic `st.t = x` allocates 0 bytes, where it allocated 384. A loop
  over the 6 keys of an IDAE-like state with `st[k]` allocates 224 bytes, where it allocated 2432;
  what remains is the box of the heterogeneous return value, which the caller sees.
  `GeometricSolution` of GeometricSolutions runs both once per stored time step when it builds a
  solution, so building a solution allocates less.
- **`zero(st::State)` takes its keys from the type** and builds no dotted `Symbol` from strings,
  where the keys of the state are those of the solution followed by the dotted keys of the vector
  field, as `State` and `HistoryState` build them. It allocates 416 bytes for a `(t, q)` state,
  where it allocated 1056, and 992 bytes for the IDAE-like state, where it allocated 2304; the
  rest are the arrays of the new variables. A state with another layout, such as one whose solution
  key equals a dotted vector-field key (K7), goes through the constructor as before.
- **`setproperty!(st::State, s, x)` returns `x`**, as `setfield!` does. It returned the variable
  that was copied into. The value of the expression `st.q = x` is `x` either way, so only a call
  of `setproperty!` itself sees the difference.

### Fixed

- **`zero` of a `HistoryState` has the keys of that state.** The key `q̇̄` was spelled `q̄̇`, so
  `keys(zero(hst)) != keys(hst)`. A `HistoryState` of a state with merged keys keeps the wrong key
  (K7).
- **`zero` and `copy` of a `HistoryState` of a key with its own bar keep its keys (K8).** The
  internal `_strip_bar` and `_strip_dot` remove one mark, not every trailing mark, so the history
  of `q̄` has the vector-field key `q̄̇̄` and `copy` no longer fails its key assertion.

## [0.15.5] — 2026-11-17

### Changed

- **`interface_violations` accepts a string from `order` on the type of a method.** A method
  type whose order depends on its number of stages answers a formula such as `"2s"` from
  `order(::Type)`, as 51 method types of GeometricIntegrators do. On the type, `order` may now
  answer an `Integer` that is not a `Bool`, an `AbstractString` or `missing`; on an instance, it
  may still answer only an `Integer` that is not a `Bool`, or `missing`, and a string there is a
  `:type` violation. The content of the string is not checked.

## [0.15.4] — 2026-11-16

### Added

- **`GeometricBase.interface_violations` lists how a value breaks the contract of its abstract
  type.** It is public, not exported, and has a method for `AbstractMethod`. For each of the ten
  properties of a method, it reports a call that throws, an answer of the wrong type (an `is…`
  property that is not a `Bool`, an `order` that is not an `Integer` or is a `Bool`), and a
  property that a module of the method (the module of its type and its parents) binds, by a
  definition or an `import`, to a `Function` that is not GeometricBase's and that has a method
  applicable to the method or to its type, so that a definition there does not extend
  GeometricBase's. A binding brought in by `using` is not read, and a function with no such
  method is no shadow. A function imported from another module is reported: after
  `import LinearAlgebra: issymmetric`, the definition `issymmetric(::M) = true` is a shadow.
  `order`, `name`, `description` and `reference` are also called on the type of the method. A
  call that throws there, and an `order` answer on the type that is not an `Integer` or is a
  `Bool`, are reported; an answer `missing` on the type never is. An answer `missing` on the
  method is reported only with `include_missing = true`. An implementing package tests its
  methods with `@test isempty(GeometricBase.interface_violations(m))`; a method for a subtype
  calls this one through `invoke` and appends its own entries. There is no method for `Any`, so a
  value without a contract raises a `MethodError`. `isAbstractMethod` answers as before, and its
  new docstring names `interface_violations`.

### Changed

- **A cancelled step of `Dependents.yml` gives an inconclusive row.** When a step of a dependent
  is cancelled, as after the job's timeout, the row names the cancelled step as inconclusive, and
  the job fails. Before, `.github/dependents.jl` stopped with "cannot classify" and wrote no row.
  An excluded dependent stays excluded.

## [0.15.3] — 2026-11-14

### Changed

- **The `HDF5` floor is 0.17** (`[compat] HDF5 = "0.17"`, from `"0.16.11, 0.17"`). HDF5
  0.16.11–0.16.14 accept only `HDF5_jll` 1.10 and 1.12, whose releases all cap Julia at 1.11.
  0.16.15 installs on Julia 1.12, but it finds its library through a `deps/deps.jl` that
  `Pkg.build` writes. The CI downgrade job builds the packages before it
  resolves the floors, so HDF5 0.16.15 stayed unbuilt there and failed to precompile with
  ``UndefVarError: `libhdf5` not defined in `HDF5.API` ``. 0.17 has no build step: it takes its
  library from `HDF5_jll` or from a preference. The downgrade job resolves `test/Project.toml`
  with the package, so it now forces HDF5 to this floor and runs the suite there. Fixes K5.
- `test/Project.toml` gives `SafeTestsets`, its one test-only dependency without a compat entry,
  the entry `"0.0.1, 0.1"`. `HDF5` takes its bound from the package. The test suite passes at the
  floors, with HDF5 0.17.0 and SafeTestsets 0.0.1.
- **A pull request that changes `src/`, `ext/` or `Project.toml` runs the `core` tests of the 23
  direct dependents against the pull request** (`.github/workflows/Dependents.yml`, advisory). The
  list is `.github/dependents.toml`, written by `harness dependents`. Each dependent has a setup
  step (`Pkg.develop` of this package) and a test step. A dependent whose setup or tests fail runs
  again against `main`: a failure that `main` does not have fails the job as a regression, failed
  tests on both are reported as known red, a failed setup against `main` is reported as
  inconclusive and also fails the job, and a version outside a dependent's `[compat]` is reported
  as excluded.

## [0.15.2] — 2026-10-24

### Changed

- **Julia 1.12 is the floor** (`[compat] julia = "1.12"`, from 1.11). A patch release, because no
  API changes: a caller on Julia 1.11 can no longer install this version.
  The scan in `test/integration/interface.jl` no longer skips the generated `eval` and `include`:
  from Julia 1.12 `parentmodule` attributes them to `Core` and `Base`, so the scan's
  `parentmodule(f) === mod` test already excludes them and `scanned` stays 87 with no
  shadowed generic. Nothing in `src/` changes.

## [0.15.1] — 2026-10-12

### Changed

- CI uploads coverage from the `Julia 1 - ubuntu-latest` job instead of `Julia min`, and a test
  job saves the Julia cache only when it succeeds.
- `test/public.jl` moved to `test/integration/public.jl`. The test convention keeps a test file
  at the top level of `test/` only where it mirrors `src/<name>.jl`, and there is no
  `src/public.jl`. The file tests the public names of `src/methods.jl`, but `test/methods.jl`
  already exists, so it moved to `test/integration/`.

### Fixed

- **`State` keeps the vector field of an empty state variable.** A field was dropped where
  `all(ismissing, x)` held, which is true of every empty array, so a state variable with a zero
  extent lost its field and a `6 × 0` particle matrix had no `q̇` to fill — `integrate` raised
  `FieldError` on any problem whose state is empty. A field is now dropped only where
  `_vectorfield` returns `missing`, so a vector field mirrors the shape of its state variable.

## [0.15.0] — 2026-10-01

### Breaking Changes

- GeometricBase 0.15 declares its stubs public and requires Julia 1.11. Every function stub of
  `src/methods.jl`, and `initialtime` and `finaltime`, is public. The six exported stubs stay
  exported: `datatype`, `timetype`, `arrtype` and `equtype` from `src/methods.jl`, and `reset!`
  and `value` from `src/data/state_variables.jl`. Every other one is public through a new
  `public` statement. The stubs are meant to be extended by other packages, and the ecosystem
  uses them by qualified name to avoid export clashes; `public` makes that use part of the API
  without a new export. The `public` keyword needs Julia 1.11, so Julia 1.10 cannot load 0.15,
  and Julia 1.10 users keep 0.14.12. The exports do not change. `test/public.jl` reads the stubs
  from `src/methods.jl` and fails for a stub that is not public.

### Fixed

- `x ≠ y` (and `x != y`) now agrees with whatever `Base.:(==)` method actually applies for `x`
  and `y`, instead of always falling back to a plain `parent`-array comparison. For two
  `StateVariable`s that differ only in `range` or `periodic` (not in their values), `x ≠ y`
  now correctly returns `true` (it previously returned `false`, disagreeing with `x == y`, which
  was already `false` there too — an existing inconsistency). The same fix applies to two
  `StateWithError`s that differ only in `error` (not in `state`), and to an `Increment` wrapping
  such a variable, since `Increment` forwards `==` to what it wraps. `Base` already derives
  `≠`/`!=` from `==` via `!=(x, y) = !(x == y)`, so the six `Base.:(≠)` methods removed from
  `src/data/state_variables.jl` were redundant overloads that could (and did, for these two
  cases) silently drift out of sync with the corresponding `==` methods.

### Changed

- The test suite follows the layout of the other JuliaGNI packages. `test/runtests.jl` holds one
  `core` group of `@safetestset` lines. Each test file mirrors the source file it tests:
  `test/data/state.jl`, `test/data/state_variables.jl`, `test/Utils.jl` and so on.
  `interface_tests.jl` and `hdf5_tests.jl` test the whole package and are now
  `test/integration/interface.jl` and `test/integration/hdf5_ext.jl`. `geometric_data_tests.jl`
  tests `src/data/data_types.jl` and `src/data/system_types.jl`, and is now
  `test/data/data_and_system_types.jl`.
- The four test files that draw random numbers seed the RNG.
- The tests assert `!isnan(x)` directly, not `isnan(x) == false`. The three assertions are
  stricter, as an `isnan` that returns a non-`Bool` now fails. Nothing under `src/` changes.
- `test/Project.toml` no longer carries `HDF5 = "0.17.4"` in `[compat]`. HDF5 is a weak
  dependency of the package, so the test environment already takes the root's bound
  `"0.16.11, 0.17"`; a second entry could only narrow it and test fewer versions than the
  package claims. A test or docs environment carries no `[compat]` entry for a dependency of
  the root `Project.toml`.
- The docstring of `copy!(st::State, sol::NamedTuple)` names `copy!` and `sol`, not `initialize!`
  and `ics`, and says that the keys of `sol` must be a subset of the keys of the state, as the
  method asserts.

### Added

- `test/quality/aqua.jl` runs Aqua's checks. Its ambiguity check is `broken`: `range` for a
  `StateWithError` is ambiguous with `Base.range` (issue #22). Aqua and Random are new test
  dependencies.
- `test/quality/explicit_imports.jl` runs `ExplicitImports.test_explicit_imports`, which fails on
  a stale explicit import and on an import through a module that does not own the name.
  ExplicitImports 1.15 is a new test dependency.

## [0.14.12] — 2026-09-23

### Added

- `h5save(h5, x; path)` and `h5load(T, h5, args...; path)`, generic functions for HDF5 storage, with
  file-path forms supplied by the HDF5 package extension. A package that stores its types in HDF5
  adds methods in an extension on HDF5, typing `h5` as `HDF5.H5DataStore` and choosing its own
  default for `path`, so that one function serves every type and two packages that both store data
  do not export two different `h5save` bindings.

### Changed

- `src/data/data_types.jl`, `test/geometric_data_tests.jl` and `test/state_tests.jl` are now
  Unicode NFC-normalised. The first two stored `ṗ` and `ż` as a base letter plus a combining mark,
  the third `ṗ` alone, inherited from macOS rather than chosen. `q̇`, `q̈` and `q̄` have no
  precomposed codepoint and are unchanged.

  Nothing about the compiled code changes — Julia's parser normalises identifiers to NFC — but a
  `grep` pattern or an editor search typed in NFC now matches, where before it silently matched
  nothing. Each file is byte-equal to the NFC normalisation of its predecessor, and no string
  literal was affected.

  `_add_symbol` and `_strip_symbol` in `src/data/state.jl` were already normalisation-correct and
  are untouched: they normalise explicitly rather than relying on the encoding of the source.

## [0.14.11] — 2026-09-05

### Tests

- `test/interface_tests.jl` asserts that no name this package owns collides with a function of the
  same name owned by an upstream module — `Base` and `Core`, which the check seeds, together with
  the direct dependencies it derives, here `Unicode`. Nothing was found: the 85 functions this
  package owns are disjoint from the 8 `Unicode` owns, on every supported Julia version.

  It is a guard rather than a fix, added because this package declares the interface generics the
  whole ecosystem extends, so a name re-defined here would fragment every consumer at once.
  `GeometricIntegratorsBase` had exactly that defect against seven of these generics — the six
  method-property predicates and `reference`, all bare-defined in its `src/method.jl` with no
  import — and its own copy of this check is what found them.

  The dependency list is derived with `Base.identify_package` rather than by testing whether the
  module binds a dependency's name, because the latter misses one reached as `using Dep: name` —
  which is how this package reaches `Unicode`, i.e. it would have missed the only dependency there
  is. `Unicode` is asserted by name in the test for that reason.

  The generated `eval` and `include` are excluded from the scan. `parentmodule` attributes them to
  the module itself up to Julia 1.11 and to `Core` and `Base` from 1.12, so including them would
  make both the count and the verdict depend on the Julia version.

- The root `Project.toml` no longer carries an `[extras]`/`[targets]` block. `test/Project.toml`
  declares the test dependencies on every supported Julia version, so the block was a second and
  silently unread copy of that list — one that had already drifted, in that it does not name
  `Unicode`.

## [0.14.10] — 2026-09-02

The provisional `0.15.0` target was lowered to a patch: everything below is additive, and
nothing existing changes name or behaviour.

### New Features

- Interface stubs `noise` and `noisedims`, declared in `src/methods.jl` beside the other
  interface points and, like them, left unexported for downstream packages to re-export.

  `AbstractStochasticProcess` has been declared here since 0.14 and `GeometricEquations` hangs a
  `noise` field off every `SDE`, `PSDE` and `SPSDE` — but with no interface attached, a noise
  object could not be asked anything, not even how many Wiener processes it stands for. Every
  stochastic problem therefore had to invent a bare marker type, and a stochastic integrator had
  no way to size its increment vectors from the problem. These two stubs are that missing
  interface; `GeometricEquations` supplies the concrete processes and the methods on them.
