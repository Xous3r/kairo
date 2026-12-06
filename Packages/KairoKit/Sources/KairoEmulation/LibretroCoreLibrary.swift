import Foundation
import LibretroC

public enum CoreLoadError: Error, Equatable {
    /// `dlopen` no pudo abrir el archivo; trae el mensaje de `dlerror`.
    case openFailed(String)
    /// El archivo abrió pero le falta una función de libretro.
    case missingSymbol(String)
}

/// Un núcleo libretro abierto con `dlopen`. Se cierra cuando se suelta.
///
/// Cada núcleo se abre con `RTLD_LOCAL`, así sus funciones `retro_*`, que se llaman igual
/// en todos, no chocan entre sí.
public final class LibretroCoreLibrary {
    typealias APIVersionFunction = @convention(c) () -> UInt32
    typealias SystemInfoFunction = @convention(c) (UnsafeMutablePointer<retro_system_info>?) -> Void
    typealias SetEnvironmentFunction = @convention(c) (retro_environment_t?) -> Void
    typealias SetVideoRefreshFunction = @convention(c) (retro_video_refresh_t?) -> Void
    typealias SetAudioSampleFunction = @convention(c) (retro_audio_sample_t?) -> Void
    typealias SetAudioSampleBatchFunction = @convention(c) (retro_audio_sample_batch_t?) -> Void
    typealias SetInputPollFunction = @convention(c) (retro_input_poll_t?) -> Void
    typealias SetInputStateFunction = @convention(c) (retro_input_state_t?) -> Void
    typealias LoadGameFunction = @convention(c) (UnsafePointer<retro_game_info>?) -> Bool
    typealias SystemAVInfoFunction = @convention(c) (UnsafeMutablePointer<retro_system_av_info>?) -> Void
    typealias PlainFunction = @convention(c) () -> Void
    typealias SerializeSizeFunction = @convention(c) () -> Int
    typealias SerializeFunction = @convention(c) (UnsafeMutableRawPointer?, Int) -> Bool
    typealias UnserializeFunction = @convention(c) (UnsafeRawPointer?, Int) -> Bool

    private let handle: UnsafeMutableRawPointer
    private let apiVersionFunction: APIVersionFunction
    private let systemInfoFunction: SystemInfoFunction

    // Lo que usa una sesión, en el orden en que lo llama.
    let setEnvironment: SetEnvironmentFunction
    let setVideoRefresh: SetVideoRefreshFunction
    let setAudioSample: SetAudioSampleFunction
    let setAudioSampleBatch: SetAudioSampleBatchFunction
    let setInputPoll: SetInputPollFunction
    let setInputState: SetInputStateFunction
    /// `retro_init`.
    let initialize: PlainFunction
    let loadGame: LoadGameFunction
    let getSystemAVInfo: SystemAVInfoFunction
    let run: PlainFunction
    let unloadGame: PlainFunction
    /// `retro_deinit`.
    let deinitialize: PlainFunction
    // Los estados guardados.
    let serializeSize: SerializeSizeFunction
    let serialize: SerializeFunction
    let unserialize: UnserializeFunction

    public init(url: URL) throws(CoreLoadError) {
        guard let handle = dlopen(url.path, RTLD_NOW | RTLD_LOCAL) else {
            throw .openFailed(dlerror().map { String(cString: $0) } ?? "dlopen no pudo abrir \(url.path)")
        }
        /// Busca una función del núcleo. Si falta, cierra el archivo y avisa cuál.
        func resolve<Function>(_ name: String, as type: Function.Type) throws(CoreLoadError) -> Function {
            guard let symbol = dlsym(handle, name) else {
                dlclose(handle)
                throw .missingSymbol(name)
            }
            return unsafeBitCast(symbol, to: type)
        }
        apiVersionFunction = try resolve("retro_api_version", as: APIVersionFunction.self)
        systemInfoFunction = try resolve("retro_get_system_info", as: SystemInfoFunction.self)
        setEnvironment = try resolve("retro_set_environment", as: SetEnvironmentFunction.self)
        setVideoRefresh = try resolve("retro_set_video_refresh", as: SetVideoRefreshFunction.self)
        setAudioSample = try resolve("retro_set_audio_sample", as: SetAudioSampleFunction.self)
        setAudioSampleBatch = try resolve("retro_set_audio_sample_batch", as: SetAudioSampleBatchFunction.self)
        setInputPoll = try resolve("retro_set_input_poll", as: SetInputPollFunction.self)
        setInputState = try resolve("retro_set_input_state", as: SetInputStateFunction.self)
        initialize = try resolve("retro_init", as: PlainFunction.self)
        loadGame = try resolve("retro_load_game", as: LoadGameFunction.self)
        getSystemAVInfo = try resolve("retro_get_system_av_info", as: SystemAVInfoFunction.self)
        run = try resolve("retro_run", as: PlainFunction.self)
        unloadGame = try resolve("retro_unload_game", as: PlainFunction.self)
        deinitialize = try resolve("retro_deinit", as: PlainFunction.self)
        serializeSize = try resolve("retro_serialize_size", as: SerializeSizeFunction.self)
        serialize = try resolve("retro_serialize", as: SerializeFunction.self)
        unserialize = try resolve("retro_unserialize", as: UnserializeFunction.self)
        self.handle = handle
    }

    deinit {
        dlclose(handle)
    }

    /// La versión de la API de libretro que implementa el núcleo (`RETRO_API_VERSION` es 1).
    public var apiVersion: UInt32 { apiVersionFunction() }

    /// Lee `retro_get_system_info` y copia los textos, que viven dentro del núcleo.
    public func systemInfo() -> CoreSystemInfo {
        var info = retro_system_info()
        systemInfoFunction(&info)
        let extensions = info.valid_extensions.map { String(cString: $0) } ?? ""
        return CoreSystemInfo(
            libraryName: info.library_name.map { String(cString: $0) } ?? "",
            libraryVersion: info.library_version.map { String(cString: $0) } ?? "",
            validExtensions: extensions.split(separator: "|").map { $0.lowercased() },
            needsFullPath: info.need_fullpath
        )
    }
}
