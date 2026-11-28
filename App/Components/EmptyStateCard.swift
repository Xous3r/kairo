import SwiftUI

/// La tarjeta que muestra una pantalla mientras no tiene nada (como `.empty` en el lienzo).
struct EmptyStateCard: View {
    @Environment(\.skin) private var skin
    private let title: String
    private let message: String

    init(title: String, message: String) {
        self.title = title
        self.message = message
    }

    var body: some View {
        VStack(spacing: 10) {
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
