# API reference

```@meta
CurrentModule = MultiparameterPersistence
```

Grid invariant values use `values[scale_index, level_index]`. `dim` always selects
the topological homology degree; the three outputs of `bigraded_betti` then
refer to free-resolution degrees of that module. Atom and center locations use
columns of a two-row matrix. See the tutorials for executable examples and
[Limits and reproducibility](practical.md) for computation guards.

## Certify a bound on 1-presentation distance

Supply a pair of grade lists and a binary coefficient matrix for each presentation. A compatible move keeps the same labelled matrix. Its cost is the sum of the Manhattan displacements of all generator and relation grades. At each junction between presentations, supply an isomorphism and its inverse by giving their actions on generators. The verifier computes over F₂ and compares costs with exact rational arithmetic.

In this example `R` adds a generator at `(1, 0)` and a relation identifying it with the earlier generator at that same grade. The presentation `P` has only the earlier generator. Their junction costs zero. Moving the birth of that generator from `P` to `Q` costs `1//3`.

```@example certificate
using MultiparameterPersistence
P = BigradedPresentation([(0, 0)], [], zeros(Int, 1, 0))
R = BigradedPresentation([(0, 0), (1, 0)], [(1, 0)], reshape([1, 1], 2, 1))
Q = BigradedPresentation([(1//3, 0)], [], zeros(Int, 1, 0))
to_P = reshape([1, 1], 1, 2)       # both generators of R go to the generator of P
to_R = reshape([1, 0], 2, 1)       # the generator of P goes to the first generator of R
moves = [P => Q]
junctions = [to_P => to_R, nothing]
@assert presentation_chain_bound(R, Q, moves; junctions) == 1//3
@assert verify_presentation_chain(R, Q, moves; budget=1//3, junctions)
```

The two lift matrices may be rectangular. At each generator birth any isomorphism sends that generator to a quotient class, which has a representative among the target generators already born. Choosing such representatives for the map and its inverse gives the two matrices. The verifier checks that each source relation maps into the span of target relations present at its birth. It also checks that each composite fixes every generator modulo relations present at that generator’s birth. Structure maps propagate these checks to all larger grades.

A valid chain establishes an upper bound. Rejecting a witness or exceeding its budget leaves open whether another chain is cheaper. Constructing an optimal chain is a separate search problem.

## Find an optimal matching of free modules

A free bigraded module has one independent summand per listed birth grade, persisting at every larger grade. `free_presentation_matching` finds the exact 1-presentation distance and a bijection realizing it. The coordinates must be integers or finite rationals. For unequal ranks the distance is infinite.

```@example free_matching
using MultiparameterPersistence
source = [(0, 0), (1, 1)]
target = [(0, 1), (1, 0)]
result = free_presentation_matching(source, target)
@assert result.distance == 2
@assert sort(result.matching) == [1, 2]
```

Each coordinate has the same list of births at these endpoints. The joint matching still pays two units. Its cost is optimal even among paths through modules with relations. The solver uses a dense cubic-time assignment with exact rational arithmetic.

For arbitrary presentations, `presentation_distance_lower_bound` compares the first- and second-coordinate image filtrations in each module’s terminal vector space. Their intersection dimensions determine a multiset of grades. Matching those multisets bounds the distance from below. A chain whose verified cost equals that bound therefore certifies the exact distance. For two modules of terminal rank zero, the bound is the absolute difference of their exact distances to zero.

```@example free_matching
P = BigradedPresentation([(0, 0), (1, 0)], [(1, 0)], reshape([1, 1], 2, 1))
Q = BigradedPresentation([(1//3, 0)], [], zeros(Int, 1, 0))
@assert presentation_distance_lower_bound(P, Q) == 1//3
```

## Find the exact distance to zero

`presentation_distance_to_zero` computes the exact 1-presentation distance from a
finite bigraded F₂ module to zero. It finds a minimum-weight basis of the relation
columns using the sum of the two coordinates as the grade weight. The distance is
the basis weight minus the sum of the generator weights. If the relations fail to
span the generators, the distance is positive infinity.

For this example the least-weight basis consists of the first two columns. The
optimal chain uses a relation substitution at its first junction and moves a
relation on both axes.

```@example distance_to_zero
using MultiparameterPersistence
P = BigradedPresentation([(0, -1//3), (1, 0)], [(1, 0), (1, 1//5), (4, 4)],
    [1 0 1; 1 1 0])
@assert presentation_distance_to_zero(P) == 23//15
result = presentation_distance_to_zero(P; certificate=true)
@assert verify_presentation_chain(P, result.target, result.moves;
    budget=result.distance, junctions=result.junctions)
```

```@index
```

```@autodocs
Modules = [MultiparameterPersistence]
```
