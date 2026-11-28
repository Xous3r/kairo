import SwiftUI

struct ColeccionView: View {
    var body: some View {
        KairoScreen(spacing: 16) {
            ScreenTitle("Colección", id: "coleccion")
            EmptyStateCard(
                title: "Tu colección está vacía",
                message: "Aquí vas a ver todos tus juegos, con estantes y filtros."
            )
        }
    }
}
