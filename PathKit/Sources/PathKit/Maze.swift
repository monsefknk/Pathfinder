public enum Maze {
    /// A perfect maze (exactly one route between any two open cells) using an iterative
    /// recursive-backtracker. Open cells sit on odd coordinates; walls fill the rest.
    public static func generate(rows: Int, cols: Int, seed: UInt64) -> Grid {
        var rng = SplitMix64(seed: seed)
        var grid = Grid(rows: rows, cols: cols)
        for r in 0..<rows { for c in 0..<cols { grid[Cell(r, c)] = .wall } }
        guard rows >= 3, cols >= 3 else { return grid }
        let start = Cell(1, 1)
        grid[start] = .open
        var stack = [start]
        while let cell = stack.last {
            let options = [(-2, 0), (0, 2), (2, 0), (0, -2)]
                .map { Cell(cell.row + $0.0, cell.col + $0.1) }
                .filter { $0.row > 0 && $0.row < rows - 1 && $0.col > 0 && $0.col < cols - 1 && grid[$0] == .wall }
            guard !options.isEmpty else { stack.removeLast(); continue }
            let next = options[Int(rng.next() % UInt64(options.count))]
            grid[Cell((cell.row + next.row) / 2, (cell.col + next.col) / 2)] = .open
            grid[next] = .open
            stack.append(next)
        }
        return grid
    }

    /// Scatter walls at random, keeping `keep` cells open.
    public static func scatter(rows: Int, cols: Int, density: Double, seed: UInt64, keep: Set<Cell>) -> Grid {
        var rng = SplitMix64(seed: seed)
        var grid = Grid(rows: rows, cols: cols)
        for r in 0..<rows { for c in 0..<cols where !keep.contains(Cell(r, c)) {
            if Double(rng.next() % 1000) / 1000 < density { grid[Cell(r, c)] = .wall }
        } }
        return grid
    }
}

struct SplitMix64 {
    var state: UInt64
    init(seed: UInt64) { state = seed }
    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
}
