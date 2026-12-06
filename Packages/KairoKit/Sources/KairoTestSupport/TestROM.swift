import Foundation

/// Una ROM de GBA mínima que arman las pruebas: pinta toda la pantalla de un color, y de otro
/// mientras A está apretado (o desde que se aprieta, con traba). Es código propio: no lleva el
/// logo de Nintendo ni nada de un juego.
public enum TestROM {
    /// Colores de la GBA, en BGR555.
    public static let red: UInt16 = 0x001F
    public static let green: UInt16 = 0x03E0
    public static let blue: UInt16 = 0x7C00

    /// 512 bytes que pintan la pantalla de `released`, o de `pressed` mientras A está apretado.
    /// Con `latching`, el color queda en `pressed` desde la primera vez que se aprieta A: lo
    /// guarda el registro r5, así un estado guardado sabe en qué color iba.
    public static func gba(released: UInt16 = red, pressed: UInt16 = green, latching: Bool = false) -> Data {
        var rom = [UInt8](repeating: 0, count: 512)
        func put(_ word: UInt32, at offset: Int) {
            for byte in 0..<4 {
                rom[offset + byte] = UInt8(truncatingIfNeeded: word >> (8 * UInt32(byte)))
            }
        }

        // b 0xC0: el byte 3 queda en 0xEA, como pide mGBA. De 0x04 a 0x9F, ceros: sin logo.
        put(0xEA00_002E, at: 0x00)
        for (index, byte) in "KAIRO PRUEBA".utf8.enumerated() {
            rom[0xA0 + index] = byte
        }
        rom[0xB2] = 0x96
        let sum = rom[0xA0...0xBC].reduce(0) { $0 + Int($1) }
        rom[0xBD] = UInt8(truncatingIfNeeded: -sum - 0x19)

        let program: [UInt32]
        if latching {
            program = [
                // DISPCNT = modo 3 con BG2.
                0xE3A0_0301, 0xE59F_1030, 0xE1C0_10B0,
                // r5 empieza con el color suelto (0x104).
                0xE59F_5030,
                // Lee KEYINPUT (0x04000130): A apretado deja el bit 0 en 0.
                0xE3A0_3301, 0xE283_3E13, 0xE1D3_40B0, 0xE314_0001,
                // Si A está apretado, r5 pasa al color de 0x100 y ahí se queda.
                0x059F_5018,
                // Llena la VRAM con r5 y vuelve a leer A (0x0D0).
                0xE3A0_0406, 0xE3A0_2C4B, 0xE480_5004, 0xE252_2001, 0x1AFF_FFFC, 0xEAFF_FFF4,
                // El valor de DISPCNT.
                0x0000_0403,
            ]
        } else {
            program = [
                // DISPCNT = modo 3 con BG2.
                0xE3A0_0301, 0xE59F_1030, 0xE1C0_10B0,
                // Lee KEYINPUT (0x04000130): A apretado deja el bit 0 en 0.
                0xE3A0_3301, 0xE283_3E13, 0xE1D3_40B0, 0xE314_0001,
                // El color de 0x100 si A está apretado; si no, el de 0x104.
                0x059F_101C, 0x159F_101C,
                // Llena la VRAM (19 200 palabras) y vuelve a leer A.
                0xE3A0_0406, 0xE3A0_2C4B, 0xE480_1004, 0xE252_2001, 0x1AFF_FFFC, 0xEAFF_FFF3,
                // El valor de DISPCNT.
                0x0000_0403,
            ]
        }
        for (index, word) in program.enumerated() {
            put(word, at: 0xC0 + 4 * index)
        }
        put(UInt32(pressed) | UInt32(pressed) << 16, at: 0x100)
        put(UInt32(released) | UInt32(released) << 16, at: 0x104)
        return Data(rom)
    }
}
