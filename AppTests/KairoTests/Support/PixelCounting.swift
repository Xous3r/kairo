import KairoTheme
import SwiftUI
import Testing
import UIKit

/// Dibuja la vista con la skin por defecto (Kairo Arcade) y cuenta sus píxeles opacos de ese
/// color, con 3 de margen por canal.
@MainActor
func opaquePixels(of color: RGBColor, in view: some View, width: CGFloat, scale: CGFloat) throws -> Int {
    let image = try pixels(of: view, width: width, scale: scale)
    var count = 0
    for offset in stride(from: 0, to: image.bytes.count, by: 4) where isOpaque(image.bytes, at: offset, color) {
        count += 1
    }
    return count
}

/// El centro, en puntos de la vista, de los píxeles que cambian más de `threshold` en algún
/// canal (rojo, verde, azul o alfa) al pasar de `before` a `after`. `nil` si ninguno cambia.
@MainActor
func centerOfChangedPixels(
    from before: some View, to after: some View, width: CGFloat, height: CGFloat, scale: CGFloat, threshold: Int
) throws -> CGPoint? {
    let old = try pixels(of: before, width: width, height: height, scale: scale)
    let new = try pixels(of: after, width: width, height: height, scale: scale)
    try #require(old.columns == new.columns && old.rows == new.rows, "las dos vistas no miden lo mismo")
    var (sumX, sumY, count) = (0, 0, 0)
    for row in 0..<new.rows {
        for column in 0..<new.columns {
            let offset = (row * new.columns + column) * 4
            let changed = (0..<4).contains { abs(Int(new.bytes[offset + $0]) - Int(old.bytes[offset + $0])) > threshold }
            if changed {
                sumX += column
                sumY += row
                count += 1
            }
        }
    }
    guard count > 0 else { return nil }
    // El centro de cada píxel está medio píxel más allá de su esquina.
    let x = (Double(sumX) / Double(count) + 0.5) / scale
    let y = (Double(sumY) / Double(count) + 0.5) / scale
    return CGPoint(x: x, y: y)
}

/// Los píxeles de la vista dibujada, en RGBA de 8 bits (sRGB, alfa premultiplicado), con la
/// fila de arriba primero. Sin `height`, la vista mide su alto ideal.
@MainActor
private func pixels(of view: some View, width: CGFloat, height: CGFloat? = nil, scale: CGFloat) throws
    -> (bytes: [UInt8], columns: Int, rows: Int)
{
    let renderer = ImageRenderer(content: view.frame(width: width, height: height))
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
    return (bytes, columns, rows)
}

/// Si el píxel que empieza en `offset` es opaco y de ese color, con 3 de margen por canal.
private func isOpaque(_ bytes: [UInt8], at offset: Int, _ color: RGBColor) -> Bool {
    bytes[offset + 3] == 255
        && abs(Int(bytes[offset]) - Int(color.red)) <= 3
        && abs(Int(bytes[offset + 1]) - Int(color.green)) <= 3
        && abs(Int(bytes[offset + 2]) - Int(color.blue)) <= 3
}
