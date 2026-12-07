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

/// Si el píxel es el verde de la ROM de prueba.
private func isGreen(_ pixel: [UInt8]?) -> Bool {
    guard let pixel else { return false }
    return pixel[1] > 240 && pixel[2] < 16
}

/// Una carpeta de estados que todavía no existe, distinta en cada prueba.
private func newStatesRoot() -> URL {
    FileManager.default.temporaryDirectory.appendingPathComponent("Estados-\(UUID().uuidString)", isDirectory: true)
}

@MainActor
private func testModel(_ ticker: ManualTicker, statesRoot: URL = newStatesRoot()) -> GameSessionModel {
    GameSessionModel(
        game: GameFile(name: "Prueba.gba", data: TestROM.gba()), ticker: ticker, playsSound: false,
        statesRoot: statesRoot)
}

/// Con la ROM con traba: roja hasta que se aprieta A y verde desde entonces.
@MainActor
private func latchingModel(_ ticker: ManualTicker, statesRoot: URL) -> GameSessionModel {
    GameSessionModel(
        game: GameFile(name: "Traba.gba", data: TestROM.gba(latching: true)), ticker: ticker, playsSound: false,
        statesRoot: statesRoot)
}

/// Corre `count` cuadros y espera a que el hilo de emulación los termine.
@MainActor
private func run(_ count: Int, _ ticker: ManualTicker, _ model: GameSessionModel) async {
    ticker.fire(count: count)
    await model.runner.sync()
}

