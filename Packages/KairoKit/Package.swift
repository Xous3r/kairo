// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "KairoKit",
    defaultLocalization: "es",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "KairoEmulation", targets: ["KairoEmulation"]),
        .library(name: "KairoTheme", targets: ["KairoTheme"]),
    ],
    targets: [
        .target(name: "LibretroC"),
        .target(name: "KairoEmulation", dependencies: ["LibretroC"]),
        .target(name: "KairoTheme", resources: [.copy("Resources/skins.json")]),
        .testTarget(name: "LibretroCTests", dependencies: ["LibretroC"]),
        .testTarget(name: "KairoEmulationTests", dependencies: ["KairoEmulation"]),
        .testTarget(name: "KairoThemeTests", dependencies: ["KairoTheme"]),
    ]
)
