/// Everything needed to animate a search: the order cells were explored and the final path.
public struct SearchResult: Equatable, Sendable {
    public var visited: [Cell]
    public var path: [Cell]
    public var cost: Int
    public var found: Bool { !path.isEmpty }
}

public enum Algorithm: String, CaseIterable, Identifiable, Sendable {
    case bfs = "Breadth-First"
    case dfs = "Depth-First"
    case dijkstra = "Dijkstra"
    case aStar = "A*"
    case greedy = "Greedy Best-First"

    public var id: String { rawValue }

    public var guaranteesShortest: Bool { self == .dijkstra || self == .aStar }
    public var usesWeights: Bool { self == .dijkstra || self == .aStar }

    public var summary: String {
        switch self {
        case .bfs: "Explores in rings. Shortest path when every step costs the same."
        case .dfs: "Dives as deep as it can first. Finds *a* path, rarely the best."
        case .dijkstra: "Expands the cheapest frontier first. Always shortest, respects weights."
        case .aStar: "Dijkstra plus a distance-to-goal guess. Shortest, and usually much faster."
        case .greedy: "Rushes toward the goal using only the guess. Fast, not always shortest."
        }
    }

    public func run(on grid: Grid, from start: Cell, to goal: Cell) -> SearchResult {
        switch self {
        case .bfs: Search.bfs(grid, start, goal)
        case .dfs: Search.dfs(grid, start, goal)
        case .dijkstra: Search.bestFirst(grid, start, goal) { g, _ in g }
        // Ties on f = g + h are broken toward the goal (smaller h), which keeps A* from flooding open areas.
        case .aStar: Search.bestFirst(grid, start, goal) { g, c in (g + c.manhattan(to: goal)) * 1_000_000 + c.manhattan(to: goal) }
        case .greedy: Search.bestFirst(grid, start, goal) { _, c in c.manhattan(to: goal) }
        }
    }
}

enum Search {
    static func bfs(_ grid: Grid, _ start: Cell, _ goal: Cell) -> SearchResult {
        var queue = [start], head = 0
        var parent: [Cell: Cell] = [:]
        var seen: Set<Cell> = [start]
        var visited: [Cell] = []
        while head < queue.count {
            let cell = queue[head]; head += 1
            visited.append(cell)
            if cell == goal { break }
            for next in grid.neighbors(of: cell) where seen.insert(next).inserted {
                parent[next] = cell
                queue.append(next)
            }
        }
        return finish(grid, start, goal, parent, visited)
    }

    static func dfs(_ grid: Grid, _ start: Cell, _ goal: Cell) -> SearchResult {
        var stack = [start]
        var parent: [Cell: Cell] = [:]
        var seen: Set<Cell> = []
        var visited: [Cell] = []
        while let cell = stack.popLast() {
            guard seen.insert(cell).inserted else { continue }
            visited.append(cell)
            if cell == goal { break }
            for next in grid.neighbors(of: cell).reversed() where !seen.contains(next) {
                parent[next] = cell
                stack.append(next)
            }
        }
        return finish(grid, start, goal, parent, visited)
    }

    /// Dijkstra, A* and Greedy differ only in how they rank the frontier.
    static func bestFirst(_ grid: Grid, _ start: Cell, _ goal: Cell, priority: (Int, Cell) -> Int) -> SearchResult {
        var heap = MinHeap<Cell>()
        var cost: [Cell: Int] = [start: 0]
        var parent: [Cell: Cell] = [:]
        var closed: Set<Cell> = []
        var visited: [Cell] = []
        heap.push(start, priority: priority(0, start))
        while let cell = heap.pop() {
            guard closed.insert(cell).inserted else { continue }
            visited.append(cell)
            if cell == goal { break }
            for next in grid.neighbors(of: cell) where !closed.contains(next) {
                let g = cost[cell]! + grid[next].cost
                if g < cost[next, default: .max] {
                    cost[next] = g
                    parent[next] = cell
                    heap.push(next, priority: priority(g, next))
                }
            }
        }
        return finish(grid, start, goal, parent, visited)
    }

    static func finish(_ grid: Grid, _ start: Cell, _ goal: Cell, _ parent: [Cell: Cell], _ visited: [Cell]) -> SearchResult {
        guard start == goal || parent[goal] != nil else { return SearchResult(visited: visited, path: [], cost: 0) }
        var path = [goal]
        while let p = parent[path.last!] { path.append(p) }
        path.reverse()
        let cost = path.dropFirst().reduce(0) { $0 + grid[$1].cost }
        return SearchResult(visited: visited, path: path, cost: cost)
    }
}

/// A binary min-heap. Ties break by insertion order so results are stable.
struct MinHeap<Element> {
    private var items: [(priority: Int, order: Int, element: Element)] = []
    private var counter = 0

    var isEmpty: Bool { items.isEmpty }

    mutating func push(_ element: Element, priority: Int) {
        items.append((priority, counter, element)); counter += 1
        var i = items.count - 1
        while i > 0 {
            let parent = (i - 1) / 2
            guard less(i, parent) else { break }
            items.swapAt(i, parent); i = parent
        }
    }

    mutating func pop() -> Element? {
        guard !items.isEmpty else { return nil }
        items.swapAt(0, items.count - 1)
        let top = items.removeLast().element
        var i = 0
        while true {
            let l = 2 * i + 1, r = l + 1
            var smallest = i
            if l < items.count, less(l, smallest) { smallest = l }
            if r < items.count, less(r, smallest) { smallest = r }
            if smallest == i { break }
            items.swapAt(i, smallest); i = smallest
        }
        return top
    }

    private func less(_ a: Int, _ b: Int) -> Bool {
        (items[a].priority, items[a].order) < (items[b].priority, items[b].order)
    }
}
