import CoreGraphics
import Foundation
import KairoEmulation
import Testing

/// Los controles de una lista de botones del control.
private func buttons(_ list: JoypadButton...) -> Set<ControlTarget> {
    Set(list.map { ControlTarget.button($0) })
}

/// Lo que toca un dedo en (x, y) del lienzo vertical.
private func hits(_ x: CGFloat, _ y: CGFloat) -> Set<ControlTarget> {
    GBAControlLayout.vertical.targets(at: CGPoint(x: x, y: y))
}

private let menuOnly: Set<ControlTarget> = [.menu]
private let aCenter = CGPoint(x: 318, y: 574)
private let bCenter = CGPoint(x: 238, y: 642)
private let menuCenter = CGPoint(x: 195, y: 750)
/// 50 puntos a la derecha del centro de la cruceta vertical.
private let dpadRight = CGPoint(x: 150, y: 608)

/// Los dos diseños del lienzo (`Jugando` y `JugandoHorizontal`), con puntos de prueba de cada uno.
enum TouchBoard: String, CaseIterable, Sendable {
    case vertical, horizontal

    var layout: GBAControlLayout {
        self == .vertical ? .vertical : .horizontal
    }

    /// El centro de cada control.
    var centers: [(point: CGPoint, target: ControlTarget)] {
        switch self {
        case .vertical:
            [
                (CGPoint(x: 72, y: 460), .button(.l)), (CGPoint(x: 318, y: 460), .button(.r)),
                (CGPoint(x: 166, y: 460), .button(.select)), (CGPoint(x: 224, y: 460), .button(.start)),
                (CGPoint(x: 318, y: 574), .button(.a)), (CGPoint(x: 238, y: 642), .button(.b)),
                (CGPoint(x: 195, y: 750), .menu),
            ]
        case .horizontal:
            [
                (CGPoint(x: 112, y: 36), .button(.l)), (CGPoint(x: 732, y: 36), .button(.r)),
                (CGPoint(x: 690, y: 318), .button(.select)), (CGPoint(x: 752, y: 318), .button(.start)),
                (CGPoint(x: 750, y: 150), .button(.a)), (CGPoint(x: 688, y: 216), .button(.b)),
                (CGPoint(x: 124, y: 318), .menu),
            ]
        }
    }

    var dpadCenter: CGPoint {
        self == .vertical ? CGPoint(x: 100, y: 608) : CGPoint(x: 124, y: 182)
    }

    /// Un pulgar corrido hacia la derecha, fuera del dibujo y dentro de la tolerancia.
    var driftRight: CGPoint {
        self == .vertical ? CGPoint(x: 192, y: 608) : CGPoint(x: 210, y: 182)
    }

    /// Lugares sin control.
    var emptySpots: [CGPoint] {
        self == .vertical
            ? [CGPoint(x: 370, y: 520), CGPoint(x: 195, y: 810)]
            : [CGPoint(x: 420, y: 200), CGPoint(x: 800, y: 380)]
    }
}

@Test(arguments: TouchBoard.allCases)
func centersHitTheirControl(_ board: TouchBoard) {
    for (point, target) in board.centers {
        let expected: Set<ControlTarget> = [target]
        #expect(board.layout.targets(at: point) == expected, "\(board.rawValue): \(target) en \(point)")
    }
}

@Test(arguments: TouchBoard.allCases)
func dpadEightDirections(_ board: TouchBoard) {
    // Con y hacia abajo: 0° derecha, 45° derecha y abajo, 90° abajo, y así.
    let expected: [Set<ControlTarget>] = [
        buttons(.right), buttons(.right, .down), buttons(.down), buttons(.down, .left),
        buttons(.left), buttons(.left, .up), buttons(.up), buttons(.up, .right),
    ]
    let center = board.dpadCenter
    for (index, directions) in expected.enumerated() {
        let angle = Double(index) * Double.pi / 4
        let point = CGPoint(x: center.x + 50 * CGFloat(cos(angle)), y: center.y + 50 * CGFloat(sin(angle)))
        #expect(board.layout.targets(at: point) == directions, "\(board.rawValue) a \(index * 45)°")
    }
}

