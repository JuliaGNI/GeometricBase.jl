- **Two-argument `L2norm(x, y)` returns `zero(promote_type(eltype(x), eltype(y)))` on empty arrays
  with matching axes (fixes known issue K6).** Previously `mapfoldl` threw an `ArgumentError` on
  empty collections, which stopped callers such as nonlinear solver residual norms on empty states.
  Matching the one-argument method, empty inputs now return zero of the promoted element type while
  mismatched axes still fail the assertion.
