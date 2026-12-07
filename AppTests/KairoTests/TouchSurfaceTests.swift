import KairoEmulation
import Testing
import UIKit

@testable import Kairo

/// Al girar el iPhone cambia el diseño: los dedos que estaban apretando algo se sueltan, así
/// no queda un botón apretado en el lugar del otro diseño.
@MainActor @Test func rotatingReleasesEveryFinger() {
    let view = TouchSurfaceView(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
    var latest: TouchTracker?
    view.onChange = { tracker, _ in latest = tracker }
    // En una vista de 390 × 844 un punto de la vista es un punto del lienzo vertical.
    view.fingerBegan(1, at: CGPoint(x: 318, y: 574))
    let onlyA: Set<ControlTarget> = [.button(.a)]
    #expect(latest?.pressed == onlyA)

    view.layout = .horizontal
    #expect(latest?.pressed.isEmpty == true, "al girar se suelta todo")
    #expect(latest?.layout == .horizontal)
    #expect(latest?.mask == 0)
}

/// Poner el mismo diseño otra vez no suelta nada.
@MainActor @Test func sameLayoutKeepsTheFingers() {
    let view = TouchSurfaceView(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
    var latest: TouchTracker?
    view.onChange = { tracker, _ in latest = tracker }
    view.fingerBegan(1, at: CGPoint(x: 318, y: 574))
    view.layout = .vertical
    #expect(latest?.mask == JoypadButton.a.bit)
}

/// En horizontal, los puntos de la vista se pasan al lienzo de 844 × 390.
@MainActor @Test func landscapeFingersUseTheLandscapeCanvas() {
    let view = TouchSurfaceView(frame: CGRect(x: 0, y: 0, width: 844, height: 390))
    view.layout = .horizontal
    var latest: TouchTracker?
    view.onChange = { tracker, _ in latest = tracker }
    view.fingerBegan(1, at: CGPoint(x: 750, y: 150))
    #expect(latest?.mask == JoypadButton.a.bit)
    view.fingerEnded(1, at: CGPoint(x: 750, y: 150))
    #expect(latest?.mask == 0)
}