@Test(arguments: TouchBoard.allCases)
func dpadDeadZone(_ board: TouchBoard) {
    let center = board.dpadCenter
    #expect(board.layout.targets(at: CGPoint(x: center.x + 5, y: center.y)).isEmpty)
}

@Test(arguments: TouchBoard.allCases)
func dpadToleratesThumbDrift(_ board: TouchBoard) {
    #expect(board.layout.targets(at: board.driftRight) == buttons(.right))
}

@Test(arguments: TouchBoard.allCases)
func emptySpaceHitsNothing(_ board: TouchBoard) {
    for spot in board.emptySpots {
        #expect(board.layout.targets(at: spot).isEmpty, "\(board.rawValue): \(spot)")
    }
}

@Test(arguments: TouchBoard.allCases)
func controlsFitInTheirCanvas(_ board: TouchBoard) {
    let layout = board.layout
    let canvas = CGRect(origin: .zero, size: layout.canvasSize)
    for rect in [layout.l, layout.r, layout.select, layout.start, layout.dpad, layout.menu] {
        #expect(canvas.contains(rect), "\(board.rawValue): \(rect)")
    }
    for circle in [layout.a, layout.b] {
        let rect = CGRect(
            x: circle.center.x - circle.radius, y: circle.center.y - circle.radius,
            width: circle.radius * 2, height: circle.radius * 2)
        #expect(canvas.contains(rect), "\(board.rawValue): \(rect)")
    }
}

/// Zonas táctiles de 44 puntos o más (§8.6 del diseño).
@Test(arguments: TouchBoard.allCases)
func controlsAreAtLeast44Points(_ board: TouchBoard) {
    let layout = board.layout
    for rect in [layout.l, layout.r, layout.select, layout.start, layout.menu] {
        #expect(rect.width >= 44 && rect.height >= 44, "\(board.rawValue): \(rect)")
    }
    #expect(layout.a.radius * 2 >= 44 && layout.b.radius * 2 >= 44)
}

/// Un pulgar en la cruceta que se corre hacia B sigue en la cruceta mientras no salga de su zona
/// agrandada. Un dedo que empieza ahí mismo, en cambio, aprieta B.
@Test func thumbDriftingTowardBStaysOnTheDpad() {
    let drifted = CGPoint(x: 196, y: 640)
    var tracker = TouchTracker()
    _ = tracker.began(1, at: dpadRight)
    _ = tracker.moved(1, to: drifted)
    #expect(tracker.pressed == buttons(.right))
    #expect(hits(drifted.x, drifted.y) == buttons(.b))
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
    #expect(tracker.ended(2, at: CGPoint(x: 195, y: 810)).menuTapped == false)
}

@Test func menuIsNotAJoypadButton() {
    var tracker = TouchTracker()
    _ = tracker.began(1, at: menuCenter)
    #expect(tracker.pressed == menuOnly)
    #expect(tracker.mask == 0)
}

@Test func horizontalTrackerUsesItsLayout() {
    var tracker = TouchTracker(layout: .horizontal)
    #expect(tracker.layout == .horizontal)
    _ = tracker.began(1, at: CGPoint(x: 750, y: 150))
    #expect(tracker.pressed == buttons(.a))
    _ = tracker.began(2, at: CGPoint(x: 174, y: 182))
    let both: UInt16 = JoypadButton.a.bit | JoypadButton.right.bit
    #expect(tracker.mask == both)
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

/// En horizontal el alto manda: el lienzo de 844 × 390 queda centrado a lo ancho.
@Test func mapsTheIPhone15InLandscape() {
    let mapping = CanvasMapping(viewSize: CGSize(width: 852, height: 393), canvasSize: CanvasMapping.landscape)
    let scale: CGFloat = 393.0 / 390.0
    let originX: CGFloat = (852 - 844 * scale) / 2
    let scaleError: CGFloat = abs(mapping.scale - scale)
    #expect(scaleError < 1e-9)
    let originError: CGFloat = abs(mapping.origin.x - originX)
    #expect(originError < 1e-9 && mapping.origin.y == 0)
    let point = mapping.canvasPoint(fromView: CGPoint(x: originX + 750 * scale, y: 150 * scale))
    let error: CGFloat = max(abs(point.x - 750), abs(point.y - 150))
    #expect(error < 0.001)
}
