import Foundation
import KairoEmulation
import Observation
import UIKit

/// Un juego abierto en pantalla: arranca el runner y dice en qué está.
@MainActor
@Observable
final class GameSessionModel: Identifiable {
    enum Phase: Equatable {
        case loading, playing, paused
        case failed(String)
    }

    let game: GameFile
    let runner: EmulationRunner
    private(set) var phase: Phase = .loading
    /// Si suena. Las pruebas lo apagan.
    let playsSound: Bool

    /// El nombre del archivo sin la extensión.
    var displayName: String {
        (game.name as NSString).deletingPathExtension
    }

    init(game: GameFile, ticker: any FrameTicker = DisplayLinkTicker(), playsSound: Bool = true) {
        self.game = game
        self.playsSound = playsSound
        runner = EmulationRunner(
            coreURL: CoreLocator.bundledCoreURL(for: .mgba), coreID: .mgba, game: game,
            directories: .kairo(), ticker: ticker)
    }

    /// Abre el juego. Termina en `.playing` o en `.failed` con un mensaje para la persona.
    func start() async {
        guard phase == .loading else { return }
        do {
            _ = try await runner.start()
            phase = .playing
            // Jugando, la pantalla no se apaga sola.
            UIApplication.shared.isIdleTimerDisabled = true
        } catch let error as EmulationError {
            phase = .failed(Self.message(for: error))
        } catch {
            phase = .failed(Self.message(for: .coreUnavailable))
        }
    }

    /// Cierra el juego.
    func exit() async {
        UIApplication.shared.isIdleTimerDisabled = false
        _ = await runner.stop()
    }

    static func message(for error: EmulationError) -> String {
        switch error {
        case .gameRejected: "Kairo no pudo abrir este juego. Puede que el archivo esté dañado."
        case .coreUnavailable: "No se pudo cargar el motor de GBA. Vuelve a instalar Kairo desde Xcode."
        case .anotherGameRunning: "Ya hay un juego abierto."
        }
    }
}

extension EmulationDirectories {
    /// Las carpetas de Kairo: `Application Support/Kairo/Sistema` para las dos, por ahora. Si no
    /// se puede crear, el núcleo igual corre, porque en este hito no guarda nada.
    static func kairo() -> EmulationDirectories {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let system = support.appendingPathComponent("Kairo/Sistema", isDirectory: true)
        try? FileManager.default.createDirectory(at: system, withIntermediateDirectories: true)
        return EmulationDirectories(system: system, saves: system)
    }
}
