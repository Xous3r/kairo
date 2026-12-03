import LibretroC

/// El búfer circular de audio de `kairo_audio_ring`: cuadros estéreo de 16 bits intercalados,
/// un solo hilo que escribe y un solo hilo que lee, sin esperas ni memoria nueva al usarlo.
public final class AudioRingBuffer: @unchecked Sendable {
    private let ring: OpaquePointer

    /// La capacidad se redondea a la potencia de 2 que sigue.
    public init(capacity: Int) {
        guard let ring = kairo_audio_ring_create(max(capacity, 1)) else {
            fatalError("No hay memoria para el búfer de audio")
        }
        self.ring = ring
    }

    deinit {
        kairo_audio_ring_destroy(ring)
    }

    /// Cuántos cuadros caben.
    public var capacity: Int { kairo_audio_ring_capacity(ring) }

    /// Cuántos cuadros hay para leer.
    public var available: Int { kairo_audio_ring_available(ring) }

    /// Solo quien escribe: copia lo que cabe de `count` cuadros y devuelve cuántos copió.
    @discardableResult
    public func write(_ frames: UnsafePointer<Int16>, count: Int) -> Int {
        kairo_audio_ring_write(ring, frames, count)
    }

    /// Solo quien lee: copia hasta `count` cuadros en `out` y devuelve cuántos copió.
    public func read(into out: UnsafeMutablePointer<Int16>, count: Int) -> Int {
        kairo_audio_ring_read(ring, out, count)
    }

    /// Solo quien lee: descarta todo lo que hay.
    public func discardAll() {
        kairo_audio_ring_discard(ring)
    }
}
