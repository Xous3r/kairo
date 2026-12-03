import Foundation
import KairoTestSupport
import LibretroC
import OSLog
import Testing
@testable import KairoEmulation

// Estas pruebas llaman directo al manejador de CoreLog: no lo instalan en LibretroC, porque ese
// manejador es uno solo para todo el proceso y KairoLogTests lo cambia mientras corre.
struct CoreLogTests {
    @Test func sendsCoreMessagesToTheSystemLog() async throws {
        let marker = "mensaje de prueba \(UUID().uuidString)"
        marker.withCString { CoreLog.handler(Int32(RETRO_LOG_ERROR.rawValue), $0) }

        let entry = try await SystemLog.entry(containing: marker)
        let category = entry?.category
        let level = entry?.level
        #expect(category == "nucleo")
        #expect(level == .error)
    }

    @Test func mapsTheCoreLevels() {
        let coreLevels = [RETRO_LOG_DEBUG, RETRO_LOG_INFO, RETRO_LOG_WARN, RETRO_LOG_ERROR]
        let types: [OSLogType] = coreLevels.map { CoreLog.logType(for: Int32($0.rawValue)) }
        let unknown: OSLogType = CoreLog.logType(for: 99)
        #expect(types == [.debug, .info, .default, .error])
        #expect(unknown == .default)
    }

    @Test func ignoresAMissingMessage() {
        CoreLog.handler(Int32(RETRO_LOG_ERROR.rawValue), nil)
    }
}
