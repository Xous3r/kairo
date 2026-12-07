import Foundation
import KairoTestSupport
import LibretroC
import Testing

@testable import KairoEmulation

/// Guarda una copia del último cuadro y cuenta los cuadros de audio.
final class RecordingSink: CoreSessionSink {
    private(set) var width = 0
    private(set) var height = 0
    private(set) var pitch = 0
    private(set) var format: PixelFormat?
    private(set) var frame: [UInt8] = []
    private(set) var audioFrameCount = 0
    private(set) var lastAVInfo: GameAVInfo?

    func videoFrame(_ pixels: UnsafeRawPointer, width: Int, height: Int, pitch: Int, format: PixelFormat) {
        self.width = width
        self.height = height
        self.pitch = pitch
        self.format = format
        frame = [UInt8](UnsafeRawBufferPointer(start: pixels, count: pitch * height))
    }

    func audioFrames(_ samples: UnsafePointer<Int16>, count: Int) {
        audioFrameCount += count
    }

    func avInfoChanged(_ info: GameAVInfo) {
        lastAVInfo = info
    }

    /// Un píxel RGB565 del último cuadro.
    func pixel(x: Int, y: Int) -> UInt16 {
        let offset = y * pitch + x * 2
        return UInt16(frame[offset]) | UInt16(frame[offset + 1]) << 8
    }
}

/// Una sesión de mGBA nueva. La sesión guarda `sink` con referencia débil: quien llama lo
/// mantiene vivo.
private func makeSession(_ sink: RecordingSink, joypad: JoypadState = JoypadState()) throws -> CoreSession {
    let library = try LibretroCoreLibrary(url: mgbaURL)
    return try CoreSession(
        library: library, coreID: .mgba, directories: try tempDirectories(), joypad: joypad, sink: sink)
}

private let testGame = GameFile(name: "Prueba.gba", data: TestROM.gba())
/// Se queda en verde después de apretar A: así se ve si un estado vuelve atrás.
private let latchingGame = GameFile(name: "Traba.gba", data: TestROM.gba(latching: true))

extension OneCoreAtATime {
    @Suite struct Session {
        @Test func gbaTestROMPaintsRed() throws {
            let sink = RecordingSink()
            let session = try makeSession(sink)
            defer { session.close() }

            let info = try session.load(testGame)
            #expect(info.baseWidth == 240 && info.baseHeight == 160 && info.aspectRatio == 1.5)
            #expect(abs(info.fps - 59.7275) < 0.001 && info.sampleRate == 65536)

            for _ in 0..<120 { session.runFrame() }
            #expect(sink.format == .rgb565 && sink.width == 240 && sink.height == 160 && sink.pitch == 512)
            #expect(sink.pixel(x: 120, y: 80) == 0xF800 && sink.pixel(x: 0, y: 0) == 0xF800)
            // 65 536 cuadros de audio por segundo y 59,7275 cuadros de video por segundo.
            #expect(abs(sink.audioFrameCount - 131_670) < 4_096, "llegaron \(sink.audioFrameCount)")
        }

        @Test func buttonAReachesTheGame() throws {
            let sink = RecordingSink()
            let joypad = JoypadState()
            let session = try makeSession(sink, joypad: joypad)
            defer { session.close() }
            _ = try session.load(testGame)

            joypad.set(mask: JoypadButton.a.bit)
            for _ in 0..<10 { session.runFrame() }
            #expect(sink.pixel(x: 120, y: 80) == 0x07C0, "verde mientras A está apretado")

            joypad.set(mask: 0)
            for _ in 0..<10 { session.runFrame() }
            #expect(sink.pixel(x: 120, y: 80) == 0xF800)
        }

        @Test func secondSessionAfterCloseLoadsAgain() throws {
            let first = RecordingSink()
            let session = try makeSession(first)
            _ = try session.load(testGame)
            for _ in 0..<10 { session.runFrame() }
            session.close()

            let second = RecordingSink()
            let again = try makeSession(second)
            defer { again.close() }
            _ = try again.load(GameFile(name: "Azul.gba", data: TestROM.gba(released: TestROM.blue)))
            for _ in 0..<10 { again.runFrame() }
            #expect(second.pixel(x: 120, y: 80) == 0x001F)
        }

        @Test func onlyOneSessionAtATime() throws {
            let sink = RecordingSink()
            let session = try makeSession(sink)
            defer { session.close() }
            #expect(throws: EmulationError.anotherGameRunning) { try makeSession(RecordingSink()) }
        }

        @Test func rejectsAFileThatIsNotAGame() throws {
            let session = try makeSession(RecordingSink())
            #expect(throws: EmulationError.gameRejected) {
                try session.load(GameFile(name: "Nada.gba", data: Data(count: 512)))
            }
            session.close()

            let sink = RecordingSink()
            let again = try makeSession(sink)
            defer { again.close() }
            _ = try again.load(testGame)
            for _ in 0..<10 { again.runFrame() }
            #expect(sink.pixel(x: 120, y: 80) == 0xF800)
        }

        @Test func stateRoundTripRestoresTheScreen() throws {
            let sink = RecordingSink()
            let joypad = JoypadState()
            let session = try makeSession(sink, joypad: joypad)
            defer { session.close() }
            _ = try session.load(latchingGame)
            for _ in 0..<10 { session.runFrame() }
            #expect(sink.pixel(x: 120, y: 80) == 0xF800)
            let saved = try session.saveState()
            #expect(!saved.isEmpty)

            joypad.set(mask: JoypadButton.a.bit)
            for _ in 0..<10 { session.runFrame() }
            joypad.set(mask: 0)
            for _ in 0..<10 { session.runFrame() }
            #expect(sink.pixel(x: 120, y: 80) == 0x07C0, "con traba sigue en verde después de soltar A")

            try session.loadState(saved)
            for _ in 0..<10 { session.runFrame() }
            #expect(sink.pixel(x: 120, y: 80) == 0xF800, "el estado guardado vuelve al rojo")
        }

        @Test func rejectsDataThatIsNotAState() throws {
            let sink = RecordingSink()
            let session = try makeSession(sink)
            defer { session.close() }
            _ = try session.load(testGame)
            for _ in 0..<10 { session.runFrame() }
            #expect(throws: EmulationError.stateLoadFailed) { try session.loadState(Data(count: 100)) }
            for _ in 0..<10 { session.runFrame() }
            #expect(sink.pixel(x: 120, y: 80) == 0xF800, "el juego sigue")
        }

        @Test func appliesKairoDefaults() throws {
            let session = try makeSession(RecordingSink())
            defer { session.close() }
            _ = try session.load(testGame)

            let value: String? = "mgba_use_bios".withCString { key in
                var variable = retro_variable(key: key, value: nil)
                guard session.environment.handle(15, &variable), let value = variable.value else { return nil }
                return String(cString: value)
            }
            #expect(value == "OFF", "Kairo no usa una BIOS externa")
        }
    }
}
