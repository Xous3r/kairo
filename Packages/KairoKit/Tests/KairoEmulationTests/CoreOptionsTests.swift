import Foundation
import LibretroC
import Testing

@testable import KairoEmulation

/// Arma una lista de variables de libretro terminada en {NULL, NULL}, con textos de C, como
/// la manda un núcleo en `SET_VARIABLES`.
private func withVariables<R>(_ pairs: [(String, String)], _ body: (UnsafePointer<retro_variable>) -> R) -> R {
    var strings: [UnsafeMutablePointer<CChar>] = []
    defer { for pointer in strings { free(pointer) } }
    var variables: [retro_variable] = []
    for (key, value) in pairs {
        let keyCopy = strdup(key)!
        let valueCopy = strdup(value)!
        strings.append(keyCopy)
        strings.append(valueCopy)
        variables.append(retro_variable(key: keyCopy, value: valueCopy))
    }
    variables.append(retro_variable(key: nil, value: nil))
    return variables.withUnsafeBufferPointer { body($0.baseAddress!) }
}

private func text(_ pointer: UnsafePointer<CChar>?) -> String? {
    pointer.map { String(cString: $0) }
}

private let mgbaLike: [(String, String)] = [
    ("mgba_use_bios", "Use BIOS file if found; ON|OFF"),
    ("mgba_frameskip", "Frameskip; disabled|auto"),
]

@Test func classicVariablesWithKairoDefaults() {
    let options = CoreOptions(overrides: ["mgba_use_bios": "OFF"])
    withVariables(mgbaLike) { options.define($0) }
    #expect(text(options.value(for: "mgba_use_bios")) == "OFF")
    #expect(text(options.value(for: "mgba_frameskip")) == "disabled")
}

@Test func invalidOverrideFallsBackToTheDefault() {
    let options = CoreOptions(overrides: ["mgba_use_bios": "MAYBE"])
    withVariables(mgbaLike) { options.define($0) }
    #expect(text(options.value(for: "mgba_use_bios")) == "ON")
}

@Test func unknownKeyHasNoValue() {
    let options = CoreOptions(overrides: [:])
    withVariables(mgbaLike) { options.define($0) }
    #expect(options.value(for: "nope") == nil)
}
