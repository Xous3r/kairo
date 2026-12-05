import KairoEmulation
import KairoTheme
import SwiftUI

struct AjustesView: View {
    @Environment(\.skin) private var skin
    @AppStorage(SettingsKey.showFPS) private var showFPS = false
    @State private var cores: [AboutCoreRow] = []
    @State private var hasLog = false
    private let log = PerformanceLog.standard()

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    }

    var body: some View {
        KairoScreen(spacing: 24) {
            ScreenTitle("Ajustes", id: "ajustes")
            VStack(alignment: .leading, spacing: 10) {
                GroupLabel("PANTALLA")
                VStack(spacing: 0) {
                    SettingsRow(
                        icon: "ajustes-fps",
                        title: "Mostrar FPS",
                        detail: "Cuántas imágenes por segundo dibuja el juego. 60 es perfecto.",
                        isLast: true
                    ) {
                        KairoSwitch("Mostrar FPS", isOn: $showFPS)
                    }
                }
                .background(skin.color(.s), in: RoundedRectangle(cornerRadius: 20))
            }
            VStack(alignment: .leading, spacing: 10) {
                GroupLabel("ACERCA DE KAIRO")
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
                        icon: "ajustes-registro",
                        title: "Registro de rendimiento",
                        detail: "Cuadros por segundo y cortes de sonido de tus últimas partidas."
                    ) {
                        logAccessory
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
        .onAppear {
            // Cada vez que se muestra: puede haber una partida nueva.
            hasLog = log.hasEntries
        }
        .task {
            // Cada motor se abre una vez al aparecer la pantalla, fuera del hilo principal.
            cores = await Task.detached(priority: .userInitiated) { AboutCoreRow.make() }.value
        }
    }

    /// "Compartir" si hay partidas guardadas; si no, un aviso.
    @ViewBuilder private var logAccessory: some View {
        if hasLog {
            ShareLink(item: log.fileURL) {
                Text("Compartir")
                    .font(KairoFont.text(14, .bold))
                    .foregroundStyle(skin.color(.b))
                    .frame(minHeight: 44)
            }
            .accessibilityLabel("Compartir el registro de rendimiento")
        } else {
            Text("Sin partidas todavía")
                .font(KairoFont.text(14, .bold))
                .foregroundStyle(skin.color(.m))
                .multilineTextAlignment(.trailing)
        }
    }
}

/// Una fila de la tarjeta de Ajustes (`.set` en el lienzo): ícono, título, detalle y, a la
/// derecha, un valor o un control.
private struct SettingsRow<Accessory: View>: View {
    @Environment(\.skin) private var skin
    private let icon: String
    private let title: String
    private let detail: String?
    private let isLast: Bool
    private let accessory: Accessory

    init(
        icon: String,
        title: String,
        detail: String? = nil,
        isLast: Bool = false,
        @ViewBuilder accessory: () -> Accessory
    ) {
        self.icon = icon
        self.title = title
        self.detail = detail
        self.isLast = isLast
        self.accessory = accessory()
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
            accessory
        }
        .padding(14)
        .overlay(alignment: .bottom) {
            if !isLast {
                skin.color(.t).opacity(0.07).frame(height: 1)
            }
        }
    }
}

extension SettingsRow where Accessory == SettingsValue {
    /// Una fila con un valor de texto a la derecha, o sin nada.
    init(
        icon: String,
        title: String,
        detail: String? = nil,
        value: String? = nil,
        valueColor: SkinToken = .m,
        isLast: Bool = false
    ) {
        self.init(icon: icon, title: title, detail: detail, isLast: isLast) {
            SettingsValue(text: value, color: valueColor)
        }
    }
}

/// El valor a la derecha de una fila.
private struct SettingsValue: View {
    @Environment(\.skin) private var skin
    let text: String?
    let color: SkinToken

    var body: some View {
        if let text {
            Text(text)
                .font(KairoFont.text(14, .bold))
                .foregroundStyle(skin.color(color))
                .multilineTextAlignment(.trailing)
        }
    }
}
