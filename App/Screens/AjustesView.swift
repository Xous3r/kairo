import KairoTheme
import SwiftUI

struct AjustesView: View {
    @Environment(\.skin) private var skin
    @State private var cores: [AboutCoreRow] = []

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    }

    var body: some View {
        KairoScreen(spacing: 24) {
            ScreenTitle("Ajustes", id: "ajustes")
            VStack(alignment: .leading, spacing: 10) {
                Text("ACERCA DE KAIRO")
                    .font(KairoFont.pixel(12))
                    .tracking(1)
                    .foregroundStyle(skin.color(.m))
                    .padding(.leading, 4)
                    .accessibilityAddTraits(.isHeader)
                VStack(spacing: 0) {
                    SettingsRow(icon: "ajustes-version", title: "Versión", value: version)
                    ForEach(cores) { core in
                        SettingsRow(
                            icon: "ajustes-motor",
                            title: core.name,
                            detail: core.license,
                            value: core.status,
                            valueColor: core.loaded ? .m : .ai
                        )
                    }
                    SettingsRow(
                        icon: "ajustes-aviso",
                        title: "Kairo no incluye juegos ni BIOS",
                        detail: "Usa solo copias de juegos que te pertenezcan.",
                        isLast: true
                    )
                }
                .background(skin.color(.s), in: RoundedRectangle(cornerRadius: 20))
            }
        }
        .task {
            // Cada motor se abre una vez al aparecer la pantalla, fuera del hilo principal.
            cores = await Task.detached(priority: .userInitiated) { AboutCoreRow.make() }.value
        }
    }
}

/// Una fila de la tarjeta de Ajustes (`.set` en el lienzo): ícono, título, detalle y valor.
private struct SettingsRow: View {
    @Environment(\.skin) private var skin
    private let icon: String
    private let title: String
    private let detail: String?
    private let value: String?
    private let valueColor: SkinToken
    private let isLast: Bool

    init(
        icon: String,
        title: String,
        detail: String? = nil,
        value: String? = nil,
        valueColor: SkinToken = .m,
        isLast: Bool = false
    ) {
        self.icon = icon
        self.title = title
        self.detail = detail
        self.value = value
        self.valueColor = valueColor
        self.isLast = isLast
    }

    var body: some View {
        HStack(spacing: 12) {
            Image(icon)
                .renderingMode(.template)
                .resizable()
                .frame(width: 20, height: 20)
                .foregroundStyle(skin.color(.b))
                .frame(width: 36, height: 36)
                .background(skin.color(.bg), in: RoundedRectangle(cornerRadius: 11))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(KairoFont.text(15, .bold))
                    .foregroundStyle(skin.color(.t))
                if let detail {
                    Text(detail)
                        .font(KairoFont.text(13, .semibold))
                        .foregroundStyle(skin.color(.m))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if let value {
                Text(value)
                    .font(KairoFont.text(14, .bold))
                    .foregroundStyle(skin.color(valueColor))
                    .multilineTextAlignment(.trailing)
            }
        }
        .padding(14)
        .overlay(alignment: .bottom) {
            if !isLast {
                skin.color(.t).opacity(0.07).frame(height: 1)
            }
        }
    }
}
