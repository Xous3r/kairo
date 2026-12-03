import Foundation
import KairoEmulation

/// Por qué no se pudo abrir un archivo como juego.
enum GameOpenError: Error, Equatable {
    case notGBA, tooBig, unreadable

    /// Lo que se le dice a la persona.
    var message: String {
        switch self {
        case .notGBA: "Este archivo no es un juego de GBA."
        case .tooBig: "Este archivo es demasiado grande para ser un juego de GBA."
        case .unreadable: "Kairo no pudo leer este archivo."
        }
    }
}

/// Lee un archivo elegido en Archivos y revisa que parezca un juego de GBA.
enum GameOpener {
    /// El cartucho de GBA más grande: 32 MiB.
    static let maxSize = 32 * 1024 * 1024

    static func open(_ url: URL) -> Result<GameFile, GameOpenError> {
        let scoped = url.startAccessingSecurityScopedResource()
        defer {
            if scoped { url.stopAccessingSecurityScopedResource() }
        }
        // El tamaño se mira antes de leer, para no cargar en memoria un archivo enorme.
        guard let size = try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize else {
            return .failure(.unreadable)
        }
        guard size <= maxSize else { return .failure(.tooBig) }
        guard let data = try? Data(contentsOf: url) else { return .failure(.unreadable) }
        // El encabezado de GBA mide 192 bytes y su byte 0xB2 vale siempre 0x96.
        guard data.count >= 192, data[data.startIndex + 0xB2] == 0x96 else { return .failure(.notGBA) }
        return .success(GameFile(name: url.lastPathComponent, data: data))
    }
}
