import LibretroC

/// Responde `retro_input_state_t` con la máscara de botones de `JoypadState`.
enum LibretroInput {
    /// `RETRO_DEVICE_MASK`, una macro compuesta que Swift no importa: el tipo de control está
    /// en el byte bajo, y los bits altos traen la subclase (`RETRO_DEVICE_SUBCLASS`).
    private static let deviceTypeMask: UInt32 = 0xFF

    /// Un solo control, en el puerto 0.
    static func state(mask: UInt16, port: UInt32, device: UInt32, index: UInt32, id: UInt32) -> Int16 {
        guard port == 0, device & deviceTypeMask == UInt32(RETRO_DEVICE_JOYPAD) else { return 0 }
        if id == UInt32(RETRO_DEVICE_ID_JOYPAD_MASK) {
            return Int16(bitPattern: mask)
        }
        guard id < 16 else { return 0 }
        return Int16((mask >> UInt16(id)) & 1)
    }
}
