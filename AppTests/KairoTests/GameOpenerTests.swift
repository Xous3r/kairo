import Foundation
import KairoEmulation
import KairoTestSupport
import Testing

@testable import Kairo

/// Un archivo nuevo en una carpeta temporal propia.
private func temporaryFile(_ name: String, _ data: Data) throws -> URL {
    let folder = FileManager.default.temporaryDirectory
        .appendingPathComponent("kairo-\(UUID().uuidString)", isDirectory: true)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let url = folder.appendingPathComponent(name, isDirectory: false)
    try data.write(to: url)
    return url
}

/// El error de abrir `url`, o `nil` si abrió.
private func openError(_ url: URL) -> GameOpenError? {
    if case .failure(let error) = GameOpener.open(url) { error } else { nil }
}

@Test func opensAGBAFile() throws {
    let url = try temporaryFile("Mi juego.gba", TestROM.gba())
    let game = try GameOpener.open(url).get()
    #expect(game.name == "Mi juego.gba")
    #expect(game.data.count == 512)
}

@Test func rejectsNonGBA() throws {
    let zeros = try temporaryFile("Nada.gba", Data(count: 512))
    #expect(openError(zeros) == GameOpenError.notGBA)
    let empty = try temporaryFile("Vacío.gba", Data())
    #expect(openError(empty) == GameOpenError.notGBA)
}

@Test func rejectsHuge() throws {
    let url = try temporaryFile("Enorme.gba", Data())
    // Sin escribir datos: el archivo queda con ese tamaño, pero vacío.
    let handle = try FileHandle(forWritingTo: url)
    try handle.truncate(atOffset: UInt64(GameOpener.maxSize + 1))
    try handle.close()
    #expect(openError(url) == GameOpenError.tooBig)
}

@Test func unreadable() {
    let url = FileManager.default.temporaryDirectory
        .appendingPathComponent("no-existe-\(UUID().uuidString).gba", isDirectory: false)
    #expect(openError(url) == GameOpenError.unreadable)
}

@Test func messagesInSpanish() {
    #expect(GameOpenError.notGBA.message == "Este archivo no es un juego de GBA.")
    #expect(GameOpenError.tooBig.message == "Este archivo es demasiado grande para ser un juego de GBA.")
    #expect(GameOpenError.unreadable.message == "Kairo no pudo leer este archivo.")
}
