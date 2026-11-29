import Foundation

/// Si un núcleo se puede usar, y qué versión es.
public enum CoreAvailability: Equatable, Sendable {
    case available(version: String)
    case unavailable

    /// Abre el núcleo, revisa que sea el que dice `id` y lee su versión; lo cierra al terminar.
    /// Devuelve `.unavailable` si no hay URL, si el archivo no abre o si es otro núcleo.
    public static func check(_ id: CoreID, at url: URL?) -> CoreAvailability {
        guard let url, let library = try? LibretroCoreLibrary(url: url) else { return .unavailable }
        let info = library.systemInfo()
        guard info.libraryName == id.libraryName else { return .unavailable }
        return .available(version: info.libraryVersion)
    }
}
