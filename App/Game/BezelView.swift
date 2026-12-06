import KairoTheme
import SwiftUI

/// `.bz`: el marco negro de la pantalla, con un degradado casi negro, una línea clara arriba,
/// un borde apenas visible y una sombra grande debajo.
struct BezelView: View {
    private let corners: Corners

    init(corners: Corners) {
        self.corners = corners
    }

    var body: some View {
        let shape = corners.shape
        shape
            .fill(
                LinearGradient(
                    colors: [Color(hex: 0x0E0F16), Color(hex: 0x07080C)], startPoint: .top, endPoint: .bottom)
            )
            // `inset 0 1px 0 rgba(255,255,255,.07)`: la luz del borde de arriba.
            .overlay {
                shape.strokeBorder(.white.opacity(0.07), lineWidth: 1)
                    .mask {
                        LinearGradient(colors: [.white, .clear], startPoint: .top, endPoint: UnitPoint(x: 0.5, y: 0.1))
                    }
            }
            // `inset 0 0 0 1px rgba(255,255,255,.05)`.
            .overlay {
                shape.strokeBorder(.white.opacity(0.05), lineWidth: 1)
            }
            // `0 12px 28px rgba(0,0,0,.45)`.
            .shadow(color: .black.opacity(0.45), radius: 14, y: 12)
            .accessibilityHidden(true)
            .allowsHitTesting(false)
    }
}

extension View {
    /// `.scr` y `.glass`: la imagen con esquinas de 6, un anillo negro de 2 y uno claro de 1
    /// alrededor, y el reflejo del vidrio (155°) encima.
    func gameScreenFrame(size: CGSize) -> some View {
        let points = cssLinearGradient(angle: 155, size: size)
        return
            self
            .clipShape(RoundedRectangle(cornerRadius: 6))
            .overlay {
                RoundedRectangle(cornerRadius: 6)
                    .fill(
                        LinearGradient(
                            stops: [
                                .init(color: .white.opacity(0.09), location: 0),
                                .init(color: .white.opacity(0), location: 0.32),
                            ],
                            startPoint: points.start, endPoint: points.end)
                    )
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            .background {
                RoundedRectangle(cornerRadius: 8).fill(.black).padding(-2)
            }
            .background {
                RoundedRectangle(cornerRadius: 9).fill(.white.opacity(0.06)).padding(-3)
            }
    }
}

/// `.dim` de Pausa: la imagen oscurecida con "PAUSA" en letra pixel, que parpadea 3 veces al
/// abrir (salvo con "Reducir movimiento").
struct PausedScreenCover: View {
    @Environment(\.skin) private var skin
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var visible = true

    var body: some View {
        ZStack {
            Color(hex: 0x050816).opacity(0.55)
            ZStack {
                title.foregroundStyle(skin.color(.b)).offset(x: -2)
                title.foregroundStyle(skin.color(.a)).offset(x: 2)
                title.foregroundStyle(skin.color(.t))
            }
            .opacity(visible ? 1 : 0)
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
        .task {
            guard !reduceMotion else { return }
            await blink()
        }
    }

    private var title: some View {
        Text("PAUSA")
            .font(KairoFont.pixel(30, .bold))
            .tracking(6)
            .fixedSize()
    }

    /// Desde 0,5 s, tres veces: medio segundo prendido y medio apagado. Después queda prendido.
    private func blink() async {
        let steps: [(delay: Duration, visible: Bool)] = [
            (.milliseconds(1_000), false), (.milliseconds(500), true),
            (.milliseconds(500), false), (.milliseconds(500), true),
            (.milliseconds(500), false), (.milliseconds(500), true),
        ]
        for step in steps {
            do {
                try await Task.sleep(for: step.delay)
            } catch {
                visible = true
                return
            }
            visible = step.visible
        }
    }
}

extension Color {
    /// Un color del lienzo escrito como `0xRRGGBB`, en sRGB.
    init(hex: UInt32) {
        self.init(
            .sRGB, red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255)
    }
}
