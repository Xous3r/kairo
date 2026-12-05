import CoreGraphics
import Foundation
import KairoEmulation
import Testing

/// Los controles de una lista de botones del control.
private func buttons(_ list: JoypadButton...) -> Set<ControlTarget> {
    Set(list.map { ControlTarget.button($0) })
}

/// Lo que toca un dedo en (x, y) del lienzo.
private func hits(_ x: CGFloat, _ y: CGFloat) -> Set<ControlTarget> {
    GBAControlLayout.targets(at: CGPoint(x: x, y: y))
}

private let menuOnly: Set<ControlTarget> = [.menu]
private let aCenter = CGPoint(x: 316, y: 528)
private let bCenter = CGPoint(x: 228, y: 592)
private let menuCenter = CGPoint(x: 195, y: 696)
/// 50 puntos a la derecha del centro de la cruceta.
private let dpadRight = CGPoint(x: 154, y: 548)

@Test func centersHitTheirControl() {
    #expect(hits(76, 395) == buttons(.l))
    #expect(hits(314, 395) == buttons(.r))
    #expect(hits(316, 528) == buttons(.a))
    #expect(hits(228, 592) == buttons(.b))
    #expect(hits(112, 698) == buttons(.select))
    #expect(hits(278, 698) == buttons(.start))
    #expect(hits(195, 696) == menuOnly)
}

@Test func dpadEightDirections() {
    // Con y hacia abajo: 0° derecha, 45° derecha y abajo, 90° abajo, y así.
    let expected: [Set<ControlTarget>] = [
        buttons(.right), buttons(.right, .down), buttons(.down), buttons(.down, .left),
        buttons(.left), buttons(.left, .up), buttons(.up), buttons(.up, .right),
    ]
    for (index, directions) in expected.enumerated() {
        let angle = Double(index) * Double.pi / 4
        let x: CGFloat = 104 + 50 * CGFloat(cos(angle))
        let y: CGFloat = 548 + 50 * CGFloat(sin(angle))
        #expect(hits(x, y) == directions, "a \(index * 45)°")
    }
}

@Test func dpadDeadZone() {
    #expect(hits(109, 548).isEmpty)
}

@Test func dpadToleratesThumbDrift() {
    #expect(hits(192, 548) == buttons(.right))
}

/// Un pulgar en la cruceta que se corre hacia B sigue en la cruceta mientras no salga de su zona
/// agrandada. Un dedo que empieza ahí mismo, en cambio, aprieta B.
@Test func thumbDriftingTowardBStaysOnTheDpad() {
    let drifted = CGPoint(x: 186, y: 578)
    var tracker = TouchTracker()
    _ = tracker.began(1, at: dpadRight)
    _ = tracker.moved(1, to: drifted)
    #expect(tracker.pressed == buttons(.right))
    #expect(hits(drifted.x, drifted.y) == buttons(.b))
}

@Test func emptySpaceHitsNothing() {
    #expect(hits(370, 460).isEmpty)
    #expect(hits(195, 800).isEmpty)
}

@Test func slideFromAToBMovesThePress() {
    var tracker = TouchTracker()
    let press = tracker.began(1, at: aCenter)
    #expect(tracker.pressed == buttons(.a))
    #expect(press.newlyPressed == buttons(.a))

    let slide = tracker.moved(1, to: bCenter)
    #expect(tracker.pressed == buttons(.b))
    #expect(slide.newlyPressed == buttons(.b))

    _ = tracker.ended(1, at: bCenter)
    #expect(tracker.pressed.isEmpty)
}

@Test func twoThumbs() {
    var tracker = TouchTracker()
    _ = tracker.began(1, at: dpadRight)
    _ = tracker.began(2, at: aCenter)
    let both: UInt16 = JoypadButton.right.bit | JoypadButton.a.bit
    #expect(tracker.mask == both)

    _ = tracker.ended(2, at: aCenter)
    #expect(tracker.mask == JoypadButton.right.bit)
}

@Test func cancelReleasesEverything() {
    var tracker = TouchTracker()
    _ = tracker.began(1, at: dpadRight)
    _ = tracker.began(2, at: aCenter)
    _ = tracker.cancelAll()
    #expect(tracker.pressed.isEmpty)
    #expect(tracker.mask == 0)
}

@Test func menuTapsOnReleaseInside() {
    var tracker = TouchTracker()
    _ = tracker.began(1, at: menuCenter)
    #expect(tracker.ended(1, at: menuCenter).menuTapped)

    _ = tracker.began(2, at: menuCenter)
    #expect(tracker.ended(2, at: CGPoint(x: 195, y: 800)).menuTapped == false)
}

@Test func menuIsNotAJoypadButton() {
    var tracker = TouchTracker()
    _ = tracker.began(1, at: menuCenter)
    #expect(tracker.pressed == menuOnly)
    #expect(tracker.mask == 0)
}

@Test func mapsTheIPhone15() {
    let mapping = CanvasMapping(viewSize: CGSize(width: 393, height: 852))
    let factor: CGFloat = 393.0 / 390.0
    let point = mapping.canvasPoint(fromView: CGPoint(x: 316 * factor, y: 528 * factor))
    let error: CGFloat = max(abs(point.x - 316), abs(point.y - 528))
    #expect(error < 0.001)
    let scaleError: CGFloat = abs(mapping.scale - factor)
    #expect(scaleError < 1e-9)
}
