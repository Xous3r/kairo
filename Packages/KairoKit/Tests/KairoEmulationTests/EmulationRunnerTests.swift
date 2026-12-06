import Foundation
import KairoEmulation
import KairoTestSupport
import Testing

// Colores en BGRA8, con su tipo escrito: los literales sueltos dentro de #expect hacen
// lento el chequeo de tipos.
private let redBGRA: [UInt8] = [0, 0, 255, 255]
private let blueBGRA: [UInt8] = [255, 0, 0, 255]

private let testGame = GameFile(name: "Prueba.gba", data: TestROM.gba())
/// Se queda en verde después de apretar A: así se ve si un estado vuelve atrás.
private let latchingGame = GameFile(name: "Traba.gba", data: TestROM.gba(latching: true))

/// Un runner de mGBA con carpetas nuevas.
private func makeRunner(
    _ ticker: ManualTicker, game: GameFile = testGame, coreURL: URL? = mgbaURL, coreID: CoreID = .mgba
) throws -> EmulationRunner {
    EmulationRunner(coreURL: coreURL, coreID: coreID, game: game, directories: try tempDirectories(), ticker: ticker)
}

/// El número del último cuadro, o `nil` si todavía no hay ninguno.
private func sequence(_ runner: EmulationRunner) -> UInt64? {
    runner.mailbox.withLatestFrame { $0.sequence }
}

/// El verde de la ROM llega con 251 en el canal verde (6 bits pasados a 8).
private func isGreen(_ pixel: [UInt8]?) -> Bool {
    guard let pixel else { return false }
    return pixel[0] == 0 && pixel[1] > 240 && pixel[2] == 0
}

/// Los cuatro bytes (azul, verde, rojo, alfa) del centro de la pantalla de la GBA.
private func centerPixel(_ runner: EmulationRunner) -> [UInt8]? {
    runner.mailbox.withLatestFrame { frame in
        let offset = 80 * frame.bytesPerRow + 120 * 4
        return Array(frame.pixels[offset..<offset + 4])
    }
}

// Cada prueba termina con `stop()` aunque falle una revisión: un hilo que queda corriendo
// tendría tomado el núcleo para las pruebas que siguen.
extension OneCoreAtATime {
    @Suite struct Runner {
        @Test func runsOneFramePerTick() async throws {
            let ticker = ManualTicker()
            let runner = try makeRunner(ticker)
            #expect(runner.coreDescription.isEmpty)
            let info = try await runner.start()
            #expect(info.baseWidth == 240)
            #expect(runner.coreDescription.hasPrefix("mGBA "), "llegó \(runner.coreDescription)")

            ticker.fire(count: 120)
            await runner.sync()
            #expect(sequence(runner) == 120)
            #expect(centerPixel(runner) == redBGRA)
            #expect(runner.meter.latest?.fps == 60)
            _ = await runner.stop()
        }

        @Test func pausedRunsNothing() async throws {
            let ticker = ManualTicker()
            let runner = try makeRunner(ticker)
            _ = try await runner.start()
            ticker.fire(count: 10)
            await runner.sync()
            let before = sequence(runner) ?? 0

            runner.pause()
            ticker.fire(count: 30)
            await runner.sync()
            #expect(sequence(runner) == before)

            runner.resume()
            ticker.fire(count: 1)
            await runner.sync()
            #expect(sequence(runner) == before + 1)
            _ = await runner.stop()
        }

        @Test func stopThenStartAgain() async throws {
            let ticker = ManualTicker()
            let runner = try makeRunner(ticker)
            _ = try await runner.start()
            ticker.fire(count: 90)
            await runner.sync()
            let report = await runner.stop()
            #expect(report.duration > 0)

            let blueTicker = ManualTicker()
            let blue = try makeRunner(blueTicker, game: GameFile(name: "Azul.gba", data: TestROM.gba(released: TestROM.blue)))
            _ = try await blue.start()
            blueTicker.fire(count: 10)
            await blue.sync()
            #expect(centerPixel(blue) == blueBGRA)
            _ = await blue.stop()
        }

