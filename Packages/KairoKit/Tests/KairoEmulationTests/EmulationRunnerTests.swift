import Foundation
import KairoEmulation
import KairoTestSupport
import Testing

// Colores en BGRA8, con su tipo escrito: los literales sueltos dentro de #expect hacen
// lento el chequeo de tipos.
private let redBGRA: [UInt8] = [0, 0, 255, 255]
private let blueBGRA: [UInt8] = [255, 0, 0, 255]

private let testGame = GameFile(name: "Prueba.gba", data: TestROM.gba())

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

        @Test func missingOrWrongCore() async throws {
            let missing = try makeRunner(ManualTicker(), coreURL: nil)
            await #expect(throws: EmulationError.coreUnavailable) { try await missing.start() }

            let nestopiaURL = CoreLocator.macOSDylibURL(for: .nestopia, in: coresDir)
            let wrong = try makeRunner(ManualTicker(), coreURL: nestopiaURL, coreID: .mgba)
            await #expect(throws: EmulationError.coreUnavailable) { try await wrong.start() }
        }
    }
}
