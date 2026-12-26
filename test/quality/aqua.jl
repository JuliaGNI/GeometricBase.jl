using Aqua
using GeometricBase
using Test

Aqua.test_all(
    GeometricBase;
    ambiguities = (broken = true,)  # issue #22: range(::StateWithError, args...) against Base.range
)
