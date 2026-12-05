import SwiftUI

/// El botón grande del lienzo (`.arcade`): 56 de alto, radio 18, fondo A y texto oscuro, con una
/// sombra sólida de 5 pt que al apretarlo queda en 1 mientras el botón baja 4.
struct ArcadeButton: View {
    private let title: String
    private let icon: String
    private let action: () -> Void

    init(_ title: String, icon: String, action: @escaping () -> Void) {
        self.title = title
        self.icon = icon
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(icon)
                    .resizable()
                    .frame(width: 18, height: 18)
                    .accessibilityHidden(true)
                Text(title)
                    .font(KairoFont.text(18, .extraBold))
            }
            .frame(maxWidth: .infinity)
            .frame(height: 56)
        }
        .buttonStyle(ArcadeButtonStyle())
    }
}

private struct ArcadeButtonStyle: ButtonStyle {
    @Environment(\.skin) private var skin

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        configuration.label
            .foregroundStyle(skin.color(.bg))
            .background(skin.color(.a), in: RoundedRectangle(cornerRadius: 18))
            .background(
                RoundedRectangle(cornerRadius: 18)
                    .fill(skin.color(.ad))
                    .offset(y: pressed ? 1 : 5)
            )
            .offset(y: pressed ? 4 : 0)
            .animation(.timingCurve(0.2, 0.8, 0.2, 1, duration: 0.12), value: pressed)
    }
}
