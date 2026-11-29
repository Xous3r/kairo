import SwiftUI

/// El marco de cada pantalla: contenido que se desplaza, con 20 pt a los lados como el lienzo.
struct KairoScreen<Content: View>: View {
    private let spacing: CGFloat
    private let content: Content

    init(spacing: CGFloat, @ViewBuilder content: () -> Content) {
        self.spacing = spacing
        self.content = content()
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: spacing) {
                content
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .scrollIndicators(.hidden)
    }
}

/// El título grande de Colección, Skins y Ajustes (Chakra Petch 32, como en el lienzo).
struct ScreenTitle: View {
    @Environment(\.skin) private var skin
    private let text: String
    private let id: String

    /// `id` da el identificador `titulo.<id>` que usan las pruebas.
    init(_ text: String, id: String) {
        self.text = text
        self.id = id
    }

    var body: some View {
        Text(text)
            .font(KairoFont.title(32))
            .foregroundStyle(skin.color(.t))
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier("titulo.\(id)")
    }
}
