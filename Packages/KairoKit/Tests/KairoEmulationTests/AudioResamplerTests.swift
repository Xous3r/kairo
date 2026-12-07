import Foundation
import KairoEmulation
import Testing

/// SplitMix64 con semilla fija: la prueba da siempre lo mismo.
private struct SeededGenerator: RandomNumberGenerator {
    var state: UInt64

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

/// Pide `frames` cuadros a la salida y los devuelve.
private func render(_ resampler: AudioResampler, frames: Int = 512) -> (left: [Float], right: [Float]) {
    var left = [Float](repeating: 1, count: frames)
    var right = [Float](repeating: 1, count: frames)
    left.withUnsafeMutableBufferPointer { leftBuffer in
        right.withUnsafeMutableBufferPointer { rightBuffer in
            resampler.render(left: leftBuffer.baseAddress!, right: rightBuffer.baseAddress!, frames: frames)
        }
    }
    return (left, right)
}

/// El núcleo de GBA y la salida de audio con un reloj de mentira. El núcleo produce
/// 65 536 / 59,7275 cuadros de audio por refresco de la pantalla, con la fracción acumulada,
/// y la salida pide 512 cuadros a 48 000 Hz.
private final class AudioSimulation {
    static let coreRate = 65_536.0
    static let coreFPS = 59.7275
    /// La frecuencia que pone el hilo de emulación, que cree que la pantalla va a 60.
    static let sourceRate = coreRate * 60 / coreFPS

    let ring = AudioRingBuffer(capacity: 16_384)
    let resampler: AudioResampler
    var displayHz = 60.0
    var jitter = 0.0
    /// Cada cuántos refrescos se pierde uno (el siguiente produce el doble); 0, nunca.
    var loseEvery = 0
    private(set) var rejectedWrites = 0

    private var generator = SeededGenerator(state: 2026)
    private let samples = [Int16](repeating: 0, count: 2 * 4096)
    private var owed = 0.0
    private var refreshIndex = 0
    private var nextRefreshTime = 0.0
    private var outputIndex = 0
    private var nextOutputTime = 0.0
    private var now = 0.0

    init() {
        resampler = AudioResampler(ring: ring)
        resampler.setSourceRate(Self.sourceRate)
        resampler.setOutputRate(48_000)
    }

    /// `seconds` más de reloj. Sin `producing`, la pantalla refresca pero el núcleo no corre.
    /// Sin `rendering`, la salida de audio está parada (todavía no arranca, o el sistema la
    /// detuvo) y nadie saca sonido del búfer.
    func run(seconds: Double, producing: Bool = true, rendering: Bool = true) {
        let end = now + seconds
        while min(nextRefreshTime, nextOutputTime) < end {
            if nextRefreshTime <= nextOutputTime {
                if producing {
                    for _ in 0..<coreFrames(forRefresh: refreshIndex) { produceOneCoreFrame() }
                }
                refreshIndex += 1
                nextRefreshTime = Double(refreshIndex) / displayHz + Double.random(in: -jitter...jitter, using: &generator)
            } else {
                if rendering { _ = render(resampler) }
                outputIndex += 1
                nextOutputTime = Double(outputIndex) * 512 / 48_000
            }
        }
        now = end
    }

    private func coreFrames(forRefresh index: Int) -> Int {
        guard loseEvery > 0, index > 0 else { return 1 }
        if index % loseEvery == 0 { return 0 }
        return index % loseEvery == 1 ? 2 : 1
    }

