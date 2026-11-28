import SwiftUI

/// La pantalla de cada pestaña con la barra inferior de Kairo.
struct RootView: View {
    @Environment(\.skin) private var skin
    @State private var selection: KairoTab = .inicio

    var body: some View {
        Group {
            switch selection {
            case .inicio: InicioView()
            case .coleccion: ColeccionView()
            case .skins: SkinsView()
            case .ajustes: AjustesView()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(skin.color(.bg).ignoresSafeArea())
        .safeAreaInset(edge: .bottom, spacing: 0) {
            KairoTabBar(selection: $selection)
        }
    }
}
