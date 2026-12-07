import Foundation

/// Cuánto esperan las pruebas de interfaz a que algo aparezca, cambie o se vaya.
///
/// Las Mac de GitHub a veces se traban un rato: el 7 de diciembre, en dos corridas seguidas, una
/// sola búsqueda de un botón tardó hasta 19 s, y dos pruebas distintas fallaron esperando 5 s
/// algo que sí iba a pasar. Ninguna espera mide la rapidez de la app: si algo de verdad no
/// aparece, la prueba igual falla, solo que más tarde.
enum UIWait {
    static let step: TimeInterval = 30
}
