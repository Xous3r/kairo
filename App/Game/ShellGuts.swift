import SwiftUI

/// El circuito que se ve a través de la carcasa transparente, copiado del `<svg class="guts">`
/// de cada tablero del lienzo (versión 16), en puntos de ese lienzo, con los anillos de A y B
/// donde quedaron esos botones. Es blanco y negro con transparencia: el tinte de la skin va
/// encima.
enum ShellGuts: Equatable {
    case jugando, jugandoHorizontal, pausa, pausaHorizontal

    /// Dibuja el circuito en `context`, que está en puntos del lienzo.
    func draw(in context: inout GraphicsContext) {
        for part in parts {
            part.draw(in: &context)
        }
    }

    private var parts: [Part] {
        switch self {
        case .jugando: Self.jugandoParts
        case .jugandoHorizontal: Self.jugandoHorizontalParts
        case .pausa: Self.pausaParts
        case .pausaHorizontal: Self.pausaHorizontalParts
        }
    }

    private static let jugandoParts: [Part] = [
        .board(CGRect(x: 10, y: 426, width: 370, height: 408), radius: 26),
        .ribbon(CGRect(x: 150, y: 412, width: 90, height: 22)),
        .ribbonLines(
            "M156 412v22M164 412v22M172 412v22M180 412v22M188 412v22M196 412v22M204 412v22M212 412v22M220 412v22M228 412v22M236 412v22"
        ),
        .traces(
            "M156 434V482L148 490H40M162 434V488L154 496H46M168 434V494L160 502H52M234 434V482L242 490H350M228 434V488L236 496H344M222 434V494L230 502H338M90 724H112M90 732H120M90 740H112M90 748H120M66 770V784L74 792H248L256 784V730M58 770V790L66 798H254L262 790V730M50 770V796L58 804H260L268 796V730"
        ),
        .vias([
            CGPoint(x: 40, y: 490), CGPoint(x: 46, y: 496), CGPoint(x: 52, y: 502), CGPoint(x: 350, y: 490),
            CGPoint(x: 344, y: 496), CGPoint(x: 338, y: 502), CGPoint(x: 112, y: 724), CGPoint(x: 120, y: 732),
            CGPoint(x: 112, y: 740), CGPoint(x: 120, y: 748),
        ]),
        .ring(CGPoint(x: 100, y: 608), radius: 92), .dashedRing(CGPoint(x: 100, y: 608), radius: 100),
        .ring(CGPoint(x: 333, y: 578), radius: 43), .dashedRing(CGPoint(x: 333, y: 578), radius: 49),
        .ring(CGPoint(x: 264, y: 638), radius: 43), .dashedRing(CGPoint(x: 264, y: 638), radius: 49),
        .pinsAround(CGRect(x: 32, y: 712, width: 56, height: 56), radius: 3),
        .chip(CGRect(x: 34, y: 714, width: 52, height: 52), radius: 4),
        .dot(CGPoint(x: 42, y: 722), radius: 2.5),
        .label("KAIRO", CGPoint(x: 60, y: 744)),
        .pins("M242 702h46M242 728h46"),
        .chip(CGRect(x: 240, y: 704, width: 50, height: 22), radius: 3),
        .chip(CGRect(x: 342, y: 652, width: 32, height: 14), radius: 7),
        .speaker(CGPoint(x: 333, y: 754), radius: 24), .dashedRing(CGPoint(x: 333, y: 754), radius: 14),
        .screws([
            CGPoint(x: 24, y: 514), CGPoint(x: 195, y: 516), CGPoint(x: 366, y: 514), CGPoint(x: 34, y: 804),
            CGPoint(x: 356, y: 804),
        ]),
    ]

