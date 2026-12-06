import Accelerate
import CoreGraphics
import Foundation
import ImageIO
import os

/// Un cuadro listo para dibujar, en BGRA8: azul, verde, rojo y alfa, un byte cada uno. Vale
/// solo dentro del cierre que lo recibe.
public struct FrameSnapshot {
    public let width: Int
    public let height: Int
    public let bytesPerRow: Int
    /// Cuenta los cuadros publicados: el primero es 1.
    public let sequence: UInt64
    public let pixels: UnsafeRawBufferPointer
}

/// Pasa los cuadros del hilo de emulación a la pantalla con tres búferes: el que se escribe,
/// el último completo y el que se está leyendo. El candado cubre solo el cambio de índices,
/// así que quien escribe nunca toca el cuadro que se está leyendo.
///
/// Un solo hilo publica y un solo hilo lee.
public final class FrameMailbox: @unchecked Sendable {
    private final class Buffer {
        private(set) var storage: UnsafeMutableRawPointer?
        private var capacity = 0
        var width = 0
        var height = 0
        var bytesPerRow = 0
        var sequence: UInt64 = 0

        /// Crece si hace falta; nunca se achica, así no pide memoria en cada cuadro.
        func reserve(_ byteCount: Int) -> UnsafeMutableRawPointer {
            if byteCount > capacity || storage == nil {
                storage?.deallocate()
                storage = UnsafeMutableRawPointer.allocate(byteCount: max(byteCount, 1), alignment: 64)
                capacity = byteCount
            }
            return storage!
        }

        deinit {
            storage?.deallocate()
        }
    }

    private struct Slots {
        /// El último cuadro completo.
        var latest: Int?
        /// El que se está leyendo.
        var reading: Int?
    }

    private let buffers = [Buffer(), Buffer(), Buffer()]
    private let slots = OSAllocatedUnfairLock(initialState: Slots())
    /// Solo lo toca quien publica.
    private var published: UInt64 = 0

    public init() {}

    /// Hilo de emulación: copia el cuadro del núcleo, en BGRA8, a un búfer libre y lo deja
    /// como el último.
    public func publish(_ pixels: UnsafeRawPointer, width: Int, height: Int, pitch: Int, format: PixelFormat) {
        guard width > 0, height > 0 else { return }
        let target = slots.withLock { slots in
            (0..<3).first { $0 != slots.latest && $0 != slots.reading }!
        }
        let buffer = buffers[target]
        let bytesPerRow = width * 4
        let destination = buffer.reserve(bytesPerRow * height)
        switch format {
        case .rgb565:
            var source = vImage_Buffer(
                data: UnsafeMutableRawPointer(mutating: pixels), height: vImagePixelCount(height),
                width: vImagePixelCount(width), rowBytes: pitch)
            var converted = vImage_Buffer(
                data: destination, height: vImagePixelCount(height), width: vImagePixelCount(width),
                rowBytes: bytesPerRow)
            vImageConvert_RGB565toBGRA8888(255, &source, &converted, vImage_Flags(kvImageNoFlags))
        case .xrgb8888:
            // XRGB8888 en memoria ya es azul, verde, rojo y un byte sin usar: el shader ignora el alfa.
            for row in 0..<height {
                (destination + row * bytesPerRow).copyMemory(from: pixels + row * pitch, byteCount: bytesPerRow)
            }
        }
        published += 1
        buffer.width = width
        buffer.height = height
        buffer.bytesPerRow = bytesPerRow
        buffer.sequence = published
        slots.withLock { $0.latest = target }
    }

    /// Hilo de la pantalla: el cuadro completo más nuevo, o `nil` si todavía no hay ninguno.
    @discardableResult
    public func withLatestFrame<R>(_ body: (FrameSnapshot) throws -> R) rethrows -> R? {
        let index = slots.withLock { slots -> Int? in
            slots.reading = slots.latest
            return slots.latest
        }
        guard let index else { return nil }
        defer { slots.withLock { $0.reading = nil } }
        let buffer = buffers[index]
        let snapshot = FrameSnapshot(
            width: buffer.width, height: buffer.height, bytesPerRow: buffer.bytesPerRow,
            sequence: buffer.sequence,
            pixels: UnsafeRawBufferPointer(start: buffer.storage, count: buffer.bytesPerRow * buffer.height))
        return try body(snapshot)
    }

    /// El último cuadro como PNG, del tamaño del juego, o `nil` si todavía no hay ninguno. Es un
    /// lector más: se llama desde el hilo que dibuja la pantalla (el principal).
    public func latestFramePNG() -> Data? {
        let png = withLatestFrame { frame -> Data? in
            guard let space = CGColorSpace(name: CGColorSpace.sRGB),
                  let provider = CGDataProvider(data: Data(frame.pixels) as CFData)
            else { return nil }
            // BGRA8 en memoria: un entero de 32 bits en little endian, con el alfa adelante sin usar.
            let info = CGBitmapInfo(
                rawValue: CGImageAlphaInfo.noneSkipFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)
            guard let image = CGImage(
                width: frame.width, height: frame.height, bitsPerComponent: 8, bitsPerPixel: 32,
                bytesPerRow: frame.bytesPerRow, space: space, bitmapInfo: info, provider: provider,
                decode: nil, shouldInterpolate: false, intent: .defaultIntent)
            else { return nil }
            let output = NSMutableData()
            guard let destination = CGImageDestinationCreateWithData(output as CFMutableData, "public.png" as CFString, 1, nil)
            else { return nil }
            CGImageDestinationAddImage(destination, image, nil)
            guard CGImageDestinationFinalize(destination) else { return nil }
            return output as Data
        }
        return png ?? nil
    }
}
