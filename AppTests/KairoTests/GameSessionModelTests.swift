import AVFoundation
import Foundation
import KairoEmulation
import KairoTestSupport
import Testing
import UIKit

@testable import Kairo

private let redBGRA: [UInt8] = [0, 0, 255, 255]

/// Los cuatro bytes (azul, verde, rojo, alfa) del centro de la pantalla de la GBA.
private func centerPixel(_ runner: EmulationRunner) -> [UInt8]? {
    runner.mailbox.withLatestFrame { frame in
        let offset = 80 * frame.bytesPerRow + 120 * 4
        return Array(frame.pixels[offset..<offset + 4])
    }
}

/// El número del último cuadro, o `nil` si todavía no hay ninguno.
private func latestSequence(_ runner: EmulationRunner) -> UInt64? {
    runner.mailbox.withLatestFrame { $0.sequence }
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
        let press = tracker.began(1, at: CGPoint(x: 318, y: 574))
        model.touchesChanged(tracker, press)
        let onlyA: Set<ControlTarget> = [.button(.a)]
        #expect(model.runner.joypad.mask == JoypadButton.a.bit)
        #expect(model.pressed == onlyA)
        ticker.fire(count: 10)
        await model.runner.sync()
        let pressedCenter = centerPixel(model.runner)
        let green = pressedCenter?[1] ?? 0
        #expect(green > 240, "el centro es \(String(describing: pressedCenter))")

        let release = tracker.ended(1, at: CGPoint(x: 318, y: 574))
        model.touchesChanged(tracker, release)
        ticker.fire(count: 10)
        await model.runner.sync()
        #expect(centerPixel(model.runner) == redBGRA)
        await model.exit()
    }

    @Test func pauseAndResume() async {
        let ticker = ManualTicker()
        let model = testModel(ticker)
        await model.start()
        ticker.fire(count: 5)
        await model.runner.sync()

        model.pause()
        #expect(model.phase == GameSessionModel.Phase.paused)
        #expect(UIApplication.shared.isIdleTimerDisabled == false)
        let before = latestSequence(model.runner) ?? 0
        ticker.fire(count: 30)
        await model.runner.sync()
        let whilePaused = latestSequence(model.runner) ?? 0
        #expect(whilePaused == before)

        model.resume()
        #expect(model.phase == GameSessionModel.Phase.playing)
        #expect(UIApplication.shared.isIdleTimerDisabled == true)
        ticker.fire(count: 30)
        await model.runner.sync()
        let afterResume = latestSequence(model.runner) ?? 0
        #expect(afterResume > before)
        await model.exit()
    }

    @Test func interruptionPausesTheGame() async throws {
        let model = testModel(ManualTicker())
        await model.start()
        let began: UInt = AVAudioSession.InterruptionType.began.rawValue
        NotificationCenter.default.post(
            name: AVAudioSession.interruptionNotification, object: AVAudioSession.sharedInstance(),
            userInfo: [AVAudioSessionInterruptionTypeKey: began])
        let deadline = Date().addingTimeInterval(2)
        while model.phase != .paused, Date() < deadline {
            try await Task.sleep(for: .milliseconds(20))
        }
        #expect(model.phase == GameSessionModel.Phase.paused)
        await model.exit()
    }
}
