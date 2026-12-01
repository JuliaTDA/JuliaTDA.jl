# An edge-node link-cut forest maintains the bottleneck level of each path.
struct _ComponentForest
    left::Vector{Int32}
    right::Vector{Int32}
    parent::Vector{Int32}
    maximum::Vector{UInt64}
    keys::Vector{UInt64}
    reversed::Vector{Bool}
    stack::Vector{Int}
end

function _ComponentForest(n)
    nodes = 2n
    return _ComponentForest(zeros(Int32, nodes), zeros(Int32, nodes), zeros(Int32, nodes),
        zeros(UInt64, nodes + 1), zeros(UInt64, nodes), fill(false, nodes), Vector{Int}(undef, nodes))
end

@inline function _forest_top(f, node, parent)
    @inbounds return parent == 0 || (f.left[parent] != node && f.right[parent] != node)
end

@inline function _forest_pull!(f, node)
    @inbounds begin
        a, b = Int(f.left[node]), Int(f.right[node])
        # The extra first entry is the maximum for a missing child.
        f.maximum[node + 1] = max(f.keys[node], f.maximum[a + 1], f.maximum[b + 1])
    end
    return nothing
end

@inline function _forest_flip!(f, node)
    @inbounds if node != 0
        f.left[node], f.right[node] = f.right[node], f.left[node]
        f.reversed[node] = !f.reversed[node]
    end
    return nothing
end

@inline function _forest_push!(f, node)
    @inbounds if f.reversed[node]
        _forest_flip!(f, f.left[node])
        _forest_flip!(f, f.right[node])
        f.reversed[node] = false
    end
    return nothing
end

@inline function _forest_rotate!(f, node, parent)
    @inbounds begin
        grandparent = Int(f.parent[parent])
        if !_forest_top(f, parent, grandparent)
            if f.left[grandparent] == parent
                f.left[grandparent] = node
            else
                f.right[grandparent] = node
            end
        end
        if f.left[parent] == node
            subtree = Int(f.right[node])
            f.left[parent] = subtree
            f.right[node] = parent
        else
            subtree = Int(f.left[node])
            f.right[parent] = subtree
            f.left[node] = parent
        end
        subtree != 0 && (f.parent[subtree] = parent)
        f.parent[parent] = node
        f.parent[node] = grandparent
        # Refresh the node moved down. The splayed node is refreshed once
        # it reaches the auxiliary root.
        _forest_pull!(f, parent)
    end
    return nothing
end

function _forest_splay!(f, node)
    @inbounds begin
        if _forest_top(f, node, f.parent[node])
            _forest_push!(f, node)
            return nothing
        end
        top, depth = node, 1
        f.stack[1] = top
        while !_forest_top(f, top, f.parent[top])
            top = Int(f.parent[top])
            depth += 1
            f.stack[depth] = top
        end
        for i in depth:-1:1
            _forest_push!(f, f.stack[i])
        end
        parent = Int(f.parent[node])
        while !_forest_top(f, node, parent)
            grandparent = Int(f.parent[parent])
            if !_forest_top(f, parent, grandparent)
                same_side = (f.left[parent] == node) == (f.left[grandparent] == parent)
                if same_side
                    _forest_rotate!(f, parent, grandparent)
                else
                    _forest_rotate!(f, node, parent)
                end
            end
            _forest_rotate!(f, node, Int(f.parent[node]))
            parent = Int(f.parent[node])
        end
        _forest_pull!(f, node)
    end
    return nothing
end

function _forest_access!(f, node)
    @inbounds begin
        child = 0
        root = node
        while root != 0
            _forest_splay!(f, root)
            f.right[root] = child
            _forest_pull!(f, root)
            child, root = root, Int(f.parent[root])
        end
        _forest_splay!(f, node)
    end
    return nothing
end

@inline function _forest_make_root!(f, node)
    _forest_access!(f, node)
    _forest_flip!(f, node)
    return nothing
end

