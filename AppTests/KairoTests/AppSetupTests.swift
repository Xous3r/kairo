import Foundation
import KairoEmulation
import Testing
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
