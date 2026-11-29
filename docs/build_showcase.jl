# Keep the gallery and the standalone pages on the same HTML and data.
function build_showcase(directory; prettyurls)
    gallery_path = joinpath(directory, "index.html")
    gallery = read(gallery_path, String)
    migration = prettyurls ? "../../migration/index.html" : "../../migration.html"
    gallery = replace(gallery, "href=\"../../migration/\"" => "href=\"$migration\"")
    write(gallery_path, gallery)

    descriptions = Dict(
        "m87" => "Sweep through the brightness of the M87* image and see when its ring appears.",
        "soccer" => "Find a football player and inspect their Mapper groups, PCA projection and statistics.",
        "torus" => "Tune Mapper on a torus and compare the edge graph to the simplicial nerve.",
        "rhythm" => "Compare periodic, noisy and shuffled signals and trace their persistent cycles.",
        "clustering" => "Compare ToMATo partitions across merge thresholds on the same point cloud.",
        "inference" => "Compare two point samples and see how their diagram distance ranks under relabelling.",
        "dragon" => "Rotate a dragon point cloud and explore all warm timings of the Alpha benchmark.",
    )
    header = match(r"<header\b.*?</header>"s, gallery).match
    header = replace(header, "href=\"#gallery\"" => "href=\"index.html#gallery\"",
        "href=\"#performance\"" => "href=\"dragon.html\"")
    footer = match(r"<footer\b.*?</footer>"s, gallery).match

    built = Set{String}()
    for result in eachmatch(r"<!-- case:(\w+) -->\s*(.*?)\s*<!-- endcase -->"s, gallery)
        name, section = result.captures
        description = descriptions[name]
        title = match(r"<h[123][^>]*>(.*?)</h[123]>"s, section).captures[1]
        # A single page has exactly one case heading at level one.
        section = replace(section, r"<h[23] " => "<h1 ", r"</h[23]>" => "</h1>")
        section = replace(section, "href=\"#gallery\"" => "href=\"index.html#gallery\"")
        if startswith(section, "<article")
            section = "<div class=\"wrap\">\n$section\n</div>"
        end
        write(joinpath(directory, "$name.html"), """
            <!doctype html>
            <html lang="en">
            <head>
              <meta charset="utf-8">
              <meta name="viewport" content="width=device-width, initial-scale=1">
              <meta name="theme-color" content="#231734">
              <title>$title | JuliaTDA</title>
              <meta name="description" content="$description">
              <meta property="og:title" content="$title | JuliaTDA">
              <meta property="og:description" content="$description">
              <meta property="og:type" content="website">
              <link rel="stylesheet" href="showcase.css">
              <script defer src="$name-data.js"></script>
              <script defer src="showcase.js"></script>
            </head>
            <body class="single-case">
              $header
              <main>
            $section
              </main>
              $footer
            </body>
            </html>
            """)
        push!(built, name)
    end
    @assert built == Set(keys(descriptions)) "Missing showcase case markup"
end
