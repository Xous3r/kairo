import CoreGraphics
import KairoEmulation
import Testing

/// La pantalla de M1 en el iPhone 15 medía 1034 × 689 píxeles ("Píxeles exactos" queda para M5).
private let iPhone15Screen = CGSize(width: 1034, height: 689)
/// La pantalla nueva (378 × 252 en el lienzo) mide 1143 × 762 píxeles en el iPhone 15.
private let newScreen = CGSize(width: 1143, height: 762)

@Test func aspectFitFillsAThreeByTwoScreen() {
    #expect(ScreenLayout.aspectFit(aspectRatio: 1.5, in: newScreen) == CGRect(x: 0, y: 0, width: 1143, height: 762))
}

@Test func aspectFitCentersFourByThree() {
    #expect(ScreenLayout.aspectFit(aspectRatio: 4.0 / 3.0, in: newScreen) == CGRect(x: 63, y: 0, width: 1016, height: 762))
}

@Test func gbaOnTheIPhone15() {
    let rect = ScreenLayout.exactPixels(frame: CGSize(width: 240, height: 160), aspectRatio: 1.5, in: iPhone15Screen)
    #expect(rect == CGRect(x: 37, y: 24, width: 960, height: 640))
}

@Test func fourByThree() {
    let rect = ScreenLayout.exactPixels(frame: CGSize(width: 256, height: 240), aspectRatio: 4.0 / 3.0, in: iPhone15Screen)
    #expect(rect == CGRect(x: 197, y: 104, width: 640, height: 480))
}

@Test func tooSmallToScale() {
    let rect = ScreenLayout.exactPixels(
        frame: CGSize(width: 240, height: 160), aspectRatio: 1.5, in: CGSize(width: 200, height: 100))
    #expect(rect == CGRect(x: 25, y: 0, width: 150, height: 100))
}
