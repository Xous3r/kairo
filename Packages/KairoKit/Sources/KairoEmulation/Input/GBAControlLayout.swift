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

/// Dónde se tocan los controles de GBA en un lienzo, en puntos: `vertical` (390 × 844, de
/// `Jugando.dc.html`) y `horizontal` (844 × 390, de `JugandoHorizontal.dc.html`), versión 16.
public struct GBAControlLayout: Equatable, Sendable {
    public let canvasSize: CGSize
    public let l: CGRect
    public let r: CGRect
    public let select: CGRect
    public let start: CGRect
    public let dpad: CGRect
    public let a: CircleRegion
    public let b: CircleRegion
    public let menu: CGRect

    public init(
        canvasSize: CGSize, l: CGRect, r: CGRect, select: CGRect, start: CGRect, dpad: CGRect,
        a: CircleRegion, b: CircleRegion, menu: CGRect
    ) {
        self.canvasSize = canvasSize
        self.l = l
        self.r = r
        self.select = select
        self.start = start
        self.dpad = dpad
        self.a = a
        self.b = b
        self.menu = menu
    }

    /// El iPhone de pie.
    public static let vertical = GBAControlLayout(
        canvasSize: CanvasMapping.portrait,
        l: CGRect(x: 12, y: 438, width: 120, height: 44),
        r: CGRect(x: 258, y: 438, width: 120, height: 44),
        select: CGRect(x: 142, y: 438, width: 48, height: 44),
        start: CGRect(x: 200, y: 438, width: 48, height: 44),
        dpad: CGRect(x: 22, y: 530, width: 156, height: 156),
        a: CircleRegion(center: CGPoint(x: 318, y: 574), radius: 40),
        b: CircleRegion(center: CGPoint(x: 238, y: 642), radius: 40),
        menu: CGRect(x: 161, y: 728, width: 68, height: 44))

    /// El iPhone acostado. La cruceta es la vertical al 90 %.
    public static let horizontal = GBAControlLayout(
        canvasSize: CanvasMapping.landscape,
        l: CGRect(x: 52, y: 14, width: 120, height: 44),
        r: CGRect(x: 672, y: 14, width: 120, height: 44),
        select: CGRect(x: 666, y: 296, width: 48, height: 44),
        start: CGRect(x: 728, y: 296, width: 48, height: 44),
        dpad: CGRect(x: 53.8, y: 111.8, width: 140.4, height: 140.4),
        a: CircleRegion(center: CGPoint(x: 750, y: 150), radius: 36),
        b: CircleRegion(center: CGPoint(x: 688, y: 216), radius: 36),
        menu: CGRect(x: 90, y: 296, width: 68, height: 44))

    /// A y B aceptan toques hasta 8 puntos afuera del círculo.
    public static let faceSlop: CGFloat = 8
    /// Cerca del centro de la cruceta no se aprieta nada.
    public static let dpadDeadZone: CGFloat = 12
    /// La cruceta acepta toques hasta 24 puntos afuera, porque el pulgar se corre.
    public static let dpadDrift: CGFloat = 24

    public var dpadCenter: CGPoint {
        CGPoint(x: dpad.midX, y: dpad.midY)
    }

    /// La cruceta agrandada por la tolerancia del pulgar.
    public var dpadZone: CGRect {
        dpad.insetBy(dx: -Self.dpadDrift, dy: -Self.dpadDrift)
    }

    /// Lo que toca un dedo en `point`: el primer control, revisando en este orden: menú, A, B,
    /// Select, Start, L, R y la cruceta agrandada. La cruceta da una o dos direcciones.
    public func targets(at point: CGPoint) -> Set<ControlTarget> {
        if let control = controlOutsideDpad(at: point) { return [control] }
        if dpadZone.contains(point) { return dpadDirections(at: point) }
        return []
    }

    /// `true` si un dedo en `point` está en la cruceta: dentro de su zona agrandada y fuera de
    /// los controles que se revisan antes.
    public func isOnDpad(_ point: CGPoint) -> Bool {
        controlOutsideDpad(at: point) == nil && dpadZone.contains(point)
    }

    /// Para un dedo que ya está en la cruceta: sus direcciones en `point` mientras siga en la zona
    /// agrandada, aunque pase por la tolerancia de B; `nil` si salió.
    public func dpadTargets(at point: CGPoint) -> Set<ControlTarget>? {
        dpadZone.contains(point) ? dpadDirections(at: point) : nil
    }

    /// El control que no es la cruceta bajo `point`, en el orden de `targets(at:)`.
    private func controlOutsideDpad(at point: CGPoint) -> ControlTarget? {
        if menu.contains(point) { return .menu }
        if a.contains(point, slop: Self.faceSlop) { return .button(.a) }
        if b.contains(point, slop: Self.faceSlop) { return .button(.b) }
        if select.contains(point) { return .button(.select) }
        if start.contains(point) { return .button(.start) }
        if l.contains(point) { return .button(.l) }
        if r.contains(point) { return .button(.r) }
        return nil
    }

    /// Ocho sectores de 45° según el ángulo desde el centro, con y hacia abajo: 0° derecha,
    /// 45° derecha y abajo, 90° abajo, y así.
    private func dpadDirections(at point: CGPoint) -> Set<ControlTarget> {
        let dx = point.x - dpadCenter.x
        let dy = point.y - dpadCenter.y
        guard hypot(dx, dy) >= Self.dpadDeadZone else { return [] }
        let sector = Int((atan2(dy, dx) / (.pi / 4)).rounded())
        let sectors: [[JoypadButton]] = [
            [.right], [.right, .down], [.down], [.down, .left], [.left], [.left, .up], [.up], [.up, .right],
        ]
        // atan2 va de −180° a 180°: el sector −1 es el 7.
        return Set(sectors[(sector + 8) % 8].map { ControlTarget.button($0) })
    }
}