/// Aprieta A unos cuadros y la suelta: con la ROM con traba, la pantalla queda verde.
@MainActor
private func pressA(_ ticker: ManualTicker, _ model: GameSessionModel) async {
    model.runner.joypad.set(mask: JoypadButton.a.bit)
    await run(5, ticker, model)
    model.runner.joypad.set(mask: 0)
    await run(5, ticker, model)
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
            game: GameFile(name: "Nada.gba", data: Data(count: 512)), ticker: ManualTicker(), playsSound: false,
            statesRoot: newStatesRoot())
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
    // MARK: - Guardado rápido

    @Test func quickLoadWithoutSaveExplains() async {
        let model = latchingModel(ManualTicker(), statesRoot: newStatesRoot())
        await model.start()
        #expect(model.quickSaveInfo == nil)
        await model.quickLoad()
        #expect(model.toast?.message == "Sin guardado rápido: toca GUARDAR")
        #expect(model.toast?.isInfo == true)
        #expect(model.toast?.offersUndo == false)
        #expect(model.phase == GameSessionModel.Phase.playing)
        await model.exit()
    }

    @Test func quickSaveThenLoadGoesBack() async {
        let root = newStatesRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let ticker = ManualTicker()
        let model = latchingModel(ticker, statesRoot: root)
        await model.start()
        await run(10, ticker, model)
        #expect(centerPixel(model.runner) == redBGRA)

        let saved = await model.quickSave()
        #expect(saved)
        #expect(model.toast?.message == "Guardado rápido listo")
        #expect(model.toast?.isInfo == false)
        #expect(model.quickSaveInfo?.thumbnail != nil, "la tarjeta de Pausa tiene su miniatura")

        await pressA(ticker, model)
        #expect(isGreen(centerPixel(model.runner)), "con la traba queda verde")

        await model.quickLoad()
        #expect(model.toast?.message == "Volviste al guardado rápido")
        #expect(model.toast?.offersUndo == true)
        await run(10, ticker, model)
        #expect(centerPixel(model.runner) == redBGRA, "volvió a antes de apretar A")

        await model.undoQuickLoad()
        #expect(model.toast?.message == "Listo: sigues donde estabas")
        #expect(model.toast?.offersUndo == false)
        await run(10, ticker, model)
        #expect(isGreen(centerPixel(model.runner)), "Deshacer volvió a donde estaba")
        await model.exit()
    }

    /// Tocar CARGAR dos veces seguidas no pierde la partida: Deshacer vuelve a donde estaba
    /// antes de la primera carga.
    @Test func loadingTwiceKeepsWhereYouWere() async {
        let root = newStatesRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let ticker = ManualTicker()
        let model = latchingModel(ticker, statesRoot: root)
        await model.start()
        await run(10, ticker, model)
        _ = await model.quickSave()
        await pressA(ticker, model)

        await model.quickLoad()
        await run(5, ticker, model)
        await model.quickLoad()
        #expect(model.toast?.message == "Volviste al guardado rápido")
        #expect(model.toast?.offersUndo == true)
        await model.undoQuickLoad()
        #expect(model.toast?.message == "Listo: sigues donde estabas")
        await run(10, ticker, model)
        #expect(isGreen(centerPixel(model.runner)), "Deshacer volvió a antes de la primera carga")
        await model.exit()
    }

    /// Cuando se va el aviso, Deshacer ya no está.
    @Test func undoEndsWithItsToast() async throws {
        let root = newStatesRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let ticker = ManualTicker()
        let model = latchingModel(ticker, statesRoot: root)
        await model.start()
        await run(10, ticker, model)
        _ = await model.quickSave()
        await pressA(ticker, model)
        await model.quickLoad()

        let toast = try #require(model.toast)
        model.dismissToast(toast.id)
        #expect(model.toast == nil)
        await model.undoQuickLoad()
        #expect(model.toast == nil)
        await run(10, ticker, model)
        #expect(centerPixel(model.runner) == redBGRA, "sigue en el guardado rápido")
        await model.exit()
    }

    /// Un aviso viejo que se termina no se lleva el nuevo.
    @Test func dismissingAnOldToastKeepsTheNewOne() async throws {
        let model = latchingModel(ManualTicker(), statesRoot: newStatesRoot())
        await model.start()
        await model.quickLoad()
        let old = try #require(model.toast)
        _ = await model.quickSave()
        let new = try #require(model.toast)
        #expect(new.id != old.id)
        model.dismissToast(old.id)
        #expect(model.toast?.id == new.id)
        model.dismissToast(new.id)
        #expect(model.toast == nil)
        await model.exit()
    }

    @Test func quickSaveSurvivesReopening() async {
        let root = newStatesRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let firstTicker = ManualTicker()
        let first = latchingModel(firstTicker, statesRoot: root)
        await first.start()
        await pressA(firstTicker, first)
        let saved = await first.quickSave()
        #expect(saved)
        await first.exit()

        let ticker = ManualTicker()
        let second = latchingModel(ticker, statesRoot: root)
        #expect(second.quickSaveInfo != nil, "al volver a abrir, la tarjeta ya está")
        await second.start()
        await run(10, ticker, second)
        #expect(centerPixel(second.runner) == redBGRA)
        await second.quickLoad()
        await run(10, ticker, second)
        #expect(isGreen(centerPixel(second.runner)), "cargó lo que se guardó antes de cerrar")
        await second.exit()
    }

    @Test func quickSaveWhilePausedWorks() async {
        let root = newStatesRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let ticker = ManualTicker()
        let model = latchingModel(ticker, statesRoot: root)
        await model.start()
        await run(10, ticker, model)
        model.pause()
        let saved = await model.quickSave()
        #expect(saved)
        #expect(model.phase == GameSessionModel.Phase.paused, "guardar no saca de la pausa")

        model.resume()
        await pressA(ticker, model)
        await model.quickLoad()
        await run(10, ticker, model)
        #expect(centerPixel(model.runner) == redBGRA, "se guardó lo que había en pausa")
        await model.exit()
    }

    @Test func damagedQuickSaveExplains() async throws {
        let root = newStatesRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let folder = QuickSaveStore.forGame(named: "Traba.gba", in: root).directory
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data(count: 100).write(to: folder.appendingPathComponent("rapido.state"))

        let ticker = ManualTicker()
        let model = latchingModel(ticker, statesRoot: root)
        await model.start()
        await pressA(ticker, model)
        await model.quickLoad()
        #expect(model.toast?.message == "No se pudo cargar el guardado rápido")
        #expect(model.toast?.isInfo == true)
        #expect(model.toast?.offersUndo == false)
        #expect(model.phase == GameSessionModel.Phase.playing)
        await run(10, ticker, model)
        #expect(isGreen(centerPixel(model.runner)), "el juego sigue como estaba")
        await model.exit()
    }

    @Test func quickSaveThatCannotWriteExplains() async throws {
        // La carpeta de estados es un archivo: no se puede crear nada adentro.
        let root = newStatesRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        try Data([0]).write(to: root)

        let model = latchingModel(ManualTicker(), statesRoot: root)
        await model.start()
        let saved = await model.quickSave()
        #expect(saved == false)
        #expect(model.toast?.message == "No se pudo hacer el guardado rápido")
        #expect(model.toast?.isInfo == true)
        #expect(model.quickSaveInfo == nil)
        await model.exit()
    }

    // MARK: - Avance rápido

    @Test func speedCyclesAndReachesTheRunner() async {
        let ticker = ManualTicker()
        let model = testModel(ticker)
        await model.start()
        #expect(model.speed == 1)
        model.cycleSpeed()
        #expect(model.speed == 2)
        model.cycleSpeed()
        #expect(model.speed == 4)

        await run(5, ticker, model)
        let before = latestSequence(model.runner) ?? 0
        await run(10, ticker, model)
        let after = latestSequence(model.runner) ?? 0
        #expect(after - before == 40, "a 4x, 10 refrescos corren 40 cuadros")

        model.cycleSpeed()
        #expect(model.speed == 1)
        model.setSpeed(8)
        #expect(model.speed == 8)
        model.cycleSpeed()
        #expect(model.speed == 1, "desde 8x el botón vuelve a 1x")
        await model.exit()
    }
}
