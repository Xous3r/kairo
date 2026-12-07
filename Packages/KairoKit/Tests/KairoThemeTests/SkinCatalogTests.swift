import KairoTheme
import Testing

@Test func eightCanvasSkinsInOrder() throws {
    let catalog = try SkinCatalog.bundled()
    #expect(catalog.skins.map(\.id) == ["arcade", "atardecer", "selva", "glaciar", "volcan", "neon", "oceano", "grafito"])
    #expect(catalog.skins.map(\.name) == ["Kairo Arcade", "Atardecer", "Selva", "Glaciar", "Volcán", "Neón", "Océano", "Grafito"])
    #expect(catalog.defaultSkin.id == "arcade")
}

@Test func arcadeIsTheApprovedPalette() {
    let skin = SkinCatalog.shared.defaultSkin
    #expect(skin[.bg] == RGBColor(hex: "#050816"))
    #expect(skin[.a] == RGBColor(hex: "#FF2E63"))
    #expect(skin[.b] == RGBColor(hex: "#08D9D6"))
    #expect(skin[.s] == RGBColor(hex: "#252A34"))
    #expect(skin[.t] == RGBColor(hex: "#F8F3FF"))
    #expect(skin.vibe == "Rosa y cian")
    #expect(skin.aName == "Rosa")
    #expect(skin.bName == "Cian")
}

@Test func findsSkinsByID() {
    #expect(SkinCatalog.shared.skin(id: "neon")?.name == "Neón")
    #expect(SkinCatalog.shared.skin(id: "no-existe") == nil)
}

@Test(arguments: SkinCatalog.shared.skins)
func hasEveryToken(_ skin: Skin) {
    #expect(Set(skin.colors.keys) == Set(SkinToken.allCases))
}

@Test(arguments: SkinCatalog.shared.skins)
func textContrastAtLeast4_5(_ skin: Skin) {
    let pairs: [(SkinToken, SkinToken)] = [(.t, .bg), (.t, .s), (.m, .bg), (.m, .s), (.aon, .a), (.ai, .s), (.b, .bg), (.bg, .a)]
    for (foreground, background) in pairs {
        #expect(
            skin[foreground].contrastRatio(with: skin[background]) >= 4.5,
            "\(skin.id): \(foreground.rawValue) sobre \(background.rawValue)"
        )
    }
}

/// La carcasa transparente del lienzo (versión 16) toma estos dos colores de cada skin.
@Test func shellColorsMatchTheCanvas() throws {
    let expected: [String: (shell: String, deep: String)] = [
        "arcade": ("#2A44E0", "#080D45"), "atardecer": ("#6A2BA6", "#1F0A35"), "selva": ("#12804F", "#04261A"),
        "glaciar": ("#2A7FD4", "#06264A"), "volcan": ("#B8281F", "#3D0907"), "neon": ("#5F28BD", "#18083A"),
        "oceano": ("#128287", "#03292B"), "grafito": ("#4C505B", "#141519"),
    ]
    for skin in SkinCatalog.shared.skins {
        let colors = try #require(expected[skin.id], "falta \(skin.id)")
        #expect(skin[.sh] == RGBColor(hex: colors.shell), "\(skin.id): carcasa")
        #expect(skin[.shd] == RGBColor(hex: colors.deep), "\(skin.id): fondo de la carcasa")
    }
}
