import KairoEmulation
import SwiftUI
import UIKit

/// Una capa transparente sobre toda la pantalla que recibe los dedos, los pasa a puntos del
/// lienzo y se los da a un `TouchTracker`. Queda fuera del árbol de accesibilidad: con
/// VoiceOver, los controles se usan con sus acciones.
struct ControlsTouchSurface: UIViewRepresentable {
    private let layout: GBAControlLayout
    private let onChange: (TouchTracker, TouchEvent) -> Void

    init(layout: GBAControlLayout, onChange: @escaping (TouchTracker, TouchEvent) -> Void) {
        self.layout = layout
        self.onChange = onChange
    }

    func makeUIView(context: Context) -> TouchSurfaceView {
        let view = TouchSurfaceView()
        view.layout = layout
        view.onChange = onChange
        return view
    }

    func updateUIView(_ view: TouchSurfaceView, context: Context) {
        view.onChange = onChange
        guard view.layout != layout else { return }
        // Al girar, soltar los dedos cambia el modelo: se hace después de esta actualización.
        let layout = layout
        Task { @MainActor in
            view.layout = layout
        }
    }
}

final class TouchSurfaceView: UIView {
    var onChange: ((TouchTracker, TouchEvent) -> Void)?
    /// Dónde están los controles. Al cambiar (al girar el iPhone) se sueltan todos los dedos y
    /// se avisa, así no queda un botón apretado en el lugar del otro diseño.
    var layout: GBAControlLayout = .vertical {
        didSet {
            guard layout != oldValue else { return }
            tracker = TouchTracker(layout: layout)
            report(TouchEvent(newlyPressed: [], menuTapped: false))
        }
    }
    private var tracker = TouchTracker()

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isMultipleTouchEnabled = true
        isAccessibilityElement = false
        accessibilityElementsHidden = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) no se usa")
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            fingerBegan(id(of: touch), at: touch.location(in: self))
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            fingerMoved(id(of: touch), to: touch.location(in: self))
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            fingerEnded(id(of: touch), at: touch.location(in: self))
        }
    }

    /// El sistema se quedó con los toques (un gesto, una llamada): se suelta todo.
    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        report(tracker.cancelAll())
    }

    // MARK: - Un dedo, en puntos de esta vista

    func fingerBegan(_ finger: Int, at point: CGPoint) {
        report(tracker.began(finger, at: canvasPoint(point)))
    }

    func fingerMoved(_ finger: Int, to point: CGPoint) {
        report(tracker.moved(finger, to: canvasPoint(point)))
    }

    func fingerEnded(_ finger: Int, at point: CGPoint) {
        report(tracker.ended(finger, at: canvasPoint(point)))
    }

    private func id(of touch: UITouch) -> Int {
        Int(bitPattern: ObjectIdentifier(touch))
    }

    private func canvasPoint(_ point: CGPoint) -> CGPoint {
        CanvasMapping(viewSize: bounds.size, canvasSize: tracker.layout.canvasSize).canvasPoint(fromView: point)
    }

    private func report(_ event: TouchEvent) {
        onChange?(tracker, event)
    }
}
