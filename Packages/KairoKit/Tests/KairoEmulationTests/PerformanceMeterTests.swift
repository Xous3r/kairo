import Foundation
import KairoEmulation
import Testing

/// `count` refrescos de un cuadro, uno cada 1/60 s desde `start`.
private func steady(_ meter: PerformanceMeter, from start: Double, count: Int, underruns: (Double) -> Int = { _ in 0 }) {
    for tick in 0..<count {
        let time = start + Double(tick) / 60
        meter.record(frames: 1, missed: 0, underrunsTotal: underruns(time), at: time)
    }
}

@Test func sixtyPerSecond() {
    let meter = PerformanceMeter()
    steady(meter, from: 0, count: 180)
    #expect(meter.latest?.fps == 60)
    #expect(meter.latest?.end == 2)
    #expect(meter.report().averageFPS == 60)
}

@Test func lowestSecond() {
    let meter = PerformanceMeter()
    steady(meter, from: 0, count: 60)
    // Segundo 1: 45 cuadros, 15 refrescos perdidos.
    for tick in 0..<45 {
        meter.record(frames: 1, missed: tick < 15 ? 1 : 0, underrunsTotal: 0, at: 1 + Double(tick) / 45)
    }
    steady(meter, from: 2, count: 60)
    meter.record(frames: 1, missed: 0, underrunsTotal: 0, at: 3)
    let report = meter.report()
    #expect(report.lowestFPS == 45)
    #expect(report.missedFrames == 15)
    #expect(report.duration == 3)
}

@Test func tenSecondIntervals() {
    let meter = PerformanceMeter()
    steady(meter, from: 0, count: 25 * 60)
    let intervals = meter.report().intervals
    let ends: [TimeInterval] = intervals.map { $0.end }
    let fps: [Int] = intervals.map { $0.fps }
    let expectedEnds: [TimeInterval] = [10, 20]
    let expectedFPS: [Int] = [60, 60]
    #expect(ends == expectedEnds)
    #expect(fps == expectedFPS)
}

@Test func underrunsPerInterval() {
    let meter = PerformanceMeter()
    steady(meter, from: 0, count: 21 * 60) { $0 >= 12 ? 2 : 0 }
    let report = meter.report()
    let underruns: [Int] = report.intervals.map { $0.audioUnderruns }
    let expected: [Int] = [0, 2]
    #expect(underruns == expected)
    #expect(report.audioUnderruns == 2)
}

@Test func emptyReport() {
    let report = PerformanceMeter().report()
    #expect(report.averageFPS == 0 && report.lowestFPS == 0 && report.intervals.isEmpty)
    #expect(PerformanceMeter().latest == nil)
}
