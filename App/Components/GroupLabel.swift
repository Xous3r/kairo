import SwiftUI

/// El título de un grupo de Ajustes (`.gl` en el lienzo): un cuadrito de 6 × 6 en color B y
/// el nombre en Silkscreen 12, con 1 pt entre letras, en color M.
struct GroupLabel: View {
    @Environment(\.skin) private var skin
    private let title: String

    init(_ title: String) {
        self.title = title
    }

    var body: some View {
        HStack(spacing: 8) {
            Rectangle()
                .fill(skin.color(.b))
                .frame(width: 6, height: 6)
                .accessibilityHidden(true)
            Text(title)
                .font(KairoFont.pixel(12))
                .tracking(1)
                .foregroundStyle(skin.color(.m))
                .accessibilityAddTraits(.isHeader)
        }
        .padding(.leading, 4)
    }
}
