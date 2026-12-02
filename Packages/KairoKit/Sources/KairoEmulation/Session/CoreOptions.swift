import Foundation
import LibretroC

/// Las opciones de un núcleo (`SET_VARIABLES` y `GET_VARIABLE`), con los valores de Kairo.
///
/// Cada valor se entrega como un texto de C que no cambia de lugar hasta el siguiente
/// `define`: un núcleo puede guardar el puntero mientras tanto.
final class CoreOptions {
    private let overrides: [String: String]
    private var values: [String: UnsafeMutablePointer<CChar>] = [:]

    /// `overrides`: los valores que elige Kairo, por clave (`CoreID.kairoDefaultOptions`).
    init(overrides: [String: String]) {
        self.overrides = overrides
    }

    deinit {
        freeValues()
    }

    /// Lee una lista de libretro terminada en `{NULL, NULL}`. Cada valor viene como
    /// "Descripción; primero|segundo|…", y el primero es el que trae el núcleo. Si Kairo
    /// tiene un valor para la clave y está en la lista, queda ese.
    func define(_ variables: UnsafePointer<retro_variable>) {
        freeValues()
        var variable = variables
        while let key = variable.pointee.key {
            let name = String(cString: key)
            let choices = variable.pointee.value.map { Self.choices(String(cString: $0)) } ?? []
            let chosen = overrides[name].flatMap { choices.contains($0) ? $0 : nil } ?? choices.first
            if let chosen, let copy = strdup(chosen) {
                if let old = values.updateValue(copy, forKey: name) {
                    free(old)
                }
            }
            variable += 1
        }
    }

    /// El valor actual de `key`, o `nil` si el núcleo no la definió.
    func value(for key: String) -> UnsafePointer<CChar>? {
        values[key].map { UnsafePointer($0) }
    }

    /// "Descripción; uno|dos" da ["uno", "dos"]. Sin "; " no hay valores.
    private static func choices(_ text: String) -> [String] {
        guard let separator = text.range(of: "; ") else { return [] }
        return text[separator.upperBound...].split(separator: "|").map(String.init)
    }

    private func freeValues() {
        for pointer in values.values {
            free(pointer)
        }
        values.removeAll()
    }
}
