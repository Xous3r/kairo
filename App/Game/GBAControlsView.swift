import KairoEmulation
import KairoTheme
import SwiftUI

/// Los controles de GBA del lienzo (`Jugando.dc.html` y `JugandoHorizontal.dc.html`, versión
/// 16), en puntos del lienzo de su tablero: los hoyos de la carcasa, L y R, Select y Start, la
/// cruceta, A y B, MENÚ y sus leyendas. Solo dibuja: los dedos los recibe `ControlsTouchSurface`,
/// con el mismo `GBAControlLayout`, así que cada control se dibuja donde se toca.
///
/// Las sombras difusas quedan quietas; al apretar, el botón baja y su sombra sólida se achica,
/// como el `:active` del lienzo. Con VoiceOver, cada control es un botón con su nombre: su acción
/// aprieta el botón un momento (`onPress`) y la del menú llama a `onMenu`.
struct GBAControlsView: View {
    @Environment(\.skin) private var skin
    private let layout: JugandoLayout
    private let pressed: Set<ControlTarget>
    private let onMenu: () -> Void
    private let onPress: (JoypadButton) -> Void

    init(
        layout: JugandoLayout, pressed: Set<ControlTarget>, onMenu: @escaping () -> Void,
        onPress: @escaping (JoypadButton) -> Void = { _ in }
    ) {
        self.layout = layout
        self.pressed = pressed
        self.onMenu = onMenu
        self.onPress = onPress
    }

    private var controls: GBAControlLayout { layout.controls }

    var body: some View {
        ZStack(alignment: .topLeading) {
            ForEach(Array(layout.wells.enumerated()), id: \.offset) { _, well in
                WellView(well: well)
                    .canvasFrame(well.rect)
            }
            shoulder(.l, "L", corners: Corners(22, 12, 12, 22))
                .canvasFrame(controls.l)
            shoulder(.r, "R", corners: Corners(12, 22, 22, 12))
                .canvasFrame(controls.r)
            mini(.select, label: "Select")
                .canvasFrame(controls.select)
            mini(.start, label: "Start")
                .canvasFrame(controls.start)
            dpad
                .canvasFrame(controls.dpad)
            face(.a, fill: .a)
                .canvasFrame(Self.square(around: controls.a))
            face(.b, fill: .b)
                .canvasFrame(Self.square(around: controls.b))
            menuButton
                .canvasFrame(controls.menu)
            ForEach(layout.captions, id: \.text) { caption in
                captionView(caption.text)
                    .canvasFrame(x: caption.origin.x, y: caption.origin.y, width: 64, height: 14)
            }
        }
        .frame(width: layout.canvasSize.width, height: layout.canvasSize.height, alignment: .topLeading)
    }

    // MARK: - Cada control

    /// `.sh`: 120 × 44, degradado de la tarjeta, sombra sólida de 4 que al apretar queda en 1
    /// mientras el botón baja 3.
    private func shoulder(_ button: JoypadButton, _ title: String, corners: Corners) -> some View {
        let down = pressed.contains(.button(button))
        let shape = corners.shape
        return Text(title)
            .font(Self.title(18))
            .foregroundStyle(skin.color(.t))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(
                shape.fill(
                    LinearGradient(
                        stops: [
                            .init(color: Color(skin[.s].mixed(with: .white, weight: 0.8)), location: 0),
                            .init(color: skin.color(.s), location: 0.45),
                            .init(color: skin.color(.sd), location: 1),
                        ], startPoint: .top, endPoint: .bottom))
            )
            .overlay(Crescent(shape: shape, offset: 1, inside: true).fill(.white.opacity(0.22)))
            .pressable(
                shape, solid: Color(hex: 0x05060A), depth: 4, pressedDepth: 1, travel: 3, pressed: down,
                blur: Blur(color: .black.opacity(0.4), radius: 6, y: 6)
            )
            .control(label: "Botón \(title)") { onPress(button) }
    }

    /// `.mini`: una píldora de 36 × 13 en el centro de su zona de 48 × 44.
    private func mini(_ button: JoypadButton, label: String) -> some View {
        let down = pressed.contains(.button(button))
        let pill = RoundedRectangle(cornerRadius: 6.5)
        return pill
            .fill(
                LinearGradient(
                    colors: [Color(skin[.s].mixed(with: .white, weight: 0.78)), skin.color(.sd)], startPoint: .top,
                    endPoint: .bottom)
            )
            .overlay(Crescent(shape: pill, offset: 1, inside: true).fill(.white.opacity(0.2)))
            .pressable(pill, solid: Color(hex: 0x05060A), depth: 3, pressedDepth: 1, travel: 2, pressed: down)
            .frame(width: 36, height: 13)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
            .control(label: label) { onPress(button) }
    }

