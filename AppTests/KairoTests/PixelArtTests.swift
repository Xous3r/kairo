import KairoTheme
import SwiftUI
import Testing
import UIKit
@testable import Kairo

/// Los títulos de grupo de Ajustes empiezan con un cuadrito de 6 × 6 en color B
/// (`.gl::before` en Ajustes.dc.html). El texto va en color M, así que el B es solo el cuadrito.
@MainActor @Test func groupLabelStartsWithASquareInColorB() throws {
    let b = SkinCatalog.shared.defaultSkin[.b]
    let square = try opaquePixels(of: b, in: GroupLabel("ACERCA DE KAIRO"), width: 360, scale: 2)
    // 6 × 6 pt a escala 2 son 144 píxeles; el margen cubre una fila suavizada en cada borde.
    #expect((100...160).contains(square), "hay \(square) píxeles de color B")
}

/// La tarjeta vacía lleva la mascota pixel del lienzo (`svg.bob` en Coleccion.dc.html): 16 × 18
/// cuadritos de 3 pt, con el cuerpo en #ECE6F7 en todas las skins.
@MainActor @Test func emptyCardShowsThePixelMascot() throws {
    let card = EmptyStateCard(
        title: "Tu colección está vacía",
        message: "Aquí vas a ver todos tus juegos, con estantes y filtros."
    )
    let mascotBody = RGBColor(red: 0xEC, green: 0xE6, blue: 0xF7)
    let body = try opaquePixels(of: mascotBody, in: card, width: 390, scale: 1)
    // Del cuerpo se ven 103 cuadritos (la pantalla tapa 36): 927 píxeles a escala 1.
    #expect((850...1000).contains(body), "hay \(body) píxeles del cuerpo de la mascota")
}
