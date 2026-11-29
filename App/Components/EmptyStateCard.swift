import SwiftUI

/// La tarjeta que muestra una pantalla mientras no tiene nada (como `.empty` en el lienzo), con
/// la mascota pixel arriba.
struct EmptyStateCard: View {
    @Environment(\.skin) private var skin
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var mascotUp = false
    private let title: String
    private let message: String

    init(title: String, message: String) {
        self.title = title
        self.message = message
    }

    var body: some View {
        VStack(spacing: 10) {
            PixelMascot()
                // Como `.bob` en el lienzo: sube 5 pt y baja de un salto cada 0,7 s. Con
                // Reducir movimiento se queda quieta.
                .offset(y: mascotUp ? -5 : 0)
                .task(id: reduceMotion) {
                    mascotUp = false
                    guard !reduceMotion else { return }
                    while (try? await Task.sleep(for: .milliseconds(700))) != nil {
                        mascotUp.toggle()
                    }
                }
            Text(title)
                .font(KairoFont.title(20))
                .foregroundStyle(skin.color(.t))
            Text(message)
                .font(KairoFont.text(14, .semibold))
                .foregroundStyle(skin.color(.m))
                .lineSpacing(2)
                .frame(maxWidth: 270)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(EdgeInsets(top: 26, leading: 20, bottom: 22, trailing: 20))
        .background(skin.color(.s), in: RoundedRectangle(cornerRadius: 24))
    }
}