    /// La cruceta de 156 × 156 del lienzo, agrandada o achicada a lo que mide en este tablero
    /// (en horizontal, al 90 %).
    private var dpad: some View {
        let scale = controls.dpad.width / 156
        return ZStack(alignment: .topLeading) {
            DpadBase()
            arm(.up, label: "Arriba", rect: CGRect(x: 52, y: 0, width: 52, height: 56), corners: Corners(6, 6, 2, 2))
            arm(.down, label: "Abajo", rect: CGRect(x: 52, y: 100, width: 52, height: 56), corners: Corners(2, 2, 6, 6))
            arm(.left, label: "Izquierda", rect: CGRect(x: 0, y: 52, width: 56, height: 52), corners: Corners(6, 2, 2, 6))
            arm(.right, label: "Derecha", rect: CGRect(x: 100, y: 52, width: 56, height: 52), corners: Corners(2, 6, 6, 2))
        }
        .frame(width: 156, height: 156, alignment: .topLeading)
        .scaleEffect(scale)
        .frame(width: controls.dpad.width, height: controls.dpad.height)
    }

    /// `.arm`: transparente; apretado, B al 88 % con un brillo de B alrededor.
    private func arm(_ button: JoypadButton, label: String, rect: CGRect, corners: Corners) -> some View {
        let down = pressed.contains(.button(button))
        let shape = corners.shape
        return shape
            .fill(down ? skin.color(.b).opacity(0.88) : .clear)
            .shadow(color: down ? skin.color(.b).opacity(0.45) : .clear, radius: 8)
            .contentShape(shape)
            .control(label: label) { onPress(button) }
            .canvasFrame(rect)
    }

    /// `.fa` y `.fb`: un círculo con degradado radial desde arriba a la izquierda, sombra sólida
    /// de 5 que al apretar queda en 1 mientras el botón baja 4.
    private func face(_ button: JoypadButton, fill: SkinToken) -> some View {
        let down = pressed.contains(.button(button))
        let region = button == .a ? controls.a : controls.b
        let diameter = region.radius * 2
        let (light, base, dark): (Color, Color, Color) =
            fill == .a
            ? (skin.color(.al), skin.color(.a), skin.color(.ad))
            : (Color(skin[.b].mixed(with: .white, weight: 0.55)), skin.color(.b), skin.color(.bd))
        let shadowToken: SkinToken = fill == .a ? .ad : .bd
        let title = button == .a ? "A" : "B"
        return Text(title)
            .font(Self.title(layout.faceFontSize))
            .foregroundStyle(skin.color(.bg))
            .frame(width: diameter, height: diameter)
            .background(
                Circle().fill(
                    RadialGradient(
                        stops: [
                            .init(color: light, location: 0), .init(color: base, location: 0.45),
                            .init(color: dark, location: 1),
                        ],
                        // "circle at 34% 28%": llega hasta la esquina más lejana de la caja.
                        center: UnitPoint(x: 0.34, y: 0.28), startRadius: 0, endRadius: diameter * 0.9767))
            )
            .overlay(Crescent(shape: Circle(), offset: 2, inside: true).fill(.white.opacity(0.3)))
            .pressable(
                Circle(), solid: Color(skin[shadowToken].mixed(with: .black, weight: 0.7)), depth: 5, pressedDepth: 1,
                travel: 4, pressed: down, blur: Blur(color: .black.opacity(0.45), radius: 8, y: 9)
            )
            .control(label: "Botón \(title)") { onPress(button) }
    }

    /// `.menu-k`: una píldora de 68 × 44 con borde A y la K de Kairo.
    private var menuButton: some View {
        let down = pressed.contains(.menu)
        let pill = Capsule()
        return KairoGlyph(size: 24)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(
                pill.fill(LinearGradient(colors: [Color(hex: 0x1B1D27), Color(hex: 0x0B0C12)], startPoint: .top, endPoint: .bottom))
            )
            .overlay(pill.strokeBorder(skin.color(.a), lineWidth: 2))
            .pressable(
                pill, solid: Color(hex: 0x05060A), depth: 4, pressedDepth: 1, travel: 3, pressed: down,
                blur: Blur(color: .black.opacity(0.4), radius: 6, y: 6)
            )
            .control(label: "Abrir el menú de pausa", action: onMenu)
    }

    /// `.cap`: letra pixel de 10, centrada en 64 de ancho, con una sombra oscura.
    private func captionView(_ text: String) -> some View {
        Text(text)
            .font(KairoFont.pixel(10))
            .tracking(0.5)
            .foregroundStyle(skin.color(.t).opacity(0.88))
            .shadow(color: .black.opacity(0.7), radius: 1, y: 1)
            .fixedSize()
            .frame(width: 64, alignment: .top)
            .accessibilityHidden(true)
    }

    /// La letra de los títulos del lienzo con su tamaño fijo: los controles no crecen con el
    /// tamaño de letra del iPhone.
    private static func title(_ size: CGFloat) -> Font {
        .custom(KairoFont.Title.bold.rawValue, fixedSize: size)
    }

