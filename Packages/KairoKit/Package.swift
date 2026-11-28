// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "KairoKit",
    defaultLocalization: "es",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "KairoEmulation", targets: ["KairoEmulation"]),
    ],
    targets: [
        .target(name: "LibretroC"),
        .target(name: "KairoEmulation", dependencies: ["LibretroC"]),
        .testTarget(name: "LibretroCTests", dependencies: ["LibretroC"]),
        .testTarget(name: "KairoEmulationTests", dependencies: ["KairoEmulation"]),
    ]
)
