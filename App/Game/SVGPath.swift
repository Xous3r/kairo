import SwiftUI

extension Path {
    /// Una figura a partir del atributo `d` de un `<path>` de SVG, para copiar tal cual las
    /// figuras del lienzo. Entiende las órdenes que usa el lienzo: M, L, H, V, Q y Z, y sus
    /// versiones relativas (m, l, h, v, q, z). Después de una orden pueden venir varios grupos de
    /// números seguidos, y un número puede empezar con signo o con punto (`-9`, `.5`). Si
    /// encuentra otra orden o faltan números, la figura termina ahí.
    init(svg data: String) {
        var parser = SVGPathParser(data)
        self = parser.path()
    }
}

private struct SVGPathParser {
    private enum Token {
        case command(Character)
        case number(CGFloat)
    }

    private let tokens: [Token]
    private var index = 0

    init(_ data: String) {
        tokens = Self.tokens(of: data)
    }

    mutating func path() -> Path {
        var path = Path()
        var command: Character?
        var current = CGPoint.zero
        var subpathStart = CGPoint.zero
        while index < tokens.count {
            if case .command(let letter) = tokens[index] {
                index += 1
                command = letter
                if letter == "Z" || letter == "z" {
                    path.closeSubpath()
                    current = subpathStart
                    continue
                }
            }
            guard let letter = command else { return path }
            // En las relativas, cada punto se mide desde el punto actual.
            let origin = letter.isLowercase ? current : .zero
            switch letter {
            case "M", "m":
                guard let point = point(from: origin) else { return path }
                path.move(to: point)
                current = point
                subpathStart = point
                // Los pares que siguen a una M son líneas.
                command = letter == "M" ? "L" : "l"
            case "L", "l":
                guard let point = point(from: origin) else { return path }
                path.addLine(to: point)
                current = point
            case "H", "h":
                guard let x = number() else { return path }
                current = CGPoint(x: origin.x + x, y: current.y)
                path.addLine(to: current)
            case "V", "v":
                guard let y = number() else { return path }
                current = CGPoint(x: current.x, y: origin.y + y)
                path.addLine(to: current)
            case "Q", "q":
                guard let control = point(from: origin), let end = point(from: origin) else { return path }
                path.addQuadCurve(to: end, control: control)
                current = end
            default:
                return path
            }
        }
        return path
    }

    private mutating func number() -> CGFloat? {
        guard index < tokens.count, case .number(let value) = tokens[index] else { return nil }
        index += 1
        return value
    }

    private mutating func point(from origin: CGPoint) -> CGPoint? {
        guard let x = number(), let y = number() else { return nil }
        return CGPoint(x: origin.x + x, y: origin.y + y)
    }

    /// Separa órdenes y números. Un signo empieza un número nuevo; un segundo punto también.
    private static func tokens(of data: String) -> [Token] {
        var tokens: [Token] = []
        var number = ""
        var hasPoint = false
        func finishNumber() {
            defer {
                number = ""
                hasPoint = false
            }
            guard !number.isEmpty else { return }
            var text = number
            if text.hasPrefix(".") { text = "0" + text }
            if text.hasPrefix("-.") { text = "-0" + text.dropFirst() }
            if text.hasPrefix("+.") { text = "0" + text.dropFirst() }
            if let value = Double(text) { tokens.append(.number(CGFloat(value))) }
        }
        for character in data {
            switch character {
            case "0"..."9":
                number.append(character)
            case ".":
                if hasPoint { finishNumber() }
                number.append(character)
                hasPoint = true
            case "-", "+":
                finishNumber()
                number.append(character)
            case _ where character.isLetter:
                finishNumber()
                tokens.append(.command(character))
            default:
                finishNumber()
            }
        }
        finishNumber()
        return tokens
    }
}
