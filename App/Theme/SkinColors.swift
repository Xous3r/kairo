import KairoTheme
import SwiftUI

extension Color {
    /// El color tal cual lo escribe el lienzo, en sRGB.
    init(_ rgb: RGBColor) {
        self.init(.sRGB, red: Double(rgb.red) / 255, green: Double(rgb.green) / 255, blue: Double(rgb.blue) / 255)
    }
}

extension Skin {
    func color(_ token: SkinToken) -> Color {
        Color(self[token])
    }
}

extension EnvironmentValues {
    /// La skin con la que se pinta la app.
    @Entry var skin: Skin = SkinCatalog.shared.defaultSkin
}
