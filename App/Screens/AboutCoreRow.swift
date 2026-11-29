import KairoEmulation

/// Una fila de Ajustes › Acerca de Kairo para un motor incluido: su nombre, su licencia y su
/// versión, o "No se pudo cargar" si el motor no abre.
struct AboutCoreRow: Identifiable, Equatable, Sendable {
    static let notLoaded = "No se pudo cargar"

    let id: CoreID
    let name: String
    let license: String
    let status: String

    var loaded: Bool { status != Self.notLoaded }

    /// Abre el motor que viene dentro de la app, lee su versión y lo cierra.
    static func live(_ id: CoreID) -> CoreAvailability {
        CoreAvailability.check(id, at: CoreLocator.bundledCoreURL(for: id))
    }

    /// Una fila por motor, en el orden de `CoreID.allCases`.
    static func make(availability: (CoreID) -> CoreAvailability = AboutCoreRow.live) -> [AboutCoreRow] {
        CoreID.allCases.map { id in
            let status = switch availability(id) {
            case .available(let version): version
            case .unavailable: AboutCoreRow.notLoaded
            }
            return AboutCoreRow(id: id, name: id.displayName, license: id.licenseLabel, status: status)
        }
    }
}
