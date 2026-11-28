import Foundation
import KairoEmulation
import Testing

/// Los dylibs de Mac que deja Cores/build-cores.sh. La raíz del repositorio está
/// cinco carpetas arriba de este archivo.
let coresDir: URL = {
    var url = URL(fileURLWithPath: #filePath)
    for _ in 0..<5 { url.deleteLastPathComponent() }
    return url.appendingPathComponent("Cores/build/macos", isDirectory: true)
}()

private func info(_ id: CoreID) throws -> CoreSystemInfo {
    // La biblioteca se cierra al salir: la información tiene que quedar copiada.
    try LibretroCoreLibrary(url: CoreLocator.macOSDylibURL(for: id, in: coresDir)).systemInfo()
}

@Test(arguments: CoreID.allCases)
func reportsLibretroAPIVersion1(_ id: CoreID) throws {
    let library = try LibretroCoreLibrary(url: CoreLocator.macOSDylibURL(for: id, in: coresDir))
    #expect(library.apiVersion == 1)
}

@Test func namesExtensionsAndPaths() throws {
    let mgba = try info(.mgba)
    #expect(mgba.libraryName == "mGBA")
    #expect(mgba.validExtensions.contains("gba"))

    let nestopia = try info(.nestopia)
    #expect(nestopia.libraryName == "Nestopia")
    #expect(nestopia.validExtensions.contains("nes"))
    #expect(nestopia.needsFullPath == false)

    let bsnes = try info(.bsnes)
    #expect(bsnes.libraryName == "bsnes")
    #expect(Set(["sfc", "smc"]).isSubset(of: Set(bsnes.validExtensions)))
    #expect(bsnes.needsFullPath == true)

    for core in [mgba, nestopia, bsnes] {
        #expect(!core.libraryVersion.isEmpty, "\(core.libraryName) no dice su versión")
    }
}

@Test func missingFileThrowsOpenFailed() {
    let error = #expect(throws: CoreLoadError.self) {
        try LibretroCoreLibrary(url: URL(fileURLWithPath: "/no/existe.dylib"))
    }
    guard case .openFailed = error else {
        Issue.record("se esperaba openFailed y llegó \(String(describing: error))")
        return
    }
}

@Test func availability() throws {
    #expect(CoreAvailability.check(.mgba, at: nil) == .unavailable)

    let text = FileManager.default.temporaryDirectory
        .appendingPathComponent("kairo-no-es-un-nucleo-\(UUID().uuidString).dylib")
    try Data("hola".utf8).write(to: text)
    defer { try? FileManager.default.removeItem(at: text) }
    #expect(CoreAvailability.check(.mgba, at: text) == .unavailable)

    let nestopia = CoreLocator.macOSDylibURL(for: .nestopia, in: coresDir)
    #expect(CoreAvailability.check(.mgba, at: nestopia) == .unavailable)

    let bsnes = CoreLocator.macOSDylibURL(for: .bsnes, in: coresDir)
    guard case .available(let version) = CoreAvailability.check(.bsnes, at: bsnes) else {
        Issue.record("bsnes debería abrir y decir su versión")
        return
    }
    #expect(!version.isEmpty)
}
