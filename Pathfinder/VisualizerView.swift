import PathKit
import SwiftUI

struct VisualizerView: View {
    @State private var model = Visualizer()

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                Picker("Algorithm", selection: $model.algorithm) {
                    ForEach(Algorithm.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.menu)
                .frame(maxWidth: .infinity, alignment: .leading)
                .onChange(of: model.algorithm) { model.clearSearch() }

                Text(.init(model.algorithm.summary))
                    .font(.footnote).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)

                GridCanvas(model: model)

                stats

                HStack {
                    ForEach(Visualizer.Tool.allCases, id: \.self) { tool in
                        Button { model.tool = tool } label: {
                            VStack(spacing: 2) {
                                Image(systemName: tool.symbol)
                                Text(tool.rawValue).font(.caption2)
                            }
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .foregroundStyle(model.tool == tool ? Color.white : .primary)
                            .background(model.tool == tool ? Color.accentColor : Color(.tertiarySystemFill), in: .rect(cornerRadius: 10))
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(model.tool == tool ? .isSelected : [])
                    }
                }

                HStack(spacing: 12) {
                    Image(systemName: "tortoise.fill").foregroundStyle(.secondary)
                    Slider(value: $model.speed).accessibilityLabel("Animation speed")
                    Image(systemName: "hare.fill").foregroundStyle(.secondary)
                    Button(model.isRunning ? "Running…" : "Visualize", systemImage: "play.fill") { model.run() }
                        .buttonStyle(.borderedProminent)
                        .disabled(model.isRunning)
                }
            }
            .padding()
            .navigationTitle("Pathfinder")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                Menu("Board", systemImage: "square.grid.3x3") {
                    Button("Generate Maze", systemImage: "square.grid.3x3.topleft.filled") { model.generateMaze() }
                    Button("Random Walls", systemImage: "dice") { model.scatter() }
                    Button("Clear Path", systemImage: "eraser") { model.clearSearch() }
                    Button("Clear Board", systemImage: "trash", role: .destructive) { model.clearAll() }
                }
            }
            .sensoryFeedback(.success, trigger: model.result?.found == true)
            .task {
                let args = ProcessInfo.processInfo.arguments
                guard args.contains("-demo") else { return }
                if args.contains("dijkstra") { model.algorithm = .dijkstra }
                if args.contains("greedy") { model.algorithm = .greedy }
                // Recording mode: wait for the launch animation to finish, then play at a brisk speed.
                if args.contains("-animate") { model.speed = 0.85 }
                try? await Task.sleep(for: .milliseconds(args.contains("-animate") ? 1500 : 300))
                if args.contains("greedy") { model.scatter() } else { model.generateMaze() }
                model.run(animated: args.contains("-animate"))
            }
        }
    }

    @ViewBuilder private var stats: some View {
        HStack {
            stat("Explored", model.result.map { "\($0.visited.count)" } ?? (model.visited.isEmpty ? "–" : "\(model.visited.count)"))
            stat("Path", model.result.map { $0.found ? "\($0.path.count)" : "none" } ?? "–")
            stat("Cost", model.result.map { $0.found ? "\($0.cost)" : "–" } ?? "–")
            stat("Optimal", model.algorithm.guaranteesShortest ? "Yes" : "No")
        }
    }

    private func stat(_ title: String, _ value: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.headline.monospacedDigit()).contentTransition(.numericText())
            Text(title).font(.caption2).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}

/// Draws the grid with Canvas (one draw call per frame, fast even at 600 cells) and handles painting.
struct GridCanvas: View {
    let model: Visualizer

    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width / CGFloat(model.cols), geo.size.height / CGFloat(model.rows))
            let origin = CGPoint(x: (geo.size.width - size * CGFloat(model.cols)) / 2, y: (geo.size.height - size * CGFloat(model.rows)) / 2)
            Canvas { context, _ in
                let total = max(model.visited.count, 1)
                for r in 0..<model.rows {
                    for c in 0..<model.cols {
                        let cell = Cell(r, c)
                        let rect = CGRect(x: origin.x + CGFloat(c) * size, y: origin.y + CGFloat(r) * size, width: size, height: size).insetBy(dx: 0.5, dy: 0.5)
                        let shape = Path(roundedRect: rect, cornerRadius: size * 0.2)
                        switch model.grid[cell] {
                        case .wall: context.fill(shape, with: .color(.primary.opacity(0.85)))
                        case .weight: context.fill(shape, with: .color(.brown.opacity(0.45)))
                        case .open: context.fill(shape, with: .color(Color(.tertiarySystemFill)))
                        }
                        if model.pathSet.contains(cell) {
                            context.fill(shape, with: .color(.yellow))
                        } else if model.visitedSet.contains(cell) {
                            // Colour shifts from teal to purple in exploration order.
                            let t = Double(model.visited.firstIndex(of: cell) ?? 0) / Double(total)
                            context.fill(shape, with: .color(Color(hue: 0.5 + 0.25 * t, saturation: 0.6, brightness: 0.9).opacity(0.75)))
                        }
                    }
                }
                for (cell, symbol, color) in [(model.start, "figure.walk", Color.green), (model.goal, "flag.fill", Color.red)] {
                    let rect = CGRect(x: origin.x + CGFloat(cell.col) * size, y: origin.y + CGFloat(cell.row) * size, width: size, height: size)
                    context.fill(Path(roundedRect: rect, cornerRadius: size * 0.25), with: .color(color))
                    context.draw(Image(systemName: symbol), in: rect.insetBy(dx: size * 0.2, dy: size * 0.2))
                }
            }
            .gesture(DragGesture(minimumDistance: 0).onChanged { value in
                let c = Int((value.location.x - origin.x) / size), r = Int((value.location.y - origin.y) / size)
                model.apply(at: Cell(r, c))
            })
            .accessibilityLabel("Grid, \(model.rows) by \(model.cols). Drag to draw.")
        }
        .aspectRatio(CGFloat(model.cols) / CGFloat(model.rows), contentMode: .fit)
    }
}
