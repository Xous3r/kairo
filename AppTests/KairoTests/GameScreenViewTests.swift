import MetalKit
import Testing
import UIKit

@testable import Kairo

/// La imagen del juego no se suaviza al componer la pantalla. El lienzo agranda la vista con una
/// transformación, y con el filtro lineal cada borde de píxel quedaría borroso.
@MainActor @Test func gameScreenIsNotSmoothed() {
    let view = GameScreenView.makeMetalView()
    let magnification = view.layer.magnificationFilter
    let minification = view.layer.minificationFilter
    #expect(magnification == .nearest)
    #expect(minification == .nearest)
}