    private static let jugandoHorizontalParts: [Part] = [
        .board(CGRect(x: 12, y: 12, width: 184, height: 366), radius: 24),
        .board(CGRect(x: 648, y: 12, width: 184, height: 366), radius: 24),
        .traces(
            "M204 346H52L44 338V290M204 352H46L38 344V296M204 358H40L32 350V302M640 280H804L812 288V334M640 286H798L806 294V340M640 292H792L800 300V346"
        ),
        .vias([
            CGPoint(x: 44, y: 290), CGPoint(x: 38, y: 296), CGPoint(x: 32, y: 302), CGPoint(x: 812, y: 334),
            CGPoint(x: 806, y: 340), CGPoint(x: 800, y: 346),
        ]),
        .ring(CGPoint(x: 124, y: 182), radius: 80),
        .ring(CGPoint(x: 752, y: 154), radius: 40), .dashedRing(CGPoint(x: 752, y: 154), radius: 46),
        .ring(CGPoint(x: 697, y: 212), radius: 40), .dashedRing(CGPoint(x: 697, y: 212), radius: 46),
        .ring(CGPoint(x: 690, y: 318), radius: 18), .ring(CGPoint(x: 752, y: 318), radius: 18),
        .pins("M150 64h36M150 86h36"),
        .chip(CGRect(x: 148, y: 66, width: 40, height: 18), radius: 3),
        .pins("M656 64h36M656 88h36"),
        .chip(CGRect(x: 654, y: 66, width: 40, height: 20), radius: 3),
        .speaker(CGPoint(x: 796, y: 254), radius: 18), .dashedRing(CGPoint(x: 796, y: 254), radius: 10),
        .screws([CGPoint(x: 26, y: 30), CGPoint(x: 26, y: 362), CGPoint(x: 818, y: 30), CGPoint(x: 818, y: 362)]),
    ]

    private static let pausaParts: [Part] = [
        .board(CGRect(x: 10, y: 376, width: 370, height: 458), radius: 26),
        .traces(
            "M156 384V482L148 490H40M162 384V488L154 496H46M234 384V482L242 490H350M228 384V488L236 496H344M66 770V784L74 792H248L256 784V730M58 770V790L66 798H254L262 790V730"
        ),
        .vias([
            CGPoint(x: 40, y: 490), CGPoint(x: 46, y: 496), CGPoint(x: 350, y: 490), CGPoint(x: 344, y: 496),
            CGPoint(x: 66, y: 770), CGPoint(x: 58, y: 770),
        ]),
        .ring(CGPoint(x: 100, y: 608), radius: 92), .dashedRing(CGPoint(x: 100, y: 608), radius: 100),
        .ring(CGPoint(x: 333, y: 578), radius: 43), .ring(CGPoint(x: 264, y: 638), radius: 43),
        .screws([CGPoint(x: 24, y: 814), CGPoint(x: 366, y: 814)]),
    ]

    private static let pausaHorizontalParts: [Part] = [
        .board(CGRect(x: 452, y: 8, width: 384, height: 374), radius: 26),
        .traces("M452 346H804L812 338V290M452 352H810L818 344V296M452 358H816L824 350V302"),
        .vias([CGPoint(x: 812, y: 290), CGPoint(x: 818, y: 296), CGPoint(x: 824, y: 302)]),
        .ring(CGPoint(x: 752, y: 154), radius: 40), .dashedRing(CGPoint(x: 752, y: 154), radius: 46),
        .ring(CGPoint(x: 697, y: 212), radius: 40), .dashedRing(CGPoint(x: 697, y: 212), radius: 46),
        .screws([CGPoint(x: 818, y: 30), CGPoint(x: 470, y: 30)]),
    ]
}

/// Una pieza del circuito, con el estilo de su clase CSS en el lienzo.
private enum Part {
    /// `.pcb`: la placa.
    case board(CGRect, radius: CGFloat)
    /// `.rib`: el cable plano.
    case ribbon(CGRect)
    /// `.ribl`: los hilos del cable plano.
    case ribbonLines(String)
    /// `.tr`: las pistas.
    case traces(String)
    /// `.via`: los agujeros de las pistas.
    case vias([CGPoint])
    /// `.ring`.
    case ring(CGPoint, radius: CGFloat)
    /// `.ring2`: un anillo punteado.
    case dashedRing(CGPoint, radius: CGFloat)
    /// `.pins` sobre un rectángulo: las patas alrededor de un chip.
    case pinsAround(CGRect, radius: CGFloat)
    /// `.pins` sobre líneas: una fila de patas.
    case pins(String)
    /// `.ic`: un chip.
    case chip(CGRect, radius: CGFloat)
    /// `.dot`.
    case dot(CGPoint, radius: CGFloat)
    /// `.lbl`: letra pixel de 6, centrada en `x`, con la base en `y`.
    case label(String, CGPoint)
    /// `.spk`: el parlante.
    case speaker(CGPoint, radius: CGFloat)
    /// `.scw` y `.scx`: tornillos de radio 7 con su cruz.
    case screws([CGPoint])

