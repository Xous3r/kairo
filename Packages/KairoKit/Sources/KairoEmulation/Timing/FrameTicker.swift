import Foundation

#if os(iOS)
import QuartzCore
#endif

/// El reloj que marca cuándo correr cuadros: un aviso por cada refresco de la pantalla, en el
/// run loop del hilo de emulación.
public protocol FrameTicker: AnyObject, Sendable {
    /// Refrescos por segundo.
    var refreshRate: Double { get }
    /// Empieza a avisar en `runLoop`, con la hora de cada refresco en segundos. Se llama desde
    /// el hilo de ese run loop.
    func start(on runLoop: RunLoop, handler: @escaping @Sendable (TimeInterval) -> Void)
    /// En pausa no avisa.
    func setPaused(_ paused: Bool)
    /// Deja de avisar para siempre.
    func stop()
}

/// Un reloj que avanza solo cuando se le pide, para las pruebas.
public final class ManualTicker: FrameTicker, @unchecked Sendable {
    public let refreshRate: Double

    private let lock = NSLock()
    private var runLoop: CFRunLoop?
    private var handler: (@Sendable (TimeInterval) -> Void)?
    private var paused = false
    private var fired = 0

    public init(refreshRate: Double = 60) {
        self.refreshRate = refreshRate
    }

    public func start(on runLoop: RunLoop, handler: @escaping @Sendable (TimeInterval) -> Void) {
        lock.withLock {
            self.runLoop = runLoop.getCFRunLoop()
            self.handler = handler
            paused = false
        }
    }

    public func setPaused(_ paused: Bool) {
        lock.withLock { self.paused = paused }
    }

    public func stop() {
        lock.withLock {
            runLoop = nil
            handler = nil
        }
    }

    /// Encola `count` refrescos en el run loop del hilo, seguidos a `refreshRate` desde el
    /// último (el primero en 0). En pausa no hace nada, como un `CADisplayLink` pausado. La pausa
    /// se mira al correr cada refresco, así cuenta también una que se encoló antes.
    public func fire(count: Int) {
        lock.withLock {
            guard let runLoop else { return }
            CFRunLoopPerformBlock(runLoop, CFRunLoopMode.defaultMode.rawValue) { [self] in
                for _ in 0..<count {
                    guard let tick = nextTick() else { return }
                    tick.handler(tick.time)
                }
            }
            CFRunLoopWakeUp(runLoop)
        }
    }

    private func nextTick() -> (handler: @Sendable (TimeInterval) -> Void, time: TimeInterval)? {
        lock.withLock {
            guard let handler, !paused else { return nil }
            let time = Double(fired) / refreshRate
            fired += 1
            return (handler, time)
        }
    }
}

#if os(iOS)
/// El reloj de la pantalla: un `CADisplayLink` a 60 Hz en el run loop del hilo de emulación.
public final class DisplayLinkTicker: NSObject, FrameTicker, @unchecked Sendable {
    public let refreshRate: Double = 60

    // Solo en el hilo de emulación.
    private var link: CADisplayLink?
    private var handler: (@Sendable (TimeInterval) -> Void)?

    override public init() {
        super.init()
    }

    public func start(on runLoop: RunLoop, handler: @escaping @Sendable (TimeInterval) -> Void) {
        self.handler = handler
        // El enlace retiene a su destino hasta `invalidate()`, que llama `stop()`.
        let link = CADisplayLink(target: self, selector: #selector(refresh(_:)))
        let rate = Float(refreshRate)
        link.preferredFrameRateRange = CAFrameRateRange(minimum: rate, maximum: rate, preferred: rate)
        link.add(to: runLoop, forMode: .default)
        self.link = link
    }

    public func setPaused(_ paused: Bool) {
        link?.isPaused = paused
    }

    public func stop() {
        link?.invalidate()
        link = nil
        handler = nil
    }

    @objc private func refresh(_ link: CADisplayLink) {
        handler?(link.timestamp)
    }
}
#endif
