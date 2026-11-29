/// Lo que un núcleo dice de sí mismo en `retro_get_system_info`, ya copiado a Swift.
public struct CoreSystemInfo: Equatable, Sendable {
    public var libraryName: String
    public var libraryVersion: String
    /// Extensiones de archivo que abre, en minúsculas y sin punto.
    public var validExtensions: [String]
    /// `true` si el núcleo necesita la ruta del juego en vez de sus bytes.
    public var needsFullPath: Bool

    public init(libraryName: String, libraryVersion: String, validExtensions: [String], needsFullPath: Bool) {
        self.libraryName = libraryName
        self.libraryVersion = libraryVersion
        self.validExtensions = validExtensions
        self.needsFullPath = needsFullPath
    }
}
