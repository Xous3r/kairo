import Foundation

public enum SkinCatalogError: Error, Equatable {
    /// `skins.json` no está en los recursos de KairoTheme.
    case missingResource
    /// Un color falta o no es `#RRGGBB`.
    case invalidColor(skin: String, token: String)
}

/// Las skins del lienzo, en el orden en que se muestran.
public struct SkinCatalog: Sendable {
    public let skins: [Skin]

    /// La skin que usa Kairo hasta que la persona elige otra.
    public static let defaultSkinID = "arcade"

    /// El catálogo que viene con Kairo. Sin él la app no tiene colores, así que un `skins.json`
    /// roto la detiene; las pruebas de KairoTheme revisan el archivo antes de cada cambio.
    public static let shared: SkinCatalog = {
        do {
            return try bundled()
        } catch {
            preconditionFailure("No se pudo leer skins.json: \(error)")
        }
    }()

    /// Lee `skins.json` de los recursos de KairoTheme.
    public static func bundled() throws -> SkinCatalog {
        guard let url = Bundle.module.url(forResource: "skins", withExtension: "json") else {
            throw SkinCatalogError.missingResource
        }
        return try SkinCatalog(json: Data(contentsOf: url))
    }

    init(json: Data) throws {
        let file = try JSONDecoder().decode(SkinFile.self, from: json)
        skins = try file.skins.map { raw in
            var colors: [SkinToken: RGBColor] = [:]
            for token in SkinToken.allCases {
                guard let hex = raw.values[token.rawValue], let color = RGBColor(hex: hex) else {
                    throw SkinCatalogError.invalidColor(skin: raw.id, token: token.rawValue)
                }
                colors[token] = color
            }
            return Skin(id: raw.id, name: raw.name, vibe: raw.vibe, aName: raw.an, bName: raw.bn, colors: colors)
        }
    }

    public var defaultSkin: Skin {
        guard let skin = skin(id: Self.defaultSkinID) else {
            preconditionFailure("skins.json no tiene la skin \(Self.defaultSkinID)")
        }
        return skin
    }

    public func skin(id: String) -> Skin? {
        skins.first { $0.id == id }
    }
}

/// La forma de `skins.json`: cada skin trae sus textos y sus colores en el mismo objeto.
private struct SkinFile: Decodable {
    let skins: [RawSkin]
}

private struct RawSkin: Decodable {
    let id: String
    let name: String
    let vibe: String
    let an: String
    let bn: String
    /// Todos los valores del objeto, para buscar los colores por su nombre.
    let values: [String: String]

    private enum CodingKeys: String, CodingKey {
        case id, name, vibe, an, bn
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        vibe = try container.decode(String.self, forKey: .vibe)
        an = try container.decode(String.self, forKey: .an)
        bn = try container.decode(String.self, forKey: .bn)
        values = try decoder.singleValueContainer().decode([String: String].self)
    }
}
