using Documenter
using JuliaTDA

# The constituent packages own the docstrings we surface on the API page; we
# reach them through JuliaTDA's re-exports.
using JuliaTDA: MetricSpaces, TDAmapper, TDAplots, TDARipserer, TDAPersistenceDiagrams,
    MultiparameterPersistence, PersistenceInference, ToMATo

# CairoMakie is loaded so the @example blocks in the example pages can render
# static figures into the build.
using CairoMakie

DocMeta.setdocmeta!(JuliaTDA, :DocTestSetup, :(using JuliaTDA); recursive = true)

prettyurls = get(ENV, "CI", "false") == "true"

makedocs(;
    # Include the constituent modules so Documenter accepts the docstrings that
    # the API page surfaces from them (they are re-exported by JuliaTDA).
    modules = [JuliaTDA, MetricSpaces, TDAmapper, TDAplots, TDARipserer,
               TDAPersistenceDiagrams, MultiparameterPersistence, PersistenceInference, ToMATo],
    sitename = "JuliaTDA.jl",
    authors = "G. Vituri and contributors",
    # The constituent packages are `develop`ed from local checkouts / forks, so
    # Documenter cannot infer their `Remotes`. `remotes = nothing` disables the
    # source-URL machinery (we are not generating @docs/@autodocs for them) and
    # keeps the build green; `checkdocs = :none` likewise avoids cross-package
    # docstring-coverage failures for re-exported symbols.
    remotes = nothing,
    checkdocs = :none,
    # We surface docstrings from the constituent packages on the API page, but
    # we do not own their embedded jldoctests (they rely on their own
    # DocTestSetup). Skip doctesting here; the example pages use executed
    # `@example` blocks instead.
    doctest = false,
    # The surfaced docstrings contain `@ref`s to *other* symbols of their home
    # packages that we do not republish here (e.g. `PersistenceCurve`,
    # `EuclideanSpace`). Those would otherwise abort the build; demote the
    # unresolved-reference and docs-block diagnostics to warnings so the site
    # still renders. (The full per-package API lives in each package's own
    # docs.)
    warnonly = [:cross_references, :docs_block],
    format = Documenter.HTML(;
        prettyurls = prettyurls,
        canonical = "https://JuliaTDA.github.io/JuliaTDA.jl",
        repolink = "https://github.com/JuliaTDA/JuliaTDA.jl",
        edit_link = "main",
        assets = ["assets/showcase-card.css"],
    ),
    pages = [
        "Home" => "index.md",
        "Your first shape analysis" => "getting_started.md",
        "Choosing a workflow" => "workflows.md",
        "Coming from Python or R?" => "migration.md",
        "JuliaTDA Studio" => "studio.md",
        "Reading topological results" => "concepts.md",
        "Examples" => [
            "Mapper exploration" => "examples/mapper_exploration.md",
            "Persistent homology for ML" => "examples/ph_for_ml.md",
            "Tuning a PH pipeline" => "examples/tuned_ph_pipeline.md",
            "P1 workflows" => "examples/p1.md",
            "ToMATo clustering" => "examples/tomato_clustering.md",
            "P2 expansion workflows" => "examples/p2.md",
            "Changing shapes and comparing diagrams" => "examples/p3.md",
            "Fast persistence and adaptive Mapper" => "examples/performance.md",
        ],
        "Troubleshooting and reproducibility" => "troubleshooting.md",
        "API reference" => [
            "Geometry, Mapper and visualization" => "api.md",
            "Homology and inference" => "api_analysis.md",
        ],
    ],
)

include("build_showcase.jl")
build_showcase(joinpath(@__DIR__, "build", "assets", "showcase"); prettyurls)

# Publish the bundled package's standalone manual in the umbrella deployment.
multiparameter_docs = joinpath(@__DIR__, "..", "lib", "MultiparameterPersistence", "docs")
include(joinpath(multiparameter_docs, "make.jl"))
cp(joinpath(multiparameter_docs, "build"), joinpath(@__DIR__, "build", "multiparameter"); force=true)

if get(ENV, "JULIATDA_DOCS_DEPLOY", "false") == "true"
    deploydocs(;
        repo = "github.com/JuliaTDA/JuliaTDA.jl",
        devbranch = "main",
    )
end
