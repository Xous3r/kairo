import Foundation
import KairoEmulation
import Testing

/// Un registro nuevo, en una carpeta temporal y con la hora en UTC.
private func tempLog() -> PerformanceLog {
    let folder = FileManager.default.temporaryDirectory
        .appendingPathComponent("kairo-registro-\(UUID().uuidString)", isDirectory: true)
    return PerformanceLog(
        fileURL: folder.appendingPathComponent("rendimiento.txt"), timeZone: TimeZone(identifier: "UTC") ?? .gmt)
}

/// 2026-12-03 21:42:00 UTC.
private let sessionDate = Date(timeIntervalSince1970: 1_796_334_120)

private func entry(gameName: String = "Prueba.gba") -> PerformanceLogEntry {
    let performance = SessionPerformance(
        duration: 602, averageFPS: 59.94, lowestFPS: 57, missedFrames: 3, audioUnderruns: 0,
        intervals: [PerformanceSample(end: 10, fps: 60, missedFrames: 0, audioUnderruns: 0)])
    return PerformanceLogEntry(
        date: sessionDate, appVersion: "0.2.0", device: "iPhone15,4", system: "iOS 26.1",
        core: "mGBA 0.11-dev 7a12d6d", gameName: gameName, performance: performance)
}

@Test func formatsASession() throws {
    let log = tempLog()
    #expect(!log.hasEntries)
    try log.append(entry())
    let text = try String(contentsOf: log.fileURL, encoding: .utf8)
    let lines: [String] = text.split(separator: "\n").map(String.init)
    let expected: [String] = [
        "=== 2026-12-03 21:42 · Prueba.gba",
        "Kairo 0.2.0 · iPhone15,4 · iOS 26.1 · mGBA 0.11-dev 7a12d6d",
        "Duración 10:02 · promedio 59,9 FPS · peor segundo 57 FPS · cuadros perdidos 3 · cortes de sonido 0",
        "00:10 · 60 FPS · perdidos 0 · cortes 0",
    ]
    #expect(lines == expected)
    #expect(log.hasEntries)
}

@Test func keepsTheLastTenSessions() throws {
    let log = tempLog()
    for number in 1...12 {
        try log.append(entry(gameName: "Juego \(number).gba"))
    }
    let text = try String(contentsOf: log.fileURL, encoding: .utf8)
    let headers: [String] = text.split(separator: "\n").map(String.init).filter { $0.hasPrefix("=== ") }
    #expect(headers.count == PerformanceLog.maxSessions)
    let first = headers.first ?? ""
    #expect(first == "=== 2026-12-03 21:42 · Juego 3.gba")
}
