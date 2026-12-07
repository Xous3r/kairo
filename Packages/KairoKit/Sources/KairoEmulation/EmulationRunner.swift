import Foundation

/// Corre un juego en su propio hilo, "Kairo · emulación": abre el núcleo, corre un cuadro por
/// cada refresco del reloj y deja la imagen en `mailbox` y el sonido en `resampler`.
///
/// Todo lo del núcleo pasa en ese hilo. Lo que se pide desde afuera (`pause()`, `resume()`,
/// `saveState()`, `loadState(_:)`, `sync()` y `stop()`) se encola en su run loop y corre en orden.
public final class EmulationRunner: @unchecked Sendable {
    /// El avance rápido más alto: cuadros que corre por cada uno normal.
    public static let maxSpeed = 8

    public let mailbox = FrameMailbox()
    public let joypad = JoypadState()
    public let resampler: AudioResampler
    public let meter = PerformanceMeter()

    /// Nombre y versión del núcleo, por ejemplo "mGBA 0.11-dev 7a12d6d". Vacío antes de `start()`.
    public var coreDescription: String {
        lock.withLock { coreText }
    }

    private let coreURL: URL?
    private let coreID: CoreID
    private let game: GameFile
    private let directories: EmulationDirectories
    private let ticker: any FrameTicker
    private let output: Output

    // Lo que se lee desde otros hilos, con `lock`.
    private let lock = NSLock()
    private var coreText = ""
    /// El run loop del hilo mientras acepta pedidos.
    private var runLoop: CFRunLoop?

    // Solo en el hilo de emulación.
    private var session: CoreSession?
    private var pacer = FramePacer(coreFPS: 60, refreshRate: 60)
    private var paused = false
    /// Cuadros por cada uno normal, de 1 a `maxSpeed`.
    private var speed = 1
    private var playTime: TimeInterval = 0
    private var hasPlayed = false
    /// Desde dónde cuenta el tiempo de juego: la hora del primer refresco desde que empezó o
    /// siguió, y el tiempo de juego en ese momento.
    private var segment: (start: TimeInterval, base: TimeInterval)?

    public init(
        coreURL: URL?, coreID: CoreID, game: GameFile, directories: EmulationDirectories, ticker: any FrameTicker
    ) {
        self.coreURL = coreURL
        self.coreID = coreID
        self.game = game
        self.directories = directories
        self.ticker = ticker
        // 16 384 cuadros: un cuarto de segundo de la GBA, mucho más que la meta del remuestreo.
        let ring = AudioRingBuffer(capacity: 16_384)
        resampler = AudioResampler(ring: ring)
        output = Output(mailbox: mailbox, ring: ring)
    }

    /// Abre el núcleo y el juego en el hilo de emulación y arranca el reloj. Si algo falla,
    /// cierra todo y termina el hilo antes de lanzar el error. Se llama una sola vez.
    public func start() async throws(EmulationError) -> GameAVInfo {
        let result = await withCheckedContinuation { (continuation: CheckedContinuation<Result<GameAVInfo, EmulationError>, Never>) in
            let thread = Thread { [self] in
                threadMain(reportingTo: continuation)
            }
            thread.name = "Kairo · emulación"
            thread.qualityOfService = .userInteractive
            // Como el hilo principal: algunos núcleos usan bastante pila.
            thread.stackSize = 8 << 20
            thread.start()
        }
        switch result {
        case .success(let info): return info
        case .failure(let error): throw error
        }
    }

    /// Deja de correr cuadros y calla el sonido.
    public func pause() {
        perform { [self] in
            guard session != nil, !paused else { return }
            paused = true
            ticker.setPaused(true)
            updateAudio()
        }
    }

    /// Sigue después de `pause()`: el primer refresco corre un solo cuadro y el sonido vuelve
    /// a esperar el llenado (si no va en avance rápido).
    public func resume() {
        perform { [self] in
            guard session != nil, paused else { return }
            paused = false
            pacer.reset()
            segment = nil
            updateAudio()
            ticker.setPaused(false)
        }
    }

