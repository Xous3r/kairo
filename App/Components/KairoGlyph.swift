import KairoTheme
import SwiftUI

/// La K pixel de Kairo, sin tarjeta: dos capas de cuadritos en una grilla de 9 × 9, la de atrás
/// corrida 0,6 hacia la izquierda en color B y encima la K en color A. Toma los colores de la
/// skin.
struct KairoGlyph: View {
    @Environment(\.skin) private var skin
    private let size: CGFloat

    init(size: CGFloat) {
        self.size = size
    }

    var body: some View {
        Canvas { context, canvasSize in
            let unit = canvasSize.width / 9
            for layer in glyphLayers {
                var path = Path()
                for cell in glyphCells {
                    path.addRect(CGRect(
                        x: (2 + cell.x + layer.shift) * unit,
                        y: (1 + cell.y) * unit,
                        width: cell.width * unit,
                        height: cell.height * unit
                    ))
                }
                context.fill(path, with: .color(skin.color(layer.token)))
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// Los cuadritos de la K en una grilla de 9 × 9 (x, y, ancho, alto), como en el lienzo.
private let glyphCells: [(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat)] = [
    (0, 0, 1, 1), (4, 0, 1, 1), (0, 1, 1, 1), (3, 1, 1, 1), (0, 2, 1, 1), (2, 2, 1, 1),
    (0, 3, 2, 1), (0, 4, 1, 1), (2, 4, 1, 1), (0, 5, 1, 1), (3, 5, 1, 1), (0, 6, 1, 1),
    (4, 6, 1, 1),
]

/// Primero la capa de atrás, corrida 0,6 hacia la izquierda en color B; encima, la K en color A.
private let glyphLayers: [(shift: CGFloat, token: SkinToken)] = [(-0.6, .b), (0, .a)]
