import PathKit
import SwiftUI

@main
struct PathfinderApp: App {
    var body: some Scene { WindowGroup { VisualizerView() } }
}

@MainActor
@Observable
final class Visualizer {
    enum Tool: String, CaseIterable { case wall = "Wall", weight = "Mud", erase = "Erase", start = "Start", goal = "Goal"
        var symbol: String { switch self { case .wall: "square.fill"; case .weight: "drop.fill"; case .erase: "eraser"; case .start: "figure.walk"; case .goal: "flag.fill" } }
    }

    let rows = 31, cols = 19
    var grid: PathKit.Grid
    var start = Cell(1, 1)
    var goal: Cell
    var algorithm = Algorithm.aStar
    var tool = Tool.wall
    var speed = 0.6
    private(set) var visited: [Cell] = []
    private(set) var visitedSet: Set<Cell> = []
    private(set) var path: [Cell] = []
    private(set) var pathSet: Set<Cell> = []
    private(set) var result: SearchResult?
    private(set) var isRunning = false
    private var runTask: Task<Void, Never>?

    init() {
        grid = PathKit.Grid(rows: 31, cols: 19)
        goal = Cell(29, 17)
    }

    func run(animated: Bool = true) {
        runTask?.cancel()
        clearSearch()
        let result = algorithm.run(on: grid, from: start, to: goal)
        guard animated else { show(result); return }
        isRunning = true
        runTask = Task {
            // Reveal visited cells in batches so big searches still finish in a couple of seconds.
            let batch = max(1, Int(Double(result.visited.count) / (40 + 160 * (1 - speed))))
            for chunk in stride(from: 0, to: result.visited.count, by: batch) {
                guard !Task.isCancelled else { return }
                for cell in result.visited[chunk..<min(chunk + batch, result.visited.count)] { visited.append(cell); visitedSet.insert(cell) }
                try? await Task.sleep(for: .milliseconds(16))
            }
            for cell in result.path {
                guard !Task.isCancelled else { return }
                path.append(cell); pathSet.insert(cell)
                try? await Task.sleep(for: .milliseconds(Int(4 + 20 * (1 - speed))))
            }
            self.result = result
            isRunning = false
        }
    }

    private func show(_ result: SearchResult) {
        visited = result.visited; visitedSet = Set(visited)
        path = result.path; pathSet = Set(path)
        self.result = result
    }

    func clearSearch() {
        runTask?.cancel(); isRunning = false
        visited = []; visitedSet = []; path = []; pathSet = []; result = nil
    }

    func generateMaze() {
        clearSearch()
        grid = Maze.generate(rows: rows, cols: cols, seed: .random(in: 1...UInt64.max))
        start = Cell(1, 1); goal = Cell(rows - 2, cols - 2)
    }

    func scatter() {
        clearSearch()
        // Re-roll until the goal is reachable, so a random board is always solvable.
        for _ in 0..<50 {
            grid = Maze.scatter(rows: rows, cols: cols, density: 0.28, seed: .random(in: 1...UInt64.max), keep: [start, goal])
            if Algorithm.bfs.run(on: grid, from: start, to: goal).found { break }
        }
    }

    func clearAll() { clearSearch(); grid.clear() }

    func apply(at cell: Cell) {
        guard grid.contains(cell) else { return }
        if result != nil || isRunning { clearSearch() }
        switch tool {
        case .wall: if cell != start && cell != goal { grid[cell] = .wall }
        case .weight: if cell != start && cell != goal { grid[cell] = .weight(5) }
        case .erase: grid[cell] = .open
        case .start: if grid[cell] != .wall && cell != goal { start = cell }
        case .goal: if grid[cell] != .wall && cell != start { goal = cell }
        }
    }
}