    private static func square(around circle: CircleRegion) -> CGRect {
        CGRect(
            x: circle.center.x - circle.radius, y: circle.center.y - circle.radius, width: circle.radius * 2,
            height: circle.radius * 2)
    }
}

/// La cruz de la cruceta: su sombra sólida, el degradado de la tarjeta con borde claro, el
/// centro y los cuatro triángulos.
private struct DpadBase: View {
    @Environment(\.skin) private var skin
    private static let cross = Path(
        svg:
            "M52 6Q52 0 58 0H98Q104 0 104 6V52H150Q156 52 156 58V98Q156 104 150 104H104V150Q104 156 98 156H58Q52 156 52 150V104H6Q0 104 0 98V58Q0 52 6 52H52Z"
    )
    private static let arrows = Path(svg: "M78 15l7 9H71zM78 141l-7-9h14zM15 78l9-7v14zM141 78l-9 7V71z")

    var body: some View {
        Canvas { context, _ in
            context.fill(Self.cross.offsetBy(dx: 0, dy: 4), with: .color(Color(hex: 0x05060A)))
            context.fill(
                Self.cross,
                with: .linearGradient(
                    Gradient(stops: [
                        .init(color: Color(skin[.s].mixed(with: .white, weight: 0.76)), location: 0),
                        .init(color: skin.color(.s), location: 0.45),
                        .init(color: skin.color(.sd), location: 1),
                    ]), startPoint: CGPoint(x: 78, y: 0), endPoint: CGPoint(x: 78, y: 156)))
            context.stroke(Self.cross, with: .color(.white.opacity(0.14)), lineWidth: 1.5)
            context.fill(Path(ellipseIn: CGRect(x: 66, y: 66, width: 24, height: 24)), with: .color(.black.opacity(0.32)))
            context.fill(Self.arrows, with: .color(skin.color(.m)))
        }
        .frame(width: 156, height: 156)
        // Lo de abajo de la sombra sólida se sale 4 puntos de la caja.
        .accessibilityHidden(true)
    }
}

/// `.well`: un hoyo en la carcasa, con sombra adentro arriba y luz adentro abajo.
private struct WellView: View {
    let well: JugandoLayout.Well

    var body: some View {
        Group {
            if let radius = well.radius {
                hole(RoundedRectangle(cornerRadius: radius))
            } else {
                hole(Circle())
            }
        }
        .accessibilityHidden(true)
    }

    private func hole(_ shape: some Shape) -> some View {
        shape
            .fill(Color(hex: 0x03040C).opacity(0.3).shadow(.inner(color: .black.opacity(0.5), radius: 4, y: 3)))
            .overlay(Crescent(shape: shape, offset: -1.5, inside: true).fill(.white.opacity(0.14)))
            .background(Crescent(shape: shape, offset: 1, inside: false).fill(.white.opacity(0.08)))
    }
}

/// La franja que deja una sombra sin desenfoque corrida `offset` (positivo hacia abajo):
/// adentro de `shape` (`inset` en CSS) o afuera.
struct Crescent<S: Shape>: Shape {
    let shape: S
    let offset: CGFloat
    let inside: Bool

    func path(in rect: CGRect) -> Path {
        let original = shape.path(in: rect)
        let moved = original.offsetBy(dx: 0, dy: offset)
        return inside ? original.subtracting(moved) : moved.subtracting(original)
    }
}

/// Una sombra difusa que queda quieta mientras el botón baja.
private struct Blur {
    var color: Color
    var radius: CGFloat
    var y: CGFloat
}

private extension View {
    /// Un botón que se aprieta: una copia sólida de `shape` corrida `depth` hacia abajo y,
    /// apretado, la vista baja `travel` y la copia queda a `pressedDepth`. La sombra difusa (si
    /// hay) queda quieta y solo se ve alrededor de la figura, así no tapa el hoyo de abajo cuando
    /// el botón baja.
    func pressable(
        _ shape: some Shape, solid: Color, depth: CGFloat, pressedDepth: CGFloat, travel: CGFloat, pressed: Bool,
        blur: Blur? = nil
    ) -> some View {
        self
            .background(shape.fill(solid).offset(y: pressed ? pressedDepth : depth))
            .offset(y: pressed ? travel : 0)
            .background {
                if let blur {
                    shape.fill(.black)
                        .shadow(color: blur.color, radius: blur.radius, y: blur.y)
                        .mask { Surroundings(shape: shape) }
                }
            }
    }

    /// Un botón para VoiceOver con el nombre del lienzo.
    func control(label: String, action: @escaping () -> Void) -> some View {
        accessibilityElement(children: .ignore)
            .accessibilityLabel(label)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { action() }
    }
}

/// Todo lo que rodea a la figura, hasta 40 puntos afuera.
private struct Surroundings<S: Shape>: Shape {
    let shape: S

    func path(in rect: CGRect) -> Path {
        Path(rect.insetBy(dx: -40, dy: -40)).subtracting(shape.path(in: rect))
    }
}
