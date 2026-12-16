import Testing
@testable import PathKit

private let open10 = Grid(rows: 10, cols: 10)

@Suite struct AlgorithmTests {
    @Test(arguments: Algorithm.allCases)
    func findsAPathAndItIsConnected(algorithm: Algorithm) throws {
        let grid = Grid("""
        ..........
        .########.
        .#......#.
        .#.####.#.
        ...#..#...
        """)
        let result = algorithm.run(on: grid, from: Cell(4, 0), to: Cell(2, 4))
        #expect(result.found)
        #expect(result.path.first == Cell(4, 0) && result.path.last == Cell(2, 4))
        for (a, b) in zip(result.path, result.path.dropFirst()) { #expect(a.manhattan(to: b) == 1) }
        #expect(result.path.allSatisfy { grid[$0] != .wall })
    }

    @Test func shortestPathAlgorithmsAgreeOnOpenGrid() {
        let lengths = [Algorithm.bfs, .dijkstra, .aStar].map { $0.run(on: open10, from: Cell(0, 0), to: Cell(9, 9)).path.count }
        #expect(Set(lengths) == [19])
    }

    @Test func aStarExploresLessThanDijkstra() {
        let d = Algorithm.dijkstra.run(on: open10, from: Cell(0, 0), to: Cell(9, 9))
        let a = Algorithm.aStar.run(on: open10, from: Cell(0, 0), to: Cell(9, 9))
        #expect(a.visited.count < d.visited.count)
    }

    @Test func weightsChangeTheRoute() {
        // Going straight through the 9s costs more than walking around them.
        let grid = Grid("""
        .....
        .999.
        .....
        """)
        let bfs = Algorithm.bfs.run(on: grid, from: Cell(1, 0), to: Cell(1, 4))
        let dijkstra = Algorithm.dijkstra.run(on: grid, from: Cell(1, 0), to: Cell(1, 4))
        #expect(bfs.cost == 28)       // 9+9+9+1: BFS ignores weights
        #expect(dijkstra.cost == 6)   // around the mud
        #expect(Algorithm.aStar.run(on: grid, from: Cell(1, 0), to: Cell(1, 4)).cost == 6)
    }

    @Test(arguments: Algorithm.allCases)
    func noPath(algorithm: Algorithm) {
        let grid = Grid("..#..\n..#..\n..#..")
        let result = algorithm.run(on: grid, from: Cell(0, 0), to: Cell(0, 4))
        #expect(!result.found)
        #expect(result.visited.count == 6)   // explored everything reachable
    }

    @Test func startIsGoal() {
        #expect(Algorithm.aStar.run(on: open10, from: Cell(3, 3), to: Cell(3, 3)).path == [Cell(3, 3)])
    }
}

@Suite struct MazeTests {
    @Test(arguments: [1, 2, 3, 42] as [UInt64])
    func perfectMazeConnectsEveryOpenCell(seed: UInt64) {
        let maze = Maze.generate(rows: 21, cols: 31, seed: seed)
        let open = (0..<21).flatMap { r in (0..<31).map { Cell(r, $0) } }.filter { maze[$0] != .wall }
        let reached = Set(Algorithm.bfs.run(on: maze, from: Cell(1, 1), to: Cell(-1, -1)).visited)
        #expect(reached.count == open.count)
        // A perfect maze is a tree: edges = nodes − 1.
        let edges = open.reduce(0) { $0 + maze.neighbors(of: $1).count } / 2
        #expect(edges == open.count - 1)
    }

    @Test func sameSeedSameMaze() {
        #expect(Maze.generate(rows: 15, cols: 15, seed: 9) == Maze.generate(rows: 15, cols: 15, seed: 9))
    }

    @Test func heapPopsInOrder() {
        var heap = MinHeap<Int>()
        for p in [5, 1, 4, 1, 3, 9, 2] { heap.push(p, priority: p) }
        var out: [Int] = []
        while let x = heap.pop() { out.append(x) }
        #expect(out == [1, 1, 2, 3, 4, 5, 9])
    }
}
