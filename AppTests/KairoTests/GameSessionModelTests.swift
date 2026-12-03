import Foundation
import KairoEmulation
import KairoTestSupport
import Testing

@testable import Kairo

private let redBGRA: [UInt8] = [0, 0, 255, 255]

/// Los cuatro bytes (azul, verde, rojo, alfa) del centro de la pantalla de la GBA.
private func centerPixel(_ runner: EmulationRunner) -> [UInt8]? {
    runner.mailbox.withLatestFrame { frame in
        let offset = 80 * frame.bytesPerRow + 120 * 4
        return Array(frame.pixels[offset..<offset + 4])
    }
}

@MainActor
private func testModel(_ ticker: ManualTicker) -> GameSessionModel {
    GameSessionModel(game: GameFile(name: "Prueba.gba", data: TestROM.gba()), ticker: ticker, playsSound: false)
}

/// Cada prueba abre el núcleo, que tiene estado global: van de a una.
@MainActor
@Suite(.serialized) struct GameSessionModelTests {
    @Test func startsAndShowsTheGame() async {
        let ticker = ManualTicker()
        let model = testModel(ticker)
        #expect(model.displayName == "Prueba")
        await model.start()
        #expect(model.phase == GameSessionModel.Phase.playing)

        ticker.fire(count: 10)
        await model.runner.sync()
        #expect(centerPixel(model.runner) == redBGRA)
        await model.exit()
    }

    @Test func brokenGameFails() async {
        let model = GameSessionModel(
            game: GameFile(name: "Nada.gba", data: Data(count: 512)), ticker: ManualTicker(), playsSound: false)
        await model.start()
        let expected = GameSessionModel.Phase.failed("Kairo no pudo abrir este juego. Puede que el archivo esté dañado.")
        #expect(model.phase == expected)
        await model.exit()
    }

    @Test func pressingAPaintsGreen() async {
        let ticker = ManualTicker()
        let model = testModel(ticker)
        await model.start()

        var tracker = TouchTracker()
        let press = tracker.began(1, at: CGPoint(x: 316, y: 528))
        model.touchesChanged(tracker, press)
        let onlyA: Set<ControlTarget> = [.button(.a)]
        #expect(model.runner.joypad.mask == JoypadButton.a.bit)
        #expect(model.pressed == onlyA)
        ticker.fire(count: 10)
        await model.runner.sync()
        let pressedCenter = centerPixel(model.runner)
        let green = pressedCenter?[1] ?? 0
        #expect(green > 240, "el centro es \(String(describing: pressedCenter))")

        let release = tracker.ended(1, at: CGPoint(x: 316, y: 528))
        model.touchesChanged(tracker, release)
        ticker.fire(count: 10)
        await model.runner.sync()
        #expect(centerPixel(model.runner) == redBGRA)
        await model.exit()
    }
}
