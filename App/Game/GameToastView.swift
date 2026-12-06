import KairoTheme
import SwiftUI

/// Un aviso corto arriba de la pantalla del juego, como el `.toast` del lienzo: alto 34, fondo
/// casi negro, borde B, un ícono de listo o de información, el mensaje y, si se puede, Deshacer.
struct GameToastView: View {
    @Environment(\.skin) private var skin
    private let toast: GameToast
    private let onUndo: () -> Void

    init(toast: GameToast, onUndo: @escaping () -> Void) {
        self.toast = toast
        self.onUndo = onUndo
    }

    var body: some View {
        HStack(spacing: 8) {
            icon
                .accessibilityHidden(true)
            Text(toast.message)
                .font(.custom(KairoFont.Text.bold.rawValue, fixedSize: 13))
                .foregroundStyle(skin.color(.t))
                .lineLimit(1)
                .fixedSize()
            if toast.offersUndo {
                Button("Deshacer", action: onUndo)
                    .buttonStyle(UndoButtonStyle())
                    .padding(.trailing, -8)
            }
        }
        .padding(.horizontal, 14)
        .frame(height: 34)
        .background(Color(hex: 0x050816).opacity(0.92), in: Capsule())
        .overlay(Capsule().strokeBorder(skin.color(.b), lineWidth: 1).allowsHitTesting(false))
        .fixedSize()
    }

    @ViewBuilder private var icon: some View {
        if toast.isInfo {
            ZStack {
                Circle()
                    .stroke(skin.color(.b), lineWidth: 2.6)
                    .frame(width: 18, height: 18)
                Path(svg: "M12 11v6M12 7.5v.5")
                    .stroke(skin.color(.b), style: StrokeStyle(lineWidth: 2.6, lineCap: .round))
                    .frame(width: 24, height: 24)
            }
            .frame(width: 24, height: 24)
            .scaleEffect(16 / 24)
            .frame(width: 16, height: 16)
        } else {
            Path(svg: "M5 12l5 5 9-10")
                .stroke(skin.color(.b), style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                .frame(width: 24, height: 24)
                .scaleEffect(14 / 24)
                .frame(width: 14, height: 14)
        }
    }
}

/// `.undo`: una píldora B de alto 26 que se toca en 44 de alto.
private struct UndoButtonStyle: ButtonStyle {
    @Environment(\.skin) private var skin

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.custom(KairoFont.Text.extraBold.rawValue, fixedSize: 12))
            .foregroundStyle(skin.color(.bg))
            .padding(.horizontal, 10)
            .frame(height: 26)
            .background(skin.color(.b), in: RoundedRectangle(cornerRadius: 13))
            .opacity(configuration.isPressed ? 0.8 : 1)
            .contentShape(Rectangle().inset(by: -9))
    }
}
