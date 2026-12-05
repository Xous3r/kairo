import SwiftUI

/// La K pixel del encabezado de Inicio sobre una tarjeta redondeada. Toma los colores de la skin.
struct KairoLogo: View {
    @Environment(\.skin) private var skin
    private let size: CGFloat

    init(size: CGFloat = 44) {
        self.size = size
    }

    var body: some View {
        RoundedRectangle(cornerRadius: size * 14 / 44)
            .fill(skin.color(.s))
            .frame(width: size, height: size)
            .overlay {
                KairoGlyph(size: size * 27 / 44)
            }
            .accessibilityHidden(true)
    }
}
