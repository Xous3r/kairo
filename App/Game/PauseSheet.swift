import KairoTheme
import SwiftUI

/// La Pausa, en puntos del lienzo: la hoja de abajo en vertical (`Menu.dc.html`) o el panel de
/// la derecha en horizontal (`MenuHorizontal.dc.html`). Arriba "Pausa"; Estados con Guardar y
/// la tarjeta del guardado rápido; Avance rápido de 1x a 8x; "Salir del juego"; y abajo, fijo,
/// "Volver al juego". Lo que todavía no existe (más ranuras, Rebobinar, Traducir pantalla,
/// filtros, TV y skins) no se muestra.
struct PauseSheet: View {
    @Environment(\.skin) private var skin
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let model: GameSessionModel
    private let isHorizontal: Bool
    private let onExit: () -> Void
    /// Cada parte sube y aparece, una después de otra, al abrir.
    @State private var shown = false
    /// Un momento después de guardar desde acá, Guardar muestra un ✓.
    @State private var justSaved = false

    init(model: GameSessionModel, isHorizontal: Bool, onExit: @escaping () -> Void) {
        self.model = model
        self.isHorizontal = isHorizontal
        self.onExit = onExit
    }

    private var subtitle: String {
        "\(model.displayName) · Game Boy Advance"
    }

