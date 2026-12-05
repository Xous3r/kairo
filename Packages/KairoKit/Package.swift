// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "KairoKit",
    defaultLocalization: "es",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "KairoEmulation", targets: ["KairoEmulation"]),
        .library(name: "KairoTheme", targets: ["KairoTheme"]),
        // Solo para pruebas: las ROMs mínimas que generan las pruebas. No va dentro de la app.
        .library(name: "KairoTestSupport", targets: ["KairoTestSupport"]),
    ],
    targets: [
        .target(name: "LibretroC"),
        .target(name: "KairoEmulation", dependencies: ["LibretroC"]),
        .target(name: "KairoTheme", resources: [.copy("Resources/skins.json")]),
        .target(name: "KairoTestSupport"),
        .testTarget(name: "LibretroCTests", dependencies: ["LibretroC"]),
        .testTarget(name: "KairoEmulationTests", dependencies: ["KairoEmulation", "KairoTestSupport", "LibretroC"]),
        .testTarget(name: "KairoThemeTests", dependencies: ["KairoTheme"]),
    ]
)
