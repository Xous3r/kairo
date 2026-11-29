import Foundation
import LibretroC
import Testing

// El manejador del registro es global: las pruebas de este archivo corren una por una.
nonisolated(unsafe) var received: [(Int32, String)] = []

private func collect(_ level: Int32, _ message: UnsafePointer<CChar>?) {
    received.append((level, String(cString: message!)))
}

@Suite(.serialized) struct KairoLogTests {
    @Test func formatsAndForwards() {
        received = []
        kairo_set_log_handler { level, message in collect(level, message) }
        defer { kairo_set_log_handler(nil) }

        withVaList([Int32(7), ("Kairo" as NSString).utf8String!]) {
            kairo_log_vprintf(RETRO_LOG_INFO, "Hola %d desde %s", $0)
        }

        #expect(received.count == 1)
        #expect(received.first?.0 == Int32(RETRO_LOG_INFO.rawValue))
        #expect(received.first?.1 == "Hola 7 desde Kairo")
    }

    @Test func truncatesLongMessages() {
        received = []
        kairo_set_log_handler { level, message in collect(level, message) }
        defer { kairo_set_log_handler(nil) }

        String(repeating: "x", count: 3000).withCString { text in
            withVaList([text]) { kairo_log_vprintf(RETRO_LOG_WARN, "%s", $0) }
        }

        #expect(received.count == 1)
        #expect(received.first?.1.count == 1023)
    }

    @Test func withoutHandlerDoesNothing() {
        received = []
        kairo_set_log_handler(nil)

        withVaList([Int32(1)]) { kairo_log_vprintf(RETRO_LOG_ERROR, "nadie escucha %d", $0) }

        #expect(received.isEmpty)
    }
}
