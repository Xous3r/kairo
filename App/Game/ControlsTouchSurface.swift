import KairoEmulation
import SwiftUI
import UIKit

/// Una capa transparente sobre toda la pantalla que recibe los dedos, los pasa a puntos del
/// lienzo y se los da a un `TouchTracker`. Queda fuera del árbol de accesibilidad: con
/// VoiceOver, los controles se usan con sus acciones.
struct ControlsTouchSurface: UIViewRepresentable {
    private let onChange: (TouchTracker, TouchEvent) -> Void

    init(onChange: @escaping (TouchTracker, TouchEvent) -> Void) {
        self.onChange = onChange
    }

    func makeUIView(context: Context) -> TouchSurfaceView {
        let view = TouchSurfaceView()
        view.onChange = onChange
        return view
    }

    func updateUIView(_ view: TouchSurfaceView, context: Context) {
        view.onChange = onChange
    }
}

final class TouchSurfaceView: UIView {
    var onChange: ((TouchTracker, TouchEvent) -> Void)?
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
            report(tracker.began(id(of: touch), at: canvasPoint(of: touch)))
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            report(tracker.moved(id(of: touch), to: canvasPoint(of: touch)))
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            report(tracker.ended(id(of: touch), at: canvasPoint(of: touch)))
        }
    }

    /// El sistema se quedó con los toques (un gesto, una llamada): se suelta todo.
    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        report(tracker.cancelAll())
    }

    private func id(of touch: UITouch) -> Int {
        Int(bitPattern: ObjectIdentifier(touch))
    }

    private func canvasPoint(of touch: UITouch) -> CGPoint {
        CanvasMapping(viewSize: bounds.size, canvasSize: tracker.layout.canvasSize)
            .canvasPoint(fromView: touch.location(in: self))
    }

    private func report(_ event: TouchEvent) {
        onChange?(tracker, event)
    }
}
