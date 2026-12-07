import KairoTheme
import Testing

@Test func hexParsing() {
    #expect(RGBColor(hex: "#FF2E63") == RGBColor(red: 255, green: 46, blue: 99))
    #expect(RGBColor(hex: "ff2e63") == RGBColor(hex: "#FF2E63"))
    #expect(RGBColor(hex: "#XYZ") == nil)
    #expect(RGBColor(hex: "#12345") == nil)
    #expect(RGBColor(hex: "#1234567") == nil)
}

@Test func whiteOnBlackIs21To1() throws {
    let white = try #require(RGBColor(hex: "#FFFFFF"))
    let black = try #require(RGBColor(hex: "#000000"))
    #expect(abs(white.contrastRatio(with: black) - 21) < 0.01)
    #expect(abs(black.contrastRatio(with: white) - 21) < 0.01)
    #expect(abs(white.contrastRatio(with: white) - 1) < 0.01)
}

/// Como `color-mix(in srgb, color 80%, #fff)` del lienzo, redondeado.
@Test func mixesLikeTheCanvas() throws {
    let card = try #require(RGBColor(hex: "#252A34"))
    #expect(card.mixed(with: .white, weight: 0.8) == RGBColor(red: 81, green: 85, blue: 93))
    #expect(card.mixed(with: .white, weight: 0.76) == RGBColor(red: 89, green: 93, blue: 101))
    #expect(card.mixed(with: .black, weight: 1) == card)
}
