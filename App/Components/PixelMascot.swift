import KairoTheme
import SwiftUI

/// La mascota pixel del lienzo (`svg.bob` en Coleccion.dc.html): un cartucho con cara, en una
/// grilla de 16 × 18 cuadritos de 3 pt. El borde y los ojos van en el color de fondo, la
/// pantalla en color B y el cuerpo en #ECE6F7, igual en todas las skins.
struct PixelMascot: View {
    @Environment(\.skin) private var skin

    var body: some View {
        Canvas { context, size in
            let unit = size.width / 16
            for layer in mascotLayers {
                var path = Path()
                for cell in layer.cells {
                    path.addRect(CGRect(
                        x: cell.x * unit,
                        y: cell.y * unit,
                        width: cell.width * unit,
                        height: cell.height * unit
                    ))
                }
                context.fill(path, with: .color(layer.ink.color(in: skin)))
            }
        }
        .frame(width: 48, height: 54)
        .accessibilityHidden(true)
    }
}

/// El color de una capa: uno de la skin o el del cuerpo.
private enum MascotInk {
    case token(SkinToken)
    case body

    func color(in skin: Skin) -> Color {
        switch self {
        case .token(let token): skin.color(token)
        case .body: Color(RGBColor(red: 0xEC, green: 0xE6, blue: 0xF7))
        }
    }
}

/// Las capas en el orden del lienzo, cada una con sus cuadritos (x, y, ancho, alto).
private let mascotLayers: [(ink: MascotInk, cells: [(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat)])] = [
    (.token(.bg), [
        (2, 0, 10, 1), (2, 1, 1, 14), (13, 2, 1, 13), (2, 15, 12, 1),
        (3, 17, 3, 1), (10, 17, 3, 1), (4, 16, 2, 1), (10, 16, 2, 1),
    ]),
    (.body, [(3, 1, 9, 14), (12, 2, 1, 13)]),
    (.token(.b), [(5, 6, 6, 6)]),
    (.token(.bg), [(6, 7, 1, 2), (9, 7, 1, 2)]),
]
