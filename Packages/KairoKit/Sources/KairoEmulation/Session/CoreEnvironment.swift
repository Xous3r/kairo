import Foundation
import LibretroC

/// Los números de `RETRO_ENVIRONMENT_*` que responde Kairo. Algunos son macros compuestas,
/// que Swift no importa, así que todos están acá con su valor.
enum EnvironmentCommand {
    static let experimental: UInt32 = 0x10000
    static let getCanDupe: UInt32 = 3
    static let getSystemDirectory: UInt32 = 9
    static let setPixelFormat: UInt32 = 10
    static let getVariable: UInt32 = 15
    static let setVariables: UInt32 = 16
    static let getVariableUpdate: UInt32 = 17
    static let getLogInterface: UInt32 = 27
    static let getSaveDirectory: UInt32 = 31
    static let setSystemAVInfo: UInt32 = 32
    static let setGeometry: UInt32 = 37
    static let getLanguage: UInt32 = 39
    static let getInputBitmasks: UInt32 = 51 | experimental
    static let getCoreOptionsVersion: UInt32 = 52
}

/// Responde lo que un núcleo le pregunta a Kairo (`retro_environment_t`). Lo que no está acá,
/// como los sensores, recibe `false`, y el núcleo sigue sin eso.
final class CoreEnvironment {
    let options: CoreOptions
    /// Cómo manda los píxeles el núcleo, o `nil` si todavía no lo dijo.
    private(set) var pixelFormat: PixelFormat?
    /// El tamaño y los tiempos del juego cargado.
    var avInfo: GameAVInfo?
    /// Se llama cuando el núcleo cambia el tamaño de la imagen o los tiempos.
    var onAVInfoChange: ((GameAVInfo) -> Void)?

    // Las rutas como textos de C que no cambian de lugar: el núcleo puede guardarlas.
    private let systemPath: UnsafeMutablePointer<CChar>
    private let savesPath: UnsafeMutablePointer<CChar>

    init(directories: EmulationDirectories, options: CoreOptions) {
        self.options = options
        systemPath = strdup(directories.system.path)!
        savesPath = strdup(directories.saves.path)!
    }

    deinit {
        free(systemPath)
        free(savesPath)
    }

    func handle(_ command: UInt32, _ data: UnsafeMutableRawPointer?) -> Bool {
        switch command {
        case EnvironmentCommand.getSystemDirectory:
            return answer(data, Optional(UnsafePointer(systemPath)))
        case EnvironmentCommand.getSaveDirectory:
            return answer(data, Optional(UnsafePointer(savesPath)))
        case EnvironmentCommand.setPixelFormat:
            return setPixelFormat(data)
        case EnvironmentCommand.setVariables:
            guard let data else { return false }
            options.define(UnsafePointer(data.assumingMemoryBound(to: retro_variable.self)))
            return true
        case EnvironmentCommand.getVariable:
            guard let variable = data?.assumingMemoryBound(to: retro_variable.self) else { return false }
            let value = variable.pointee.key.flatMap { options.value(for: String(cString: $0)) }
            variable.pointee.value = value
            return value != nil
        case EnvironmentCommand.getVariableUpdate:
            return answer(data, false)
        case EnvironmentCommand.getCoreOptionsVersion:
            return answer(data, UInt32(0))
        case EnvironmentCommand.getLogInterface:
            guard let data else { return false }
            kairo_log_install(data)
            return true
        case EnvironmentCommand.getCanDupe:
            return answer(data, true)
        case EnvironmentCommand.getInputBitmasks:
            return true
        case EnvironmentCommand.getLanguage:
            return answer(data, UInt32(RETRO_LANGUAGE_SPANISH.rawValue))
        case EnvironmentCommand.setGeometry:
            guard let data else { return false }
            if var info = avInfo {
                info.apply(data.load(as: retro_game_geometry.self))
                avInfo = info
                onAVInfoChange?(info)
            }
            return true
        case EnvironmentCommand.setSystemAVInfo:
            guard let data else { return false }
            let info = GameAVInfo(data.load(as: retro_system_av_info.self))
            avInfo = info
            onAVInfoChange?(info)
            return true
        default:
            return false
        }
    }

    /// RGB565 y XRGB8888 sí; 0RGB1555, el formato por defecto de libretro, no.
    private func setPixelFormat(_ data: UnsafeMutableRawPointer?) -> Bool {
        guard let data else { return false }
        switch data.load(as: UInt32.self) {
        case UInt32(RETRO_PIXEL_FORMAT_RGB565.rawValue):
            pixelFormat = .rgb565
        case UInt32(RETRO_PIXEL_FORMAT_XRGB8888.rawValue):
            pixelFormat = .xrgb8888
        default:
            return false
        }
        return true
    }

    /// Escribe `value` donde pidió el núcleo y responde `true`; sin lugar donde escribir, `false`.
    private func answer<Value: BitwiseCopyable>(_ data: UnsafeMutableRawPointer?, _ value: Value) -> Bool {
        guard let data else { return false }
        data.storeBytes(of: value, as: Value.self)
        return true
    }
}
