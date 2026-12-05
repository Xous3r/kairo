import SwiftUI

/// El menú de pausa (`Menu.dc.html`), con lo de este hito: volver al juego o salir. Oscurece el
/// juego, muestra "PAUSA" y sube una hoja desde abajo.
struct PauseOverlay: View {
    @Environment(\.skin) private var skin
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let subtitle: String
    private let onResume: () -> Void
    private let onExit: () -> Void
    @State private var dimmed = false
    @State private var raised = false
    @State private var titleVisible = true

    /// Alto de la hoja en el lienzo: de y 236 hasta abajo.
    private static let sheetHeight: CGFloat = 844 - 236

    init(subtitle: String, onResume: @escaping () -> Void, onExit: @escaping () -> Void) {
        self.subtitle = subtitle
        self.onResume = onResume
        self.onExit = onExit
    }

    var body: some View {
        let moves = !reduceMotion
        ZStack {
            skin.color(.bg).opacity(0.62)
                .opacity(dimmed || !moves ? 1 : 0)
                .accessibilityHidden(true)
            CanvasStage { _ in
                ZStack(alignment: .topLeading) {
                    pauseTitle
                        .opacity(titleVisible ? 1 : 0)
                        .canvasFrame(x: 0, y: 150, width: 390, height: 36)
                    sheet
                        .offset(y: raised || !moves ? 0 : Self.sheetHeight)
                        .canvasFrame(x: 0, y: 236, width: 390, height: Self.sheetHeight)
                }
            }
        }
        .onAppear {
            guard moves else { return }
            withAnimation(.easeOut(duration: 0.35)) { dimmed = true }
            withAnimation(.timingCurve(0.2, 0.9, 0.3, 1.04, duration: 0.55)) { raised = true }
        }
        .task {
            guard moves else { return }
            await blinkTitle()
        }
    }

    /// "PAUSA" en letra pixel con dos copias de color corridas a los lados.
    private var pauseTitle: some View {
        ZStack {
            pauseText.foregroundStyle(skin.color(.b)).offset(x: -2)
            pauseText.foregroundStyle(skin.color(.a)).offset(x: 2)
            pauseText.foregroundStyle(skin.color(.t))
        }
        .frame(maxWidth: .infinity)
        .accessibilityHidden(true)
    }

    private var pauseText: some View {
        Text("PAUSA")
            .font(KairoFont.pixel(30, .bold))
            .tracking(6)
    }

    /// Parpadea 3 veces, 1 s cada una, desde 0,5 s: medio segundo prendido y medio apagado.
    private func blinkTitle() async {
        let steps: [(delay: Duration, visible: Bool)] = [
            (.milliseconds(1_000), false), (.milliseconds(500), true),
            (.milliseconds(500), false), (.milliseconds(500), true),
            (.milliseconds(500), false), (.milliseconds(500), true),
        ]
        for step in steps {
            do {
                try await Task.sleep(for: step.delay)
            } catch {
                titleVisible = true
                return
            }
            titleVisible = step.visible
        }
    }

    /// La hoja de abajo: manija, título, "Salir del juego" y la barra con "Volver al juego".
    private var sheet: some View {
        VStack(spacing: 0) {
            RoundedRectangle(cornerRadius: 3)
                .fill(skin.color(.lo))
                .frame(width: 40, height: 5)
                .padding(.top, 10)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Pausa")
                        .font(KairoFont.title(26))
                        .foregroundStyle(skin.color(.t))
                        .accessibilityAddTraits(.isHeader)
                    Text(subtitle)
                        .font(KairoFont.text(14, .semibold))
                        .foregroundStyle(skin.color(.m))
                }
                exitButton
            }
            .padding(.horizontal, 20)
            // El contenido empieza en y 28 de la hoja; la manija termina en 15.
            .padding(.top, 13)
            .frame(maxWidth: .infinity, alignment: .leading)
            Spacer(minLength: 0)
            ArcadeButton("Volver al juego", icon: "jugar", action: onResume)
                // 1 de la línea de arriba + 12 de relleno.
                .padding(EdgeInsets(top: 13, leading: 20, bottom: 34, trailing: 20))
                .overlay(alignment: .top) {
                    Rectangle()
                        .fill(skin.color(.t).opacity(0.08))
                        .frame(height: 1)
                        .accessibilityHidden(true)
                }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(alignment: .top) {
            // Más alta que la hoja, para que también cubra lo que quede de pantalla debajo del lienzo.
            UnevenRoundedRectangle(topLeadingRadius: 32, topTrailingRadius: 32)
                .fill(skin.color(.s))
                .frame(height: Self.sheetHeight + 40)
                .shadow(color: skin.color(.bg).opacity(0.6), radius: 30, y: -20)
                .accessibilityHidden(true)
        }
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
    }

    private var exitButton: some View {
        Button(action: onExit) {
            HStack(spacing: 8) {
                Image("salir")
                    .resizable()
                    .frame(width: 18, height: 18)
                    .accessibilityHidden(true)
                Text("Salir del juego")
                    .font(KairoFont.text(15, .extraBold))
            }
            .foregroundStyle(skin.color(.ai))
            .frame(maxWidth: .infinity)
            .frame(height: 48)
            .overlay {
                RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(skin.color(.a), lineWidth: 1.5)
            }
            .contentShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(PressScaleStyle())
    }
}

/// `button:active` del lienzo: al apretar se achica a 0,96.
private struct PressScaleStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.timingCurve(0.2, 0.8, 0.2, 1, duration: 0.16), value: configuration.isPressed)
    }
}
