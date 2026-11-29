import SwiftUI

/// El título de un grupo de Ajustes (`.gl` en el lienzo): el nombre en Silkscreen 12, con
/// 1 pt entre letras, en color M.
struct GroupLabel: View {
    @Environment(\.skin) private var skin
    private let title: String

    init(_ title: String) {
        self.title = title
    }

    var body: some View {
        Text(title)
            .font(KairoFont.pixel(12))
            .tracking(1)
            .foregroundStyle(skin.color(.m))
            .padding(.leading, 4)
            .accessibilityAddTraits(.isHeader)
    }
}
