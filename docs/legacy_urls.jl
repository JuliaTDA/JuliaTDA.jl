"""Keep the directory-style URLs published by Documenter's HTML writer."""
function add_legacy_urls(site)
    for directory in (site, joinpath(site, "examples"))
        for filename in readdir(directory)
            endswith(filename, ".html") && filename ∉ ("index.html", "404.html") || continue
            slug = first(splitext(filename))
            target = "../$filename"
            redirect = joinpath(directory, slug, "index.html")
            write_docs_redirect(redirect, target)
        end
    end
end

function redirect_multiparameter_manual(site)
    manual = "https://juliatda.github.io/MultiparameterPersistence.jl/dev/"
    directory = joinpath(site, "multiparameter")
    write_docs_redirect(joinpath(directory, "index.html"), manual)
    for page in ("tutorial", "invariants", "measures", "practical", "api",
                 "examples/loop_window", "examples/slices_flood")
        target = manual * page * ".html"
        write_docs_redirect(joinpath(directory, page * ".html"), target)
        write_docs_redirect(joinpath(directory, page, "index.html"), target)
    end
end

function write_docs_redirect(redirect, target)
    isfile(redirect) && return
    mkpath(dirname(redirect))
    write(redirect, """
        <!doctype html>
        <html lang="en">
        <meta charset="utf-8">
        <title>JuliaTDA documentation</title>
        <link rel="canonical" href="$target">
        <script>location.replace('$target' + location.search + location.hash)</script>
        <noscript><meta http-equiv="refresh" content="0; url=$target"></noscript>
        <p><a href="$target">Continue to the documentation</a></p>
        </html>
        """)
end
