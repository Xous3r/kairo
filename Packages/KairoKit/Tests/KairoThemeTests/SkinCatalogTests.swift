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
