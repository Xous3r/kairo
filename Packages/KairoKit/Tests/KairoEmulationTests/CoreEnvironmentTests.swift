import Foundation
import LibretroC
import Testing

@testable import KairoEmulation

private func makeEnvironment() -> CoreEnvironment {
    let base = URL(fileURLWithPath: "/tmp/kairo-pruebas", isDirectory: true)
    let directories = EmulationDirectories(
        system: base.appendingPathComponent("Sistema", isDirectory: true),
        saves: base.appendingPathComponent("Partidas", isDirectory: true))
    return CoreEnvironment(directories: directories, options: CoreOptions(overrides: [:]))
}

/// Manda un valor al entorno como lo haría un núcleo y devuelve la respuesta y cómo quedó el
/// valor.
private func send<T>(_ environment: CoreEnvironment, _ command: UInt32, _ value: T) -> (answer: Bool, value: T) {
    var value = value
    let answer = withUnsafeMutablePointer(to: &value) { environment.handle(command, UnsafeMutableRawPointer($0)) }
    return (answer, value)
}

@Test func pixelFormats() {
    let environment = makeEnvironment()
    #expect(send(environment, 10, UInt32(2)).answer)
    #expect(environment.pixelFormat == .rgb565)
    #expect(send(environment, 10, UInt32(1)).answer)
    #expect(environment.pixelFormat == .xrgb8888)
    #expect(!send(environment, 10, UInt32(0)).answer, "0RGB1555 no se acepta")
    #expect(environment.pixelFormat == .xrgb8888)
}

@Test func spanishBitmasksAndDupe() {
    let environment = makeEnvironment()
    let language = send(environment, 39, UInt32(0))
    #expect(language.answer && language.value == 3, "RETRO_LANGUAGE_SPANISH")
    #expect(environment.handle(51 | 0x10000, nil), "GET_INPUT_BITMASKS")
    let dupe = send(environment, 3, false)
    #expect(dupe.answer && dupe.value)
}

@Test func optionsVersionZero() {
    let version = send(makeEnvironment(), 52, UInt32(99))
    #expect(version.answer && version.value == 0)
}

@Test func stableDirectories() {
    let environment = makeEnvironment()
    let first = send(environment, 9, UnsafePointer<CChar>?.none)
    let second = send(environment, 9, UnsafePointer<CChar>?.none)
    #expect(first.answer && first.value != nil && first.value == second.value)
    #expect(first.value.map { String(cString: $0) } == "/tmp/kairo-pruebas/Sistema")
    let saves = send(environment, 31, UnsafePointer<CChar>?.none)
    #expect(saves.answer && saves.value.map { String(cString: $0) } == "/tmp/kairo-pruebas/Partidas")
}

@Test func unknownSaysNo() {
    let environment = makeEnvironment()
    #expect(!environment.handle(0xDEAD, nil))
    #expect(!environment.handle(25 | 0x10000, nil), "los sensores llegan en M5")
}

@Test func geometryUpdates() {
    let environment = makeEnvironment()
    environment.avInfo = GameAVInfo(
        baseWidth: 240, baseHeight: 160, maxWidth: 240, maxHeight: 160,
        aspectRatio: 1.5, fps: 59.7275, sampleRate: 65536)
    var geometry = retro_game_geometry(
        base_width: 240, base_height: 160, max_width: 240, max_height: 160, aspect_ratio: 0)
    #expect(environment.handle(37, &geometry))
    #expect(environment.avInfo?.aspectRatio == 1.5, "una proporción de 0 vale ancho / alto")

    var received: GameAVInfo?
    environment.onAVInfoChange = { received = $0 }
    var avInfo = retro_system_av_info(
        geometry: retro_game_geometry(
            base_width: 256, base_height: 224, max_width: 512, max_height: 448, aspect_ratio: 4.0 / 3.0),
        timing: retro_system_timing(fps: 50, sample_rate: 32040))
    #expect(environment.handle(32, &avInfo))
    #expect(received?.fps == 50 && received?.baseWidth == 256)
}

@Test func logInterfaceIsInstalled() {
    // retro_log_callback tiene un solo campo: el puntero a la función de registro.
    let callback = UnsafeMutableRawPointer.allocate(byteCount: 8, alignment: 8)
    defer { callback.deallocate() }
    callback.storeBytes(of: 0, as: UInt.self)
    #expect(makeEnvironment().handle(27, callback))
    #expect(callback.load(as: UInt.self) != 0)
}

@Test func inputAnswersFromTheMask() {
    let mask = JoypadButton.a.bit | JoypadButton.up.bit
    #expect(LibretroInput.state(mask: mask, port: 0, device: 1, index: 0, id: 256) == 0x0110)
    #expect(LibretroInput.state(mask: mask, port: 0, device: 1, index: 0, id: 8) == 1)
    #expect(LibretroInput.state(mask: mask, port: 0, device: 1, index: 0, id: 0) == 0)
    #expect(LibretroInput.state(mask: mask, port: 1, device: 1, index: 0, id: 8) == 0)
    #expect(LibretroInput.state(mask: mask, port: 0, device: 2, index: 0, id: 8) == 0)
}