    var body: some View {
        ZStack(alignment: .top) {
            ScrollView {
                VStack(alignment: .leading, spacing: isHorizontal ? 16 : 18) {
                    title.modifier(rise(0))
                    states.modifier(rise(1))
                    speeds.modifier(rise(2))
                    exitButton.modifier(rise(3))
                }
                .padding(.horizontal, 16)
                .padding(.top, isHorizontal ? 16 : 4)
                .padding(.bottom, 16)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollIndicators(.hidden)
            // En horizontal la lista llega hasta arriba: que no se salga de las esquinas.
            .clipShape(UnevenRoundedRectangle(topLeadingRadius: isHorizontal ? 30 : 0, topTrailingRadius: isHorizontal ? 30 : 0))
            .padding(.top, isHorizontal ? 0 : 24)
            .padding(.bottom, isHorizontal ? 84 : 92)

            if !isHorizontal {
                Capsule()
                    .fill(.white.opacity(0.22))
                    .frame(width: 40, height: 5)
                    .padding(.top, 10)
                    .accessibilityHidden(true)
            }

            VStack(spacing: 0) {
                Spacer(minLength: 0)
                bottomBar
            }
        }
        .background { sheetBackground }
        // Los botones miden lo que mide el lienzo: la letra crece hasta un punto.
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .onAppear {
            shown = true
        }
    }

    /// `.sheet`: #07080C al 86 % sobre lo de atrás desenfocado, un borde blanco al 9 % y una
    /// sombra grande (hacia arriba la hoja, hacia abajo el panel).
    private var sheetBackground: some View {
        let shape = RoundedRectangle(cornerRadius: 30)
        return shape
            .fill(Color(hex: 0x07080C).opacity(0.86))
            .background(.ultraThinMaterial, in: shape)
            .overlay {
                shape.strokeBorder(.white.opacity(0.09), lineWidth: 1)
            }
            .shadow(color: .black.opacity(0.5), radius: 20, y: isHorizontal ? 12 : -12)
            .accessibilityHidden(true)
    }

    /// `.rise`: desde 16 más abajo y transparente, en 0,5 s, cada parte 60 ms después de la
    /// anterior.
    private func rise(_ index: Int) -> Rise {
        let first = isHorizontal ? 0.2 : 0.22
        return Rise(shown: shown, delay: first + 0.06 * Double(index), animated: !reduceMotion)
    }

    // MARK: - Partes

    /// "Pausa" y, en vertical, el juego debajo. En horizontal el juego se ve debajo de la
    /// pantalla, así que acá solo lo lee VoiceOver.
    @ViewBuilder private var title: some View {
        if isHorizontal {
            Text("Pausa")
                .font(KairoFont.title(24))
                .foregroundStyle(skin.color(.t))
                .accessibilityAddTraits(.isHeader)
                .overlay(alignment: .bottomLeading) {
                    Text(subtitle)
                        .font(.system(size: 1))
                        .foregroundStyle(.clear)
                        .frame(width: 1, height: 1)
                }
        } else {
            VStack(alignment: .leading, spacing: 2) {
                Text("Pausa")
                    .font(KairoFont.title(26))
                    .foregroundStyle(skin.color(.t))
                    .accessibilityAddTraits(.isHeader)
                Text(subtitle)
                    .font(KairoFont.text(14, .semibold))
                    .foregroundStyle(skin.color(.m))
            }
        }
    }

    /// Estados en tres columnas: Guardar y, si hay, la tarjeta del guardado rápido.
    private var states: some View {
        VStack(alignment: .leading, spacing: 6) {
            // Sin "Ver todos" (llega con las ranuras), la fila mide lo que el título.
            heading("Estados")
            HStack(alignment: .top, spacing: 10) {
                saveSlot
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                if let info = model.quickSaveInfo {
                    quickCard(info)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    Color.clear
                        .frame(maxWidth: .infinity)
                        .accessibilityHidden(true)
                }
                Color.clear
                    .frame(maxWidth: .infinity)
                    .accessibilityHidden(true)
            }
            // Las dos del mismo alto.
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// `.slot-new`: borde punteado B, "+" y "Guardar". Guarda el estado rápido.
    private var saveSlot: some View {
        Button {
            Task { await save() }
        } label: {
            VStack(spacing: 8) {
                if justSaved {
                    Circle()
                        .fill(skin.color(.b))
                        .frame(width: 34, height: 34)
                        .overlay {
                            Path(svg: "M5 12l5 5 9-10")
                                .stroke(
                                    skin.color(.bg), style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round)
                                )
                                .frame(width: 24, height: 24)
                                .scaleEffect(18 / 24)
                        }
                        .transition(
                            reduceMotion
                                ? AnyTransition.opacity : AnyTransition.scale(scale: 0.6).combined(with: .opacity))
                    Text("Listo")
                } else {
                    Path(svg: "M12 5v14M5 12h14")
                        .stroke(skin.color(.b), style: StrokeStyle(lineWidth: 2.6, lineCap: .round))
                        .frame(width: 24, height: 24)
                        .scaleEffect(26 / 24)
                        .frame(width: 26, height: 26)
                    Text("Guardar")
                }
            }
            .font(KairoFont.text(13, .extraBold))
            .foregroundStyle(skin.color(.b))
            .padding(8)
            .frame(maxWidth: .infinity, minHeight: 104)
            .background(.white.opacity(0.03), in: RoundedRectangle(cornerRadius: 14))
            .overlay {
                RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(skin.color(.b), style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
            }
            .contentShape(RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(PressScale(scale: 0.96))
        .accessibilityLabel("Guardar estado ahora")
    }

    /// Guarda; si se pudo, el ✓ aparece con un salto y se va a los 1,6 s.
    private func save() async {
        guard await model.quickSave() else { return }
        withAnimation(reduceMotion ? Animation.easeOut(duration: 0.2) : Animation.spring(response: 0.4, dampingFraction: 0.6)) {
            justSaved = true
        }
        try? await Task.sleep(for: .milliseconds(1_600))
        withAnimation(.easeOut(duration: 0.2)) {
            justSaved = false
        }
    }

    /// `.slot` del guardado rápido: la miniatura a 3:2, "RÁPIDO" y la hora. Carga el guardado y
    /// vuelve al juego, donde el aviso ofrece Deshacer.
    private func quickCard(_ info: QuickSaveInfo) -> some View {
        let time = info.date.formatted(date: .omitted, time: .shortened)
        return Button {
            Task {
                await model.quickLoad()
                model.resume()
            }
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                Color.black
                    .aspectRatio(3 / 2, contentMode: .fit)
                    .overlay {
                        if let thumbnail = info.thumbnail {
                            Image(uiImage: thumbnail)
                                .resizable()
                                .scaledToFill()
                        }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                // "RÁPIDO" y la hora en una línea; si no caben, en dos.
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 6) {
                        quickChip(padding: 5)
                        timeText(time)
                    }
                    HStack(spacing: 4) {
                        quickChip(padding: 3)
                        timeText(time)
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        quickChip(padding: 5)
                        timeText(time)
                    }
                }
            }
            .padding(8)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 14))
            .overlay {
                RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(.white.opacity(0.08), lineWidth: 1)
            }
            .contentShape(RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(PressScale(scale: 0.96))
        .accessibilityLabel("Cargar el guardado rápido de las \(time)")
    }

    /// `.chip`: letra pixel de 11 en el color del fondo, sobre el color del texto.
    private func quickChip(padding: CGFloat) -> some View {
        Text("RÁPIDO")
            .font(KairoFont.pixel(11))
            .foregroundStyle(skin.color(.bg))
            .padding(.vertical, 3)
            .padding(.horizontal, padding)
            .background(skin.color(.t), in: RoundedRectangle(cornerRadius: 5))
            .fixedSize()
    }

    private func timeText(_ time: String) -> some View {
        Text(time)
            .font(KairoFont.text(12, .bold))
            .foregroundStyle(skin.color(.m))
            .lineLimit(1)
            .fixedSize()
    }

    /// Avance rápido: cuatro píldoras; la elegida en B.
    private var speeds: some View {
        VStack(alignment: .leading, spacing: 10) {
            heading("Avance rápido")
            HStack(spacing: 8) {
                ForEach([1, 2, 4, 8], id: \.self) { multiplier in
                    speedOption(multiplier)
                }
            }
        }
    }

    private func speedOption(_ multiplier: Int) -> some View {
        let selected = model.speed == multiplier
        return Button {
            model.setSpeed(multiplier)
        } label: {
            Text("\(multiplier)x")
                .font(KairoFont.pixel(13))
                .monospacedDigit()
                .foregroundStyle(selected ? skin.color(.bg) : skin.color(.t))
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .background(selected ? skin.color(.b) : Color(hex: 0x111219), in: Capsule())
                .overlay {
                    Capsule().strokeBorder(selected ? skin.color(.b) : Color.white.opacity(0.14), lineWidth: 1.5)
                }
                .contentShape(Capsule())
        }
        .buttonStyle(PressScale(scale: 0.95))
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    /// `.quit`: alto 48, borde A y letra AI, con el ícono de apagar.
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
                Capsule().strokeBorder(skin.color(.a), lineWidth: 1.5)
            }
            .contentShape(Capsule())
        }
        .buttonStyle(PressScale(scale: 0.97))
    }

    /// La barra de abajo: una línea arriba y "Volver al juego".
    private var bottomBar: some View {
        Button {
            model.resume()
        } label: {
            HStack(spacing: 10) {
                Path(svg: "M7 4v16l13-8z")
                    .fill(skin.color(.bg))
                    .frame(width: 24, height: 24)
                    .scaleEffect(18 / 24)
                    .frame(width: 18, height: 18)
                    .accessibilityHidden(true)
                Text("Volver al juego")
                    .font(KairoFont.text(18, .extraBold))
            }
            .foregroundStyle(skin.color(.bg))
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .contentShape(Capsule())
        }
        .buttonStyle(PlayButtonStyle())
        .padding(EdgeInsets(top: 12, leading: 16, bottom: isHorizontal ? 16 : 24, trailing: 16))
        .frame(maxWidth: .infinity)
        .overlay(alignment: .top) {
            Rectangle()
                .fill(.white.opacity(0.08))
                .frame(height: 1)
                .accessibilityHidden(true)
        }
    }

    /// `.h2`: Chakra Petch de 17.
    private func heading(_ text: String) -> some View {
        Text(text)
            .font(KairoFont.title(17))
            .foregroundStyle(skin.color(.t))
            .accessibilityAddTraits(.isHeader)
    }
}

/// `.rise` del lienzo.
private struct Rise: ViewModifier {
    let shown: Bool
    let delay: Double
    let animated: Bool

