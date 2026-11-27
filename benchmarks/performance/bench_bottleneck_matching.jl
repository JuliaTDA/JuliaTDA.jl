using TDAPersistenceDiagrams
const PD = TDAPersistenceDiagrams

function read_diagram(path)
    filesize(path) % 16 == 0 || error("expected pairs of Float64 endpoints")
    points = read!(path, Matrix{Float64}(undef, 2, filesize(path) ÷ 16))
    return PersistenceDiagram([(points[1, i], points[2, i]) for i in axes(points, 2)])
end

function verify_assignment(result, left, right, metric)
    n, m = length(left), length(right)
    length(result) == n + m || error("incomplete matching")
    p, q = metric isa Bottleneck ? (Inf, Inf) : (metric.p, metric.q)
    seen = falses(n + m)
    distance = 0.0
    for (index, (i, j)) in enumerate(result.matching)
        i == index && 1 <= j <= n + m && !seen[j] || error("invalid matching indices")
        seen[j] = true
        if i <= n && j <= m
            isfinite(left[i]) == isfinite(right[j]) || error("invalid essential pair")
            cost = PD._distance(left[i], right[j], q)
        elseif i <= n
            j == m + i && isfinite(left[i]) || error("invalid left diagonal pair")
            cost = PD._distance(left[i], PD._diagonal_interval(left[i]), q)
        elseif j <= m
            i == n + j && isfinite(right[j]) || error("invalid right diagonal pair")
            cost = PD._distance(PD._diagonal_interval(right[j]), right[j], q)
        else
            cost = 0.0
        end
        distance = p == Inf ? max(distance, cost) : distance + cost^p
    end
    distance = p == Inf ? distance : distance^(1 / p)
    isapprox(distance, weight(result); rtol=p == Inf ? 0.0 : 5e-13) ||
        error("assignment weight differs from its stated distance")
    return weight(result)
end

function benchmark(path_left, path_right, repeats, metric=Bottleneck(); batch_size=1)
    left, right = read_diagram(path_left), read_diagram(path_right)
    optimum = verify_assignment(matching(metric, left, right), left, right, metric)
    for _ in 1:repeats
        GC.gc()
        sample = @timed [matching(metric, left, right) for _ in 1:batch_size]
        for result in sample.value
            verify_assignment(result, left, right, metric) === optimum ||
                error("distance changed between calls")
        end
        println("sample\t", sample.time / batch_size, '\t', sample.bytes ÷ batch_size, '\t', optimum)
    end
    println("version\t", VERSION)
end

if abspath(PROGRAM_FILE) == @__FILE__
    wasserstein = length(ARGS) >= 5
    metric = wasserstein ? Wasserstein(parse.(Float64, ARGS[4:5])...) : Bottleneck()
    batch_arg = wasserstein ? 6 : 4
    batch_size = length(ARGS) >= batch_arg ? parse(Int, ARGS[batch_arg]) : 1
    benchmark(ARGS[1], ARGS[2], parse(Int, ARGS[3]), metric; batch_size)
end
