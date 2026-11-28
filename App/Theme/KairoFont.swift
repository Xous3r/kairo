import SwiftUI

/// Las letras del lienzo, que vienen dentro de la app (`UIAppFonts`): Chakra Petch para los
/// títulos, Manrope para el texto y Silkscreen para las etiquetas pixel.
enum KairoFont {
    enum Title: String, CaseIterable {
        case medium = "ChakraPetch-Medium"
        case semibold = "ChakraPetch-SemiBold"
        case bold = "ChakraPetch-Bold"
    }

    enum Text: String, CaseIterable {
        case medium = "Manrope-Medium"
        case semibold = "Manrope-SemiBold"
        case bold = "Manrope-Bold"
        case extraBold = "Manrope-ExtraBold"
    }

    enum Pixel: String, CaseIterable {
        case regular = "Silkscreen-Regular"
        case bold = "Silkscreen-Bold"
    }

    /// Títulos. Crecen con el tamaño de letra que la persona elige en el iPhone.
    static func title(_ size: CGFloat, _ weight: Title = .bold) -> Font {
        .custom(weight.rawValue, size: size, relativeTo: .title)
    }

    /// Texto. Crece con el tamaño de letra que la persona elige en el iPhone.
    static func text(_ size: CGFloat, _ weight: Text = .semibold) -> Font {
        .custom(weight.rawValue, size: size, relativeTo: .body)
    }

    /// Etiquetas pixel. Tamaño fijo, como el arte pixel que acompañan.
    static func pixel(_ size: CGFloat, _ weight: Pixel = .regular) -> Font {
        .custom(weight.rawValue, fixedSize: size)
    }

    /// Los nombres PostScript de las 9 letras incluidas.
    static let allPostScriptNames: [String] =
        Title.allCases.map(\.rawValue) + Text.allCases.map(\.rawValue) + Pixel.allCases.map(\.rawValue)
}
