import KairoEmulation
import KairoTheme
import SwiftUI

/// Los controles de GBA del lienzo (`Jugando.dc.html`), en puntos del lienzo de 390 × 844.
/// Solo dibuja: los dedos los recibe `ControlsTouchSurface`. Las "sombras" son copias sólidas
/// corridas hacia abajo, sin desenfoque.
///
/// Con VoiceOver, cada control es un botón con el nombre del lienzo: su acción aprieta el
/// botón un momento (`onPress`) y la del menú llama a `onMenu`.
struct GBAControlsView: View {
    @Environment(\.skin) private var skin
    private let pressed: Set<ControlTarget>
    private let onMenu: () -> Void
    private let onPress: (JoypadButton) -> Void

    init(pressed: Set<ControlTarget>, onMenu: @escaping () -> Void, onPress: @escaping (JoypadButton) -> Void = { _ in }) {
        self.pressed = pressed
        self.onMenu = onMenu
        self.onPress = onPress
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            shoulder(.l, "L", corners: Corners(topLeading: 24, topTrailing: 12, bottomTrailing: 12, bottomLeading: 24))
                .canvasFrame(rect: GBAControlLayout.l)
            shoulder(.r, "R", corners: Corners(topLeading: 12, topTrailing: 24, bottomTrailing: 24, bottomLeading: 12))
                .canvasFrame(rect: GBAControlLayout.r)
            dpad
                .canvasFrame(rect: GBAControlLayout.dpad)
            face(.a, "A", fill: .a, shadow: .ad)
                .canvasFrame(rect: circleRect(GBAControlLayout.a))
            face(.b, "B", fill: .b, shadow: .bd)
                .canvasFrame(rect: circleRect(GBAControlLayout.b))
            mini(.select, label: "Select")
                .canvasFrame(rect: GBAControlLayout.select)
            mini(.start, label: "Start")
                .canvasFrame(rect: GBAControlLayout.start)
            menuButton
                .canvasFrame(rect: circleRect(GBAControlLayout.menu))
            caption("SELECT", x: 76)
            caption("MENÚ", x: 159)
            caption("START", x: 242)
            speakerGrille
                .canvasFrame(x: 298, y: 760, width: 64, height: 36)
        }
        .frame(width: CanvasMapping.canvasSize.width, height: CanvasMapping.canvasSize.height, alignment: .topLeading)
    }

    // MARK: - Cada control

    private func shoulder(_ button: JoypadButton, _ title: String, corners: Corners) -> some View {
        let down = pressed.contains(.button(button))
        let shape = corners.shape
        return Text(title)
            .font(KairoFont.title(18))
            .foregroundStyle(skin.color(.t))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(skin.color(down ? .ln : .s), in: shape)
            .solidShadow(shape, color: skin.color(.sd), depth: 4, pressedDepth: 1, travel: 3, pressed: down)
            .control(label: "Botón \(title)") { onPress(button) }
    }

    private var dpad: some View {
        ZStack(alignment: .topLeading) {
            arm(.up, label: "Arriba", corners: Corners(topLeading: 12, topTrailing: 12, bottomTrailing: 4, bottomLeading: 4))
                .canvasFrame(x: 52, y: 0, width: 52, height: 56)
            arm(.down, label: "Abajo", corners: Corners(topLeading: 4, topTrailing: 4, bottomTrailing: 12, bottomLeading: 12))
                .canvasFrame(x: 52, y: 100, width: 52, height: 56)
            arm(.left, label: "Izquierda", corners: Corners(topLeading: 12, topTrailing: 4, bottomTrailing: 4, bottomLeading: 12))
                .canvasFrame(x: 0, y: 52, width: 56, height: 52)
            arm(.right, label: "Derecha", corners: Corners(topLeading: 4, topTrailing: 12, bottomTrailing: 12, bottomLeading: 4))
                .canvasFrame(x: 100, y: 52, width: 56, height: 52)
            // El centro va encima de las puntas de los brazos.
            Rectangle()
                .fill(skin.color(.s))
                .overlay {
                    Circle().fill(skin.color(.sd)).frame(width: 20, height: 20)
                }
                .canvasFrame(x: 52, y: 52, width: 52, height: 52)
                .accessibilityHidden(true)
        }
        // Los brazos solo se corren con offset, así que el ZStack mide lo que el más grande
        // (56 × 56). Sin este marco arriba a la izquierda, la zona de 156 × 156 lo centraría y la
        // cruceta se dibujaría 50 puntos a la derecha y abajo de donde se toca.
        .frame(width: GBAControlLayout.dpad.width, height: GBAControlLayout.dpad.height, alignment: .topLeading)
    }

    private func arm(_ button: JoypadButton, label: String, corners: Corners) -> some View {
        let down = pressed.contains(.button(button))
        let shape = corners.shape
        return Arrow(direction: button)
            .fill(skin.color(down ? .bg : .m))
            .frame(width: 14, height: 14)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(skin.color(down ? .b : .s), in: shape)
            .solidShadow(shape, color: skin.color(.sd), depth: 4, pressedDepth: 1, travel: 3, pressed: down)
            .control(label: label) { onPress(button) }
    }

    private func face(_ button: JoypadButton, _ title: String, fill: SkinToken, shadow: SkinToken) -> some View {
        let down = pressed.contains(.button(button))
        return Text(title)
            .font(KairoFont.title(28))
            .foregroundStyle(skin.color(.bg))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(skin.color(fill), in: Circle())
            .solidShadow(Circle(), color: skin.color(shadow), depth: 6, pressedDepth: 1, travel: 5, pressed: down)
            .control(label: "Botón \(title)") { onPress(button) }
    }

    /// Select y Start: una píldora de 58 × 20 centrada en su zona de 72 × 44.
    private func mini(_ button: JoypadButton, label: String) -> some View {
        let down = pressed.contains(.button(button))
        let pill = RoundedRectangle(cornerRadius: 10)
        return pill
            .fill(skin.color(.s))
            .solidShadow(pill, color: skin.color(.sd), depth: 3, pressedDepth: 1, travel: 2, pressed: down)
            .frame(width: 58, height: 20)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
            .control(label: label) { onPress(button) }
    }

    private var menuButton: some View {
        let down = pressed.contains(.menu)
        return KairoGlyph(size: 24)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(skin.color(.s), in: Circle())
            .overlay(Circle().strokeBorder(skin.color(.a), lineWidth: 2))
            .solidShadow(Circle(), color: skin.color(.sd), depth: 4, pressedDepth: 1, travel: 3, pressed: down)
            .control(label: "Abrir el menú de pausa", action: onMenu)
    }

    private func caption(_ text: String, x: CGFloat) -> some View {
        Text(text)
            .font(KairoFont.pixel(11))
            .foregroundStyle(skin.color(.m))
            .frame(width: 72)
            .fixedSize(horizontal: false, vertical: true)
            .offset(x: x, y: 724)
            .accessibilityHidden(true)
    }

    /// Puntos de radio 2,5 cada 9 pt, como la rejilla de un parlante.
    private var speakerGrille: some View {
        Canvas { context, size in
            var dots = Path()
            var y: CGFloat = 4.5
            while y + 2.5 <= size.height {
                var x: CGFloat = 4.5
                while x + 2.5 <= size.width {
                    dots.addEllipse(in: CGRect(x: x - 2.5, y: y - 2.5, width: 5, height: 5))
                    x += 9
                }
                y += 9
            }
            context.fill(dots, with: .color(skin.color(.s)))
        }
        .accessibilityHidden(true)
    }

    private func circleRect(_ circle: CircleRegion) -> CGRect {
        CGRect(
            x: circle.center.x - circle.radius, y: circle.center.y - circle.radius,
            width: circle.radius * 2, height: circle.radius * 2)
    }
}

