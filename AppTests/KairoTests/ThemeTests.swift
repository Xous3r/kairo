import KairoTheme
import SwiftUI
import Testing
import UIKit
@testable import Kairo

@Test func ninePostScriptNames() {
    #expect(KairoFont.allPostScriptNames.count == 9)
}

@Test(arguments: KairoFont.allPostScriptNames)
func fontIsRegistered(_ name: String) {
    #expect(UIFont(name: name, size: 12) != nil, "\(name) no está registrada")
}

@Test func colorBridgeIsSRGB() {
    var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
    UIColor(Color(RGBColor(red: 255, green: 46, blue: 99))).getRed(&red, green: &green, blue: &blue, alpha: &alpha)
    #expect(abs(red - 1) < 0.002)
    #expect(abs(green - 46.0 / 255) < 0.002)
    #expect(abs(blue - 99.0 / 255) < 0.002)
    #expect(alpha == 1)
}
