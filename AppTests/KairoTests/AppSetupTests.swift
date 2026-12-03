import Foundation
import KairoEmulation
import KairoTestSupport
import Testing
import UniformTypeIdentifiers
@testable import Kairo

@Test func darkPortraitAndNamedKairo() throws {
    let info = try #require(Bundle.main.infoDictionary)
    #expect(info["CFBundleDisplayName"] as? String == "Kairo")
    #expect(info["UIUserInterfaceStyle"] as? String == "Dark")
    #expect(info["UISupportedInterfaceOrientations"] as? [String] == ["UIInterfaceOrientationPortrait"])
}

@Test(arguments: CoreID.allCases)
func coreIsEmbeddedAndLoads(_ id: CoreID) {
    guard case .available(let version) = CoreAvailability.check(id, at: CoreLocator.bundledCoreURL(for: id)) else {
        Issue.record("\(id.displayName) no carga dentro de la app")
        return
    }
    #expect(!version.isEmpty)
}

/// Kairo declara la extensión .gba, así la app Archivos deja elegir esos juegos.
@Test func declaresTheGBAType() {
    let identifier = UTType(filenameExtension: "gba")?.identifier
    #expect(identifier == "app.kairo.juego.gba")
}

/// Desde que arranca, la app manda al registro del sistema lo que escriben los núcleos.
@Test func sendsCoreMessagesToTheSystemLog() async throws {
    let entry = try await SystemLog.entry(containing: "Los mensajes de los núcleos van al registro del sistema")
    let category = entry?.category
    #expect(category == "nucleo")
}