# After exposing the path between the new edge's endpoints, an old edge
# on the path has both its neighbors in the same auxiliary tree.
function _forest_remove_edge!(f, node)
    _forest_splay!(f, node)
    @inbounds begin
        a, b = Int(f.left[node]), Int(f.right[node])
        @boundscheck @assert a != 0 && b != 0 && f.parent[node] == 0
        f.parent[a] = f.parent[b] = 0
        f.left[node] = f.right[node] = 0
    end
    return nothing
end

function _forest_link_edge!(f, edge, u, v, weight)
    _forest_make_root!(f, u)
    _forest_make_root!(f, v)
    @inbounds begin
        # Compare by level and recover the edge ID without an indirect read.
        key = (UInt64(weight) << 32) | UInt64(edge)
        f.keys[edge] = key
        f.maximum[edge + 1] = key
        f.reversed[edge] = false
        f.parent[u] = f.parent[v] = edge
    end
    return nothing
end

function _component_contract(vertices, edges, endpoints, nx, ny)
    n = length(vertices)
    parents = collect(1:n)
    sizes = ones(Int, n)
    @inbounds for i in eachindex(edges)
        grade = edges[i]
        grade[1] <= nx && grade[2] <= ny || continue
        u, v = endpoints[i]
        vertices[u] == vertices[v] == grade && _join_components!(parents, sizes, u, v)
    end

    # Contract equal-grade components first. Each remaining parent arc
    # strictly lowers the grade, so the chosen edges form a forest.
    lower = zeros(Int, n)
    @inbounds for i in eachindex(edges)
        grade = edges[i]
        grade[1] <= nx && grade[2] <= ny || continue
        u, v = endpoints[i]
        if vertices[u] == grade && vertices[v] != grade
            lower[_component_root!(parents, u)] = _component_root!(parents, v)
        elseif vertices[v] == grade && vertices[u] != grade
            lower[_component_root!(parents, v)] = _component_root!(parents, u)
        end
    end
    @inbounds for v in 1:n
        lower[v] != 0 && (parents[v] = lower[v])
    end
    @inbounds for v in 1:n
        parents[v] = _component_root!(parents, v)
    end
    return parents
end

# After contracting edges at a vertex's grade, an insertion that improves
# connectivity gives one relation. A finite previous merge level gives the
# syzygy. See Luo, Morozov and Scoccola, arXiv:2410.22242, Algorithm 4.
function _dynamic_component_betti(vertices, edges, endpoints, nx, ny)
    beta0, beta1, beta2 = zeros(Int, nx, ny), zeros(Int, nx, ny), zeros(Int, nx, ny)
    labels = _component_contract(vertices, edges, endpoints, nx, ny)
    n = length(vertices)
    @inbounds for v in eachindex(labels)
        x, y = vertices[v]
        if labels[v] == v && x <= nx && y <= ny
            beta0[x, y] += 1
        end
    end
    order = Int[]
    sizehint!(order, length(edges))
    @inbounds for i in eachindex(edges)
        x, y = edges[i]
        u, v = endpoints[i]
        if x <= nx && y <= ny && labels[u] != labels[v]
            push!(order, i)
        end
    end
    sort!(order; by=i -> @inbounds((edges[i][1] - 1) * ny + edges[i][2]))

    forest = _ComponentForest(n)
    parents = collect(1:n)
    sizes = ones(Int, n)
    slots = 0
    @inbounds for i in order
        x, y = edges[i]
        a, b = endpoints[i]
        u, v = labels[a], labels[b]
        if _join_components!(parents, sizes, u, v)
            slots += 1
            edge = slots + n
        else
            _forest_make_root!(forest, u)
            _forest_access!(forest, v)
            key = forest.maximum[v + 1]
            edge = Int(key & 0xffffffff)
            bottleneck = Int(key >>> 32)
            bottleneck <= y && continue
            # Replacing the heaviest edge lowers the first level connecting
            # these endpoints. The old connection yields a syzygy.
            beta2[x, bottleneck] += 1
            _forest_remove_edge!(forest, edge)
        end
        _forest_link_edge!(forest, edge, u, v, y)
        beta1[x, y] += 1
    end
    return beta0, beta1, beta2
end
