import Foundation

/// Dónde están los núcleos: dentro de la app o, para las pruebas, en la Mac.
public enum CoreLocator {
    /// El binario del núcleo dentro de la app (`Frameworks/<Nombre>.framework/<Nombre>`),
    /// o `nil` si no está.
    public static func bundledCoreURL(for id: CoreID, in bundle: Bundle = .main) -> URL? {
        guard let frameworks = bundle.privateFrameworksURL else { return nil }
        let url = frameworks
            .appendingPathComponent("\(id.frameworkName).framework", isDirectory: true)
            .appendingPathComponent(id.frameworkName, isDirectory: false)
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }

    /// El dylib de Mac de un núcleo dentro de `directory` (por ejemplo `Cores/build/macos`).
    public static func macOSDylibURL(for id: CoreID, in directory: URL) -> URL {
        directory.appendingPathComponent(id.macOSDylibName, isDirectory: false)
    }
}
