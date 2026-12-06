import Foundation
import Testing
import UIKit

@testable import Kairo

/// Una carpeta que todavía no existe, distinta en cada prueba.
private func newFolder() -> URL {
    FileManager.default.temporaryDirectory
        .appendingPathComponent("QuickSaveStoreTests-\(UUID().uuidString)", isDirectory: true)
}

/// Un PNG rojo de 2 × 2 píxeles, como miniatura.
private func smallPNG() -> Data {
    let format = UIGraphicsImageRendererFormat()
    format.scale = 1
    let renderer = UIGraphicsImageRenderer(size: CGSize(width: 2, height: 2), format: format)
    return renderer.pngData { context in
        UIColor.red.setFill()
        context.fill(CGRect(x: 0, y: 0, width: 2, height: 2))
    }
}

struct QuickSaveStoreTests {
    @Test func writesTheThreeFiles() throws {
        let folder = newFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = QuickSaveStore(directory: folder)
        let state = Data([1, 2, 3, 4, 5])
        let date = Date(timeIntervalSince1970: 1_800_000_000)
        try store.save(state: state, thumbnail: smallPNG(), core: "mGBA 0.10.5", date: date)

        #expect(try Data(contentsOf: folder.appendingPathComponent("rapido.state")) == state)
        let png = try Data(contentsOf: folder.appendingPathComponent("rapido.png"))
        #expect(png.starts(with: [0x89, 0x50, 0x4E, 0x47]), "rapido.png no es un PNG")
        let json = try Data(contentsOf: folder.appendingPathComponent("rapido.json"))
        let fields = try #require(try JSONSerialization.jsonObject(with: json) as? [String: Any])
        #expect(fields["tipo"] as? String == "rapido")
        #expect(fields["nucleo"] as? String == "mGBA 0.10.5")
        #expect(fields["fecha"] is String)

        #expect(try store.loadState() == state)
        let info = try #require(store.info())
        #expect(info.date == date)
        #expect(info.thumbnail?.size == CGSize(width: 2, height: 2))
    }

    /// Guardar otra vez reemplaza la ranura, y sin miniatura no queda la vieja.
    @Test func savingAgainReplacesTheSlot() throws {
        let folder = newFolder()
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = QuickSaveStore(directory: folder)
        try store.save(state: Data([1]), thumbnail: smallPNG(), core: "mGBA", date: Date(timeIntervalSince1970: 100))
        try store.save(state: Data([2]), thumbnail: nil, core: "mGBA", date: Date(timeIntervalSince1970: 200))

        #expect(try store.loadState() == Data([2]))
        let info = try #require(store.info())
        #expect(info.date == Date(timeIntervalSince1970: 200))
        #expect(info.thumbnail == nil)
    }

    @Test func folderPerGame() {
        let root = URL(fileURLWithPath: "/tmp/Estados", isDirectory: true)
        let store = QuickSaveStore.forGame(named: "Mi juego.gba", in: root)
        #expect(Array(store.directory.pathComponents.suffix(3)) == ["Estados", "GBA", "Mi juego"])
    }

    @Test func noQuickSaveYet() throws {
        let store = QuickSaveStore(directory: newFolder())
        #expect(store.info() == nil)
        #expect(try store.loadState() == nil)
    }
}
