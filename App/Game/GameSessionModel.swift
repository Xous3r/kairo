import AVFoundation
import Foundation
import KairoEmulation
import Observation
import UIKit
import os

/// Un aviso corto arriba de la pantalla del juego. `isInfo` lleva el ícono de información (sin
/// guardado o un error) en vez del de listo; `offersUndo` muestra Deshacer.
struct GameToast: Identifiable, Equatable {
    let id = UUID()
    let message: String
    let isInfo: Bool
    let offersUndo: Bool
}

/// Un juego abierto en pantalla: arranca el runner, dice en qué está, guarda y carga el
/// guardado rápido y cambia la velocidad.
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
    /// El aviso que se ve ahora, si hay.
    private(set) var toast: GameToast?
    /// El guardado rápido de este juego, si hay, para la tarjeta de Pausa.
    private(set) var quickSaveInfo: QuickSaveInfo?
    /// Cuántos cuadros corre por cada refresco de la pantalla: 1, 2, 4 u 8.
    private(set) var speed = 1
    private let quickSaves: QuickSaveStore
    /// Cómo estaba el juego antes de cargar, mientras el aviso ofrece Deshacer.
    @ObservationIgnored private var undoState: Data?
    /// Un guardado, una carga o un deshacer en curso: mientras tanto, otro toque no hace nada.
    @ObservationIgnored private var isBusy = false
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

    /// `statesRoot` es la carpeta de los estados guardados (`Application Support/Kairo/Estados`);
    /// las pruebas pasan una temporal.
    init(
        game: GameFile, ticker: any FrameTicker = DisplayLinkTicker(), playsSound: Bool = true,
        statesRoot: URL = QuickSaveStore.defaultRoot
    ) {
        self.game = game
        self.playsSound = playsSound
        quickSaves = QuickSaveStore.forGame(named: game.name, in: statesRoot)
        runner = EmulationRunner(
            coreURL: CoreLocator.bundledCoreURL(for: .mgba), coreID: .mgba, game: game,
            directories: .kairo(), ticker: ticker)
        // Después de todo lo demás: guardar una propiedad observada ya usa `self`.
        quickSaveInfo = quickSaves.info()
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
            if speed != 1 {
                runner.setSpeed(speed)
            }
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

    // MARK: - Guardado rápido

    /// GUARDAR: escribe el guardado rápido de este juego. Funciona también en pausa. Devuelve si
    /// se pudo.
    @discardableResult
    func quickSave() async -> Bool {
        guard hasGame, !isBusy else { return false }
        isBusy = true
        defer { isBusy = false }
        do {
            let state = try await runner.saveState()
            let thumbnail = runner.mailbox.latestFramePNG()
            let core = runner.coreDescription
            let store = quickSaves
            let date = Date()
            // Escribir el archivo no frena la pantalla.
            try await Task.detached {
                try store.save(state: state, thumbnail: thumbnail, core: core, date: date)
            }.value
            quickSaveInfo = quickSaves.info()
            show("Guardado rápido listo")
            return true
        } catch {
            Self.log.error("No se pudo hacer el guardado rápido: \(String(describing: error), privacy: .public)")
            show(Self.message(for: .stateSaveFailed), isInfo: true)
            return false
        }
    }

    /// CARGAR: vuelve al guardado rápido y ofrece Deshacer. Si se carga otra vez mientras
    /// Deshacer sigue ofrecido, Deshacer vuelve a donde estaba antes de la primera carga: así dos
    /// toques seguidos no pierden la partida.
    func quickLoad() async {
        guard hasGame, !isBusy else { return }
        isBusy = true
        defer { isBusy = false }
        let saved: Data?
        do {
            saved = try quickSaves.loadState()
        } catch {
            show(Self.message(for: .stateLoadFailed), isInfo: true)
            return
        }
        guard let saved else {
            show("Sin guardado rápido: toca GUARDAR", isInfo: true)
            return
        }
        do {
            let before: Data
            if let kept = undoState {
                before = kept
            } else {
                before = try await runner.saveState()
            }
            try await runner.loadState(saved)
            show("Volviste al guardado rápido", undo: before)
        } catch {
            Self.log.error("No se pudo cargar el guardado rápido: \(String(describing: error), privacy: .public)")
            show(Self.message(for: .stateLoadFailed), isInfo: true)
        }
    }

    /// Deshacer: vuelve a como estaba el juego antes de cargar. Solo mientras el aviso lo ofrece.
    func undoQuickLoad() async {
        guard hasGame, !isBusy, let before = undoState else { return }
        isBusy = true
        defer { isBusy = false }
        undoState = nil
        do {
            try await runner.loadState(before)
            show("Listo: sigues donde estabas")
        } catch {
            show("No se pudo deshacer", isInfo: true)
        }
    }

    /// Quita el aviso `id` si sigue en pantalla; con él se va Deshacer. Uno más viejo no quita al
    /// nuevo.
    func dismissToast(_ id: GameToast.ID) {
        guard toast?.id == id else { return }
        toast = nil
        undoState = nil
    }

    private func show(_ message: String, isInfo: Bool = false, undo: Data? = nil) {
        undoState = undo
        toast = GameToast(message: message, isInfo: isInfo, offersUndo: undo != nil)
    }

    /// Si hay un juego abierto, jugando o en pausa.
    private var hasGame: Bool {
        phase == .playing || phase == .paused
    }

    // MARK: - Avance rápido

    /// El botón del encabezado: 1x, 2x, 4x y otra vez 1x. Desde 8x (que se elige en Pausa)
    /// vuelve a 1x.
    func cycleSpeed() {
        switch speed {
        case 1: setSpeed(2)
        case 2: setSpeed(4)
        default: setSpeed(1)
        }
    }

    /// Corre `multiplier` cuadros por refresco, entre 1 y 8. A más de 1x no suena.
    func setSpeed(_ multiplier: Int) {
        let clamped = min(max(multiplier, 1), EmulationRunner.maxSpeed)
        speed = clamped
        runner.setSpeed(clamped)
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
        case .stateSaveFailed: "No se pudo hacer el guardado rápido"
        case .stateLoadFailed: "No se pudo cargar el guardado rápido"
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
