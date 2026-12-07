import CoreGraphics

/// Lo que cambió con un toque.
public struct TouchEvent: Equatable, Sendable {
    /// Controles que se apretaron recién, para la vibración.
    public var newlyPressed: Set<ControlTarget>
    /// Un dedo empezó y terminó sobre el menú.
    public var menuTapped: Bool

    public init(newlyPressed: Set<ControlTarget>, menuTapped: Bool) {
        self.newlyPressed = newlyPressed
        self.menuTapped = menuTapped
    }
}

/// Sigue a cada dedo y dice qué controles están apretados en un diseño (`layout`). Un dedo
/// aprieta lo que tiene debajo ahora, así se puede pasar de A a B sin levantarlo. Un dedo en la
/// cruceta sigue en ella mientras no salga de su zona agrandada, y recuerda por qué eje va para
/// cruzar el medio sin apretar la dirección de al lado.
public struct TouchTracker: Sendable {
    private struct Finger: Sendable {
        var targets: Set<ControlTarget> = []
        var startedOnMenu = false
        var onDpad = false
        var dpadAxis: DpadAxis?

        /// Lo que aprieta en `point` un dedo que recién llega ahí, sin contar por dónde venía.
        mutating func land(at point: CGPoint, on layout: GBAControlLayout) {
            onDpad = layout.isOnDpad(point)
            if onDpad, let reading = layout.dpadReading(at: point, axis: nil) {
                targets = reading.targets
                dpadAxis = reading.axis
            } else {
                targets = layout.targets(at: point)
                dpadAxis = nil
            }
        }
    }

    /// Dónde están los controles que sigue.
    public let layout: GBAControlLayout
    private var fingers: [Int: Finger] = [:]
    public private(set) var pressed: Set<ControlTarget> = []

    public init(layout: GBAControlLayout = .vertical) {
        self.layout = layout
    }

    /// Los botones apretados como máscara de `JoypadButton.bit`, sin el menú.
    public var mask: UInt16 {
        pressed.reduce(0) { mask, target in
            if case .button(let button) = target { mask | button.bit } else { mask }
        }
    }

    public mutating func began(_ touch: Int, at point: CGPoint) -> TouchEvent {
        var finger = Finger()
        finger.land(at: point, on: layout)
        finger.startedOnMenu = finger.targets.contains(.menu)
        fingers[touch] = finger
        return update(menuTapped: false)
    }

    public mutating func moved(_ touch: Int, to point: CGPoint) -> TouchEvent {
        var finger = fingers[touch] ?? Finger()
        if finger.onDpad, let reading = layout.dpadReading(at: point, axis: finger.dpadAxis) {
            finger.targets = reading.targets
            finger.dpadAxis = reading.axis
        } else {
            finger.land(at: point, on: layout)
        }
        fingers[touch] = finger
        return update(menuTapped: false)
    }

    public mutating func ended(_ touch: Int, at point: CGPoint) -> TouchEvent {
        guard let finger = fingers.removeValue(forKey: touch) else { return update(menuTapped: false) }
        let tapped = finger.startedOnMenu && layout.targets(at: point).contains(.menu)
        return update(menuTapped: tapped)
    }

    /// El sistema canceló los toques (por ejemplo, un gesto): se suelta todo.
    public mutating func cancelAll() -> TouchEvent {
        fingers.removeAll()
        return update(menuTapped: false)
    }

    private mutating func update(menuTapped: Bool) -> TouchEvent {
        let now = fingers.values.reduce(into: Set<ControlTarget>()) { $0.formUnion($1.targets) }
        let newlyPressed = now.subtracting(pressed)
        pressed = now
        return TouchEvent(newlyPressed: newlyPressed, menuTapped: menuTapped)
    }
}
