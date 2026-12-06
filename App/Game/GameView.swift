import KairoEmulation
import KairoTheme
import SwiftUI
import UIKit

/// La pantalla de juego (`Jugando.dc.html` y `JugandoHorizontal.dc.html`, versión 16): la
/// carcasa con su circuito, el marco con la imagen del juego, los controles, CARGAR, GUARDAR y
/// la velocidad, los avisos y la Pausa (`Menu.dc.html` y `MenuHorizontal.dc.html`). Mientras
/// está abierta gira con el iPhone. Arranca el juego al aparecer.
struct GameView: View {
    @Environment(\.skin) private var skin
    @Environment(\.displayScale) private var displayScale
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverEnabled
    private let model: GameSessionModel
    private let onClose: () -> Void

    init(model: GameSessionModel, onClose: @escaping () -> Void) {
        self.model = model
        self.onClose = onClose
    }

    var body: some View {
        GeometryReader { geometry in
            let layout = JugandoLayout.forSize(geometry.size)
            ZStack {
                stage(layout)
                    .animation(reduceMotion ? nil : pauseAnimation(layout), value: isPaused)
                // Los toques van a una capa propia sobre el dibujo: así varios dedos a la vez
                // funcionan aunque caigan fuera de un control.
                if model.phase == .playing {
                    ControlsTouchSurface(layout: layout.controls) { tracker, event in
                        model.touchesChanged(tracker, event)
                    }
                }
                // Encima de la capa de toques: cualquier dedo los toca sin soltar la cruceta.
                if showsButtons {
                    buttons(layout)
                }
                toasts(layout)
                pause(layout)
            }
        }
        .background {
            // Lo que quede fuera del lienzo es de la misma carcasa.
            ZStack {
                skin.color(.shd)
                ShellTint()
            }
        }
        .ignoresSafeArea()
        .defersSystemGestures(on: .all)
        .persistentSystemOverlays(.hidden)
        .task {
            await model.start()
        }
        .task(id: model.toast?.id) {
            await dismissToastWhenDue()
        }
        .onAppear {
            OrientationLock.allowRotation(true)
        }
        .onDisappear {
            OrientationLock.allowRotation(false)
        }
        // Al salir de la app o al bajar el centro de control, el juego queda en pausa.
        .onChange(of: scenePhase) { _, phase in
            if phase != .active {
                model.pause()
            }
        }
    }

    private var isPaused: Bool {
        model.phase == .paused
    }

    /// CARGAR, GUARDAR y la velocidad se ven mientras el juego abre y mientras corre.
    private var showsButtons: Bool {
        model.phase == .loading || model.phase == .playing
    }

    /// Vuelve a vertical, cierra el juego y vuelve a Inicio.
    private func close() {
        OrientationLock.allowRotation(false)
        Task {
            await model.exit()
            onClose()
        }
    }

    // MARK: - El dibujo

    /// La carcasa, el marco, la imagen y los controles. En pausa el marco toma su tamaño de
    /// Pausa y la imagen queda oscurecida con "PAUSA".
    private func stage(_ layout: JugandoLayout) -> some View {
        let paused = isPaused
        let screen = paused ? layout.pause.screen : layout.screen
        let title: String =
            layout.isHorizontal ? "Jugando \(model.displayName), en horizontal" : "Jugando \(model.displayName)"
        return CanvasStage(canvasSize: layout.canvasSize) { mapping in
            ZStack(alignment: .topLeading) {
                // Solo para VoiceOver: el título de la pantalla.
                Text(title)
                    .font(.system(size: 1))
                    .foregroundStyle(.clear)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("titulo.jugando")
                    .canvasFrame(x: 0, y: 0, width: 1, height: 1)

                ShellView(
                    guts: paused ? layout.pause.guts : layout.guts, grill: paused ? nil : layout.grill,
                    canvasSize: layout.canvasSize)

                BezelView(corners: paused ? layout.pause.bezelCorners : layout.bezelCorners)
                    .canvasFrame(paused ? layout.pause.bezel : layout.bezel)

                wordmark(layout, paused: paused)

                GameScreenView(mailbox: model.runner.mailbox, pixelScale: displayScale * mapping.scale)
                    .gameScreenFrame(size: screen.size)
                    .overlay {
                        if paused {
                            PausedScreenCover()
                                .clipShape(RoundedRectangle(cornerRadius: 6))
                                .transition(AnyTransition.opacity.animation(.easeOut(duration: 0.35)))
                        }
                    }
                    .modifier(ScreenTurnOn())
                    .canvasFrame(screen)

                if paused, let subtitle = layout.pause.subtitle {
                    // En horizontal, el nombre del juego va debajo de la pantalla. VoiceOver lo
                    // lee en el panel.
                    Text("\(model.displayName) · Game Boy Advance")
                        .font(.custom(KairoFont.Text.semibold.rawValue, fixedSize: 14))
                        .foregroundStyle(skin.color(.m))
                        .lineLimit(1)
                        .frame(width: subtitle.width, height: subtitle.height, alignment: .leading)
                        .offset(x: subtitle.minX, y: subtitle.minY)
                        .accessibilityHidden(true)
                }

                if case .failed(let message) = model.phase {
                    failureCard(message)
                        .canvasFrame(layout.isHorizontal ? Self.horizontalFailure : Self.verticalFailure)
                } else if !paused {
                    GBAControlsView(
                        layout: layout, pressed: model.pressed, onMenu: { model.pause() }, onPress: { model.tap($0) })
                }
            }
        }
    }

