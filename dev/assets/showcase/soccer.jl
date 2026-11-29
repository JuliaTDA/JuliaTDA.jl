using CSV, DataFrames, MetricSpaces, MultivariateStats
using TDAmapper, TDAmapper.ImageCovers, TDAmapper.IntervalCovers, TDAmapper.Refiners
using TDAplots

function export_data(path)
    players = CSV.read(path, DataFrame)
    proxies = [:goal_scoring_proxy, :playmaking_proxy, :defensive_proxy]
    feature_cols = sort(filter(names(players)) do name
        startswith(name, "z_") && !(Symbol(name[3:end]) in proxies)
    end)
    features = permutedims(Matrix(players[:, feature_cols]))
    pca = predict(fit(PCA, features; maxoutdim=2), features)
    cover = R1Cover(vec(pca[1, :]), Uniform(length=12, expansion=0.25))
    model = classical_mapper(EuclideanSpace(features), cover, FirstEmptyBin(num_bins=10))
    pos = layout_pca(model; dim=2)
    stats = node_statistics(model, players[:, proxies])
    nodes = map(eachindex(model.C)) do i
        scores = [round(stats[Symbol(col, :_z)][i]; digits=3) for col in proxies]
        (; xy=round.(collect(pos[i]); digits=5), rows=sort(model.C[i]), scores)
    end
    edges = [[i, j] for i in eachindex(model.C) for j in (i+1):length(model.C)
             if !isdisjoint(model.C[i], model.C[j])]
    projection = [round.(collect(point); digits=5) for point in eachcol(pca)]
    features_z = Matrix(players[:, [Symbol(:z_, col) for col in proxies]])
    profiles = [round.(collect(profile); digits=3) for profile in eachrow(features_z)]
    (; nodes, edges, projection, profiles, players=[[row.player, row.team] for row in eachrow(players)])
end
