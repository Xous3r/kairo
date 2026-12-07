import os

/// Saca el audio del búfer circular a la frecuencia de la salida, con interpolación lineal y
/// un control de tasa de ±0,5 % que sigue lo lleno que está el búfer. Así el sonido absorbe la
/// pequeña diferencia entre el ritmo del juego y el de la pantalla sin cortarse.
public final class AudioResampler: @unchecked Sendable {
    /// Cuánto puede apurar o frenar el control de tasa.
    public static let rateControlLimit = 0.005
    /// Cuánto audio de entrada busca tener en el búfer, en segundos.
    public static let targetLatency = 0.05
    /// Cuánto pesa cada llamada en el promedio de lo lleno, para que el tono no tiemble.
    private static let smoothing = 0.01
    /// Cuadros que se leen del búfer circular de una vez.
    private static let batch = 64
    /// Si al empezar una llamada el búfer tiene más que este múltiplo de la meta, la salida
    /// estuvo parada mientras el juego seguía (por ejemplo, al cambiar a audífonos).
    private static let stallFill = 2.0

    private struct Settings: Sendable {
        var sourceRate = 0.0
        var outputRate = 0.0
        var paused = false
        /// Sube cada vez que el juego sigue después de una pausa.
        var resumes = 0
    }

    private let ring: AudioRingBuffer
    private let settings = OSAllocatedUnfairLock(initialState: Settings())
    private let underrunCount = OSAllocatedUnfairLock(initialState: 0)

    // Solo el hilo de audio toca lo que sigue.
    private var current = Settings()
    private let scratch: UnsafeMutablePointer<Int16>
    private var scratchStart = 0
    private var scratchCount = 0
    private var primed = false
    private var handledResumes = 0
    private var averageFill = 0.0
    private var phase = 0.0
    private var previous: (left: Float, right: Float) = (0, 0)
    private var next: (left: Float, right: Float) = (0, 0)
    private var pendingUnderruns = 0

    public init(ring: AudioRingBuffer) {
        self.ring = ring
        scratch = .allocate(capacity: Self.batch * 2)
        scratch.initialize(repeating: 0, count: Self.batch * 2)
    }

    deinit {
        scratch.deallocate()
    }

    /// Cuadros por segundo con que llega el audio de verdad. Desde cualquier hilo.
    public func setSourceRate(_ hz: Double) {
        settings.withLock { $0.sourceRate = hz }
    }

    /// Cuadros por segundo de la salida. Desde cualquier hilo.
    public func setOutputRate(_ hz: Double) {
        settings.withLock { $0.outputRate = hz }
    }

    /// En pausa sale silencio. Al seguir se descarta lo viejo y se vuelve a esperar el llenado,
    /// aunque la salida se haya detenido antes de ver la pausa. Desde cualquier hilo.
    public func setPaused(_ paused: Bool) {
        settings.withLock { state in
            if state.paused && !paused {
                state.resumes += 1
            }
            state.paused = paused
        }
    }

    /// Si está callado por `setPaused(true)`. Desde cualquier hilo.
    public var isPaused: Bool {
        settings.withLock { $0.paused }
    }

    /// Cuántas veces se vació el búfer mientras se jugaba.
    public var underruns: Int {
        underrunCount.withLock { $0 }
    }

    /// `base × (1 + 0,5 % × (lleno − meta) / meta)`, con la corrección entre −1 y 1.
    public static func ratio(base: Double, available: Double, target: Double) -> Double {
        guard target > 0 else { return base }
        let error = min(max((available - target) / target, -1), 1)
        return base * (1 + rateControlLimit * error)
    }

