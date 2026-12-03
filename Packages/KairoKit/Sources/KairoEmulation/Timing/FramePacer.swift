import Foundation

/// Decide cuántos cuadros del núcleo corren en cada refresco de la pantalla: uno por refresco,
/// y si se perdió alguno, hasta 3 para no atrasarse. Después de una pausa no corre de golpe
/// lo perdido.
public struct FramePacer: Sendable {
    /// Lo más que corre un refresco para alcanzar al reloj.
    public static let maxFramesPerTick = 3

    public let coreFPS: Double
    public let refreshRate: Double
    private var lastTimestamp: TimeInterval?

    public init(coreFPS: Double, refreshRate: Double) {
        self.coreFPS = coreFPS
        self.refreshRate = refreshRate
    }

    /// Cuánto más rápido llega el audio que lo que dice el núcleo, por correr un cuadro en cada
    /// refresco: `refreshRate / coreFPS`.
    public var audioRateFactor: Double {
        coreFPS > 0 ? refreshRate / coreFPS : 1
    }

    /// El primer refresco, o el primero después de `reset()`, corre un cuadro. Después, con
    /// `n` refrescos desde el anterior, corre entre 1 y 3 y cuenta `n − 1` perdidos.
    public mutating func tick(at timestamp: TimeInterval) -> (frames: Int, missed: Int) {
        let previous = lastTimestamp
        lastTimestamp = timestamp
        guard let previous else { return (1, 0) }
        let refreshes = Int(((timestamp - previous) * refreshRate).rounded())
        return (min(max(refreshes, 1), Self.maxFramesPerTick), max(refreshes - 1, 0))
    }

    /// Olvida el último refresco, por ejemplo al seguir después de una pausa.
    public mutating func reset() {
        lastTimestamp = nil
    }
}
