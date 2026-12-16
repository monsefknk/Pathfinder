# Pathfinder 🧭 — watch search algorithms think

[![CI](https://github.com/monsefknk/Pathfinder/actions/workflows/ci.yml/badge.svg)](https://github.com/monsefknk/Pathfinder/actions/workflows/ci.yml)
![Swift 6](https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white)
![iOS 17](https://img.shields.io/badge/iOS-17%2B-000?logo=apple)
![SwiftUI Canvas](https://img.shields.io/badge/SwiftUI-Canvas-0A84FF)
![License](https://img.shields.io/badge/license-MIT-lightgrey)

Draw walls and mud with your finger, generate a maze, and watch **BFS, DFS, Dijkstra, A\*** and
**Greedy Best-First** explore the grid cell by cell. The colour of each explored cell shows *when*
it was visited, so you can see the difference between a flood fill and a heuristic search at a glance.

<p align="center">
  <img src="screenshots/astar.gif" width="250" alt="A* exploring a maze step by step, then drawing the shortest path">
  <img src="screenshots/dijkstra.png" width="250" alt="Dijkstra solving a maze">
  <img src="screenshots/greedy.png" width="250" alt="Greedy best-first on random walls">
</p>

## Features

- Five algorithms with a one-line explanation of each
- Draw **walls**, **mud** (cost 5 — only Dijkstra and A\* care), move the start and goal
- Perfect-maze generator (recursive backtracker) and solvable random boards
- Live stats: cells explored, path length, path cost, whether the result is guaranteed optimal
- Speed slider; rendering with a single `Canvas` so 600+ cells animate smoothly

## PathKit

The algorithms live in a separate, dependency-free Swift package:

- **One best-first engine** — Dijkstra, A\* and Greedy differ only in how they rank the frontier (`g`, `g + h`, `h`)
- A binary **min-heap** with stable tie-breaking; A\* breaks ties toward the goal so it doesn't flood open areas
- Every search returns the *visit order* as well as the path, which is what the animation plays back

Tests check that all algorithms return connected, wall-free paths; that BFS, Dijkstra and A\* agree on
shortest length; that A\* explores fewer cells than Dijkstra; that weights change Dijkstra's route but
not BFS's; and that generated mazes are **perfect** (every open cell reachable, edges = cells − 1).

```bash
cd PathKit && swift test
```

## Running it

```bash
git clone https://github.com/monsefknk/Pathfinder.git && cd Pathfinder && open Pathfinder.xcodeproj
```

## License

MIT — see [LICENSE](LICENSE).
