import SwiftUI

/// El interruptor del lienzo (`.switch`): 52 × 32, borde de 2 y una perilla de 22. Prendido se
/// pinta en B y la perilla se corre 20. Se puede tocar en 68 × 48.
struct KairoSwitch: View {
    @Environment(\.skin) private var skin
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let title: String
    @Binding private var isOn: Bool

    init(_ title: String, isOn: Binding<Bool>) {
        self.title = title
        _isOn = isOn
    }

    var body: some View {
        Button {
            if reduceMotion {
                isOn.toggle()
            } else {
                withAnimation(.timingCurve(0.2, 0.8, 0.2, 1, duration: 0.22)) { isOn.toggle() }
            }
        } label: {
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 16)
                    .fill(skin.color(isOn ? .b : .bg))
                RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(skin.color(isOn ? .b : .lo), lineWidth: 2)
                Circle()
                    .fill(skin.color(isOn ? .bg : .t))
                    .frame(width: 22, height: 22)
                    // 2 del borde y 3 de margen; prendida, 20 más.
                    .offset(x: isOn ? 25 : 5)
            }
            .frame(width: 52, height: 32)
            // La zona táctil crece 8 por lado sin cambiar cuánto ocupa en la fila.
            .frame(width: 68, height: 48)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(-8)
        .accessibilityRepresentation {
            Toggle(title, isOn: $isOn)
        }
    }
}
