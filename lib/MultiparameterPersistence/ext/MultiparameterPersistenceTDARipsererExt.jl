module MultiparameterPersistenceTDARipsererExt

import MultiparameterPersistence: _slice_diagram
using TDAPersistenceDiagrams: PersistenceDiagram
using TDARipserer: Custom, ripserer

include("../src/slice_reduction.jl")

end
