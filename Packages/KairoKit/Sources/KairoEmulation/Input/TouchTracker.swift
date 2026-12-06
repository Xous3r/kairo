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
/// cruceta sigue en ella mientras no salga de su zona agrandada.
public struct TouchTracker: Sendable {
    private struct Finger: Sendable {
        var targets: Set<ControlTarget>
        var startedOnMenu: Bool
        var onDpad: Bool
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
        let targets = layout.targets(at: point)
        fingers[touch] = Finger(targets: targets, startedOnMenu: targets.contains(.menu), onDpad: layout.isOnDpad(point))
        return update(menuTapped: false)
    }

    public mutating func moved(_ touch: Int, to point: CGPoint) -> TouchEvent {
        var finger = fingers[touch] ?? Finger(targets: [], startedOnMenu: false, onDpad: false)
        if finger.onDpad, let directions = layout.dpadTargets(at: point) {
            finger.targets = directions
        } else {
            finger.targets = layout.targets(at: point)
            finger.onDpad = layout.isOnDpad(point)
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
