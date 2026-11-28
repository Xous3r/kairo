import SwiftUI

struct InicioView: View {
    @Environment(\.skin) private var skin

    var body: some View {
        KairoScreen(spacing: 22) {
            HStack(spacing: 12) {
                KairoLogo()
                TimelineView(.everyMinute) { context in
                    Text(Greeting.text(forHour: Calendar.current.component(.hour, from: context.date)))
                        .font(KairoFont.title(22))
                        .foregroundStyle(skin.color(.t))
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityIdentifier("titulo.inicio")
                }
            }
            EmptyStateCard(
                title: "Todavía no hay juegos",
                message: "Muy pronto vas a poder traer los tuyos desde la app Archivos."
            )
        }
    }
}
