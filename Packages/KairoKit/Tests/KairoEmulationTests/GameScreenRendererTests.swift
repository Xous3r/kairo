import Metal
import Testing

@testable import KairoEmulation

private let red: [UInt8] = [0, 0, 255, 255]
private let black: [UInt8] = [0, 0, 0, 255]

/// La pantalla del lienzo en el iPhone 15: 1034 × 689 píxeles.
private let screenWidth = 1034
private let screenHeight = 689

/// Dibuja el último cuadro del buzón en una textura del tamaño de la pantalla del lienzo y
/// devuelve una función que lee un píxel (azul, verde, rojo, alfa).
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

@MainActor
@Test func drawsTheFrameWithExactPixels() throws {
    let mailbox = FrameMailbox()
    let frame = [UInt16](repeating: 0xF800, count: 240 * 160)
    frame.withUnsafeBytes {
        mailbox.publish($0.baseAddress!, width: 240, height: 160, pitch: 480, format: .rgb565)
    }
    let pixel = try render(mailbox)
    // "Píxeles exactos" pone el cuadro en (37, 24) con 960 × 640.
    #expect(pixel(517, 344) == red)
    #expect(pixel(37, 24) == red)
    #expect(pixel(996, 663) == red)
    #expect(pixel(36, 24) == black)
    #expect(pixel(997, 663) == black)
    #expect(pixel(517, 10) == black)
}

@MainActor
@Test func blackBeforeTheFirstFrame() throws {
    let pixel = try render(FrameMailbox())
    #expect(pixel(517, 344) == black)
}
