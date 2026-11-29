import SwiftUI

enum KairoTab: CaseIterable {
    case inicio, coleccion, skins, ajustes

    var title: String {
        switch self {
        case .inicio: "Inicio"
        case .coleccion: "Colección"
        case .skins: "Skins"
        case .ajustes: "Ajustes"
        }
    }

    /// El ícono de la barra en Assets.xcassets (SVG de plantilla copiado del lienzo).
    var iconName: String {
        switch self {
        case .inicio: "tab-inicio"
        case .coleccion: "tab-coleccion"
        case .skins: "tab-skins"
        case .ajustes: "tab-ajustes"
        }
    }
}

/// La barra inferior del lienzo: cuatro pestañas de 62 × 54 sobre el fondo de la skin.
struct KairoTabBar: View {
    @Environment(\.skin) private var skin
    @Binding private var selection: KairoTab

    init(selection: Binding<KairoTab>) {
        _selection = selection
    }

    var body: some View {
        HStack(spacing: 0) {
            ForEach(KairoTab.allCases, id: \.self) { tab in
                if tab != KairoTab.allCases.first { Spacer(minLength: 8) }
                tabButton(tab)
            }
        }
        .padding(.top, 6)
        .padding(.horizontal, 14)
        .background {
            skin.color(.bg)
                .overlay(alignment: .top) {
                    skin.color(.t).opacity(0.08).frame(height: 1)
                }
                .ignoresSafeArea(edges: .bottom)
        }
    }

    private func tabButton(_ tab: KairoTab) -> some View {
        let isSelected = tab == selection
        return Button {
            selection = tab
        } label: {
            VStack(spacing: 4) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(isSelected ? skin.color(.b) : .clear)
                    .frame(width: 18, height: 3)
                    .padding(.bottom, 1)
                Image(tab.iconName)
                    .renderingMode(.template)
                    .resizable()
                    .frame(width: 22, height: 22)
                Text(tab.title)
                    .font(KairoFont.text(11, .bold))
                    .dynamicTypeSize(.large)
                    .lineLimit(1)
            }
            .foregroundStyle(isSelected ? skin.color(.b) : skin.color(.m))
            .frame(width: 62, height: 54)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(tab.title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityShowsLargeContentViewer {
            Image(tab.iconName).renderingMode(.template)
            Text(tab.title)
        }
    }
}
