# Reproduce the JuliaTDA gallery

Open the gallery at `docs/build/1/assets/showcase/index.html` after running
`julia --project=docs docs/make.jl` from the package checkout. The build
generates shareable pages from the same gallery HTML. The browser reads the
committed Julia exports, and the interactive demos run without a network
connection or a Julia server.

## M87* and sliding-window persistence

From the JuliaTDA.jl checkout:

```sh
julia --startup-file=no docs/setup.jl
julia --startup-file=no --project=docs docs/src/assets/showcase/generate.jl
```

In the ecosystem workspace, add `--local` to the setup command to use the sibling
checkouts. For an existing local docs environment, `Pkg.resolve()` refreshes the
manifest when a sibling package changes dependencies.

`generate.jl` converts the bundled 240 × 240 EHT crop to 8-bit grayscale.
It computes the cubical lower-star filtration of the *negative* brightness,
which admits vertices from brightest to darkest. The cutoff is 25 levels
on a 0–255 scale. The cyan overlay uses the returned representative edges,
and the interval uses the inclusive birth and exclusive death convention.
The gallery displays the admitted pixels with a false-color palette.

The rhythm example uses a synthetic signal, a fixed delay of six samples,
and the same two coordinates for the cloud and persistent homology. The
noise variant adds seeded Gaussian noise (standard deviation 0.24), and the
shuffled control permutes the original amplitudes. The exporter extracts
representative H₁ cycles at the birth of each displayed bar over F₂.
The [book reproduction](https://vituri.github.io/TDA_with_julia/reproductions/perea-harer2015.html)
uses the published higher-dimensional example.

## Other gallery exports

These commands use the sibling workshop, torus experiment, and TDARipserer
benchmark fixture. From the workspace directory containing those checkouts:

```sh
export JULIA_LOAD_PATH="@:$PWD/JuliaTDA.jl/docs:@stdlib"
julia --project=TDA_workshop_EBT2026 -e 'using Pkg; Pkg.resolve(); Pkg.instantiate()'
julia --project='exemplo fenomenal' -e 'using Pkg; Pkg.resolve(); Pkg.instantiate()'
julia --project=TDA_workshop_EBT2026 JuliaTDA.jl/docs/src/assets/showcase/generate-gallery.jl soccer
julia --project='exemplo fenomenal' JuliaTDA.jl/docs/src/assets/showcase/generate-gallery.jl torus
julia --project=JuliaTDA.jl/docs JuliaTDA.jl/docs/src/assets/showcase/generate-gallery.jl dragon
```

The football export uses the workshop's bundled 2020–21 FBref-derived proxy
snapshot, the first PCA coordinate as lens, 12 cover intervals with expansion
0.25, and FirstEmptyBin with 10 bins. The visual colors are node-mean scores
standardized against the full snapshot. The export includes both PCA
coordinates, group memberships and three per-player standardized scores so
the browser can link the graph, projection, player list and distributions.

The torus export sweeps five interval counts and six cover expansions.
For each cell it checks the graph and simplicial nerve have the same nodes,
edges and component count, and computes β₁ of each complex. The gallery
starts at 10 intervals and expansion 1.4. The matching 12 second clip uses
this exported cell.

## Reproduce the Dragon benchmark

From the ecosystem workspace, resolve JuliaTDA's docs environment as described
above. Install GUDHI and NumPy in your Python environment. The recorded GUDHI
run used versions 3.13.0 and 2.4.6 respectively.

```sh
SHOWCASE=JuliaTDA.jl/docs/src/assets/showcase
INPUT=TDARipserer.jl/benchmark/data/dragon2000.pts
export OPENBLAS_NUM_THREADS=1

julia --startup-file=no --project=JuliaTDA.jl/docs -t 1 "$SHOWCASE/dragon-benchmark.jl" "$INPUT"
python "$SHOWCASE/dragon-benchmark.py" "$INPUT"
```

The runners load the same coordinates, warm up once and report seven timings
for end-to-end Alpha persistence. Use the same CPU affinity for both programs
when comparing runtimes. The [recorded measurements](dragon-benchmark.jsonl)
include the machine, source hashes, interval checks and exact samples displayed
in the gallery. A rerun measures the currently installed source revision.

## Clustering and point-sample inference

From the JuliaTDA.jl checkout:

```sh
julia --project=docs docs/src/assets/showcase/experiments.jl
```

The ToMATo example uses two seeded synthetic datasets and sweeps only the
merge threshold within each row. The inference example compares two
circle samples and a circle versus disk sample with 99 point-label
permutations and W₂² in H₁. The exports contain the complete null
distributions and the observed statistic.

## Image and videos

The original image is credited to the [EHT Collaboration](https://www.eso.org/public/images/eso1907a/)
under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). This demo uses
the square crop already shipped in the TDARipserer cubical tutorial, resized
to 240 × 240 pixels. The false-color mask and cycle are derived from that crop.

To render the captioned 4:5 Portuguese clips from the Julia exports, run
`python3 render-video.py m87` or `python3 render-video.py torus` in this
folder with Pillow, NumPy, FFmpeg and Fontconfig installed.
