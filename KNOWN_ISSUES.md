# Known issues

Defects found in review and not yet fixed.

### K1 · `test/integration/hdf5_ext.jl` runs once per process only.

- **location:** `test/integration/hdf5_ext.jl:9`
- **evidence:** lines 9–11 assert that the HDF5 extension is not loaded and that `h5save` and
  `h5load` have no methods. A second include in the same process fails all three assertions. The
  suite includes the file once, so `Pkg.test()` passes.
- **kind:** defect
- **found:** 2026-09-26

### K2 · `test/quality/aqua.jl` lists Aqua's checks in a comment.

- **location:** `test/quality/aqua.jl:5`
- **evidence:** lines 5–7 name the checks that `Aqua.test_all` runs. The list goes out of date when
  Aqua changes its checks.
- **kind:** docs
- **found:** 2026-09-26

### K3 · `test/Utils.jl` tests files under `src/utils/`.

- **location:** `test/Utils.jl`
- **evidence:** the file tests `src/utils/macros.jl`, `norms.jl` and `summation.jl`, which a strict
  reading of the layout rule puts in `test/utils/`. `test-layout.jl --check` accepts the current
  path, because `src/Utils.jl` includes them.
- **kind:** docs
- **found:** 2026-09-26

### K4 · No test covers `GeometricData`.

- **location:** `src/data/geometric_data.jl:20`
- **evidence:** a mutant of `Base.getproperty` for `GeometricData` in
  `src/data/geometric_data.jl` (`if hasfield(TupleType, s)` → `if !hasfield(TupleType, s)`)
  survives `test/data/data_and_system_types.jl`. No other test file names `GeometricData`.
- **kind:** missing test
- **found:** 2026-09-26

### K6 · `L2norm(x, y)` raises on an empty argument, so a nonlinear solve of an empty state stops in its status.

- **location:** `src/utils/norms.jl:2-5`
- **evidence:** `L2norm(x, y)` is `mapfoldl(z -> (z[1] - z[2])^2, +, zip(x, y))`, and `mapfoldl` with
  `+` refuses an empty collection: `L2norm(Float64[], Float64[])` gives
  `ArgumentError: reducing over an empty collection is not allowed; consider supplying init to the
  reducer`. The one-argument method at `:14-17` guards with `isempty(x) && return zero(T)`, so a
  norm of an empty array is `0`; the two-argument method has no such guard. Its callers include
  `SimpleSolvers` `src/nonlinear/nonlinear_solver_status.jl:143,145`, which `residuals(state)`
  computes at every iteration of every nonlinear solve — the step an implicit integrator takes —
  and GeometricOptimizers' line searches. So a solve over an empty state fails in the status, with
  a message that names no solver and no integrator.
- **kind:** defect
- **found:** 2026-10-11

### K7 · `zero` and `copy` of a `HistoryState` of a state with merged keys give wrong keys.

- **location:** `src/data/state.jl` `function Base.zero(st::State)`
- **evidence:** a solution key equal to a dotted vector-field key merges with it:
  `mst = State(0.0, (q = StateVariable(rand(3)), q̇ = VectorfieldVariable(rand(3))))` has keys
  `(:q, :q̇)`. `hm = HistoryState(mst)` has keys `(:q̄, :q̇̄)`. `zero(hm)` takes the constructor
  path, which dots `:q̄` again, and has keys `(:q̄, :q̇̄, :q̄̇)`; `copy(hm)` then fails its key
  assertion with an `AssertionError`. No package builds a state with merged keys.
- **kind:** defect
- **found:** 2026-12-11

### K8 · `zero` and `copy` of a `HistoryState` of a key with its own bar give wrong keys.

- **location:** `src/data/state.jl` `function _solution_then_vectorfield(stkeys::Tuple`
- **evidence:** `hb = HistoryState(State(0.0, (q̄ = StateVariable(rand(3)),)))` has keys
  `(:q̄̄, :q̄̇̄)`. `_strip_bar` strips every bar, so `_strip_bar(:q̄̄) == :q`, the layout check fails,
  and `zero(hb)` takes the constructor path, which spells the dotted key `q̄̄̇`; `copy(hb)` fails its
  key assertion with an `AssertionError`. Stripping one trailing bar instead of all bars fixes the
  check. No package builds a state with a barred key.
- **kind:** defect
- **found:** 2026-12-11

### K9 · `copy` of a `State` built with reordered keys fails.

- **location:** `src/data/state.jl` `function Base.copy(st::State)`
- **evidence:** `a = State(0.0, (q = StateVariable(rand(3)),))` and
  `r = State(timevariable(a), (q̇ = a.q̇, q = a.q), solution(a), vectorfield(a))` give
  `keys(r) == (:q̇, :q)`. `zero(r)` takes the constructor path and has keys `(:q, :q̇)`, so
  `copy(r)` fails the key assertion of `copy!` with an `AssertionError`. Only the four-argument
  constructor builds such a state.
- **kind:** defect
- **found:** 2026-12-11
