import CoreGraphics

/// Dónde va la imagen del juego dentro de la pantalla del lienzo.
public enum ScreenLayout {
    /// La imagen tan grande como quepa, en píxeles enteros: tan ancha como la pantalla si su alto
    /// cabe; si no, tan alta como la pantalla. Queda centrada, con el origen redondeado hacia abajo.
    public static func aspectFit(aspectRatio: Double, in container: CGSize) -> CGRect {
        guard aspectRatio > 0, container.width >= 1, container.height >= 1 else { return .zero }
        let ratio = CGFloat(aspectRatio)
        var width = container.width.rounded(.down)
        var height = (width / ratio).rounded()
        if height > container.height {
            height = container.height.rounded(.down)
            width = min(container.width.rounded(.down), (height * ratio).rounded())
        }
        return centered(width: width, height: height, in: container)
    }

    /// "Píxeles exactos" (el ajuste de M5), todo en píxeles: el alto crece en el mayor múltiplo entero que quepa y
    /// el ancho es ese alto por `aspectRatio`, redondeado. Si no cabe ni a tamaño 1, se achica
    /// conservando la proporción. Queda centrado, con el origen redondeado hacia abajo.
    public static func exactPixels(frame: CGSize, aspectRatio: Double, in container: CGSize) -> CGRect {
        guard frame.height > 0, aspectRatio > 0, container.width >= 1, container.height >= 1 else { return .zero }
        let ratio = CGFloat(aspectRatio)
        var scale = (container.height / frame.height).rounded(.down)
        while scale >= 1 {
            let height = frame.height * scale
            let width = (height * ratio).rounded()
            if width <= container.width {
                return centered(width: width, height: height, in: container)
            }
            scale -= 1
        }
        let height = min(container.height, container.width / ratio).rounded(.down)
        let width = min(container.width, (height * ratio).rounded())
        return centered(width: width, height: height, in: container)
    }

    private static func centered(width: CGFloat, height: CGFloat, in container: CGSize) -> CGRect {
        CGRect(
            x: ((container.width - width) / 2).rounded(.down), y: ((container.height - height) / 2).rounded(.down),
            width: width, height: height)
    }
}
