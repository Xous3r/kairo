import Metal
import Testing

@testable import KairoEmulation

private let red: [UInt8] = [0, 0, 255, 255]
private let blue: [UInt8] = [255, 0, 0, 255]
private let black: [UInt8] = [0, 0, 0, 255]

/// La pantalla nueva en el iPhone 15: 378 × 252 puntos del lienzo, 1143 × 762 píxeles.
private let screenWidth = 1143
private let screenHeight = 762

private func publish(_ frame: [UInt16], to mailbox: FrameMailbox) {
    frame.withUnsafeBytes {
        mailbox.publish($0.baseAddress!, width: 240, height: 160, pitch: 480, format: .rgb565)
    }
}

/// Cada canal a 3 o menos del esperado.
private func isClose(_ pixel: [UInt8], to expected: [UInt8]) -> Bool {
    zip(pixel, expected).allSatisfy { abs(Int($0) - Int($1)) <= 3 }
}

/// Dibuja el último cuadro del buzón en una textura del tamaño de la pantalla y devuelve una
/// función que lee un píxel (azul, verde, rojo, alfa).
@MainActor
private func render(_ mailbox: FrameMailbox) throws -> (Int, Int) -> [UInt8] {
    let device = try #require(MTLCreateSystemDefaultDevice(), "esta Mac no tiene Metal")
    let renderer = try #require(GameScreenRenderer(device: device, mailbox: mailbox), "el shader no compiló")
    let descriptor = MTLTextureDescriptor.texture2DDescriptor(
        pixelFormat: .bgra8Unorm, width: screenWidth, height: screenHeight, mipmapped: false)
    // Managed y no shared: así sirve con cualquier GPU de Mac, también la de una máquina virtual.
    descriptor.storageMode = .managed
    descriptor.usage = [.renderTarget, .shaderRead]
    let target = try #require(device.makeTexture(descriptor: descriptor))
    let queue = try #require(device.makeCommandQueue())
    let commandBuffer = try #require(queue.makeCommandBuffer())
    renderer.encode(into: target, commandBuffer: commandBuffer)
    let blit = try #require(commandBuffer.makeBlitCommandEncoder())
    blit.synchronize(resource: target)
    blit.endEncoding()
    commandBuffer.commit()
    commandBuffer.waitUntilCompleted()

    var bytes = [UInt8](repeating: 0, count: screenWidth * screenHeight * 4)
    target.getBytes(
        &bytes, bytesPerRow: screenWidth * 4, from: MTLRegionMake2D(0, 0, screenWidth, screenHeight), mipmapLevel: 0)
    return { x, y in
        let offset = (y * screenWidth + x) * 4
        return Array(bytes[offset..<offset + 4])
    }
}

/// La GBA es 3:2 como la pantalla: la imagen la llena de borde a borde.
@MainActor
@Test func fillsTheScreen() throws {
    let mailbox = FrameMailbox()
    publish([UInt16](repeating: 0xF800, count: 240 * 160), to: mailbox)
    let pixel = try render(mailbox)
    let spots = [(0, 0), (screenWidth - 1, 0), (0, screenHeight - 1), (screenWidth - 1, screenHeight - 1), (571, 381)]
    for (x, y) in spots {
        #expect(pixel(x, y) == red, "(\(x), \(y)): \(pixel(x, y))")
    }
}

/// Cada píxel del juego mide 4,76 píxeles de pantalla; "bilineal nítido" deja su centro del color
/// puro, sin mezclarlo con el vecino.
@MainActor
@Test func scaledPixelsStaySharp() throws {
    let mailbox = FrameMailbox()
    let frame = (0..<240 * 160).map { index -> UInt16 in index % 240 % 2 == 0 ? 0xF800 : 0x001F }
    publish(frame, to: mailbox)
    let pixel = try render(mailbox)
    let columnWidth = Double(screenWidth) / 240
    let blurred = (0..<240).filter { column in
        let x = Int((Double(column) + 0.5) * columnWidth)
        return !isClose(pixel(x, 381), to: column % 2 == 0 ? red : blue)
    }
    #expect(blurred.isEmpty, "columnas mezcladas o vacías: \(blurred.prefix(12))")
}

@MainActor
@Test func blackBeforeTheFirstFrame() throws {
    let pixel = try render(FrameMailbox())
    #expect(pixel(571, 381) == black)
}
