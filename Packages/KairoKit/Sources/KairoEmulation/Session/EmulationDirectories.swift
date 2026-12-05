import Foundation

/// Las carpetas que Kairo les da a los núcleos.
public struct EmulationDirectories: Sendable {
    /// Archivos de sistema del núcleo (`GET_SYSTEM_DIRECTORY`).
    public let system: URL
    /// Partidas guardadas (`GET_SAVE_DIRECTORY`).
    public let saves: URL

    public init(system: URL, saves: URL) {
        self.system = system
        self.saves = saves
    }
}
