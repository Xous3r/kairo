import KairoEmulation
import SwiftUI

/// Los radios de las cuatro esquinas de un rectángulo, en el orden de CSS: arriba a la
/// izquierda, arriba a la derecha, abajo a la derecha y abajo a la izquierda.
struct Corners: Equatable {
    var topLeading: CGFloat
    var topTrailing: CGFloat
    var bottomTrailing: CGFloat
    var bottomLeading: CGFloat

    init(_ topLeading: CGFloat, _ topTrailing: CGFloat, _ bottomTrailing: CGFloat, _ bottomLeading: CGFloat) {
        self.topLeading = topLeading
        self.topTrailing = topTrailing
        self.bottomTrailing = bottomTrailing
        self.bottomLeading = bottomLeading
    }

    /// Las cuatro iguales.
    init(all radius: CGFloat) {
        self.init(radius, radius, radius, radius)
    }

    var shape: UnevenRoundedRectangle {
        UnevenRoundedRectangle(
            topLeadingRadius: topLeading, bottomLeadingRadius: bottomLeading,
            bottomTrailingRadius: bottomTrailing, topTrailingRadius: topTrailing)
    }
}

/// Lo que se ve en la pantalla de juego de GBA, en puntos de su lienzo: uno por tablero del
/// lienzo, `vertical` (`Jugando.dc.html`, 390 × 844) y `horizontal`
/// (`JugandoHorizontal.dc.html`, 844 × 390), versión 16, con A y B medianos y sus hoyos más
/// lejos de la cruceta. Los controles se dibujan donde se tocan, porque salen del mismo
/// `GBAControlLayout` que usa la capa de toques.
struct JugandoLayout: Equatable {
    /// Un hoyo de la carcasa debajo de un control.
    struct Well: Equatable {
        var rect: CGRect
        /// Radio de las esquinas; `nil` es un círculo.
        var radius: CGFloat?
    }

    /// Una leyenda debajo de un control: 64 de ancho, centrada, desde `origin`.
    struct Caption: Equatable {
        var text: String
        var origin: CGPoint
    }

    /// La pantalla de juego en pausa: el marco cambia de tamaño y la hoja (o el panel) ocupa el
    /// lugar de los controles (`Menu.dc.html` y `MenuHorizontal.dc.html`).
    struct Pause: Equatable {
        var bezel: CGRect
        var bezelCorners: Corners
        /// Luz, KAIRO y la consola.
        var header: CGRect
        var screen: CGRect
        /// El nombre del juego debajo de la pantalla; en vertical va en la hoja.
        var subtitle: CGRect?
        var sheet: CGRect
        var guts: ShellGuts
    }

    let isHorizontal: Bool
    /// Dónde se toca cada control.
    let controls: GBAControlLayout
    /// El marco negro de la pantalla.
    let bezel: CGRect
    let bezelCorners: Corners
    /// La imagen del juego, a 3:2.
    let screen: CGRect
    /// En vertical: luz, KAIRO, GBA, los FPS y el botón de velocidad, dentro del marco.
    let header: CGRect?
    /// En horizontal: luz, KAIRO y GBA, abajo a la izquierda, sobre la carcasa.
    let wordmark: CGRect?
    /// La esquina de arriba a la izquierda de CARGAR (alto 44).
    let quickLoad: CGPoint
    /// La esquina de arriba a la derecha de GUARDAR (alto 44).
    let quickSave: CGPoint
    /// En horizontal, el centro de arriba del botón de velocidad; en vertical va en el encabezado.
    let speed: CGPoint?
    /// El centro de arriba del aviso (alto 34).
    let toastCenter: CGPoint
    /// La rejilla del parlante.
    let grill: CGRect
    let wells: [Well]
    let captions: [Caption]
    /// La letra de A y B.
    let faceFontSize: CGFloat
    /// El circuito que se ve a través de la carcasa.
    let guts: ShellGuts
    let pause: Pause

    var canvasSize: CGSize { controls.canvasSize }