    /// Luz, KAIRO y GBA: en el encabezado del marco en vertical, abajo a la izquierda en
    /// horizontal y arriba del marco en pausa, con la luz del color A.
    private func wordmark(_ layout: JugandoLayout, paused: Bool) -> some View {
        let rect = paused ? layout.pause.header : (layout.header ?? layout.wordmark ?? .zero)
        let centered = layout.isHorizontal && !paused
        return GameWordmark(led: paused ? .a : .b)
            .frame(width: rect.width, height: rect.height, alignment: centered ? .center : .leading)
            .offset(x: rect.minX, y: rect.minY)
    }

    /// Dónde va el aviso de error si el juego no abrió: en lugar de los controles en vertical y
    /// sobre la pantalla en horizontal.
    private static let verticalFailure = CGRect(x: 20, y: 438, width: 350, height: 340)
    private static let horizontalFailure = CGRect(x: 234, y: 30, width: 376, height: 300)

    /// Cuando el juego no abrió.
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

    /// La hoja sube (o el panel entra desde la derecha) con la curva del lienzo; al volver al
    /// juego se va más rápido.
    private func pauseAnimation(_ layout: JugandoLayout) -> Animation {
        isPaused
            ? .timingCurve(0.2, 0.9, 0.3, 1.04, duration: layout.isHorizontal ? 0.5 : 0.55)
            : .timingCurve(0.2, 0.8, 0.2, 1, duration: 0.3)
    }

    // MARK: - Lo que se toca encima de la capa de toques

    /// En vertical, los FPS y la velocidad van a la derecha del encabezado; en horizontal, la
    /// velocidad va entre CARGAR y GUARDAR y los FPS en la esquina de la pantalla.
    private func buttons(_ layout: JugandoLayout) -> some View {
        CanvasStage(canvasSize: layout.canvasSize) { _ in
            ZStack(alignment: .topLeading) {
                if let header = layout.header {
                    HStack(spacing: 10) {
                        fpsTag
                        speedButton
                    }
                    .frame(width: header.width, height: header.height, alignment: .trailing)
                    .offset(x: header.minX, y: header.minY)
                } else {
                    fpsTag
                        .offset(x: layout.screen.minX + 8, y: layout.screen.minY + 8)
                }
                if let speed = layout.speed {
                    speedButton
                        .fixedSize()
                        .position(x: speed.x, y: speed.y + 22)
                }
                QuickButton(.load) {
                    Task { await model.quickLoad() }
                }
                .fixedSize()
                .offset(x: layout.quickLoad.x, y: layout.quickLoad.y)
                QuickButton(.save) {
                    Task { await model.quickSave() }
                }
                .fixedSize()
                .frame(width: 200, height: 44, alignment: .trailing)
                .offset(x: layout.quickSave.x - 200, y: layout.quickSave.y)
            }
        }
    }

    private var speedButton: some View {
        SpeedButton(speed: model.speed) {
            model.cycleSpeed()
        }
    }

    /// Solo se mira: los dedos que caen encima siguen llegando a los controles.
    private var fpsTag: some View {
        FPSTag(fpsText: { model.fpsText })
            .fixedSize()
            .allowsHitTesting(false)
    }

