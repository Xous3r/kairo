import CoreGraphics

/// Pasa de puntos de la vista a puntos de un lienzo del diseño (390 × 844 en vertical, 844 × 390
/// en horizontal): el lienzo se escala para caber entero, arriba y centrado a lo ancho.
public struct CanvasMapping: Sendable {
    /// El lienzo vertical, el de `Jugando.dc.html`.
    public static let portrait = CGSize(width: 390, height: 844)
    /// El lienzo horizontal, el de `JugandoHorizontal.dc.html`.
    public static let landscape = CGSize(width: 844, height: 390)

    public let viewSize: CGSize
    public let canvasSize: CGSize

    public init(viewSize: CGSize, canvasSize: CGSize = CanvasMapping.portrait) {
        self.viewSize = viewSize
        self.canvasSize = canvasSize
    }

    /// Puntos de la vista por cada punto del lienzo: el menor de los dos cocientes, así el lienzo
    /// cabe entero.
    public var scale: CGFloat {
        guard canvasSize.width > 0, canvasSize.height > 0 else { return 0 }
        return min(viewSize.width / canvasSize.width, viewSize.height / canvasSize.height)
    }

    /// Dónde queda, en la vista, la esquina de arriba a la izquierda del lienzo.
    public var origin: CGPoint {
        CGPoint(x: (viewSize.width - canvasSize.width * scale) / 2, y: 0)
    }

    public func canvasPoint(fromView point: CGPoint) -> CGPoint {
        let scale = scale
        guard scale > 0 else { return .zero }
        let origin = origin
        return CGPoint(x: (point.x - origin.x) / scale, y: (point.y - origin.y) / scale)
    }
}
