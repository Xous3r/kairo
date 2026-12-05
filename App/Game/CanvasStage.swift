import KairoEmulation
import SwiftUI

/// Pone el contenido en un espacio de 390 × 844 puntos, el del lienzo, escalado al ancho de la
/// vista desde arriba. Adentro todo se ubica con las medidas del lienzo.
struct CanvasStage<Content: View>: View {
    private let content: (CanvasMapping) -> Content

    init(@ViewBuilder content: @escaping (CanvasMapping) -> Content) {
        self.content = content
    }

    var body: some View {
        GeometryReader { geometry in
            let mapping = CanvasMapping(viewSize: geometry.size)
            content(mapping)
                .frame(
                    width: CanvasMapping.canvasSize.width, height: CanvasMapping.canvasSize.height,
                    alignment: .topLeading
                )
                .scaleEffect(mapping.scale, anchor: .topLeading)
        }
    }
}

extension View {
    /// Ubica la vista en un rectángulo del lienzo, dentro de un `ZStack(alignment: .topLeading)`.
    func canvasFrame(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat) -> some View {
        frame(width: width, height: height).offset(x: x, y: y)
    }
}
