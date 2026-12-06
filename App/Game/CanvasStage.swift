import KairoEmulation
import SwiftUI

/// Pone el contenido en el espacio de un lienzo (390 × 844 en vertical, 844 × 390 en
/// horizontal), escalado para caber en la vista, arriba y centrado a lo ancho. Adentro todo se
/// ubica con las medidas del lienzo.
struct CanvasStage<Content: View>: View {
    private let canvasSize: CGSize
    private let content: (CanvasMapping) -> Content

    init(canvasSize: CGSize = CanvasMapping.portrait, @ViewBuilder content: @escaping (CanvasMapping) -> Content) {
        self.canvasSize = canvasSize
        self.content = content
    }

    var body: some View {
        GeometryReader { geometry in
            let mapping = CanvasMapping(viewSize: geometry.size, canvasSize: canvasSize)
            content(mapping)
                .frame(width: canvasSize.width, height: canvasSize.height, alignment: .topLeading)
                .scaleEffect(mapping.scale, anchor: .topLeading)
                .offset(x: mapping.origin.x, y: mapping.origin.y)
        }
    }
}

extension View {
    /// Ubica la vista en un rectángulo del lienzo, dentro de un `ZStack(alignment: .topLeading)`.
    func canvasFrame(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat) -> some View {
        frame(width: width, height: height).offset(x: x, y: y)
    }
}