    /// Hilo de audio: llena `frames` cuadros de cada canal, entre −1 y 1. No espera candados
    /// ni pide memoria.
    public func render(left: UnsafeMutablePointer<Float>, right: UnsafeMutablePointer<Float>, frames: Int) {
        guard frames > 0 else { return }
        if let latest = settings.withLockIfAvailable({ $0 }) {
            current = latest
        }
        flushUnderruns()
        if current.paused {
            silence(left, right, frames)
            return
        }
        if current.resumes != handledResumes {
            // Lo que quedó de antes de la pausa ya no va.
            handledResumes = current.resumes
            ring.discardAll()
            scratchCount = 0
            primed = false
        }
        guard current.sourceRate > 0, current.outputRate > 0 else {
            silence(left, right, frames)
            return
        }

        let target = current.sourceRate * Self.targetLatency
        let targetFrames = Int(target.rounded(.up))
        if !primed {
            guard Double(ring.available + scratchCount) >= target else {
                silence(left, right, frames)
                return
            }
            // Lo que pasa de la meta se juntó antes de que arrancara la salida: se descarta lo más
            // viejo, así el sonido empieza con el atraso de la meta y no más.
            dropOldest(ring.available + scratchCount - targetFrames)
            primed = true
            averageFill = Double(ring.available + scratchCount)
            phase = 0
            previous = (0, 0)
            next = pullFrame()
        } else if Double(ring.available + scratchCount) > Self.stallFill * target {
            // La salida estuvo parada y el juego siguió: el control de tasa tardaría decenas de
            // segundos en recuperar ese atraso, así que se descarta lo más viejo.
            dropOldest(ring.available + scratchCount - targetFrames)
            averageFill = Double(ring.available + scratchCount)
        }
        let ratio = Self.ratio(
            base: current.sourceRate / current.outputRate, available: averageFill, target: target)
        // Los cuadros que va a consumir esta llamada, con uno de margen por el redondeo.
        let needed = Int(phase + Double(frames) * ratio) + 1
        guard ring.available + scratchCount >= needed else {
            primed = false
            pendingUnderruns += 1
            flushUnderruns()
            silence(left, right, frames)
            return
        }

        for index in 0..<frames {
            let weight = Float(phase)
            left[index] = previous.left + (next.left - previous.left) * weight
            right[index] = previous.right + (next.right - previous.right) * weight
            phase += ratio
            while phase >= 1 {
                phase -= 1
                previous = next
                next = pullFrame()
            }
        }
        // Lo que queda después de esta llamada es lo que protege a la siguiente: eso es lo que
        // se compara con la meta.
        averageFill += Self.smoothing * (Double(ring.available + scratchCount) - averageFill)
    }

    /// El cuadro de entrada que sigue, de -1 a 1. Si no hubiera ninguno, repite el último.
    private func pullFrame() -> (left: Float, right: Float) {
        if scratchCount == 0 {
            scratchStart = 0
            scratchCount = ring.read(into: scratch, count: Self.batch)
            if scratchCount == 0 { return next }
        }
        let offset = scratchStart * 2
        scratchStart += 1
        scratchCount -= 1
        return (Float(scratch[offset]) / 32_768, Float(scratch[offset + 1]) / 32_768)
    }

    /// Descarta los `count` cuadros más viejos: primero los del lote ya leído, después los del
    /// búfer circular, de a un lote.
    private func dropOldest(_ count: Int) {
        guard count > 0 else { return }
        let fromScratch = min(count, scratchCount)
        scratchStart += fromScratch
        scratchCount -= fromScratch
        var remaining = count - fromScratch
        while remaining > 0 {
            let dropped = ring.read(into: scratch, count: min(remaining, Self.batch))
            guard dropped > 0 else { break }
            remaining -= dropped
        }
    }

    private func silence(_ left: UnsafeMutablePointer<Float>, _ right: UnsafeMutablePointer<Float>, _ frames: Int) {
        left.update(repeating: 0, count: frames)
        right.update(repeating: 0, count: frames)
    }

    /// Suma los cortes pendientes si el candado está libre; si no, quedan para la próxima.
    private func flushUnderruns() {
        guard pendingUnderruns > 0 else { return }
        let pending = pendingUnderruns
        if underrunCount.withLockIfAvailable({ $0 += pending }) != nil {
            pendingUnderruns = 0
        }
    }
}
