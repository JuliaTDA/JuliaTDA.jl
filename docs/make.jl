using Documenter
import DocumenterVitepress
using JuliaTDA

# The constituent packages own the docstrings we surface on the API page; we
# reach them through JuliaTDA's re-exports.
using JuliaTDA: MetricSpaces, TDAmapper, TDAplots, TDARipserer, TDAPersistenceDiagrams,
    MultiparameterPersistence, PersistenceInference, ToMATo

# CairoMakie is loaded so the @example blocks in the example pages can render
# static figures into the build.
using CairoMakie

DocMeta.setdocmeta!(JuliaTDA, :DocTestSetup, :(using JuliaTDA); recursive = true)

repository = "github.com/JuliaTDA/JuliaTDA.jl"
deploy = get(ENV, "JULIATDA_DOCS_DEPLOY", "false") == "true"
deploy_decision = deploy ? Documenter.deploy_folder(Documenter.auto_detect_deploy_system();
    repo=repository, devbranch="main", devurl="dev", push_preview=false) :
    Documenter.DeployDecision(; all_ok=false)
build_dir = joinpath(@__DIR__, "build")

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
    format = DocumenterVitepress.MarkdownVitepress(;
        repo=repository,
        devbranch="main",
        deploy_url="https://JuliaTDA.github.io/JuliaTDA.jl",
        description="Topological data analysis in Julia. Explore shape with persistent homology, Mapper and topological clustering.",
        deploy_decision,
    ),
    pages = [
        "Home" => "index.md",
        "Guide" => [
            "Your first shape analysis" => "getting_started.md",
            "Choosing a workflow" => "workflows.md",
            "Reading topological results" => "concepts.md",
            "Coming from Python or R?" => "migration.md",
            "JuliaTDA Studio" => "studio.md",
            "Troubleshooting and reproducibility" => "troubleshooting.md",
        ],
        "Tutorials" => [
            "Browse tutorials" => "tutorials.md",
            "Mapper exploration" => "examples/mapper_exploration.md",
            "Persistent homology for ML" => "examples/ph_for_ml.md",
            "Tuning a PH pipeline" => "examples/tuned_ph_pipeline.md",
            "Inference and differentiable PH" => "examples/p1.md",
            "ToMATo clustering" => "examples/tomato_clustering.md",
            "Multiparameter and cubical workflows" => "examples/p2.md",
            "Changing shapes and comparing diagrams" => "examples/p3.md",
            "Fast persistence and adaptive Mapper" => "examples/performance.md",
        ],
        "API reference" => [
            "Geometry, Mapper and visualization" => "api.md",
            "Homology and inference" => "api_analysis.md",
        ],
    ],
)

include("build_showcase.jl")
include("legacy_urls.jl")

# VitePress renders an independent site for each base URL (dev, stable, tags).
for (index, _) in enumerate(eachline(joinpath(build_dir, "bases.txt")))
    site = joinpath(build_dir, string(index))
    add_legacy_urls(site)
    gallery = joinpath(site, "assets", "showcase")
    mkpath(dirname(gallery))
    cp(joinpath(@__DIR__, "src", "assets", "showcase"), gallery; force=true)
    build_showcase(gallery; prettyurls=false)
    redirect_multiparameter_manual(site)
end

if deploy
    DocumenterVitepress.deploydocs(;
        repo=repository,
        target=build_dir,
        devbranch = "main",
    )
end
