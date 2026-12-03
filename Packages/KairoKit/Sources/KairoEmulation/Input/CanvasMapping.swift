import CoreGraphics

/// Pasa de puntos de la vista a puntos del lienzo de 390 × 844 del diseño: escala al ancho,
/// con el origen arriba.
public struct CanvasMapping: Sendable {
    public static let canvasSize = CGSize(width: 390, height: 844)

    public let viewSize: CGSize

    public init(viewSize: CGSize) {
        self.viewSize = viewSize
    }

    /// Puntos de la vista por cada punto del lienzo.
    public var scale: CGFloat {
        viewSize.width / Self.canvasSize.width
    }

    public func canvasPoint(fromView point: CGPoint) -> CGPoint {
        guard scale > 0 else { return .zero }
        return CGPoint(x: point.x / scale, y: point.y / scale)
    }
}
