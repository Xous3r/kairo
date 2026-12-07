import KairoTheme
import SwiftUI

/// El nombre de la pantalla de juego: un punto encendido, "KAIRO" en letra pixel con dos
/// sombras de color y la etiqueta de la consola. En Pausa la luz es del color A.
struct GameWordmark: View {
    @Environment(\.skin) private var skin
    private let led: SkinToken
    private let console: String

    init(led: SkinToken = .b, console: String = "GBA") {
        self.led = led
        self.console = console
    }

    var body: some View {
        HStack(spacing: 10) {
            Circle()
                .fill(skin.color(led))
                .frame(width: 8, height: 8)
                // `box-shadow: 0 0 10px` en el lienzo: el radio de SwiftUI es la mitad.
                .shadow(color: skin.color(led), radius: 5)
            ZStack {
                logoText.foregroundStyle(skin.color(.b)).offset(x: -1.5)
                logoText.foregroundStyle(skin.color(.a)).offset(x: 1.5)
                logoText.foregroundStyle(skin.color(.t))
            }
            GameTag(console, color: .m)
        }
        .accessibilityHidden(true)
    }

    private var logoText: some View {
        Text("KAIRO")
            .font(KairoFont.pixel(16, .bold))
            .tracking(3)
            .fixedSize()
    }
}

/// `.tag`: alto 22, fondo #1A1C25, radio 6 y letra pixel de 11.
struct GameTag: View {
    @Environment(\.skin) private var skin
    private let text: String
    private let color: SkinToken

    init(_ text: String, color: SkinToken) {
        self.text = text
        self.color = color
    }

    var body: some View {
        Text(text)
            .font(KairoFont.pixel(11))
            .foregroundStyle(skin.color(color))
            .fixedSize()
            .padding(.horizontal, 7)
            .frame(height: 22)
            .background(Color(red: 0x1A / 255, green: 0x1C / 255, blue: 0x25 / 255), in: RoundedRectangle(cornerRadius: 6))
    }
}

/// Los cuadros por segundo del último segundo, si está prendido "Mostrar FPS". Se consulta
/// cada segundo; con `nil` no se muestra.
struct FPSTag: View {
    private let fpsText: () -> String?

    init(fpsText: @escaping () -> String?) {
        self.fpsText = fpsText
    }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { _ in
            if let text = fpsText() {
                GameTag(text, color: .b)
                    .accessibilityLabel(text.replacingOccurrences(of: "FPS", with: "cuadros por segundo"))
                    .accessibilityIdentifier("juego.fps")
            }
        }
    }
}
