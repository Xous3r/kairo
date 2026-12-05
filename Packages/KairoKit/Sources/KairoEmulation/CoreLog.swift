import LibretroC
import os

/// Lleva al registro del sistema (subsistema `app.kairo`, categoría `nucleo`) lo que escriben los
/// núcleos. La app lo activa al arrancar. KairoKit no lo activa solo: el manejador de LibretroC es
/// uno para todo el proceso, y sus pruebas lo cambian.
public enum CoreLog {
    static let logger = Logger(subsystem: "app.kairo", category: "nucleo")

    /// La función de C que recibe cada mensaje ya armado por `kairo_log_printf`.
    static var handler: kairo_log_handler_t {
        { level, message in
            guard let message else {
                return
            }
            CoreLog.write(level: level, String(cString: message))
        }
    }

    /// Desde aquí, los mensajes de los núcleos van al registro del sistema.
    public static func sendToSystemLog() {
        kairo_set_log_handler(handler)
        logger.notice("Los mensajes de los núcleos van al registro del sistema.")
    }

    static func write(level: Int32, _ text: String) {
        logger.log(level: logType(for: level), "\(text, privacy: .public)")
    }

    /// El nivel de libretro (`enum retro_log_level`) como tipo del registro del sistema. Las
    /// advertencias y cualquier nivel desconocido quedan como `.default`.
    static func logType(for level: Int32) -> OSLogType {
        switch level {
        case Int32(RETRO_LOG_DEBUG.rawValue): .debug
        case Int32(RETRO_LOG_INFO.rawValue): .info
        case Int32(RETRO_LOG_ERROR.rawValue): .error
        default: .default
        }
    }
}
