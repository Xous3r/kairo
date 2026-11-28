import KairoTheme
import SwiftUI

@main
struct KairoApp: App {
    var body: some Scene {
        WindowGroup {
            SkinCatalog.shared.defaultSkin.color(.bg)
                .ignoresSafeArea()
        }
    }
}