    // MARK: - Avisos

    /// El aviso de arriba: baja 10 puntos mientras aparece y sube mientras se va. En pausa
    /// horizontal va sobre la pantalla, que se corrió a la izquierda.
    private func toasts(_ layout: JugandoLayout) -> some View {
        let top =
            isPaused && layout.isHorizontal
            ? CGPoint(x: layout.pause.screen.midX, y: layout.pause.screen.minY + 14) : layout.toastCenter
        return CanvasStage(canvasSize: layout.canvasSize) { _ in
            ZStack(alignment: .topLeading) {
                if let toast = model.toast {
                    GameToastView(toast: toast) {
                        Task { await model.undoQuickLoad() }
                    }
                    .position(x: top.x, y: top.y + 17)
                    .id(toast.id)
                    .transition(
                        reduceMotion ? AnyTransition.opacity : AnyTransition.opacity.combined(with: .offset(y: -10)))
                }
            }
            // Entra en 0,35 s y se va en 0,7 s, como en el lienzo.
            .animation(
                model.toast == nil ? Animation.easeIn(duration: 0.7) : Animation.easeOut(duration: 0.35),
                value: model.toast?.id)
        }
    }

    /// Lo anuncia a VoiceOver y lo quita a su tiempo: 3,7 s y 0,7 s para irse (4,4 s, como el
    /// lienzo). El que ofrece Deshacer queda 6 s, para alcanzar a leerlo y llevar el dedo hasta
    /// arriba; con VoiceOver, 10 s. Un aviso nuevo corta la espera del anterior.
    private func dismissToastWhenDue() async {
        guard let toast = model.toast else { return }
        UIAccessibility.post(notification: .announcement, argument: toast.message)
        let visible: Duration =
            toast.offersUndo ? (voiceOverEnabled ? .seconds(10) : .seconds(6)) : .milliseconds(3_700)
        do {
            try await Task.sleep(for: visible)
        } catch {
            return
        }
        model.dismissToast(toast.id)
    }

    // MARK: - Pausa

    private func pause(_ layout: JugandoLayout) -> some View {
        CanvasStage(canvasSize: layout.canvasSize) { _ in
            ZStack(alignment: .topLeading) {
                if isPaused {
                    PauseSheet(model: model, isHorizontal: layout.isHorizontal, onExit: close)
                        .canvasFrame(layout.pause.sheet)
                        .transition(sheetTransition(layout))
                }
            }
            .animation(reduceMotion ? Animation.easeOut(duration: 0.2) : pauseAnimation(layout), value: isPaused)
        }
    }

    /// Desde abajo, el 110 % de su alto (vertical), o desde la derecha, el 110 % de su ancho
    /// (horizontal). Con "Reducir movimiento", solo aparece.
    private func sheetTransition(_ layout: JugandoLayout) -> AnyTransition {
        if reduceMotion {
            return .opacity
        }
        let sheet = layout.pause.sheet
        return layout.isHorizontal ? .offset(x: sheet.width * 1.1) : .offset(y: sheet.height * 1.1)
    }
}

/// `.crt`: al abrir el juego, la pantalla se prende como una tele vieja. Desde 0,2 s es una
/// línea encendida; a los 0,63 s se abre hasta su alto y el brillo baja hasta apagarse a los
/// 1,15 s. Con "Reducir movimiento" la pantalla ya está abierta.
private struct ScreenTurnOn: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// 0: una línea; 1: abierta y todavía brillante; 2: como siempre.
    @State private var step = 0

    func body(content: Content) -> some View {
        let open = reduceMotion || step >= 1
        content
            .overlay {
                Color.white
                    .opacity(reduceMotion ? 0 : [0.9, 0.35, 0][step])
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
            .scaleEffect(x: 1, y: open ? 1 : 0.006)
            .task {
                guard !reduceMotion, step == 0 else { return }
                let curve = { (duration: Double) in Animation.timingCurve(0.2, 0.8, 0.2, 1, duration: duration) }
                do {
                    try await Task.sleep(for: .milliseconds(630))
                    withAnimation(curve(0.285)) { step = 1 }
                    try await Task.sleep(for: .milliseconds(285))
                    withAnimation(curve(0.24)) { step = 2 }
                } catch {
                    step = 2
                }
            }
    }
}
