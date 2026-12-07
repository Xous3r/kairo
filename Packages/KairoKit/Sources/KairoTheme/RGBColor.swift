import Foundation

/// Un color de pantalla en sRGB, como lo escribe el lienzo (`#RRGGBB`).
public struct RGBColor: Hashable, Sendable {
    public let red: UInt8
    public let green: UInt8
    public let blue: UInt8

    public static let white = RGBColor(red: 255, green: 255, blue: 255)
    public static let black = RGBColor(red: 0, green: 0, blue: 0)

    public init(red: UInt8, green: UInt8, blue: UInt8) {
        self.red = red
        self.green = green
        self.blue = blue
    }

    /// Como `color-mix(in srgb, self weight, other)` del lienzo: cada canal es
    /// `self × weight + other × (1 − weight)`, redondeado. `weight` va de 0 a 1.
    public func mixed(with other: RGBColor, weight: Double) -> RGBColor {
        let weight = min(max(weight, 0), 1)
        func channel(_ mine: UInt8, _ theirs: UInt8) -> UInt8 {
            UInt8((Double(mine) * weight + Double(theirs) * (1 - weight)).rounded())
        }
        return RGBColor(
            red: channel(red, other.red), green: channel(green, other.green), blue: channel(blue, other.blue))
    }

    /// Lee `#RRGGBB` o `RRGGBB`, en mayúsculas o minúsculas. Cualquier otra cosa da `nil`.
    public init?(hex: String) {
        let digits = hex.hasPrefix("#") ? hex.dropFirst() : Substring(hex)
        guard digits.count == 6,
              digits.allSatisfy({ $0.isASCII && $0.isHexDigit }),
              let value = UInt32(digits, radix: 16)
        else { return nil }
        self.init(red: UInt8(value >> 16 & 0xFF), green: UInt8(value >> 8 & 0xFF), blue: UInt8(value & 0xFF))
    }

    /// Luminancia relativa de WCAG 2: 0 es el negro y 1 el blanco.
    public var relativeLuminance: Double {
        func linear(_ channel: UInt8) -> Double {
            let value = Double(channel) / 255
            return value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
    }

    /// Contraste de WCAG 2 entre los dos colores, de 1 a 21. El orden no importa.
    public func contrastRatio(with other: RGBColor) -> Double {
        let (first, second) = (relativeLuminance, other.relativeLuminance)
        return (max(first, second) + 0.05) / (min(first, second) + 0.05)
    }
}
