import KairoTheme
import SwiftUI

/// La K pixel del encabezado de Inicio: dos capas de cuadritos, la de atrás corrida 0,6 px
/// hacia la izquierda, sobre una tarjeta redondeada. Toma los colores de la skin.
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
                Canvas { context, canvasSize in
                    let unit = canvasSize.width / 9
                    for layer in logoLayers {
                        var path = Path()
                        for cell in logoCells {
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
                .frame(width: size * 27 / 44, height: size * 27 / 44)
            }
            .accessibilityHidden(true)
    }
}

/// Los cuadritos de la K en una grilla de 9 × 9 (x, y, ancho, alto), como en el lienzo.
private let logoCells: [(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat)] = [
    (0, 0, 1, 1), (4, 0, 1, 1), (0, 1, 1, 1), (3, 1, 1, 1), (0, 2, 1, 1), (2, 2, 1, 1),
    (0, 3, 2, 1), (0, 4, 1, 1), (2, 4, 1, 1), (0, 5, 1, 1), (3, 5, 1, 1), (0, 6, 1, 1),
    (4, 6, 1, 1),
]

/// Primero la capa de atrás, corrida 0,6 hacia la izquierda en color B; encima, la K en color A.
private let logoLayers: [(shift: CGFloat, token: SkinToken)] = [(-0.6, .b), (0, .a)]
