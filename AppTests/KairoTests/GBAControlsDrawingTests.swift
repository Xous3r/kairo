import KairoEmulation
import SwiftUI
import Testing

@testable import Kairo

/// Los dos tableros del lienzo: `Jugando` y `JugandoHorizontal`.
enum DrawnBoard: String, CaseIterable, Sendable {
    case vertical, horizontal

    var layout: JugandoLayout {
        self == .vertical ? .vertical : .horizontal
    }
}

/// Todo lo que se puede apretar en la pantalla de juego.
let everyControl: [ControlTarget] = [
    .button(.l), .button(.r), .button(.select), .button(.start), .button(.up), .button(.down), .button(.left),
    .button(.right), .button(.a), .button(.b), .menu,
]

/// Cada control se dibuja justo donde hay que tocarlo: entre el dibujo suelto y el apretado, el
/// centro de lo que cambia cae en ese control (y no en otro), en vertical y en horizontal.
@MainActor @Test(arguments: DrawnBoard.allCases, everyControl)
func everyControlLightsUpWhereItIsTouched(_ board: DrawnBoard, _ target: ControlTarget) throws {
    let layout = board.layout
    let size = layout.canvasSize
    let idle = GBAControlsView(layout: layout, pressed: [], onMenu: {})
    let pressed = GBAControlsView(layout: layout, pressed: [target], onMenu: {})
    let changed = try centerOfChangedPixels(
        from: idle, to: pressed, width: size.width, height: size.height, scale: 1, threshold: 24)
    let center = try #require(changed, "\(board.rawValue): nada cambió al apretar \(target)")
    let expected: Set<ControlTarget> = [target]
    #expect(layout.controls.targets(at: center) == expected, "\(board.rawValue): \(target) se dibuja en \(center)")
}

/// El dibujo y los toques usan el mismo diseño de KairoKit.
@Test func boardsUseTheTouchLayouts() {
    #expect(JugandoLayout.vertical.controls == GBAControlLayout.vertical)
    #expect(JugandoLayout.horizontal.controls == GBAControlLayout.horizontal)
    #expect(JugandoLayout.vertical.canvasSize == CanvasMapping.portrait)
    #expect(JugandoLayout.horizontal.canvasSize == CanvasMapping.landscape)
}

/// El iPhone acostado usa el tablero horizontal; de pie (o cuadrado), el vertical.
@Test func boardFollowsTheShapeOfTheScreen() {
    #expect(JugandoLayout.forSize(CGSize(width: 393, height: 852)) == .vertical)
    #expect(JugandoLayout.forSize(CGSize(width: 852, height: 393)) == .horizontal)
    #expect(JugandoLayout.forSize(CGSize(width: 500, height: 500)) == .vertical)
}

/// El hoyo redondo de la carcasa con centro en `center`, si hay.
private func roundWell(around center: CGPoint, in layout: JugandoLayout) -> JugandoLayout.Well? {
    layout.wells.first { well in
        well.radius == nil && abs(well.rect.midX - center.x) < 0.5 && abs(well.rect.midY - center.y) < 0.5
    }
}

/// Entre el hoyo de la cruceta y el de B quedan 24 puntos o más, en vertical y en horizontal.
@Test(arguments: DrawnBoard.allCases)
func dpadWellAndBWellLeaveRoom(_ board: DrawnBoard) throws {
    let layout = board.layout
    let dpadWell = try #require(roundWell(around: layout.controls.dpadCenter, in: layout))
    let bWell = try #require(roundWell(around: layout.controls.b.center, in: layout))
    let dx = dpadWell.rect.midX - bWell.rect.midX
    let dy = dpadWell.rect.midY - bWell.rect.midY
    let gap = (dx * dx + dy * dy).squareRoot() - dpadWell.rect.width / 2 - bWell.rect.width / 2
    #expect(gap >= 24, "\(board.rawValue): \(gap) puntos")
}

/// A y B quedan en el medio de su hoyo, que les sobra 10 puntos por lado (9 en horizontal): si el
/// botón cambia de tamaño o de lugar, el hoyo cambia con él.
@Test(arguments: DrawnBoard.allCases)
func faceButtonsSitInTheMiddleOfTheirWells(_ board: DrawnBoard) throws {
    let layout = board.layout
    let margin: CGFloat = board == .vertical ? 10 : 9
    for button in [layout.controls.a, layout.controls.b] {
        let well = try #require(roundWell(around: button.center, in: layout), "\(board.rawValue): \(button.center)")
        #expect(well.rect.width == (button.radius + margin) * 2, "\(board.rawValue): \(well.rect)")
        #expect(well.rect.height == well.rect.width, "\(board.rawValue): \(well.rect)")
    }
}