    func draw(in context: inout GraphicsContext) {
        switch self {
        case .board(let rect, let radius):
            let path = Path(roundedRect: rect, cornerRadius: radius)
            context.fill(path, with: .color(.black.opacity(0.26)))
            context.stroke(path, with: .color(.white.opacity(0.16)), lineWidth: 1.5)
        case .ribbon(let rect):
            context.fill(Path(roundedRect: rect, cornerRadius: 2), with: .color(.white.opacity(0.14)))
        case .ribbonLines(let data):
            context.stroke(Path(svg: data), with: .color(.white.opacity(0.3)), lineWidth: 1.2)
        case .traces(let data):
            context.stroke(
                Path(svg: data), with: .color(.white.opacity(0.4)), style: StrokeStyle(lineWidth: 1.6, lineJoin: .round))
        case .vias(let centers):
            var path = Path()
            for center in centers {
                path.addEllipse(in: Self.circle(center, 2.4))
            }
            context.stroke(path, with: .color(.white.opacity(0.5)), lineWidth: 1.4)
        case .ring(let center, let radius):
            context.stroke(Path(ellipseIn: Self.circle(center, radius)), with: .color(.white.opacity(0.3)), lineWidth: 1.6)
        case .dashedRing(let center, let radius):
            context.stroke(
                Path(ellipseIn: Self.circle(center, radius)), with: .color(.white.opacity(0.2)),
                style: StrokeStyle(lineWidth: 1.2, dash: [3, 4]))
        case .pinsAround(let rect, let radius):
            context.stroke(
                Path(roundedRect: rect, cornerRadius: radius), with: .color(.white.opacity(0.42)),
                style: StrokeStyle(lineWidth: 4, dash: [2, 3]))
        case .pins(let data):
            context.stroke(
                Path(svg: data), with: .color(.white.opacity(0.42)), style: StrokeStyle(lineWidth: 4, dash: [2, 3]))
        case .chip(let rect, let radius):
            let path = Path(roundedRect: rect, cornerRadius: radius)
            context.fill(path, with: .color(.black.opacity(0.72)))
            context.stroke(path, with: .color(.white.opacity(0.22)), lineWidth: 1)
        case .dot(let center, let radius):
            context.fill(Path(ellipseIn: Self.circle(center, radius)), with: .color(.white.opacity(0.4)))
        case .label(let text, let baseline):
            let label = Text(text).font(KairoFont.pixel(6)).foregroundStyle(.white.opacity(0.4))
            // La base de la letra queda 1 punto arriba de su borde de abajo.
            context.draw(label, at: CGPoint(x: baseline.x, y: baseline.y + 1), anchor: .bottom)
        case .speaker(let center, let radius):
            let path = Path(ellipseIn: Self.circle(center, radius))
            context.fill(path, with: .color(.black.opacity(0.4)))
            context.stroke(path, with: .color(.white.opacity(0.25)), lineWidth: 1)
        case .screws(let centers):
            var heads = Path()
            var crosses = Path()
            for center in centers {
                heads.addEllipse(in: Self.circle(center, 7))
                crosses.move(to: CGPoint(x: center.x - 4, y: center.y))
                crosses.addLine(to: CGPoint(x: center.x + 4, y: center.y))
                crosses.move(to: CGPoint(x: center.x, y: center.y - 4))
                crosses.addLine(to: CGPoint(x: center.x, y: center.y + 4))
            }
            context.fill(heads, with: .color(.white.opacity(0.14)))
            context.stroke(heads, with: .color(.white.opacity(0.38)), lineWidth: 1.2)
            context.stroke(crosses, with: .color(.white.opacity(0.5)), style: StrokeStyle(lineWidth: 1.4, lineCap: .round))
        }
    }

    private static func circle(_ center: CGPoint, _ radius: CGFloat) -> CGRect {
        CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
    }
}