/// Los radios de las cuatro esquinas, en el orden del lienzo.
private struct Corners {
    var topLeading: CGFloat
    var topTrailing: CGFloat
    var bottomTrailing: CGFloat
    var bottomLeading: CGFloat

    var shape: UnevenRoundedRectangle {
        UnevenRoundedRectangle(
            topLeadingRadius: topLeading, bottomLeadingRadius: bottomLeading,
            bottomTrailingRadius: bottomTrailing, topTrailingRadius: topTrailing)
    }
}

/// Un triángulo que apunta hacia la dirección de la cruceta, con los trazos del lienzo (en una
/// caja de 24 × 24).
private struct Arrow: Shape {
    let direction: JoypadButton

    func path(in rect: CGRect) -> Path {
        let corners: [(CGFloat, CGFloat)] =
            switch direction {
            case .up: [(12, 5), (21, 18), (3, 18)]
            case .down: [(12, 19), (3, 6), (21, 6)]
            case .left: [(5, 12), (18, 3), (18, 21)]
            default: [(19, 12), (6, 21), (6, 3)]
            }
        var path = Path()
        path.addLines(corners.map { CGPoint(x: rect.minX + $0.0 * rect.width / 24, y: rect.minY + $0.1 * rect.height / 24) })
        path.closeSubpath()
        return path
    }
}

private extension View {
    /// Una copia sólida de `shape` corrida `depth` hacia abajo; apretado, la vista baja `travel`
    /// y la copia queda a `pressedDepth`.
    func solidShadow(
        _ shape: some Shape, color: Color, depth: CGFloat, pressedDepth: CGFloat, travel: CGFloat, pressed: Bool
    ) -> some View {
        background(shape.fill(color).offset(y: pressed ? pressedDepth : depth))
            .offset(y: pressed ? travel : 0)
    }

    /// Un botón para VoiceOver con el nombre del lienzo.
    func control(label: String, action: @escaping () -> Void) -> some View {
        accessibilityElement(children: .ignore)
            .accessibilityLabel(label)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { action() }
    }

    func canvasFrame(rect: CGRect) -> some View {
        canvasFrame(x: rect.minX, y: rect.minY, width: rect.width, height: rect.height)
    }
}
