import Foundation
import KairoEmulation
import Testing

/// Los núcleos tienen estado global: todo lo que abre una sesión vive en extensiones de esta
/// suite y corre de a una prueba.
@Suite(.serialized) struct OneCoreAtATime {}

/// El dylib de mGBA para Mac que deja Cores/build-cores.sh.
let mgbaURL = CoreLocator.macOSDylibURL(for: .mgba, in: coresDir)

/// Carpetas de sistema y de partidas nuevas, dentro de una carpeta temporal.
func tempDirectories() throws -> EmulationDirectories {
    let root = FileManager.default.temporaryDirectory
        .appendingPathComponent("kairo-\(UUID().uuidString)", isDirectory: true)
    let system = root.appendingPathComponent("Sistema", isDirectory: true)
    let saves = root.appendingPathComponent("Partidas", isDirectory: true)
    try FileManager.default.createDirectory(at: system, withIntermediateDirectories: true)
    try FileManager.default.createDirectory(at: saves, withIntermediateDirectories: true)
    return EmulationDirectories(system: system, saves: saves)
}