    private func produceOneCoreFrame() {
        owed += Self.coreRate / Self.coreFPS
        let count = Int(owed)
        owed -= Double(count)
        let written = samples.withUnsafeBufferPointer { ring.write($0.baseAddress!, count: count) }
        if written < count { rejectedWrites += 1 }
    }
}

@Test func ratioFollowsTheFill() {
    #expect(AudioResampler.ratio(base: 1, available: 100, target: 100) == 1)
    #expect(abs(AudioResampler.ratio(base: 1, available: 200, target: 100) - 1.005) < 1e-12)
    #expect(abs(AudioResampler.ratio(base: 1, available: 0, target: 100) - 0.995) < 1e-12)
    #expect(abs(AudioResampler.ratio(base: 1, available: 5000, target: 100) - 1.005) < 1e-12)
}

@Test func silentUntilTheTargetFill() {
    let resampler = AudioResampler(ring: AudioRingBuffer(capacity: 16_384))
    resampler.setSourceRate(65_536)
    resampler.setOutputRate(48_000)
    let output = render(resampler)
    let silent: Bool = output.left.allSatisfy { $0 == 0 } && output.right.allSatisfy { $0 == 0 }
    #expect(silent)
    #expect(resampler.underruns == 0)
}

@Test func tenMinutesWithoutCuts() {
    let simulation = AudioSimulation()
    simulation.displayHz = 59.94
    simulation.jitter = 0.002
    simulation.loseEvery = 600
    simulation.run(seconds: 600)

    let target: Double = AudioSimulation.sourceRate * AudioResampler.targetLatency
    let fill = Double(simulation.ring.available)
    let low: Double = 0.5 * target
    let high: Double = 1.5 * target
    #expect(simulation.resampler.underruns == 0)
    #expect(simulation.rejectedWrites == 0)
    #expect(fill > low && fill < high, "lleno: \(fill) de \(target)")
}

@Test func pauseDoesNotCountCuts() {
    let simulation = AudioSimulation()
    simulation.run(seconds: 1)
    simulation.resampler.setPaused(true)
    simulation.run(seconds: 5, producing: false)
    simulation.resampler.setPaused(false)
    simulation.run(seconds: 1)
    #expect(simulation.resampler.underruns == 0)
}

@Test func playsTheSamplesInOrder() {
    // Misma frecuencia de entrada y de salida, y el búfer justo en la meta (48 000 × 0,05):
    // el control de tasa no corrige nada y sale lo que entró.
    let ring = AudioRingBuffer(capacity: 16_384)
    let resampler = AudioResampler(ring: ring)
    resampler.setSourceRate(48_000)
    resampler.setOutputRate(48_000)
    let ramp = (0..<2_400).flatMap { frame -> [Int16] in
        let value = Int16(frame % 1_000) * 16
        return [value, -value]
    }
    ramp.withUnsafeBufferPointer { _ = ring.write($0.baseAddress!, count: 2_400) }
    let output = render(resampler, frames: 1_000)
    // Sale con un cuadro de atraso: la interpolación arranca desde el silencio.
    let expected: [Float] = (0..<999).map { Float($0 % 1_000) * 16 / 32_768 }
    #expect(output.left[0] == 0)
    let played: [Float] = Array(output.left[1..<1_000])
    #expect(played == expected)
    #expect(output.right[500] == -output.left[500])
}

/// La salida arranca 0,2 s después que el juego: lo que se juntó mientras tanto no puede dejar
/// el sonido atrasado.
@Test func lateOutputStartBeginsNearTarget() {
    let simulation = AudioSimulation()
    simulation.run(seconds: 0.2, rendering: false)
    simulation.run(seconds: 1)

    let target: Double = AudioSimulation.sourceRate * AudioResampler.targetLatency
    let fill = Double(simulation.ring.available)
    let high: Double = 1.5 * target
    #expect(fill <= high, "lleno: \(fill) de \(target)")
    #expect(simulation.resampler.underruns == 0)
}

/// La salida se para medio segundo (por ejemplo, al conectar audífonos) y el juego sigue: al
/// volver, el sonido vuelve enseguida a la meta en vez de quedar atrasado.
@Test func outputStallRecovers() {
    let simulation = AudioSimulation()
    simulation.run(seconds: 5)
    simulation.run(seconds: 0.5, rendering: false)
    simulation.run(seconds: 1)

    let target: Double = AudioSimulation.sourceRate * AudioResampler.targetLatency
    let fill = Double(simulation.ring.available)
    let low: Double = 0.5 * target
    let high: Double = 1.5 * target
    #expect(fill > low && fill < high, "lleno: \(fill) de \(target)")
}

/// La salida se detiene antes de que el sonido vea la pausa: al seguir, no suena lo de antes.
@Test func resumeDropsAudioFromBeforeThePause() {
    let ring = AudioRingBuffer(capacity: 16_384)
    let resampler = AudioResampler(ring: ring)
    resampler.setSourceRate(48_000)
    resampler.setOutputRate(48_000)
    let loud = [Int16](repeating: 8_000, count: 2 * 4_800)
    loud.withUnsafeBufferPointer { _ = ring.write($0.baseAddress!, count: 4_800) }
    _ = render(resampler)

    resampler.setPaused(true)
    resampler.setPaused(false)
    let output = render(resampler)
    let silent: Bool = output.left.allSatisfy { $0 == 0 } && output.right.allSatisfy { $0 == 0 }
    #expect(silent)
}

@Test func reportsPause() {
    let resampler = AudioResampler(ring: AudioRingBuffer(capacity: 64))
    #expect(resampler.isPaused == false)
    resampler.setPaused(true)
    #expect(resampler.isPaused)
    resampler.setPaused(false)
    #expect(resampler.isPaused == false)
}
