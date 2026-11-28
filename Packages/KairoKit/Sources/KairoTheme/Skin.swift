/// Una skin del lienzo: su nombre, cómo se describe y sus 14 colores.
public struct Skin: Identifiable, Hashable, Sendable {
    public let id: String
    public let name: String
    /// La descripción corta de Ajustes › Skins, por ejemplo «Rosa y cian».
    public let vibe: String
    /// El nombre del color A, por ejemplo «Rosa».
    public let aName: String
    /// El nombre del color B, por ejemplo «Cian».
    public let bName: String
    public let colors: [SkinToken: RGBColor]

    /// Solo `SkinCatalog` arma skins, y antes revisa que estén los 14 colores.
    init(id: String, name: String, vibe: String, aName: String, bName: String, colors: [SkinToken: RGBColor]) {
        self.id = id
        self.name = name
        self.vibe = vibe
        self.aName = aName
        self.bName = bName
        self.colors = colors
    }

    public subscript(_ token: SkinToken) -> RGBColor {
        guard let color = colors[token] else {
            preconditionFailure("La skin \(id) no tiene el color \(token.rawValue)")
        }
        return color
    }
}