    /// Avance rápido: cada refresco corre `multiplier` veces los cuadros de siempre, entre 1 y
    /// `maxSpeed`. Mientras va rápido no suena; al volver a 1x el sonido espera el llenado, como
    /// después de una pausa.
    public func setSpeed(_ multiplier: Int) {
        let clamped = min(max(multiplier, 1), Self.maxSpeed)
        perform { [self] in
            guard session != nil, speed != clamped else { return }
            speed = clamped
            updateAudio()
        }
    }

    /// Guarda el estado del juego en el hilo de emulación, entre dos cuadros. Lanza
    /// `.stateSaveFailed` si el núcleo no puede o el juego ya terminó.
    public func saveState() async throws(EmulationError) -> Data {
        let result = await withCheckedContinuation { (continuation: CheckedContinuation<Result<Data, EmulationError>, Never>) in
            let queued = perform { [self] in
                continuation.resume(returning: savedState())
            }
            if !queued {
                continuation.resume(returning: .failure(.stateSaveFailed))
            }
        }
        switch result {
        case .success(let data): return data
        case .failure(let error): throw error
        }
    }

    /// Vuelve al estado `data` en el hilo de emulación, entre dos cuadros. Lanza
    /// `.stateLoadFailed` si el núcleo no lo acepta (el juego sigue como estaba) o el juego ya
    /// terminó.
    public func loadState(_ data: Data) async throws(EmulationError) {
        let result = await withCheckedContinuation { (continuation: CheckedContinuation<Result<Void, EmulationError>, Never>) in
            let queued = perform { [self] in
                continuation.resume(returning: loadedState(data))
            }
            if !queued {
                continuation.resume(returning: .failure(.stateLoadFailed))
            }
        }
        if case .failure(let error) = result {
            throw error
        }
    }

    /// Detiene el reloj, cierra el juego y termina el hilo. Devuelve lo que se midió.
    public func stop() async -> SessionPerformance {
        await withCheckedContinuation { (continuation: CheckedContinuation<SessionPerformance, Never>) in
            let queued = perform { [self] in
                ticker.stop()
                resampler.setPaused(true)
                session?.close()
                session = nil
                lock.withLock { runLoop = nil }
                CFRunLoopStop(CFRunLoopGetCurrent())
                continuation.resume(returning: meter.report())
            }
            if !queued {
                continuation.resume(returning: meter.report())
            }
        }
    }

