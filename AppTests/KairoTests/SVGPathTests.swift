import SwiftUI
import Testing

@testable import Kairo

/// Las figuras del lienzo se copian tal cual de su SVG.
@Test func absoluteLinesAndClose() {
    let path = Path(svg: "M0 0H10V10H0Z")
    #expect(path.boundingRect == CGRect(x: 0, y: 0, width: 10, height: 10))
}

@Test func relativeLines() {
    let path = Path(svg: "M20 514h8M24 510v8")
    #expect(path.boundingRect == CGRect(x: 20, y: 510, width: 8, height: 8))
}

/// Después de `l` pueden venir varios pares seguidos, y el signo menos separa números.
@Test func repeatedPairsAfterOneCommand() {
    let path = Path(svg: "M3 5l9 7-9 7z")
    #expect(path.boundingRect == CGRect(x: 3, y: 5, width: 9, height: 14))
}

@Test func decimalsWithoutLeadingZero() {
    let path = Path(svg: "M12 7.5v.5")
    #expect(path.boundingRect == CGRect(x: 12, y: 7.5, width: 0, height: 0.5))
}

/// La cruz de la cruceta tiene las esquinas redondeadas con curvas `Q`.
@Test func quadraticCorners() {
    let cross = Path(svg: "M52 6Q52 0 58 0H98Q104 0 104 6V52H150Q156 52 156 58V98Q156 104 150 104H104V150Q104 156 98 156H58Q52 156 52 150V104H6Q0 104 0 98V58Q0 52 6 52H52Z")
    #expect(cross.boundingRect == CGRect(x: 0, y: 0, width: 156, height: 156))
    #expect(cross.contains(CGPoint(x: 78, y: 78)))
    #expect(!cross.contains(CGPoint(x: 10, y: 10)), "la esquina de arriba a la izquierda está vacía")
}

/// `L` absoluta y la `V` y la `H` después, como en las pistas del circuito.
@Test func absoluteTrace() {
    let path = Path(svg: "M156 434V482L148 490H40")
    #expect(path.boundingRect == CGRect(x: 40, y: 434, width: 116, height: 56))
}
