import Foundation
import UIKit

/// Cuándo se hizo el guardado rápido de un juego y cómo se veía, para la tarjeta de Pausa.
struct QuickSaveInfo {
    let date: Date
    let thumbnail: UIImage?
}

/// El guardado rápido de un juego: una sola ranura en `directory`, con `rapido.state` (lo que
/// da `retro_serialize`), `rapido.png` (el último cuadro) y `rapido.json` (fecha, tipo y
/// núcleo con su versión). Guardar otra vez la reemplaza.
struct QuickSaveStore: Sendable {
    let directory: URL

    init(directory: URL) {
        self.directory = directory
    }

    /// `Application Support/Kairo/Estados`.
    static var defaultRoot: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Kairo/Estados", isDirectory: true)
    }

    /// La ranura de un juego de GBA: `<raíz>/GBA/<nombre del archivo sin extensión>`. El juego
    /// se reconoce por el nombre del archivo, como sus partidas de batería.
    static func forGame(named name: String, in root: URL) -> QuickSaveStore {
        var folder = (name as NSString).deletingPathExtension
        // Un nombre que no sirve de carpeta ("", "." o "..") no puede salirse de GBA.
        if folder.isEmpty || folder == "." || folder == ".." {
            folder = "_" + name
        }
        let directory = root.appendingPathComponent("GBA", isDirectory: true)
            .appendingPathComponent(folder, isDirectory: true)
        return QuickSaveStore(directory: directory)
    }

    private var stateURL: URL { directory.appendingPathComponent("rapido.state") }
    private var thumbnailURL: URL { directory.appendingPathComponent("rapido.png") }
    private var recordURL: URL { directory.appendingPathComponent("rapido.json") }

    /// Escribe la ranura. Sin miniatura, borra la que había para que no quede una de otro
    /// momento.
    func save(state: Data, thumbnail: Data?, core: String, date: Date) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try state.write(to: stateURL, options: .atomic)
        if let thumbnail {
            try thumbnail.write(to: thumbnailURL, options: .atomic)
        } else if FileManager.default.fileExists(atPath: thumbnailURL.path) {
            try FileManager.default.removeItem(at: thumbnailURL)
        }
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(Record(fecha: date, tipo: "rapido", nucleo: core)).write(to: recordURL, options: .atomic)
    }

    /// El estado guardado, o `nil` si todavía no hay guardado rápido.
    func loadState() throws -> Data? {
        guard FileManager.default.fileExists(atPath: stateURL.path) else { return nil }
        return try Data(contentsOf: stateURL)
    }

    /// La fecha y la miniatura, o `nil` si no hay guardado rápido completo.
    func info() -> QuickSaveInfo? {
        guard FileManager.default.fileExists(atPath: stateURL.path),
            let data = try? Data(contentsOf: recordURL)
        else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let record = try? decoder.decode(Record.self, from: data) else { return nil }
        let thumbnail = (try? Data(contentsOf: thumbnailURL)).flatMap { UIImage(data: $0) }
        return QuickSaveInfo(date: record.fecha, thumbnail: thumbnail)
    }
}

/// Lo que dice `rapido.json`.
private struct Record: Codable {
    let fecha: Date
    let tipo: String
    let nucleo: String
}
