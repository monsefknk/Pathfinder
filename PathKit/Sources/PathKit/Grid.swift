public struct Cell: Hashable, Sendable {
    public var row: Int
    public var col: Int
    public init(_ row: Int, _ col: Int) { self.row = row; self.col = col }

    public func manhattan(to other: Cell) -> Int { abs(row - other.row) + abs(col - other.col) }
}

public enum Tile: Equatable, Sendable {
    case open
    case wall
    /// Costs more to cross, like mud or traffic. Only Dijkstra and A* take it into account.
    case weight(Int)

    public var cost: Int {
        switch self {
        case .open: 1
        case .wall: .max
        case .weight(let w): w
        }
    }
}

public struct Grid: Equatable, Sendable {
    public let rows: Int
    public let cols: Int
    public private(set) var tiles: [Tile]

    public init(rows: Int, cols: Int) {
        self.rows = rows
        self.cols = cols
        tiles = Array(repeating: .open, count: rows * cols)
    }

    public func contains(_ c: Cell) -> Bool { c.row >= 0 && c.row < rows && c.col >= 0 && c.col < cols }

    public subscript(_ c: Cell) -> Tile {
        get { tiles[c.row * cols + c.col] }
        set { tiles[c.row * cols + c.col] = newValue }
    }

    /// Up, right, down, left — a fixed order keeps every algorithm deterministic.
    public func neighbors(of c: Cell) -> [Cell] {
        [Cell(c.row - 1, c.col), Cell(c.row, c.col + 1), Cell(c.row + 1, c.col), Cell(c.row, c.col - 1)]
            .filter { contains($0) && self[$0] != .wall }
    }

    public mutating func clear() { tiles = Array(repeating: .open, count: rows * cols) }

    /// Parses an ASCII map: `#` wall, `.` open, digits 2–9 weights. Handy for tests.
    public init(_ ascii: String) {
        let lines = ascii.split(separator: "\n").map(Array.init)
        self.init(rows: lines.count, cols: lines.first?.count ?? 0)
        for (r, line) in lines.enumerated() {
            for (c, ch) in line.enumerated() {
                if ch == "#" { self[Cell(r, c)] = .wall } else if let w = ch.wholeNumberValue, w > 1 { self[Cell(r, c)] = .weight(w) }
            }
        }
    }
}
