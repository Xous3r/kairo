import CoreGraphics
import Foundation
import ImageIO
import KairoEmulation
import Testing

/// Publica un cuadro RGB565 de un solo color, con `pitch` bytes por fila (el relleno, 0xAA).
private func publish565(_ mailbox: FrameMailbox, width: Int, height: Int, pitch: Int, color: UInt16) {
    var bytes = [UInt8](repeating: 0xAA, count: pitch * height)
    for y in 0..<height {
        for x in 0..<width {
            bytes[y * pitch + x * 2] = UInt8(color & 0xFF)
            bytes[y * pitch + x * 2 + 1] = UInt8(color >> 8)
        }
    }
    bytes.withUnsafeBytes {
        mailbox.publish($0.baseAddress!, width: width, height: height, pitch: pitch, format: .rgb565)
    }
}

// Colores en BGRA8, con su tipo escrito: los literales sueltos dentro de #expect hacen
// lento el chequeo de tipos.
private let redBGRA: [UInt8] = [0, 0, 255, 255]
private let greenBGRA: [UInt8] = [0, 255, 0, 255]
private let blueBGRA: [UInt8] = [255, 0, 0, 255]
private let whiteBGRA: [UInt8] = [255, 255, 255, 255]
private let blackBGRA: [UInt8] = [0, 0, 0, 255]

/// Los cuatro bytes (azul, verde, rojo, alfa) del píxel (x, y).
private func bgra(_ frame: FrameSnapshot, x: Int, y: Int) -> [UInt8] {
    let offset = y * frame.bytesPerRow + x * 4
    return Array(frame.pixels[offset..<offset + 4])
}

@Test func nothingBeforeTheFirstFrame() {
    #expect(FrameMailbox().withLatestFrame { _ in true } == nil)
}

@Test func rgb565BecomesBGRA() {
    let mailbox = FrameMailbox()
    // 2×2 con pitch 8: cada fila lleva dos píxeles de relleno.
    let pixels: [UInt16] = [0xF800, 0x07E0, 0xAAAA, 0xAAAA, 0x001F, 0xFFFF, 0xAAAA, 0xAAAA]
    pixels.withUnsafeBytes {
        mailbox.publish($0.baseAddress!, width: 2, height: 2, pitch: 8, format: .rgb565)
    }
    let colors = mailbox.withLatestFrame { frame in
        [bgra(frame, x: 0, y: 0), bgra(frame, x: 1, y: 0), bgra(frame, x: 0, y: 1), bgra(frame, x: 1, y: 1)]
    }
    let expected: [[UInt8]] = [redBGRA, greenBGRA, blueBGRA, whiteBGRA]
    #expect(colors == expected)
}

@Test func xrgb8888KeepsItsColors() {
    let mailbox = FrameMailbox()
    let pixel: [UInt32] = [0x00FF_0000]
    pixel.withUnsafeBytes {
        mailbox.publish($0.baseAddress!, width: 1, height: 1, pitch: 4, format: .xrgb8888)
    }
    let color = mailbox.withLatestFrame { bgra($0, x: 0, y: 0) } ?? []
    #expect(color.prefix(3) == redBGRA.prefix(3), "llegó \(color)")
}

@Test func honorsPitch() {
    let mailbox = FrameMailbox()
    // 240×160 como lo manda mGBA: 512 bytes por fila. El último píxel visible, azul.
    var bytes = [UInt8](repeating: 0, count: 512 * 160)
    bytes[159 * 512 + 239 * 2] = 0x1F
    bytes.withUnsafeBytes {
        mailbox.publish($0.baseAddress!, width: 240, height: 160, pitch: 512, format: .rgb565)
    }
    let checked = mailbox.withLatestFrame { frame in
        #expect(frame.width == 240 && frame.height == 160 && frame.bytesPerRow == 960)
        #expect(bgra(frame, x: 239, y: 159) == blueBGRA)
        #expect(bgra(frame, x: 238, y: 159) == blackBGRA)
        return true
    }
    #expect(checked == true)
}

@Test func readerGetsTheNewest() {
    let mailbox = FrameMailbox()
    for color: UInt16 in [0xF800, 0x07E0, 0x001F] {
        publish565(mailbox, width: 2, height: 2, pitch: 4, color: color)
    }
    #expect(mailbox.withLatestFrame { $0.sequence } == 3)
    #expect(mailbox.withLatestFrame { $0.sequence } == 3, "leer otra vez no cambia el cuadro")
    #expect(mailbox.withLatestFrame { bgra($0, x: 1, y: 1) } == blueBGRA)
}

@Test func writerNeverTouchesTheFrameBeingRead() {
    let mailbox = FrameMailbox()
    publish565(mailbox, width: 2, height: 2, pitch: 4, color: 0xF800)
    let untouched = mailbox.withLatestFrame { frame in
        let before = Array(frame.pixels)
        publish565(mailbox, width: 2, height: 2, pitch: 4, color: 0x001F)
        publish565(mailbox, width: 2, height: 2, pitch: 4, color: 0x001F)
        return Array(frame.pixels) == before
    }
    #expect(untouched == true)
    #expect(mailbox.withLatestFrame { bgra($0, x: 0, y: 0) } == blueBGRA)
}

@Test func sizeChange() {
    let mailbox = FrameMailbox()
    publish565(mailbox, width: 240, height: 160, pitch: 480, color: 0)
    publish565(mailbox, width: 256, height: 224, pitch: 512, color: 0)
    let size = mailbox.withLatestFrame { [$0.width, $0.height, $0.bytesPerRow] }
    let expected: [Int] = [256, 224, 1024]
    #expect(size == expected)
}

@Test func pngOfTheLatestFrame() throws {
    let mailbox = FrameMailbox()
    publish565(mailbox, width: 240, height: 160, pitch: 480, color: 0xF800)
    let png = try #require(mailbox.latestFramePNG(), "no armó el PNG")
    let source = try #require(CGImageSourceCreateWithData(png as CFData, nil))
    let image = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
    #expect(image.width == 240 && image.height == 160)

    // El centro de la imagen, dibujado en un contexto de un solo píxel.
    var rgba = [UInt8](repeating: 0, count: 4)
    let space = try #require(CGColorSpace(name: CGColorSpace.sRGB))
    let drawn = rgba.withUnsafeMutableBytes { buffer -> Bool in
        guard let context = CGContext(
            data: buffer.baseAddress, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: space,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return false }
        context.draw(image, in: CGRect(x: -120, y: -80, width: 240, height: 160))
        return true
    }
    #expect(drawn)
    #expect(rgba[0] > 250 && rgba[1] < 5 && rgba[2] < 5 && rgba[3] == 255, "el centro es \(rgba)")
}

@Test func noPNGBeforeTheFirstFrame() {
    #expect(FrameMailbox().latestFramePNG() == nil)
}
