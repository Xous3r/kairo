import CoreGraphics
import Foundation

/// Un círculo del lienzo.
public struct CircleRegion: Equatable, Sendable {
    public var center: CGPoint
    public var radius: CGFloat

    public init(center: CGPoint, radius: CGFloat) {
        self.center = center
        self.radius = radius
    }

    /// `true` si `point` cae dentro del círculo agrandado en `slop`.
    public func contains(_ point: CGPoint, slop: CGFloat = 0) -> Bool {
        hypot(point.x - center.x, point.y - center.y) <= radius + slop
    }
}

/// Dónde están los controles de GBA, en puntos del lienzo de 390 × 844 (de `Jugando.dc.html`).
public enum GBAControlLayout {
    public static let l = CGRect(x: 12, y: 372, width: 128, height: 46)
    public static let r = CGRect(x: 250, y: 372, width: 128, height: 46)
    public static let dpad = CGRect(x: 26, y: 470, width: 156, height: 156)
    public static let dpadCenter = CGPoint(x: 104, y: 548)
    public static let a = CircleRegion(center: CGPoint(x: 316, y: 528), radius: 40)
    public static let b = CircleRegion(center: CGPoint(x: 228, y: 592), radius: 40)
    public static let select = CGRect(x: 76, y: 676, width: 72, height: 44)
    public static let start = CGRect(x: 242, y: 676, width: 72, height: 44)
    public static let menu = CircleRegion(center: CGPoint(x: 195, y: 696), radius: 26)

    /// A y B aceptan toques hasta 8 puntos afuera del círculo.
    public static let faceSlop: CGFloat = 8
    /// Cerca del centro de la cruceta no se aprieta nada.
    public static let dpadDeadZone: CGFloat = 12
    /// La cruceta acepta toques hasta 24 puntos afuera, porque el pulgar se corre.
    public static let dpadDrift: CGFloat = 24
    /// La cruceta agrandada por la tolerancia del pulgar.
    public static let dpadZone = dpad.insetBy(dx: -dpadDrift, dy: -dpadDrift)

    /// Lo que toca un dedo en `point`: el primer control, revisando en este orden: menú, A, B,
    /// Select, Start, L, R y la cruceta agrandada. La cruceta da una o dos direcciones.
    public static func targets(at point: CGPoint) -> Set<ControlTarget> {
        if let control = controlOutsideDpad(at: point) { return [control] }
        if dpadZone.contains(point) { return dpadDirections(at: point) }
        return []
    }

    /// `true` si un dedo en `point` está en la cruceta: dentro de su zona agrandada y fuera de
    /// los controles que se revisan antes.
    public static func isOnDpad(_ point: CGPoint) -> Bool {
        controlOutsideDpad(at: point) == nil && dpadZone.contains(point)
    }

    /// Para un dedo que ya está en la cruceta: sus direcciones en `point` mientras siga en la zona
    /// agrandada, aunque pase por la tolerancia de B; `nil` si salió.
    public static func dpadTargets(at point: CGPoint) -> Set<ControlTarget>? {
        dpadZone.contains(point) ? dpadDirections(at: point) : nil
    }

    /// El control que no es la cruceta bajo `point`, en el orden de `targets(at:)`.
    private static func controlOutsideDpad(at point: CGPoint) -> ControlTarget? {
        if menu.contains(point) { return .menu }
        if a.contains(point, slop: faceSlop) { return .button(.a) }
        if b.contains(point, slop: faceSlop) { return .button(.b) }
        if select.contains(point) { return .button(.select) }
        if start.contains(point) { return .button(.start) }
        if l.contains(point) { return .button(.l) }
        if r.contains(point) { return .button(.r) }
        return nil
    }

    /// Ocho sectores de 45° según el ángulo desde el centro, con y hacia abajo: 0° derecha,
    /// 45° derecha y abajo, 90° abajo, y así.
    private static func dpadDirections(at point: CGPoint) -> Set<ControlTarget> {
        let dx = point.x - dpadCenter.x
        let dy = point.y - dpadCenter.y
        guard hypot(dx, dy) >= dpadDeadZone else { return [] }
        let sector = Int((atan2(dy, dx) / (.pi / 4)).rounded())
        let sectors: [[JoypadButton]] = [
            [.right], [.right, .down], [.down], [.down, .left], [.left], [.left, .up], [.up], [.up, .right],
        ]
        // atan2 va de −180° a 180°: el sector −1 es el 7.
        return Set(sectors[(sector + 8) % 8].map { ControlTarget.button($0) })
    }
}
