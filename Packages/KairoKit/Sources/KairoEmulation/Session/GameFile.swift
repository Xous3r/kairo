import Foundation

/// Un juego que la persona eligió.
public struct GameFile: Sendable {
    /// El nombre del archivo como lo eligió la persona, por ejemplo «Mi juego.gba».
    public let name: String
    /// Los bytes del juego.
    public let data: Data
    /// Dónde está el archivo, si el núcleo lo necesita en disco.
    public let path: String?

    public init(name: String, data: Data, path: String? = nil) {
        self.name = name
        self.data = data
        self.path = path
    }
}
