import CoreGraphics
import KairoEmulation
import Testing

/// La pantalla del lienzo en el iPhone 15 mide 1034 × 689 píxeles.
private let iPhone15Screen = CGSize(width: 1034, height: 689)

@Test func gbaOnTheIPhone15() {
    #expect(
        ScreenLayout.exactPixels(frame: CGSize(width: 240, height: 160), aspectRatio: 1.5, in: iPhone15Screen)
            == CGRect(x: 37, y: 24, width: 960, height: 640))
}

@Test func fourByThree() {
    #expect(
        ScreenLayout.exactPixels(frame: CGSize(width: 256, height: 240), aspectRatio: 4.0 / 3.0, in: iPhone15Screen)
            == CGRect(x: 197, y: 104, width: 640, height: 480))
}

@Test func tooSmallToScale() {
    #expect(
        ScreenLayout.exactPixels(
            frame: CGSize(width: 240, height: 160), aspectRatio: 1.5, in: CGSize(width: 200, height: 100))
            == CGRect(x: 25, y: 0, width: 150, height: 100))
}