    func body(content: Content) -> some View {
        content
            .opacity(shown ? 1 : 0)
            .offset(y: shown ? 0 : 16)
            .animation(animated ? Animation.timingCurve(0.2, 0.8, 0.2, 1, duration: 0.5).delay(delay) : nil, value: shown)
    }
}

/// `.play`: la píldora de 56 con el degradado radial de A ("circle at 30 % 20 %"), una sombra
/// sólida de 5 que al apretar queda en 1 mientras el botón baja 4, una sombra difusa y una luz de
/// 2 arriba por dentro.
private struct PlayButtonStyle: ButtonStyle {
    @Environment(\.skin) private var skin

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        configuration.label
            .background {
                GeometryReader { geometry in
                    let size = geometry.size
                    Capsule().fill(
                        RadialGradient(
                            stops: [
                                .init(color: skin.color(.al), location: 0),
                                .init(color: skin.color(.a), location: 0.45),
                                .init(color: skin.color(.ad), location: 1),
                            ],
                            center: UnitPoint(x: 0.3, y: 0.2), startRadius: 0,
                            // `farthest-corner` de CSS: hasta la esquina de abajo a la derecha.
                            endRadius: (size.width * size.width * 0.49 + size.height * size.height * 0.64).squareRoot()))
                }
            }
            .overlay {
                Crescent(shape: Capsule(), offset: 2, inside: true)
                    .fill(.white.opacity(pressed ? 0.2 : 0.3))
                    .allowsHitTesting(false)
            }
            .background {
                Capsule()
                    .fill(Color(skin[.ad].mixed(with: .black, weight: 0.7)))
                    .offset(y: pressed ? 1 : 5)
            }
            .background {
                // Tapada por el botón: solo se ve su sombra.
                Capsule()
                    .fill(.black)
                    .shadow(color: .black.opacity(0.45), radius: pressed ? 3 : 8, y: pressed ? 3 : 9)
            }
            .offset(y: pressed ? 4 : 0)
            .animation(.timingCurve(0.2, 0.8, 0.2, 1, duration: 0.12), value: pressed)
    }
}
