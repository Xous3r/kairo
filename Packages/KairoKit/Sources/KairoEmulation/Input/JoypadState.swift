import os

/// Los botones apretados en este momento, como máscara de `JoypadButton.bit`. La interfaz
/// escribe y el hilo de emulación lee.
public final class JoypadState: Sendable {
    private let state = OSAllocatedUnfairLock(initialState: UInt16(0))

    public init() {}

    public var mask: UInt16 {
        state.withLock { $0 }
    }

    public func set(mask: UInt16) {
        state.withLock { $0 = mask }
    }
}
