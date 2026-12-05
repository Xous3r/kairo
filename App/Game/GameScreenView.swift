import KairoEmulation
import MetalKit
import SwiftUI

/// La pantalla del juego: un `MTKView` que dibuja el buzón con `GameScreenRenderer`.
///
/// `pixelScale` son los píxeles de la pantalla por punto del lienzo. La vista vive dentro de un
/// `CanvasStage`, que la agranda o achica con una transformación, así que su imagen se dibuja
/// ya a ese tamaño para que "Píxeles exactos" cuente píxeles de verdad.
struct GameScreenView: UIViewRepresentable {
    let mailbox: FrameMailbox
    var aspectRatio: Double = 1.5
    var pixelScale: CGFloat

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> MTKView {
        let view = Self.makeMetalView()
        if let device = view.device, let renderer = GameScreenRenderer(device: device, mailbox: mailbox) {
            // La vista guarda a su delegado con referencia débil.
            context.coordinator.renderer = renderer
            view.delegate = renderer
        }
        updateUIView(view, context: context)
        return view
    }

    func updateUIView(_ view: MTKView, context: Context) {
        context.coordinator.renderer?.aspectRatio = aspectRatio
        if pixelScale > 0, view.contentScaleFactor != pixelScale {
            view.contentScaleFactor = pixelScale
        }
    }

    /// La vista de Metal, todavía sin quien dibuje. Su capa no se suaviza al agrandarse o
    /// achicarse: el lienzo la escala con una transformación, y con el filtro lineal cada borde
    /// de píxel quedaría borroso.
    static func makeMetalView() -> MTKView {
        let view = MTKView()
        view.device = MTLCreateSystemDefaultDevice()
        view.colorPixelFormat = .bgra8Unorm
        view.preferredFramesPerSecond = 60
        view.clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 1)
        view.backgroundColor = .black
        view.layer.magnificationFilter = .nearest
        view.layer.minificationFilter = .nearest
        view.isAccessibilityElement = true
        view.accessibilityIdentifier = "pantalla.juego"
        view.accessibilityLabel = "Pantalla del juego"
        return view
    }

    final class Coordinator {
        var renderer: GameScreenRenderer?
    }
}
