import KairoTheme
import SwiftUI

@main
struct KairoApp: App {
    private let background = SkinCatalog.shared.defaultSkin[.bg]

    var body: some Scene {
        WindowGroup {
            Color(
                .sRGB,
                red: Double(background.red) / 255,
                green: Double(background.green) / 255,
                blue: Double(background.blue) / 255
            )
            .ignoresSafeArea()
        }
    }
}
