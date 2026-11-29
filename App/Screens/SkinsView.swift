import SwiftUI

struct SkinsView: View {
    var body: some View {
        KairoScreen(spacing: 24) {
            ScreenTitle("Skins", id: "skins")
            EmptyStateCard(
                title: "Las skins llegan pronto",
                message: "Vas a poder cambiar los colores de los controles y de toda la app."
            )
        }
    }
}
