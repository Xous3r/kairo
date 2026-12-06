import KairoTheme
import SwiftUI

/// `.ff`: el botón de avance rápido. Dice la velocidad ("1x") y al tocarlo pasa a la siguiente.
struct SpeedButton: View {
    @Environment(\.skin) private var skin
    private let speed: Int
    private let action: () -> Void

    init(speed: Int, action: @escaping () -> Void) {
        self.speed = speed
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Path(svg: "M3 5l9 7-9 7zM12 5l9 7-9 7z")
                    .fill(skin.color(.b))
                    .frame(width: 24, height: 24)
                    .scaleEffect(14 / 24)
                    .frame(width: 14, height: 14)
                Text("\(speed)x")
                    .font(KairoFont.pixel(13))
                    .monospacedDigit()
                    .fixedSize()
            }
            .foregroundStyle(skin.color(.t))
            .padding(.horizontal, 14)
            .frame(height: 44)
            .background(Color(hex: 0x111219), in: Capsule())
            .overlay(Capsule().strokeBorder(.white.opacity(0.14), lineWidth: 1.5))
            .contentShape(Capsule())
        }
        .buttonStyle(PressScale(scale: 0.95))
        .accessibilityLabel("Avance rápido: \(speed)x. Toca para cambiar")
    }
}

/// `.q`: CARGAR o GUARDAR, debajo de la pantalla. Letra pixel en el color secundario, con su
/// flecha; al apretar se aclara y aparece un fondo suave.
struct QuickButton: View {
    enum Kind {
        case load, save
    }

    @Environment(\.skin) private var skin
    private let kind: Kind
    private let action: () -> Void

    init(_ kind: Kind, action: @escaping () -> Void) {
        self.kind = kind
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if kind == .load { icon }
                Text(kind == .load ? "CARGAR" : "GUARDAR")
                    .font(KairoFont.pixel(11))
                    .tracking(1)
                    .fixedSize()
                if kind == .save { icon }
            }
            .padding(.horizontal, 12)
            .frame(height: 44)
            .contentShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(QuickButtonStyle())
        .accessibilityLabel(kind == .load ? "Cargar el guardado rápido" : "Guardar rápido")
    }

    /// Flecha hacia arriba (CARGAR) o hacia abajo (GUARDAR) sobre una línea.
    private var icon: some View {
        Path(svg: kind == .load ? "M12 15V4M7 9l5-5 5 5M5 19h14" : "M12 4v11M7 10l5 5 5-5M5 19h14")
            .stroke(style: StrokeStyle(lineWidth: 2.6, lineCap: .round, lineJoin: .round))
            .frame(width: 24, height: 24)
            .scaleEffect(16 / 24)
            .frame(width: 16, height: 16)
            .accessibilityHidden(true)
    }
}

private struct QuickButtonStyle: ButtonStyle {
    @Environment(\.skin) private var skin

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        configuration.label
            .foregroundStyle(skin.color(pressed ? .t : .m))
            .background(.white.opacity(pressed ? 0.07 : 0), in: RoundedRectangle(cornerRadius: 12))
            .animation(.easeOut(duration: 0.12), value: pressed)
    }
}

/// `button:active` del lienzo: al apretar se achica un poco.
struct PressScale: ButtonStyle {
    var scale: CGFloat = 0.96

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1)
            .animation(.timingCurve(0.2, 0.8, 0.2, 1, duration: 0.12), value: configuration.isPressed)
    }
}
