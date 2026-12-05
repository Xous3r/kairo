/// Los botones del control de libretro, con sus números (`RETRO_DEVICE_ID_JOYPAD_*`).
public enum JoypadButton: Int, CaseIterable, Sendable {
    case b = 0, y, select, start, up, down, left, right, a, x, l, r

    /// El bit del botón en la máscara de botones (`RETRO_DEVICE_ID_JOYPAD_MASK`).
    public var bit: UInt16 { UInt16(1) << rawValue }
}
