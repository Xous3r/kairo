import KairoTheme
import SwiftUI
import Testing
import UIKit

/// Dibuja la vista con la skin por defecto (Kairo Arcade) y cuenta sus píxeles opacos de ese
/// color, con 3 de margen por canal.
@MainActor
func opaquePixels(of color: RGBColor, in view: some View, width: CGFloat, scale: CGFloat) throws -> Int {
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
