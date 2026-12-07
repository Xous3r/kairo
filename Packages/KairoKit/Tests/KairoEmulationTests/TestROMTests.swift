import Foundation
import KairoTestSupport
import Testing

/// Una palabra de 32 bits en little-endian, como la lee el procesador de la GBA.
private func word(_ rom: [UInt8], at offset: Int) -> UInt32 {
    (0..<4).reduce(UInt32(0)) { $0 | UInt32(rom[offset + $1]) << (8 * UInt32($1)) }
}

@Test func headerWithoutTheLogo() {
    let rom = [UInt8](TestROM.gba())
    #expect(rom.count == 512)
    #expect(rom[3] == 0xEA && rom[0xB2] == 0x96)
    #expect(rom[0x04..<0xA0].allSatisfy { $0 == 0 }, "la ROM de prueba no lleva el logo de Nintendo")
    // El complemento de 0xBD deja la suma del encabezado en cero, como la revisa la GBA.
    let headerSum: Int = rom[0xA0...0xBD].reduce(0) { $0 + Int($1) }
    #expect((headerSum + 0x19) & 0xFF == 0)
    #expect(word(rom, at: 0x100) == 0x03E0_03E0 && word(rom, at: 0x104) == 0x001F_001F)
}

@Test func colorsAreParameters() {
    let rom = [UInt8](TestROM.gba(released: TestROM.blue, pressed: TestROM.red))
    #expect(word(rom, at: 0x100) == 0x001F_001F && word(rom, at: 0x104) == 0x7C00_7C00)
}

/// Con traba, el color va en r5: empieza suelto y A lo cambia por el apretado, que se queda.
@Test func latchingKeepsThePressedColor() {
    let rom = [UInt8](TestROM.gba(latching: true))
    #expect(word(rom, at: 0x0CC) == 0xE59F_5030)
    #expect(word(rom, at: 0x0E0) == 0x059F_5018)
    #expect(word(rom, at: 0x0FC) == 0x0000_0403, "DISPCNT sigue en su lugar")
    #expect(word(rom, at: 0x100) == 0x03E0_03E0 && word(rom, at: 0x104) == 0x001F_001F)
}
