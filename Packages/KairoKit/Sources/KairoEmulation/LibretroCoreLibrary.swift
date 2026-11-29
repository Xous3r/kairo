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
    private typealias APIVersionFunction = @convention(c) () -> UInt32
    private typealias SystemInfoFunction = @convention(c) (UnsafeMutablePointer<retro_system_info>?) -> Void

    private let handle: UnsafeMutableRawPointer
    private let apiVersionFunction: APIVersionFunction
    private let systemInfoFunction: SystemInfoFunction

    public init(url: URL) throws(CoreLoadError) {
        guard let handle = dlopen(url.path, RTLD_NOW | RTLD_LOCAL) else {
            throw .openFailed(dlerror().map { String(cString: $0) } ?? "dlopen no pudo abrir \(url.path)")
        }
        guard let apiVersion = dlsym(handle, "retro_api_version") else {
            dlclose(handle)
            throw .missingSymbol("retro_api_version")
        }
        guard let systemInfo = dlsym(handle, "retro_get_system_info") else {
            dlclose(handle)
            throw .missingSymbol("retro_get_system_info")
        }
        self.handle = handle
        self.apiVersionFunction = unsafeBitCast(apiVersion, to: APIVersionFunction.self)
        self.systemInfoFunction = unsafeBitCast(systemInfo, to: SystemInfoFunction.self)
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
