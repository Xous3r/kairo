import Foundation
import KairoEmulation
import KairoTestSupport
import Testing
import UIKit
import UniformTypeIdentifiers
@testable import Kairo

/// Kairo acepta estar de pie y acostado, pero solo gira con un juego abierto (abajo).
@Test func darkRotatableAndNamedKairo() throws {
    let info = try #require(Bundle.main.infoDictionary)
    #expect(info["CFBundleDisplayName"] as? String == "Kairo")
    #expect(info["UIUserInterfaceStyle"] as? String == "Dark")
    #expect(
        info["UISupportedInterfaceOrientations"] as? [String] == [
            "UIInterfaceOrientationPortrait", "UIInterfaceOrientationLandscapeLeft",
            "UIInterfaceOrientationLandscapeRight",
        ])
}

/// Sin un juego abierto, el delegado de la app solo deja la pantalla de pie.
@MainActor @Test func onlyPortraitOutsideAGame() {
    let delegate = AppDelegate()
    #expect(delegate.application(.shared, supportedInterfaceOrientationsFor: nil) == .portrait)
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
