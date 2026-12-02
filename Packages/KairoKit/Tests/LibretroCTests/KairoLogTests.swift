import Foundation
import LibretroC
import Testing
import os

// El manejador del registro es global. Las pruebas de este archivo corren una por una, pero un
// núcleo de las pruebas de sesión puede escribir en el registro al mismo tiempo, desde otro
// hilo: lo recibido se guarda con candado y cada prueba cuenta solo sus propios mensajes.
private let received = OSAllocatedUnfairLock(initialState: [(level: Int32, text: String)]())

private func collect(_ level: Int32, _ message: UnsafePointer<CChar>?) {
    let text = String(cString: message!)
    received.withLock { $0.append((level, text)) }
}

private func messages(containing marker: String) -> [(level: Int32, text: String)] {
    received.withLock { all in all.filter { $0.text.contains(marker) } }
}

@Suite(.serialized) struct KairoLogTests {
    @Test func formatsAndForwards() {
        kairo_set_log_handler { level, message in collect(level, message) }
        defer { kairo_set_log_handler(nil) }

        withVaList([Int32(7), ("Kairo" as NSString).utf8String!]) {
            kairo_log_vprintf(RETRO_LOG_INFO, "Hola %d desde %s", $0)
        }

        let mine = messages(containing: "desde Kairo")
        #expect(mine.count == 1)
        #expect(mine.first?.level == Int32(RETRO_LOG_INFO.rawValue))
        #expect(mine.first?.text == "Hola 7 desde Kairo")
    }

    @Test func truncatesLongMessages() {
        kairo_set_log_handler { level, message in collect(level, message) }
        defer { kairo_set_log_handler(nil) }

        String(repeating: "x", count: 3000).withCString { text in
            withVaList([text]) { kairo_log_vprintf(RETRO_LOG_WARN, "%s", $0) }
        }

        let mine = messages(containing: String(repeating: "x", count: 100))
        #expect(mine.count == 1)
        #expect(mine.first?.text.count == 1023)
    }

    @Test func withoutHandlerDoesNothing() {
        kairo_set_log_handler(nil)

        withVaList([Int32(1)]) { kairo_log_vprintf(RETRO_LOG_ERROR, "nadie escucha %d", $0) }

        #expect(messages(containing: "nadie escucha").isEmpty)
    }
}
