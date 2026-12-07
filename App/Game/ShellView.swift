import KairoTheme
import SwiftUI

/// La carcasa transparente de la pantalla de juego, del tamaño de su lienzo: el fondo `shd`, el
/// circuito, el tinte de la skin (`sh` del 82 % arriba al 60 % abajo), la rejilla del parlante y
/// el brillo del plástico. Es solo dibujo.
struct ShellView: View {
    @Environment(\.skin) private var skin
    private let guts: ShellGuts
    private let grill: CGRect?
    private let canvasSize: CGSize

    init(guts: ShellGuts, grill: CGRect?, canvasSize: CGSize) {
        self.guts = guts
        self.grill = grill
        self.canvasSize = canvasSize
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            skin.color(.shd)
            Canvas { context, _ in
                guts.draw(in: &context)
            }
            ShellTint()
            if let grill {
                SpeakerGrill()
                    .canvasFrame(grill)
            }
            gloss
        }
        .frame(width: canvasSize.width, height: canvasSize.height)
        .clipped()
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    /// `.gloss`: un reflejo en diagonal (118°), un borde claro de 1,5 por dentro y una sombra
    /// interior que oscurece los bordes.
    private var gloss: some View {
        let points = cssLinearGradient(angle: 118, size: canvasSize)
        return Rectangle()
            .fill(
                LinearGradient(
                    stops: [
                        .init(color: .white.opacity(0.17), location: 0),
                        .init(color: .white.opacity(0.05), location: 0.22),
                        .init(color: .white.opacity(0), location: 0.36),
                        .init(color: .white.opacity(0), location: 0.70),
                        .init(color: .white.opacity(0.07), location: 0.86),
                        .init(color: .white.opacity(0), location: 1),
                    ],
                    startPoint: points.start, endPoint: points.end)
            )
            .overlay {
                // `inset 0 0 60px rgba(0,0,0,.3)`: un borde ancho y difuso, recortado por dentro.
                Rectangle()
                    .stroke(.black.opacity(0.3), lineWidth: 60)
                    .blur(radius: 24)
            }
            .overlay {
                Rectangle().strokeBorder(.white.opacity(0.15), lineWidth: 1.5)
            }
            .clipped()
    }
}

/// `.tint`: el color de la skin sobre el circuito, más fuerte arriba.
struct ShellTint: View {
    @Environment(\.skin) private var skin

    var body: some View {
        LinearGradient(
            colors: [skin.color(.sh).opacity(0.82), skin.color(.sh).opacity(0.60)], startPoint: .top,
            endPoint: .bottom
        )
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

/// `.grill`: agujeros negros al 60 % cada 9 puntos, de radio 2,5, empezando en la esquina de la
/// rejilla; los del borde quedan cortados.
private struct SpeakerGrill: View {
    var body: some View {
        Canvas { context, size in
            var holes = Path()
            var y: CGFloat = 4.5
            while y - 2.5 < size.height {
                var x: CGFloat = 4.5
                while x - 2.5 < size.width {
                    holes.addEllipse(in: CGRect(x: x - 2.5, y: y - 2.5, width: 5, height: 5))
                    x += 9
                }
                y += 9
            }
            context.clip(to: Path(CGRect(origin: .zero, size: size)))
            context.fill(holes, with: .color(.black.opacity(0.6)))
        }
    }
}

/// El principio y el fin de un `linear-gradient(<angle>deg, …)` de CSS en una caja de `size`:
/// 0° va hacia arriba y 90° hacia la derecha, y la línea es tan larga que las esquinas quedan en
/// 0 % y 100 %.
func cssLinearGradient(angle degrees: Double, size: CGSize) -> (start: UnitPoint, end: UnitPoint) {
    guard size.width > 0, size.height > 0 else { return (.top, .bottom) }
    let radians = degrees * .pi / 180
    let dx = sin(radians)
    let dy = -cos(radians)
    let half = (abs(size.width * dx) + abs(size.height * dy)) / 2
    let start = UnitPoint(x: 0.5 - dx * half / size.width, y: 0.5 - dy * half / size.height)
    let end = UnitPoint(x: 0.5 + dx * half / size.width, y: 0.5 + dy * half / size.height)
    return (start, end)
}
