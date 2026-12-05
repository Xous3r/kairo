import Foundation
import KairoEmulation
import Testing

@Test func steadySixty() {
    var pacer = FramePacer(coreFPS: 59.7275, refreshRate: 60)
    var frames = 0
    var missed = 0
    for tick in 0..<600 {
        let result = pacer.tick(at: Double(tick) / 60)
        frames += result.frames
        missed += result.missed
    }
    #expect(frames == 600 && missed == 0)
}

@Test func jitterStillOneFrame() {
    var pacer = FramePacer(coreFPS: 59.7275, refreshRate: 60)
    var counts: Set<Int> = []
    for tick in 0..<600 {
        // ±4 ms, alternando: entre dos refrescos seguidos puede haber hasta 8 ms de diferencia.
        let jitter = tick.isMultiple(of: 2) ? 0.004 : -0.004
        counts.insert(pacer.tick(at: Double(tick) / 60 + jitter).frames)
    }
    let expected: Set<Int> = [1]
    #expect(counts == expected)
}

@Test func missedVsyncCatchesUp() {
    var pacer = FramePacer(coreFPS: 59.7275, refreshRate: 60)
    let times: [TimeInterval] = [0, 1.0 / 60, 3.0 / 60]
    let results = times.map { pacer.tick(at: $0) }
    let frames: [Int] = results.map { $0.frames }
    let missed: [Int] = results.map { $0.missed }
    let expectedFrames: [Int] = [1, 1, 2]
    let expectedMissed: [Int] = [0, 0, 1]
    #expect(frames == expectedFrames)
    #expect(missed == expectedMissed)
}

@Test func longStallDoesNotFastForward() {
    var pacer = FramePacer(coreFPS: 59.7275, refreshRate: 60)
    _ = pacer.tick(at: 0)
    let result = pacer.tick(at: 5)
    #expect(result.frames == FramePacer.maxFramesPerTick && result.frames == 3)
    #expect(result.missed == 299)
}

@Test func resetAfterPauseRunsOneFrame() {
    var pacer = FramePacer(coreFPS: 59.7275, refreshRate: 60)
    _ = pacer.tick(at: 0)
    pacer.reset()
    let result = pacer.tick(at: 10)
    #expect(result.frames == 1 && result.missed == 0)
}

@Test func gbaAudioFactor() {
    let pacer = FramePacer(coreFPS: 59.7275, refreshRate: 60)
    let error: Double = abs(pacer.audioRateFactor - 1.004562)
    #expect(error < 1e-6)
}
