import KairoEmulation
import SwiftUI

/// La pantalla de juego (`Jugando.dc.html`): encabezado, marco, la imagen del juego y los
/// controles, con el menú de pausa encima cuando hace falta. Arranca el juego al aparecer.
struct GameView: View {
    @Environment(\.skin) private var skin
    @Environment(\.displayScale) private var displayScale
    @Environment(\.scenePhase) private var scenePhase
    private let model: GameSessionModel
    private let onClose: () -> Void

    init(model: GameSessionModel, onClose: @escaping () -> Void) {
        self.model = model
        self.onClose = onClose
    }

    var body: some View {
        ZStack {
            stage
            // Los toques van a una capa propia sobre todo: así varios dedos a la vez funcionan
            // aunque caigan fuera de un dibujo.
            if model.phase == .playing {
                ControlsTouchSurface { tracker, event in
                    model.touchesChanged(tracker, event)
                }
            }
            if model.phase == .paused {
                PauseOverlay(
                    subtitle: "\(model.displayName) · Game Boy Advance",
                    onResume: { model.resume() },
                    onExit: close)
            }
        }
        .background(skin.color(.bg))
        .ignoresSafeArea()
        .defersSystemGestures(on: .all)
        .task {
            await model.start()
        }
        // Al salir de la app o al bajar el centro de control, el juego queda en pausa.
        .onChange(of: scenePhase) { _, phase in
            if phase != .active {
                model.pause()
            }
        }
    }

    /// Cierra el juego y vuelve a Inicio.
    private func close() {
        Task {
            await model.exit()
            onClose()
        }
    }

    private var stage: some View {
        CanvasStage { mapping in
            ZStack(alignment: .topLeading) {
                // Solo para VoiceOver: el título de la pantalla.
                Text("Jugando \(model.displayName)")
                    .font(.system(size: 1))
                    .foregroundStyle(.clear)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("titulo.jugando")
                    .canvasFrame(x: 0, y: 0, width: 1, height: 1)

                GameHeader(fpsText: { model.fpsText })
                    .canvasFrame(x: 20, y: 54, width: 350, height: 32)

                RoundedRectangle(cornerRadius: 22)
                    .fill(skin.color(.s))
                    .canvasFrame(x: 12, y: 96, width: 366, height: 252)
                    .accessibilityHidden(true)

                GameScreenView(mailbox: model.runner.mailbox, pixelScale: displayScale * mapping.scale)
                    .background(Color.black)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .canvasFrame(x: 24, y: 108, width: 342, height: 228)

                if case .failed(let message) = model.phase {
                    failureCard(message)
                        .canvasFrame(x: 20, y: 380, width: 350, height: 300)
                } else {
                    GBAControlsView(pressed: model.pressed, onMenu: { model.pause() }, onPress: { model.tap($0) })
                        .canvasFrame(x: 0, y: 0, width: 390, height: 844)
                }
            }
        }
    }

    /// En el lugar de los controles, cuando el juego no abrió.
    private func failureCard(_ message: String) -> some View {
        VStack(spacing: 16) {
            Text("No se pudo abrir el juego")
                .font(KairoFont.title(20))
                .foregroundStyle(skin.color(.t))
                .accessibilityAddTraits(.isHeader)
            Text(message)
                .font(KairoFont.text(14, .semibold))
                .foregroundStyle(skin.color(.m))
                .lineSpacing(2)
            ArcadeButton("Volver", icon: "volver", action: close)
        }
        .multilineTextAlignment(.center)
        .padding(EdgeInsets(top: 24, leading: 20, bottom: 22, trailing: 20))
        .frame(maxWidth: .infinity)
        .background(skin.color(.s), in: RoundedRectangle(cornerRadius: 24))
        .frame(maxHeight: .infinity, alignment: .top)
    }
}
