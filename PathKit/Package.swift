// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "PathKit",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "PathKit", targets: ["PathKit"])],
    targets: [
        .target(name: "PathKit"),
        .testTarget(name: "PathKitTests", dependencies: ["PathKit"]),
    ]
)
