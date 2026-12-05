import KairoTheme
import SwiftUI

/// El encabezado de la pantalla de juego: un punto encendido, "KAIRO" en letra pixel con dos
/// sombras de color, la etiqueta de la consola y, si está prendido "Mostrar FPS", los cuadros
/// por segundo.
struct GameHeader: View {
    @Environment(\.skin) private var skin
    private let fpsText: () -> String?

    /// `fpsText` se consulta cada segundo; con `nil` no se muestra la etiqueta.
    init(fpsText: @escaping () -> String? = { nil }) {
        self.fpsText = fpsText
    }

    var body: some View {
        HStack(spacing: 10) {
            Circle()
                .fill(skin.color(.b))
                .frame(width: 8, height: 8)
                // `box-shadow: 0 0 10px` en el lienzo: el radio de SwiftUI es la mitad.
                .shadow(color: skin.color(.b), radius: 5)
                .accessibilityHidden(true)
            ZStack {
                logoText.foregroundStyle(skin.color(.b)).offset(x: -1.5)
                logoText.foregroundStyle(skin.color(.a)).offset(x: 1.5)
                logoText.foregroundStyle(skin.color(.t))
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Kairo")
            tag("GBA", color: .m)
            TimelineView(.periodic(from: .now, by: 1)) { _ in
                if let text = fpsText() {
                    tag(text, color: .b)
                        .accessibilityLabel(text.replacingOccurrences(of: "FPS", with: "cuadros por segundo"))
                        .accessibilityIdentifier("juego.fps")
                }
            }
            Spacer(minLength: 0)
        }
        .frame(height: 32)
    }

    private var logoText: some View {
        Text("KAIRO")
            .font(KairoFont.pixel(16, .bold))
            .tracking(3)
    }

    /// Una etiqueta como la de la consola: alto 22, fondo de tarjeta y letra pixel de 11.
    private func tag(_ text: String, color: SkinToken) -> some View {
        Text(text)
            .font(KairoFont.pixel(11))
            .foregroundStyle(skin.color(color))
            .padding(.horizontal, 7)
            .frame(height: 22)
            .background(skin.color(.s), in: RoundedRectangle(cornerRadius: 6))
    }
}
