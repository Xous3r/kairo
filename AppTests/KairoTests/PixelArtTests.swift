import KairoTheme
import SwiftUI
import Testing
import UIKit
@testable import Kairo

/// Dibuja la vista con la skin por defecto (Kairo Arcade) y cuenta sus píxeles opacos de ese
/// color, con 3 de margen por canal.
@MainActor
private func opaquePixels(of color: RGBColor, in view: some View, width: CGFloat, scale: CGFloat) throws -> Int {
    let renderer = ImageRenderer(content: view.frame(width: width))
    renderer.scale = scale
    let image = try #require(renderer.cgImage, "la vista no se dibujó")
    let space = try #require(CGColorSpace(name: CGColorSpace.sRGB))
    let (columns, rows) = (image.width, image.height)
    var bytes = [UInt8](repeating: 0, count: columns * rows * 4)
    let drawn = bytes.withUnsafeMutableBytes { buffer in
        guard let context = CGContext(
            data: buffer.baseAddress, width: columns, height: rows, bitsPerComponent: 8,
            bytesPerRow: columns * 4, space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return false }
        context.draw(image, in: CGRect(x: 0, y: 0, width: columns, height: rows))
        return true
    }
    try #require(drawn, "no se pudo leer la imagen")
    var count = 0
    for pixel in stride(from: 0, to: bytes.count, by: 4) where bytes[pixel + 3] == 255 {
        if abs(Int(bytes[pixel]) - Int(color.red)) <= 3,
           abs(Int(bytes[pixel + 1]) - Int(color.green)) <= 3,
           abs(Int(bytes[pixel + 2]) - Int(color.blue)) <= 3 {
            count += 1
        }
    }
    return count
}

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
