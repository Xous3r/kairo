/// Los núcleos que trae Kairo: uno por consola.
public enum CoreID: String, CaseIterable, Sendable {
    case mgba, nestopia, bsnes

    /// El framework dentro de la app: `<frameworkName>.framework/<frameworkName>`.
    public var frameworkName: String {
        switch self {
        case .mgba: "MGBA"
        case .nestopia: "Nestopia"
        case .bsnes: "BSNES"
        }
    }

    /// El dylib de Mac que deja `Cores/build-cores.sh` para las pruebas.
    public var macOSDylibName: String { "\(rawValue)_libretro.dylib" }

    /// El `library_name` que el núcleo informa en `retro_get_system_info`.
    public var libraryName: String {
        switch self {
        case .mgba: "mGBA"
        case .nestopia: "Nestopia"
        case .bsnes: "bsnes"
        }
    }

    /// El nombre que se muestra en la app.
    public var displayName: String {
        switch self {
        case .mgba: "mGBA"
        case .nestopia: "Nestopia UE"
        case .bsnes: "bsnes"
        }
    }

    /// La licencia del núcleo, como se muestra en Ajustes.
    public var licenseLabel: String {
        switch self {
        case .mgba: "MPL 2.0"
        case .nestopia: "GPL 2.0"
        case .bsnes: "GPL 3.0"
        }
    }
}

extension CoreID {
    /// Las opciones en las que Kairo cambia lo que trae el núcleo. Valen mientras sean uno de
    /// los valores que el núcleo acepta; si no, queda el suyo.
    public var kairoDefaultOptions: [String: String] {
        switch self {
        // Kairo no usa una BIOS externa: mGBA trae su propio reemplazo.
        case .mgba: ["mgba_use_bios": "OFF"]
        case .nestopia, .bsnes: [:]
        }
    }
}
