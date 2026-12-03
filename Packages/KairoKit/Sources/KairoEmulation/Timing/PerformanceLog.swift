import Foundation

/// Una partida en el registro de rendimiento.
public struct PerformanceLogEntry: Sendable {
    public var date: Date
    public var appVersion: String
    /// El identificador del modelo, como "iPhone15,4".
    public var device: String
    /// Como "iOS 26.1".
    public var system: String
    /// El núcleo, como lo da `EmulationRunner.coreDescription`.
    public var core: String
    public var gameName: String
    public var performance: SessionPerformance

    public init(
        date: Date, appVersion: String, device: String, system: String, core: String, gameName: String,
        performance: SessionPerformance
    ) {
        self.date = date
        self.appVersion = appVersion
        self.device = device
        self.system = system
        self.core = core
        self.gameName = gameName
        self.performance = performance
    }

    /// El identificador del modelo de este equipo, de `utsname.machine`. En el simulador, el del
    /// iPhone que simula.
    public static func currentDevice() -> String {
        if let simulated = ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"] {
            return simulated
        }
        var info = utsname()
        uname(&info)
        return withUnsafeBytes(of: info.machine) { bytes in
            String(decoding: bytes.prefix { $0 != 0 }, as: UTF8.self)
        }
    }
}

/// Las últimas partidas, en un archivo de texto que la persona puede compartir. Cada sesión va
/// separada de la anterior por una línea en blanco.
public struct PerformanceLog: Sendable {
    /// Cuántas sesiones guarda.
    public static let maxSessions = 10

    public let fileURL: URL
    private let timeZone: TimeZone

    public init(fileURL: URL, timeZone: TimeZone = .current) {
        self.fileURL = fileURL
        self.timeZone = timeZone
    }

    /// `Application Support/Kairo/Registro/rendimiento.txt`.
    public static func standard() -> PerformanceLog {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return PerformanceLog(fileURL: support.appendingPathComponent("Kairo/Registro/rendimiento.txt"))
    }

    /// Si ya hay alguna partida guardada.
    public var hasEntries: Bool {
        !sessions().isEmpty
    }

    /// Agrega la partida y deja solo las últimas `maxSessions`.
    public func append(_ entry: PerformanceLogEntry) throws {
        let kept = (sessions() + [format(entry)]).suffix(Self.maxSessions)
        try FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try (kept.joined(separator: "\n\n") + "\n").write(to: fileURL, atomically: true, encoding: .utf8)
    }

    /// Las sesiones del archivo, cada una con sus líneas.
    private func sessions() -> [String] {
        guard let text = try? String(contentsOf: fileURL, encoding: .utf8) else { return [] }
        return text.components(separatedBy: "\n\n")
            .map { $0.trimmingCharacters(in: .newlines) }
            .filter { !$0.isEmpty }
    }

    private func format(_ entry: PerformanceLogEntry) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = timeZone
        formatter.dateFormat = "yyyy-MM-dd HH:mm"
        let performance = entry.performance
        var lines = [
            "=== \(formatter.string(from: entry.date)) · \(entry.gameName)",
            "Kairo \(entry.appVersion) · \(entry.device) · \(entry.system) · \(entry.core)",
            "Duración \(Self.clock(performance.duration)) · promedio \(Self.decimal(performance.averageFPS)) FPS"
                + " · peor segundo \(performance.lowestFPS) FPS · cuadros perdidos \(performance.missedFrames)"
                + " · cortes de sonido \(performance.audioUnderruns)",
        ]
        for interval in performance.intervals {
            lines.append(
                "\(Self.clock(interval.end)) · \(interval.fps) FPS · perdidos \(interval.missedFrames)"
                    + " · cortes \(interval.audioUnderruns)")
        }
        return lines.joined(separator: "\n")
    }

    /// Minutos y segundos, como "10:02".
    private static func clock(_ seconds: TimeInterval) -> String {
        let total = max(Int(seconds.rounded(.down)), 0)
        return String(format: "%02ld:%02ld", total / 60, total % 60)
    }

    /// Un decimal, con coma.
    private static func decimal(_ value: Double) -> String {
        String(format: "%.1f", value).replacingOccurrences(of: ".", with: ",")
    }
}
