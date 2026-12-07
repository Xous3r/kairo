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

/// El eje de la cruceta por el que va un dedo. La cruceta lo recuerda mientras el dedo cruza el
/// medio: así un pulgar que va de izquierda a derecha no aprieta arriba ni abajo.
public enum DpadAxis: Equatable, Sendable {
    case horizontal, vertical
}

/// Lo que aprieta un dedo en la cruceta y el eje por el que queda.
public struct DpadReading: Equatable, Sendable {
    public var targets: Set<ControlTarget>
    public var axis: DpadAxis?

    public init(targets: Set<ControlTarget>, axis: DpadAxis?) {
        self.targets = targets
        self.axis = axis
    }
}

/// Dónde se tocan los controles de GBA en un lienzo, en puntos: `vertical` (390 × 844, de
/// `Jugando.dc.html`) y `horizontal` (844 × 390, de `JugandoHorizontal.dc.html`), versión 16.
/// Después de probarlo en el iPhone, A y B quedaron medianos (66 y 60 en vez de 80 y 72) y más
/// lejos de la cruceta.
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
        a: CircleRegion(center: CGPoint(x: 333, y: 578), radius: 33),
        b: CircleRegion(center: CGPoint(x: 264, y: 638), radius: 33),
        menu: CGRect(x: 161, y: 728, width: 68, height: 44))

    /// El iPhone acostado. La cruceta es la vertical al 90 %.
    public static let horizontal = GBAControlLayout(
        canvasSize: CanvasMapping.landscape,
        l: CGRect(x: 52, y: 14, width: 120, height: 44),
        r: CGRect(x: 672, y: 14, width: 120, height: 44),
        select: CGRect(x: 666, y: 296, width: 48, height: 44),
        start: CGRect(x: 728, y: 296, width: 48, height: 44),
        dpad: CGRect(x: 53.8, y: 111.8, width: 140.4, height: 140.4),
        a: CircleRegion(center: CGPoint(x: 752, y: 154), radius: 30),
        b: CircleRegion(center: CGPoint(x: 697, y: 212), radius: 30),
        menu: CGRect(x: 90, y: 296, width: 68, height: 44))

    /// A y B aceptan toques hasta 8 puntos afuera del círculo.
    public static let faceSlop: CGFloat = 8
    /// Cerca del centro de la cruceta no se aprieta nada.
    public static let dpadDeadZone: CGFloat = 12
    /// La cruceta acepta toques hasta 24 puntos afuera, porque el pulgar se corre.
    public static let dpadDrift: CGFloat = 24
    /// Entre dos brazos se aprietan las dos direcciones solo si el pulgar va en diagonal: entre
    /// 22,5° y 67,5°, o sea, si el lado corto es al menos tan(22,5°) del largo.
    public static let dpadDiagonalSlope = CGFloat(tan(Double.pi / 8))

    public var dpadCenter: CGPoint {
        CGPoint(x: dpad.midX, y: dpad.midY)
    }

    /// Medio ancho de cada brazo para los toques: el del dibujo (26 de 156) y 4 más. Un pulgar que
    /// se corre hasta acá hacia un costado de su brazo no aprieta la dirección de al lado.
    public var dpadArmHalfWidth: CGFloat {
        dpad.width * 30 / 156
    }

    /// La cruceta agrandada por la tolerancia del pulgar.
    public var dpadZone: CGRect {
        dpad.insetBy(dx: -Self.dpadDrift, dy: -Self.dpadDrift)
    }

    /// Lo que toca un dedo que llega a `point`: el primer control, revisando en este orden: menú,
    /// A, B, Select, Start, L, R y la cruceta agrandada. La cruceta da una o dos direcciones.
    public func targets(at point: CGPoint) -> Set<ControlTarget> {
        if let control = controlOutsideDpad(at: point) { return [control] }
        if dpadZone.contains(point) { return dpadDirections(at: point, axis: nil).targets }
        return []
    }

    /// `true` si un dedo en `point` está en la cruceta: dentro de su zona agrandada y fuera de
    /// los controles que se revisan antes.
    public func isOnDpad(_ point: CGPoint) -> Bool {
        controlOutsideDpad(at: point) == nil && dpadZone.contains(point)
    }

    /// Para un dedo en la cruceta que venía por `axis` (`nil` si recién llega): sus direcciones
    /// en `point` mientras siga en la zona agrandada, aunque pase por la tolerancia de otro
    /// control; `nil` si salió.
    public func dpadReading(at point: CGPoint, axis: DpadAxis?) -> DpadReading? {
        dpadZone.contains(point) ? dpadDirections(at: point, axis: axis) : nil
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

    /// Como una cruceta de verdad: cada brazo aprieta su dirección aunque el pulgar se corra
    /// hasta `dpadArmHalfWidth` hacia un costado. Entre dos brazos se aprietan las dos, si el
    /// pulgar va en diagonal (si no, la del brazo más cercano). En el medio, donde los brazos se
    /// cruzan, el dedo sigue en el eje por el que venía (`axis`); uno que empieza ahí toma el eje
    /// más cercano. En su eje, a menos de `dpadDeadZone` del centro, no se aprieta nada.
    private func dpadDirections(at point: CGPoint, axis: DpadAxis?) -> DpadReading {
        let dx = point.x - dpadCenter.x
        let dy = point.y - dpadCenter.y
        let horizontalDistance = abs(dx)
        let verticalDistance = abs(dy)
        let leftOrRight = ControlTarget.button(dx < 0 ? .left : .right)
        let upOrDown = ControlTarget.button(dy < 0 ? .up : .down)
        let nearest: DpadAxis = horizontalDistance >= verticalDistance ? .horizontal : .vertical
        let arm = dpadArmHalfWidth
        switch (horizontalDistance > arm, verticalDistance > arm) {
        case (true, false):
            return DpadReading(targets: [leftOrRight], axis: .horizontal)
        case (false, true):
            return DpadReading(targets: [upOrDown], axis: .vertical)
        case (true, true):
            let shorter = min(horizontalDistance, verticalDistance)
            let longer = max(horizontalDistance, verticalDistance)
            if shorter >= longer * Self.dpadDiagonalSlope {
                return DpadReading(targets: [leftOrRight, upOrDown], axis: axis ?? nearest)
            }
            return DpadReading(targets: [nearest == .horizontal ? leftOrRight : upOrDown], axis: nearest)
        case (false, false):
            let reach = max(horizontalDistance, verticalDistance)
            let started: DpadAxis? = reach >= Self.dpadDeadZone ? nearest : nil
            guard let held = axis ?? started else {
                return DpadReading(targets: [], axis: nil)
            }
            let distance = held == .horizontal ? horizontalDistance : verticalDistance
            let target = held == .horizontal ? leftOrRight : upOrDown
            return DpadReading(targets: distance >= Self.dpadDeadZone ? [target] : [], axis: held)
        }
    }
}
