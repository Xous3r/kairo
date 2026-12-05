import SwiftUI

struct InicioView: View {
    @Environment(\.skin) private var skin
    private let onOpenGame: () -> Void

    init(onOpenGame: @escaping () -> Void) {
        self.onOpenGame = onOpenGame
    }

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
                message: "Abre un juego de GBA desde la app Archivos para jugarlo. Pronto vas a poder guardarlos en tu colección."
            )
            ArcadeButton("Abrir un juego de GBA", icon: "abrir-juego", action: onOpenGame)
        }
    }
}
