import Foundation
import LibretroC
import os

public enum EmulationError: Error, Equatable {
    /// El núcleo no está en la app o no se pudo abrir.
    case coreUnavailable
    /// El núcleo no aceptó el archivo como juego.
    case gameRejected
    /// Ya hay un juego abierto: los núcleos guardan su estado en variables globales.
    case anotherGameRunning
    /// El núcleo no pudo guardar el estado del juego, o el juego ya se cerró.
    case stateSaveFailed
    /// El núcleo no aceptó el estado (archivo dañado o de otro núcleo), o el juego ya se cerró.
    case stateLoadFailed
}

/// Recibe la imagen y el sonido de una sesión, en el hilo que llama a `runFrame`.
public protocol CoreSessionSink: AnyObject {
    /// Un cuadro de video. `pixels` vale solo durante la llamada.
    func videoFrame(_ pixels: UnsafeRawPointer, width: Int, height: Int, pitch: Int, format: PixelFormat)
    /// `count` cuadros de audio estéreo intercalados (izquierdo, derecho, …). Valen solo durante
    /// la llamada.
    func audioFrames(_ samples: UnsafePointer<Int16>, count: Int)
    /// El núcleo cambió el tamaño de la imagen o los tiempos.
    func avInfoChanged(_ info: GameAVInfo)
}

private let logger = Logger(subsystem: "app.kairo", category: "emulacion")

/// Un juego abierto en un núcleo libretro.
///
/// Las funciones de C que llama el núcleo no traen contexto y los núcleos guardan su estado en
/// variables globales, así que hay una sola sesión viva a la vez. Se usa desde un solo hilo.
public final class CoreSession {
    private let library: LibretroCoreLibrary
    private let directories: EmulationDirectories
    let joypad: JoypadState
    let environment: CoreEnvironment
    private weak var sink: CoreSessionSink?

    // Los bytes y la ruta del juego, en memoria propia hasta `retro_unload_game`.
    private var gameBytes: UnsafeMutableRawPointer?
    private var gamePath: UnsafeMutablePointer<CChar>?

    private var started = false
    private var loaded = false
    private var closed = false
    private var warnedAboutFormat = false

    /// Abre el núcleo para un juego nuevo. Lanza `.anotherGameRunning` si ya hay una sesión viva.
    public init(
        library: LibretroCoreLibrary, coreID: CoreID, directories: EmulationDirectories,
        joypad: JoypadState, sink: CoreSessionSink
    ) throws(EmulationError) {
        self.library = library
        self.directories = directories
        self.joypad = joypad
        self.sink = sink
        environment = CoreEnvironment(
            directories: directories, options: CoreOptions(overrides: coreID.kairoDefaultOptions))
        guard LibretroCallbacks.claim(self) else { throw .anotherGameRunning }
        started = true
        environment.onAVInfoChange = { [weak self] info in self?.sink?.avInfoChanged(info) }
        LibretroCallbacks.install(on: library)
        library.initialize()
    }

    deinit {
        close()
    }

    /// Carga el juego y devuelve su tamaño y sus tiempos. Lanza `.gameRejected` si el núcleo
    /// no lo acepta.
    public func load(_ game: GameFile) throws(EmulationError) -> GameAVInfo {
        precondition(started && !closed && !loaded, "una sesión carga un solo juego")
        let size = game.data.count
        let bytes = UnsafeMutableRawPointer.allocate(byteCount: max(size, 1), alignment: 16)
        game.data.copyBytes(to: bytes.assumingMemoryBound(to: UInt8.self), count: size)
        // libretro pide una ruta aunque el juego vaya en memoria: si no hay, una en Partidas.
        let path = strdup(game.path ?? directories.saves.appendingPathComponent(game.name).path)!
        var info = retro_game_info(path: path, data: bytes, size: size, meta: nil)
        guard library.loadGame(&info) else {
            bytes.deallocate()
            free(path)
            throw .gameRejected
        }
        gameBytes = bytes
        gamePath = path
        loaded = true

        var avInfo = retro_system_av_info()
        library.getSystemAVInfo(&avInfo)
        let result = GameAVInfo(avInfo)
        environment.avInfo = result
        return result
    }

    /// Corre un cuadro del juego. Mientras tanto llegan la imagen, el sonido y las preguntas
    /// por los controles.
    public func runFrame() {
        guard loaded, !closed else { return }
        library.run()
    }

    /// El estado del juego tal como lo da `retro_serialize`. Lanza `.stateSaveFailed` si el
    /// núcleo no puede o no hay juego abierto.
    public func saveState() throws(EmulationError) -> Data {
        guard loaded, !closed else { throw .stateSaveFailed }
        let size = library.serializeSize()
        guard size > 0 else { throw .stateSaveFailed }
        var data = Data(count: size)
        let saved = data.withUnsafeMutableBytes { library.serialize($0.baseAddress, size) }
        guard saved else { throw .stateSaveFailed }
        return data
    }

    /// Vuelve al estado `data` con `retro_unserialize`. Si el núcleo no lo acepta, lanza
    /// `.stateLoadFailed` y el juego sigue como estaba.
    public func loadState(_ data: Data) throws(EmulationError) {
        guard loaded, !closed, !data.isEmpty else { throw .stateLoadFailed }
        let restored = data.withUnsafeBytes { library.unserialize($0.baseAddress, $0.count) }
        guard restored else { throw .stateLoadFailed }
    }

    /// Descarga el juego y apaga el núcleo. Se puede llamar más de una vez.
    public func close() {
        guard started, !closed else { return }
        closed = true
        if loaded {
            library.unloadGame()
            loaded = false
        }
        library.deinitialize()
        gameBytes?.deallocate()
        gameBytes = nil
        free(gamePath)
        gamePath = nil
        LibretroCallbacks.release(self)
    }

    // MARK: - Lo que llega del núcleo

    func receiveVideo(_ data: UnsafeRawPointer?, width: Int, height: Int, pitch: Int) {
        // Sin datos, el núcleo repite el cuadro anterior (GET_CAN_DUPE): no hay nada que hacer.
        guard let data else { return }
        guard let format = environment.pixelFormat else {
            if !warnedAboutFormat {
                warnedAboutFormat = true
                logger.warning("El núcleo mandó un cuadro sin elegir el formato de los píxeles; se ignora.")
            }
            return
        }
        sink?.videoFrame(data, width: width, height: height, pitch: pitch, format: format)
    }

    func receiveAudio(_ samples: UnsafePointer<Int16>, count: Int) {
        sink?.audioFrames(samples, count: count)
    }

    func receiveAudioSample(left: Int16, right: Int16) {
        withUnsafeTemporaryAllocation(of: Int16.self, capacity: 2) { frame in
            frame[0] = left
            frame[1] = right
            sink?.audioFrames(frame.baseAddress!, count: 1)
        }
    }
}
