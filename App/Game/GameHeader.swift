import SwiftUI

/// El encabezado de la pantalla de juego: un punto encendido, "KAIRO" en letra pixel con dos
/// sombras de color y la etiqueta de la consola.
struct GameHeader: View {
    @Environment(\.skin) private var skin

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
            Text("GBA")
                .font(KairoFont.pixel(11))
                .foregroundStyle(skin.color(.m))
                .padding(.horizontal, 7)
                .frame(height: 22)
                .background(skin.color(.s), in: RoundedRectangle(cornerRadius: 6))
            Spacer(minLength: 0)
        }
        .frame(height: 32)
    }

    private var logoText: some View {
        Text("KAIRO")
            .font(KairoFont.pixel(16, .bold))
            .tracking(3)
    }
}