        @Test func nonGameFailsCleanly() async throws {
            let rejected = try makeRunner(ManualTicker(), game: GameFile(name: "Nada.gba", data: Data(count: 512)))
            await #expect(throws: EmulationError.gameRejected) { try await rejected.start() }

            let ticker = ManualTicker()
            let runner = try makeRunner(ticker)
            _ = try await runner.start()
            ticker.fire(count: 10)
            await runner.sync()
            #expect(centerPixel(runner) == redBGRA)
            _ = await runner.stop()
        }

        @Test func runnerSavesAndLoadsOnItsThread() async throws {
            let ticker = ManualTicker()
            let runner = try makeRunner(ticker, game: latchingGame)
            _ = try await runner.start()
            ticker.fire(count: 10)
            await runner.sync()
            #expect(centerPixel(runner) == redBGRA)
            let saved = try? await runner.saveState()

            runner.joypad.set(mask: JoypadButton.a.bit)
            ticker.fire(count: 10)
            await runner.sync()
            runner.joypad.set(mask: 0)
            ticker.fire(count: 10)
            await runner.sync()
            #expect(isGreen(centerPixel(runner)), "llegó \(String(describing: centerPixel(runner)))")

            var loaded = false
            if let saved {
                loaded = (try? await runner.loadState(saved)) != nil
            }
            ticker.fire(count: 10)
            await runner.sync()
            let afterLoad = centerPixel(runner)
            _ = await runner.stop()
            #expect(saved != nil, "no se pudo guardar")
            #expect(loaded, "no se pudo cargar")
            #expect(afterLoad == redBGRA, "después de cargar llegó \(String(describing: afterLoad))")
        }

        @Test func stateCallsAfterStopFail() async throws {
            let runner = try makeRunner(ManualTicker())
            _ = try await runner.start()
            _ = await runner.stop()
            await #expect(throws: EmulationError.stateSaveFailed) { try await runner.saveState() }
            await #expect(throws: EmulationError.stateLoadFailed) { try await runner.loadState(Data(count: 8)) }
        }

        @Test func fastForwardRunsSeveralFramesPerTick() async throws {
            let ticker = ManualTicker()
            let runner = try makeRunner(ticker)
            _ = try await runner.start()
            ticker.fire(count: 1)
            await runner.sync()
            runner.setSpeed(4)
            ticker.fire(count: 10)
            await runner.sync()
            #expect(sequence(runner) == 41)
            _ = await runner.stop()
        }

        @Test func speedStaysBetweenOneAndEight() async throws {
            let ticker = ManualTicker()
            let runner = try makeRunner(ticker)
            _ = try await runner.start()
            ticker.fire(count: 1)
            await runner.sync()
            runner.setSpeed(16)
            ticker.fire(count: 1)
            await runner.sync()
            #expect(sequence(runner) == 9, "16x queda en 8x")
            runner.setSpeed(0)
            ticker.fire(count: 1)
            await runner.sync()
            #expect(sequence(runner) == 10, "0x queda en 1x")
            _ = await runner.stop()
        }

        @Test func pauseAndResumeKeepFastForwardSilent() async throws {
            let ticker = ManualTicker()
            let runner = try makeRunner(ticker)
            _ = try await runner.start()
            let silentAtStart = runner.resampler.isPaused
            runner.setSpeed(2)
            await runner.sync()
            let silentFast = runner.resampler.isPaused
            runner.pause()
            runner.resume()
            await runner.sync()
            let silentAfterResume = runner.resampler.isPaused
            runner.setSpeed(1)
            await runner.sync()
            let silentAtNormalSpeed = runner.resampler.isPaused
            _ = await runner.stop()
            #expect(silentAtStart == false)
            #expect(silentFast, "a 2x no suena")
            #expect(silentAfterResume, "seguir después de la pausa no prende el sonido a 2x")
            #expect(silentAtNormalSpeed == false)
        }

        @Test func missingOrWrongCore() async throws {
            let missing = try makeRunner(ManualTicker(), coreURL: nil)
            await #expect(throws: EmulationError.coreUnavailable) { try await missing.start() }

            let nestopiaURL = CoreLocator.macOSDylibURL(for: .nestopia, in: coresDir)
            let wrong = try makeRunner(ManualTicker(), coreURL: nestopiaURL, coreID: .mgba)
            await #expect(throws: EmulationError.coreUnavailable) { try await wrong.start() }
        }
    }
}
