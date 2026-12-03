import Foundation
import os

/// Un segundo, o un intervalo de 10 segundos, de juego.
public struct PerformanceSample: Equatable, Sendable {
    /// Cuándo termina, en tiempo de juego.
    public var end: TimeInterval
    /// Cuadros por segundo (en un intervalo, el promedio redondeado).
    public var fps: Int
    public var missedFrames: Int
    public var audioUnderruns: Int

    public init(end: TimeInterval, fps: Int, missedFrames: Int, audioUnderruns: Int) {
        self.end = end
        self.fps = fps
        self.missedFrames = missedFrames
        self.audioUnderruns = audioUnderruns
    }
}

/// Lo que se midió en una sesión de juego.
public struct SessionPerformance: Equatable, Sendable {
    public var duration: TimeInterval
    /// Cuadros de los segundos completos / segundos completos; 0 si no hay ninguno.
    public var averageFPS: Double
    /// El peor segundo completo.
    public var lowestFPS: Int
    public var missedFrames: Int
    public var audioUnderruns: Int
    /// Uno por cada 10 segundos completos.
    public var intervals: [PerformanceSample]

    public init(
        duration: TimeInterval, averageFPS: Double, lowestFPS: Int, missedFrames: Int, audioUnderruns: Int,
        intervals: [PerformanceSample]
    ) {
        self.duration = duration
        self.averageFPS = averageFPS
        self.lowestFPS = lowestFPS
        self.missedFrames = missedFrames
        self.audioUnderruns = audioUnderruns
        self.intervals = intervals
    }
}

/// Cuenta cuadros, refrescos perdidos y cortes de sonido por segundo de juego. El hilo de
/// emulación registra; cualquier hilo lee.
public final class PerformanceMeter: @unchecked Sendable {
    private struct State {
        var second: Int?
        var frames = 0
        var missed = 0
        var underrunsAtSecondStart = 0
        var underrunsTotal = 0
        var missedTotal = 0
        var playTime: TimeInterval = 0
        var seconds: [PerformanceSample] = []
    }

    private let state = OSAllocatedUnfairLock(initialState: State())

    public init() {}

    /// Hilo de emulación: un refresco con `frames` cuadros corridos y `missed` refrescos
    /// perdidos. `underrunsTotal` es la cuenta de cortes de la sesión hasta ahora.
    public func record(frames: Int, missed: Int, underrunsTotal: Int, at playTime: TimeInterval) {
        state.withLock { state in
            let second = Int(playTime.rounded(.down))
            if let current = state.second, second > current {
                state.seconds.append(
                    PerformanceSample(
                        end: TimeInterval(current + 1), fps: state.frames, missedFrames: state.missed,
                        audioUnderruns: state.underrunsTotal - state.underrunsAtSecondStart))
                // Un salto de varios segundos sin refrescos cuenta como segundos sin cuadros.
                for empty in (current + 1)..<second {
                    state.seconds.append(
                        PerformanceSample(end: TimeInterval(empty + 1), fps: 0, missedFrames: 0, audioUnderruns: 0))
                }
                state.frames = 0
                state.missed = 0
                state.underrunsAtSecondStart = state.underrunsTotal
            }
            if state.second.map({ second > $0 }) ?? true {
                state.second = second
            }
            state.frames += frames
            state.missed += missed
            state.missedTotal += missed
            state.underrunsTotal = underrunsTotal
            state.playTime = playTime
        }
    }

    /// El último segundo completo.
    public var latest: PerformanceSample? {
        state.withLock { $0.seconds.last }
    }

    public func report() -> SessionPerformance {
        state.withLock { state in
            let seconds = state.seconds
            let totalFrames = seconds.reduce(0) { $0 + $1.fps }
            var intervals: [PerformanceSample] = []
            for start in stride(from: 0, to: seconds.count / 10 * 10, by: 10) {
                let chunk = seconds[start..<start + 10]
                intervals.append(
                    PerformanceSample(
                        end: chunk.last!.end,
                        fps: Int((Double(chunk.reduce(0) { $0 + $1.fps }) / 10).rounded()),
                        missedFrames: chunk.reduce(0) { $0 + $1.missedFrames },
                        audioUnderruns: chunk.reduce(0) { $0 + $1.audioUnderruns }))
            }
            return SessionPerformance(
                duration: state.playTime,
                averageFPS: seconds.isEmpty ? 0 : Double(totalFrames) / Double(seconds.count),
                lowestFPS: seconds.map(\.fps).min() ?? 0,
                missedFrames: state.missedTotal,
                audioUnderruns: state.underrunsTotal,
                intervals: intervals)
        }
    }
}
