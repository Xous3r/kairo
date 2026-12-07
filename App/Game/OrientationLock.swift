import UIKit

/// Qué orientaciones acepta la app ahora. Kairo va siempre de pie, salvo con un juego abierto:
/// ahí gira con el iPhone (nunca cabeza abajo). El delegado de la app devuelve `mask`.
@MainActor
enum OrientationLock {
    private(set) static var mask: UIInterfaceOrientationMask = .portrait

    /// Con `true`, la pantalla gira con el iPhone. Con `false`, vuelve a vertical en el acto,
    /// aunque el iPhone siga acostado.
    static func allowRotation(_ allowed: Bool) {
        let newMask: UIInterfaceOrientationMask = allowed ? .allButUpsideDown : .portrait
        guard newMask != mask else { return }
        mask = newMask
        for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
            // Cada pantalla, también la del juego que está encima, vuelve a preguntar qué
            // orientaciones acepta.
            for window in scene.windows {
                var controller = window.rootViewController
                while let current = controller {
                    current.setNeedsUpdateOfSupportedInterfaceOrientations()
                    controller = current.presentedViewController
                }
            }
            if !allowed {
                scene.requestGeometryUpdate(.iOS(interfaceOrientations: .portrait))
            }
        }
    }
}
