using ExplicitImports
using GeometricBase
using HDF5
using Test

# Non-public names imported explicitly, by owner:
# - `Callable`: `Base` (`src/types.jl`)
# - `normalize`: `Unicode` (`src/data/state.jl`), public from Julia 1.13 on
const NON_PUBLIC_IMPORTS = (:Callable, :normalize)

# Non-public names accessed via qualified syntax, by owner:
# - `broadcasted`: `Base` (`src/data/state_variables.jl`)
const NON_PUBLIC_QUALIFIED = (:broadcasted,)

test_explicit_imports(
    GeometricBase;
    all_explicit_imports_are_public = (; ignore = NON_PUBLIC_IMPORTS),
    all_qualified_accesses_are_public = (; ignore = NON_PUBLIC_QUALIFIED)
)

ext = Base.get_extension(GeometricBase, :GeometricBaseHDF5Ext)
@test ext isa Module
test_explicit_imports(ext)