    /// El iPhone de pie.
    static let vertical = JugandoLayout(
        isHorizontal: false,
        controls: .vertical,
        bezel: CGRect(x: 0, y: 0, width: 390, height: 418),
        bezelCorners: Corners(0, 0, 34, 34),
        screen: CGRect(x: 6, y: 100, width: 378, height: 252),
        header: CGRect(x: 18, y: 52, width: 360, height: 44),
        wordmark: nil,
        quickLoad: CGPoint(x: 8, y: 362),
        quickSave: CGPoint(x: 382, y: 362),
        speed: nil,
        toastCenter: CGPoint(x: 195, y: 114),
        grill: CGRect(x: 300, y: 734, width: 66, height: 40),
        wells: [
            Well(rect: CGRect(x: 144, y: 451, width: 44, height: 19), radius: 10),
            Well(rect: CGRect(x: 202, y: 451, width: 44, height: 19), radius: 10),
            Well(rect: CGRect(x: 14, y: 522, width: 172, height: 172)),
            Well(rect: CGRect(x: 290, y: 535, width: 86, height: 86)),
            Well(rect: CGRect(x: 221, y: 595, width: 86, height: 86)),
            Well(rect: CGRect(x: 157, y: 724, width: 76, height: 52), radius: 26),
        ],
        captions: [
            Caption(text: "SELECT", origin: CGPoint(x: 134, y: 486)),
            Caption(text: "START", origin: CGPoint(x: 192, y: 486)),
            Caption(text: "MENÚ", origin: CGPoint(x: 163, y: 778)),
        ],
        faceFontSize: 24,
        guts: .jugando,
        pause: Pause(
            bezel: CGRect(x: 0, y: 0, width: 390, height: 372),
            bezelCorners: Corners(0, 0, 34, 34),
            header: CGRect(x: 18, y: 52, width: 354, height: 44),
            screen: CGRect(x: 6, y: 100, width: 378, height: 252),
            subtitle: nil,
            sheet: CGRect(x: 10, y: 364, width: 370, height: 470),
            guts: .pausa))

    /// El iPhone acostado.
    static let horizontal = JugandoLayout(
        isHorizontal: true,
        controls: .horizontal,
        bezel: CGRect(x: 204, y: 8, width: 436, height: 344),
        bezelCorners: Corners(all: 30),
        screen: CGRect(x: 224, y: 22, width: 396, height: 264),
        header: nil,
        wordmark: CGRect(x: 44, y: 262, width: 160, height: 22),
        quickLoad: CGPoint(x: 216, y: 296),
        quickSave: CGPoint(x: 628, y: 296),
        speed: CGPoint(x: 422, y: 296),
        toastCenter: CGPoint(x: 422, y: 36),
        grill: CGRect(x: 772, y: 236, width: 48, height: 36),
        wells: [
            Well(rect: CGRect(x: 48, y: 106, width: 152, height: 152)),
            Well(rect: CGRect(x: 713, y: 115, width: 78, height: 78)),
            Well(rect: CGRect(x: 658, y: 173, width: 78, height: 78)),
            Well(rect: CGRect(x: 668, y: 309, width: 44, height: 19), radius: 10),
            Well(rect: CGRect(x: 730, y: 309, width: 44, height: 19), radius: 10),
            Well(rect: CGRect(x: 86, y: 292, width: 76, height: 52), radius: 26),
        ],
        captions: [
            Caption(text: "SELECT", origin: CGPoint(x: 658, y: 342)),
            Caption(text: "START", origin: CGPoint(x: 720, y: 342)),
            Caption(text: "MENÚ", origin: CGPoint(x: 92, y: 342)),
        ],
        faceFontSize: 22,
        guts: .jugandoHorizontal,
        pause: Pause(
            bezel: CGRect(x: 12, y: 12, width: 432, height: 366),
            bezelCorners: Corners(all: 30),
            header: CGRect(x: 32, y: 26, width: 392, height: 30),
            screen: CGRect(x: 30, y: 64, width: 396, height: 264),
            subtitle: CGRect(x: 32, y: 340, width: 392, height: 20),
            sheet: CGRect(x: 456, y: 12, width: 376, height: 366),
            guts: .pausaHorizontal))

    /// El tablero para una vista de `size`: el horizontal si es más ancha que alta.
    static func forSize(_ size: CGSize) -> JugandoLayout {
        size.width > size.height ? .horizontal : .vertical
    }
}

extension View {
    /// Ubica la vista en un rectángulo del lienzo, dentro de un `ZStack(alignment: .topLeading)`.
    func canvasFrame(_ rect: CGRect) -> some View {
        canvasFrame(x: rect.minX, y: rect.minY, width: rect.width, height: rect.height)
    }
}
