import KairoEmulation
import KairoTheme
import SwiftUI
import Testing

@testable import Kairo

/// Apretar la cruceta hacia arriba pinta ese brazo de color B (`.pad:active` en el lienzo).
@MainActor @Test func pressedPadTurnsColorB() throws {
    let b = SkinCatalog.shared.defaultSkin[.b]
    let idle = try opaquePixels(
        of: b, in: GBAControlsView(pressed: [], onMenu: {}).frame(width: 390, height: 844), width: 390, scale: 1)
    let up = try opaquePixels(
        of: b, in: GBAControlsView(pressed: [.button(.up)], onMenu: {}).frame(width: 390, height: 844),
        width: 390, scale: 1)
    // El brazo mide 52 × 56 y baja 3 al apretarlo; el centro de la cruceta, dibujado encima,
    // tapa sus últimas 7 filas, y el triángulo queda en el color del fondo: unos 2 400 píxeles.
    #expect((2_200...2_600).contains(up - idle), "el brazo de arriba sumó \(up - idle) píxeles B")
}