    /// Vuelve cuando el hilo hizo todo lo que tenía encolado.
    public func sync() async {
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            if !perform({ continuation.resume() }) {
                continuation.resume()
            }
        }
    }

    // MARK: - En el hilo de emulación

    private func threadMain(reportingTo continuation: CheckedContinuation<Result<GameAVInfo, EmulationError>, Never>) {
        let info: GameAVInfo
        do {
            info = try open()
        } catch {
            // `open()` solo lanza `EmulationError`, así que `error` ya es de ese tipo.
            continuation.resume(returning: .failure(error))
            return
        }

        let runLoop = RunLoop.current
        // Un puerto para que el run loop no se quede sin nada que esperar y termine.
        runLoop.add(Port(), forMode: .default)
        lock.withLock { self.runLoop = runLoop.getCFRunLoop() }
        ticker.start(on: runLoop) { [self] timestamp in
            refresh(at: timestamp)
        }
        continuation.resume(returning: .success(info))

        while lock.withLock({ self.runLoop != nil }) {
            _ = CFRunLoopRunInMode(CFRunLoopMode.defaultMode, 1e10, false)
        }
        // Lo que se encoló justo antes de `stop()` también corre, así nadie espera para siempre.
        _ = CFRunLoopRunInMode(CFRunLoopMode.defaultMode, 0, false)
    }

    // El `catch` de un cierre no sabe que el error es `EmulationError`; el de un método sí, por
    // eso guardar y cargar viven aquí y no dentro del cierre de `perform`.

    /// El estado del juego, o por qué no se pudo guardar.
    private func savedState() -> Result<Data, EmulationError> {
        guard let session else { return .failure(.stateSaveFailed) }
        do {
            return .success(try session.saveState())
        } catch {
            return .failure(error)
        }
    }

    /// Vuelve al estado `data`, o dice por qué no se pudo (el juego sigue como estaba).
    private func loadedState(_ data: Data) -> Result<Void, EmulationError> {
        guard let session else { return .failure(.stateLoadFailed) }
        do {
            try session.loadState(data)
            return .success(())
        } catch {
            return .failure(error)
        }
    }

    /// Abre el núcleo, comprueba que sea el de `coreID` y carga el juego.
    private func open() throws(EmulationError) -> GameAVInfo {
        guard let coreURL, let library = try? LibretroCoreLibrary(url: coreURL) else { throw .coreUnavailable }
        let system = library.systemInfo()
        guard system.libraryName == coreID.libraryName else { throw .coreUnavailable }

        let session = try CoreSession(
            library: library, coreID: coreID, directories: directories, joypad: joypad, sink: output)
        var loaded = false
        defer {
            if !loaded { session.close() }
        }
        let info = try session.load(game)
        loaded = true

        self.session = session
        lock.withLock { coreText = "\(system.libraryName) \(system.libraryVersion)" }
        output.onAVInfoChange = { [unowned self] info in self.apply(info) }
        apply(info)
        return info
    }

    /// Rehace el ritmo de cuadros y la frecuencia del sonido para los tiempos del juego.
    private func apply(_ info: GameAVInfo) {
        pacer = FramePacer(coreFPS: info.fps, refreshRate: ticker.refreshRate)
        resampler.setSourceRate(info.sampleRate * pacer.audioRateFactor)
    }

    /// Un refresco de la pantalla: corre los cuadros que tocan, por la velocidad, y lo anota en
    /// `meter`; así "Mostrar FPS" cuenta los cuadros que de verdad corren.
    private func refresh(at timestamp: TimeInterval) {
        guard let session, !paused else { return }
        let (frames, missed) = pacer.tick(at: timestamp)
        advancePlayTime(to: timestamp)
        let total = frames * speed
        for _ in 0..<total {
            session.runFrame()
        }
        meter.record(frames: total, missed: missed, underrunsTotal: resampler.underruns, at: playTime)
    }

    /// El único lugar que decide si suena: callado en pausa y en avance rápido.
    private func updateAudio() {
        resampler.setPaused(paused || speed > 1)
    }

    /// El tiempo de juego avanza con los refrescos. El primero empieza en 0 y el primero después
    /// de seguir suma un solo refresco, así la pausa no cuenta.
    private func advancePlayTime(to timestamp: TimeInterval) {
        if let segment {
            playTime = segment.base + (timestamp - segment.start)
        } else {
            let base = hasPlayed ? playTime + 1 / ticker.refreshRate : 0
            segment = (timestamp, base)
            playTime = base
            hasPlayed = true
        }
    }

    /// Encola `block` en el run loop del hilo. Devuelve `false` si el hilo ya no acepta pedidos.
    @discardableResult
    private func perform(_ block: @escaping @Sendable () -> Void) -> Bool {
        lock.withLock {
            guard let runLoop else { return false }
            CFRunLoopPerformBlock(runLoop, CFRunLoopMode.defaultMode.rawValue, block)
            CFRunLoopWakeUp(runLoop)
            return true
        }
    }
}

/// Lo que llega del núcleo: la imagen al buzón y el sonido al búfer. La sesión la guarda con
/// referencia débil; el runner la mantiene viva.
private final class Output: CoreSessionSink {
    let mailbox: FrameMailbox
    let ring: AudioRingBuffer
    var onAVInfoChange: ((GameAVInfo) -> Void)?

    init(mailbox: FrameMailbox, ring: AudioRingBuffer) {
        self.mailbox = mailbox
        self.ring = ring
    }

    func videoFrame(_ pixels: UnsafeRawPointer, width: Int, height: Int, pitch: Int, format: PixelFormat) {
        mailbox.publish(pixels, width: width, height: height, pitch: pitch, format: format)
    }

    func audioFrames(_ samples: UnsafePointer<Int16>, count: Int) {
        // Si el búfer está lleno, lo que no cabe se pierde: es mejor que atrasar el juego.
        ring.write(samples, count: count)
    }

    func avInfoChanged(_ info: GameAVInfo) {
        onAVInfoChange?(info)
    }
}
