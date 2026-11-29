# Coming from Python or R?

Use the examples below to translate a Vietoris–Rips calculation, a one-lens
Mapper graph, and a Wasserstein distance. Julia prints the results of the
examples when this documentation builds. For installation and the package
environment, start with [Your first shape analysis](getting_started.md).

## Compute a Rips diagram

In [Ripser.py](https://ripser.scikit-tda.org/en/latest/reference/stubs/ripser.ripser.html),
rows contain observations and `dgms[1]` contains H₁:

```python
import numpy as np
from ripser import ripser

t = np.arange(48) * (2 * np.pi / 48)
X = np.column_stack((np.cos(t), np.sin(t)))
h1 = ripser(X, maxdim=1, thresh=2.05, coeff=2)["dgms"][1]
```

In [TDAstats](https://tdaverse.github.io/TDAstats/reference/calculate_homology.html),
rows also contain observations. The result has columns for dimension, birth,
and death:

```r
t <- (0:47) * (2 * pi / 48)
X <- cbind(cos(t), sin(t))
diagram <- TDAstats::calculate_homology(X, dim = 1, threshold = 2.05)
h1 <- diagram[diagram[, 1] == 1, c(2, 3), drop = FALSE]
```

In Julia, pass a vector of coordinate tuples and read H₁ at index 2. To create
a metric space from a numeric matrix with observations in rows,
pass `EuclideanSpace(permutedims(X))`.

```@example migration
using JuliaTDA

t = (0:47) .* (2π / 48)
X = [(cos(ti), sin(ti)) for ti in t]
diagrams = ripserer(X; dim_max=1, threshold=2.05, modulus=2)
h1 = diagrams[2]
[(birth(bar), death(bar)) for bar in h1]
```

The cutoff in these Rips calls is a diameter in Euclidean distance units.
Keep the metric, coefficient field, and cutoff fixed if you compare the
outputs. An interval alive at the cutoff has an unobserved death at that
scale. Compare it under the same convention in both diagrams.

## Build a one-lens Mapper graph

[KeplerMapper](https://kepler-mapper.scikit-tda.org/en/latest/started.html)
uses an explicit lens array and a clusterer. In this example, each lens value
is the first coordinate and DBSCAN uses a neighborhood radius of 0.30:

```python
import kmapper as km
from sklearn.cluster import DBSCAN

mapper = km.KeplerMapper()
graph = mapper.map(
    X[:, :1], X,
    cover=km.Cover(n_cubes=10, perc_overlap=0.25),
    clusterer=DBSCAN(eps=0.30, min_samples=2),
)
```

The R package [TDAmapper](https://github.com/paultpearson/TDAmapper) also
accepts precomputed distances and a one-dimensional lens.
`mapper1D` uses its own single-linkage bin rule:

```r
graph <- TDAmapper::mapper1D(
  distance_matrix = dist(X),
  filter_values = X[, 1],
  num_intervals = 10,
  percent_overlap = 25,
  num_bins_when_clustering = 10
)
```

In Julia, build the lens, cover, and clustering rule explicitly:

```@example migration
using JuliaTDA.TDAmapper.ImageCovers: R1Cover
using JuliaTDA.TDAmapper.IntervalCovers: Uniform
using JuliaTDA.TDAmapper.Refiners: DBscan

space = EuclideanSpace(collect.(X))
lens = first.(X)
cover = R1Cover(lens, Uniform(length=10, expansion=0.25))
model = classical_mapper(space, cover, DBscan(radius=0.30, min_neighbors=2))
(groups=length(model.C), largest_group=maximum(length, model.C))
```

`perc_overlap`, `percent_overlap`, and `Uniform(expansion=…)` follow
their own interval construction rules. If two runs need the same cover,
compare the actual interval endpoints and memberships, including boundary
points. Explicit intervals are available through `ManualCover`. Also match
the small-cluster policy, metric, and rule for drawing edges between nodes.

## Compare two H₁ diagrams

These examples compare the same two finite diagrams. The Wasserstein order is
1 and the distance within the birth–death plane is L∞. In
[GUDHI](https://gudhi.inria.fr/python/latest/wasserstein_distance_user.html),
set them with `order` and `internal_p`:

```python
import numpy as np
from gudhi.wasserstein import wasserstein_distance

a = np.array([[0.0, 3.0], [1.0, 2.0]])
b = np.array([[0.0, 2.5]])
wasserstein_distance(a, b, order=1, internal_p=np.inf)
```

[R TDA](https://cran.r-project.org/web/packages/TDA/refman/TDA.html)
expects the dimension in the first column:

```r
a <- rbind(c(1, 0, 3), c(1, 1, 2))
b <- matrix(c(1, 0, 2.5), nrow = 1)
TDA::wasserstein(a, b, p = 1, dimension = 1)
```

In Julia, store the dimension with the diagram. The two arguments to
`Wasserstein` set the order and the ground metric:

```@example migration
a = PersistenceDiagram([(0.0, 3.0), (1.0, 2.0)]; dim=1)
b = PersistenceDiagram([(0.0, 2.5)]; dim=1)
distance = Wasserstein(1, Inf)(a, b)
@assert distance ≈ 1.0
distance
```

The first bar moves by 0.5 along its death coordinate. The other costs 0.5
to match to the diagonal. When working with real diagrams, state which
homology dimension you compare and whether you keep essential bars, restrict
the time window, or use only finite bars.

## See the calculations in context

- [Explore Mapper](examples/mapper_exploration.md) uses a table, a lens and node statistics.
- [Read persistence results](concepts.md) explains filtration scales, intervals and representatives.
- [Choose a workflow](workflows.md) maps tasks to the packages and runnable examples.
