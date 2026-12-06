import AVFoundation
import Foundation
import KairoEmulation
import Observation
import UIKit
import os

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
    /// Lo que está apretado en pantalla, para dibujarlo hundido.
    private(set) var pressed: Set<ControlTarget> = []
    /// Si suena. Las pruebas lo apagan.
    let playsSound: Bool
    /// Una vibración corta cada vez que un dedo aprieta algo nuevo.
    private let haptics = UIImpactFeedbackGenerator(style: .light)
    @ObservationIgnored private var audioOutput: AudioOutput?
    @ObservationIgnored private var interruptionObserver: (any NSObjectProtocol)?
    /// Cuándo empezó a correr, para el registro de rendimiento.
    @ObservationIgnored private var startDate: Date?
    private static let log = Logger(subsystem: "app.kairo", category: "juego")

    /// El nombre del archivo sin la extensión.
    var displayName: String {
        (game.name as NSString).deletingPathExtension
    }

    /// "60 FPS", del último segundo completo, si está prendido "Mostrar FPS"; si no, `nil`.
    var fpsText: String? {
        guard UserDefaults.standard.bool(forKey: SettingsKey.showFPS), let latest = runner.meter.latest else {
            return nil
        }
        return "\(latest.fps) FPS"
    }

    init(game: GameFile, ticker: any FrameTicker = DisplayLinkTicker(), playsSound: Bool = true) {
        self.game = game
        self.playsSound = playsSound
        runner = EmulationRunner(
            coreURL: CoreLocator.bundledCoreURL(for: .mgba), coreID: .mgba, game: game,
            directories: .kairo(), ticker: ticker)
        // Una llamada o una alarma pausan el juego, con o sin sonido. Al terminar no sigue solo.
        interruptionObserver = NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification, object: nil, queue: .main
        ) { [weak self] notification in
            let type = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
            guard type == AVAudioSession.InterruptionType.began.rawValue else { return }
            MainActor.assumeIsolated {
                self?.pause()
            }
        }
    }

    /// Abre el juego. Termina en `.playing` o en `.failed` con un mensaje para la persona.
    func start() async {
        guard phase == .loading else { return }
        do {
            _ = try await runner.start()
            startDate = Date()
            phase = .playing
            haptics.prepare()
            // Jugando, la pantalla no se apaga sola.
            UIApplication.shared.isIdleTimerDisabled = true
            if playsSound {
                startSound()
            }
        } catch {
            // `runner.start()` solo lanza `EmulationError`, así que `error` ya es de ese tipo.
            phase = .failed(Self.message(for: error))
        }
    }

    /// Los dedos cambiaron: los botones llegan al núcleo al instante. Tocar el menú pausa.
    func touchesChanged(_ tracker: TouchTracker, _ event: TouchEvent) {
        runner.joypad.set(mask: tracker.mask)
        pressed = tracker.pressed
        if !event.newlyPressed.isEmpty {
            haptics.impactOccurred(intensity: 0.7)
        }
        if event.menuTapped {
            pause()
        }
    }

    /// Detiene el juego y el sonido, suelta los botones y deja que la pantalla se apague sola.
    func pause() {
        guard phase == .playing else { return }
        runner.pause()
        audioOutput?.pause()
        runner.joypad.set(mask: 0)
        pressed = []
        phase = .paused
        UIApplication.shared.isIdleTimerDisabled = false
    }

    /// Sigue después de `pause()`.
    func resume() {
        guard phase == .paused else { return }
        runner.resume()
        startOutput()
        phase = .playing
        UIApplication.shared.isIdleTimerDisabled = true
    }

    /// Para VoiceOver: aprieta `button` durante 0,1 s.
    func tap(_ button: JoypadButton) {
        guard phase == .playing else { return }
        let target = ControlTarget.button(button)
        pressed.insert(target)
        runner.joypad.set(mask: runner.joypad.mask | button.bit)
        Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(100))
            guard let self else { return }
            pressed.remove(target)
            runner.joypad.set(mask: runner.joypad.mask & ~button.bit)
        }
    }

    /// Cierra el juego.
    func exit() async {
        UIApplication.shared.isIdleTimerDisabled = false
        if let interruptionObserver {
            NotificationCenter.default.removeObserver(interruptionObserver)
            self.interruptionObserver = nil
        }
        audioOutput?.stop()
        audioOutput = nil
        let report = await runner.stop()
        if let startDate {
            self.startDate = nil
            saveToLog(report, startedAt: startDate)
        }
    }

    /// Agrega la partida al registro de rendimiento. Si la app se cierra a la fuerza, esa
    /// partida no queda.
    private func saveToLog(_ report: SessionPerformance, startedAt date: Date) {
        let entry = PerformanceLogEntry(
            date: date,
            appVersion: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "",
            device: PerformanceLogEntry.currentDevice(),
            system: "\(UIDevice.current.systemName) \(UIDevice.current.systemVersion)",
            core: runner.coreDescription,
            gameName: game.name,
            performance: report)
        do {
            try PerformanceLog.standard().append(entry)
        } catch {
            Self.log.error("No se pudo guardar el registro de rendimiento: \(String(describing: error), privacy: .public)")
        }
    }

    /// Prepara el audio del sistema y conecta la salida. Si algo falla, el juego sigue sin sonido.
    private func startSound() {
        do {
            // `.ambient`: respeta el interruptor de silencio y se mezcla con la música de la persona.
            try AVAudioSession.sharedInstance().setCategory(.ambient)
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            Self.log.error("No se pudo preparar el audio: \(String(describing: error), privacy: .public)")
        }
        audioOutput = AudioOutput(resampler: runner.resampler)
        startOutput()
    }

    private func startOutput() {
        do {
            try audioOutput?.start()
        } catch {
            Self.log.error("El juego sigue sin sonido: \(String(describing: error), privacy: .public)")
        }
    }

    static func message(for error: EmulationError) -> String {
        switch error {
        case .gameRejected: "Kairo no pudo abrir este juego. Puede que el archivo esté dañado."
        case .coreUnavailable: "No se pudo cargar el motor de GBA. Vuelve a instalar Kairo desde Xcode."
        case .anotherGameRunning: "Ya hay un juego abierto."
        case .stateSaveFailed: "No se pudo hacer el guardado rápido."
        case .stateLoadFailed: "No se pudo cargar el guardado rápido."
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
