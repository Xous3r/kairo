import Foundation
import OSLog

/// Lo que las pruebas miran de una entrada del registro del sistema.
public struct SystemLogEntry: Sendable, Equatable {
    public let category: String
    public let level: OSLogEntryLog.Level
    public let message: String
}

/// Lee el registro del sistema de este mismo proceso.
public enum SystemLog {
    /// La primera entrada del subsistema `app.kairo` que contiene `text`, o `nil` si no aparece
    /// antes de `timeout`. Lo recién escrito puede tardar un momento en verse, así que reintenta.
    public static func entry(containing text: String, timeout: Duration = .seconds(10)) async throws -> SystemLogEntry? {
        let clock = ContinuousClock()
        let deadline = clock.now + timeout
        let kairo = NSPredicate(format: "subsystem == %@", "app.kairo")
        while true {
            let store = try OSLogStore(scope: .currentProcessIdentifier)
            for case let entry as OSLogEntryLog in try store.getEntries(matching: kairo)
            where entry.composedMessage.contains(text) {
                return SystemLogEntry(category: entry.category, level: entry.level, message: entry.composedMessage)
            }
            if clock.now >= deadline {
                return nil
            }
            try await Task.sleep(for: .milliseconds(250))
        }
    }
}
