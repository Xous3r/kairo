import Foundation
import KairoEmulation
import KairoTestSupport
import Testing

@testable import Kairo

private let redBGRA: [UInt8] = [0, 0, 255, 255]

/// Cada prueba abre el núcleo, que tiene estado global: van de a una.
@MainActor
@Suite(.serialized) struct GameSessionModelTests {
    @Test func startsAndShowsTheGame() async {
        let ticker = ManualTicker()
        let model = GameSessionModel(
            game: GameFile(name: "Prueba.gba", data: TestROM.gba()), ticker: ticker, playsSound: false)
        #expect(model.displayName == "Prueba")
        await model.start()
        #expect(model.phase == GameSessionModel.Phase.playing)

        ticker.fire(count: 10)
        await model.runner.sync()
        let center = model.runner.mailbox.withLatestFrame { frame in
            let offset = 80 * frame.bytesPerRow + 120 * 4
            return Array(frame.pixels[offset..<offset + 4])
        }
        #expect(center == redBGRA)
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
}
