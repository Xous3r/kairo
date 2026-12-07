import KairoTestSupport
import UIKit
import XCTest

@MainActor
final class JugandoTests: XCTestCase {
    func testPlaysTheTestROM() throws {
        let app = XCUIApplication()
        app.launchEnvironment["KAIRO_JUEGO_DE_PRUEBA"] = TestROM.gba().base64EncodedString()
        app.launch()

        let screen = app.otherElements["pantalla.juego"]
        XCTAssertTrue(screen.waitForExistence(timeout: UIWait.step), "no apareció la pantalla del juego")
        let title = app.staticTexts["titulo.jugando"]
        XCTAssertTrue(title.waitForExistence(timeout: UIWait.step))
        XCTAssertEqual(title.label, "Jugando Prueba")

        // La ROM pinta toda la pantalla de rojo.
        var center = Pixel(red: 0, green: 0, blue: 0)
        let deadline = Date().addingTimeInterval(UIWait.step)
        repeat {
            center = try centerPixel(of: screen.screenshot().image)
            if center.isRed { break }
            RunLoop.current.run(until: Date().addingTimeInterval(0.25))
        } while Date() < deadline
        XCTAssertTrue(center.isRed, "el centro de la pantalla es \(center)")

        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "06-jugando"
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }

    /// Cada control tiene su nombre en español para VoiceOver y se puede tocar (44 × 44 o más).
    func testControlsHaveTheirSpanishNames() {
        let app = XCUIApplication()
        app.launchEnvironment["KAIRO_JUEGO_DE_PRUEBA"] = TestROM.gba().base64EncodedString()
        app.launch()
        XCTAssertTrue(app.buttons["Botón A"].waitForExistence(timeout: UIWait.step), "no aparecieron los controles")
        assertControlsCanBeTouched(in: app)
    }

    /// Al girar el iPhone con el juego abierto, la pantalla pasa a la versión horizontal con
    /// todos los controles; al volver, a la vertical.
    func testRotatesToLandscape() {
        let app = XCUIApplication()
        app.launchEnvironment["KAIRO_JUEGO_DE_PRUEBA"] = TestROM.gba().base64EncodedString()
        app.launch()
        let title = app.staticTexts["titulo.jugando"]
        XCTAssertTrue(title.waitForExistence(timeout: UIWait.step), "no apareció el juego")
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }

        expectation(for: NSPredicate(format: "label == %@", "Jugando Prueba, en horizontal"), evaluatedWith: title)
        waitForExpectations(timeout: UIWait.step)
        assertControlsCanBeTouched(in: app)
        let window = app.windows.firstMatch.frame.size
        XCTAssertGreaterThan(window.width, window.height, "la ventana no giró: \(window)")
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "08-jugando-horizontal"
        screenshot.lifetime = .keepAlways
        add(screenshot)

        XCUIDevice.shared.orientation = .portrait
        expectation(for: NSPredicate(format: "label == %@", "Jugando Prueba"), evaluatedWith: title)
        waitForExpectations(timeout: UIWait.step)
    }

    /// CARGAR avisa que no hay guardado; GUARDAR lo hace; CARGAR vuelve a él y ofrece Deshacer.
    func testQuickSaveAndLoad() {
        let app = XCUIApplication()
        app.launchEnvironment["KAIRO_JUEGO_DE_PRUEBA"] = TestROM.gba().base64EncodedString()
        app.launch()
        let load = app.buttons["Cargar el guardado rápido"]
        let save = app.buttons["Guardar rápido"]
        XCTAssertTrue(load.waitForExistence(timeout: UIWait.step), "falta CARGAR")
        XCTAssertTrue(save.exists, "falta GUARDAR")

        load.tap()
        XCTAssertTrue(app.staticTexts["Sin guardado rápido: toca GUARDAR"].waitForExistence(timeout: UIWait.step))
        save.tap()
        XCTAssertTrue(app.staticTexts["Guardado rápido listo"].waitForExistence(timeout: UIWait.step))
        load.tap()
        XCTAssertTrue(app.staticTexts["Volviste al guardado rápido"].waitForExistence(timeout: UIWait.step))
        let undo = app.buttons["Deshacer"]
        XCTAssertTrue(undo.waitForExistence(timeout: UIWait.step), "falta Deshacer")
        undo.tap()
        XCTAssertTrue(app.staticTexts["Listo: sigues donde estabas"].waitForExistence(timeout: UIWait.step))
    }

    /// El botón de velocidad del encabezado pasa de 1x a 2x.
    func testSpeedButtonCycles() {
        let app = XCUIApplication()
        app.launchEnvironment["KAIRO_JUEGO_DE_PRUEBA"] = TestROM.gba().base64EncodedString()
        app.launch()
        let normal = app.buttons["Avance rápido: 1x. Toca para cambiar"]
        XCTAssertTrue(normal.waitForExistence(timeout: UIWait.step), "falta el botón de velocidad")
        normal.tap()
        XCTAssertTrue(app.buttons["Avance rápido: 2x. Toca para cambiar"].waitForExistence(timeout: UIWait.step))
    }

    /// Los once controles existen con su nombre y miden 44 × 44 o más.
    private func assertControlsCanBeTouched(in app: XCUIApplication, line: UInt = #line) {
        let labels = [
            "Botón L", "Botón R", "Arriba", "Abajo", "Izquierda", "Derecha", "Botón A", "Botón B", "Select", "Start",
            "Abrir el menú de pausa",
        ]
        for label in labels {
            let button = app.buttons[label]
            XCTAssertTrue(button.exists, "falta el botón «\(label)»", line: line)
            let size = button.frame.size
            XCTAssertGreaterThanOrEqual(size.width, 44, "«\(label)» mide \(size.width) de ancho", line: line)
            XCTAssertGreaterThanOrEqual(size.height, 44, "«\(label)» mide \(size.height) de alto", line: line)
        }
    }

    func testInicioOffersToOpenAGame() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.buttons["Abrir un juego de GBA"].waitForExistence(timeout: UIWait.step))
    }
}

private struct Pixel: CustomStringConvertible {
    var red: Int
    var green: Int
    var blue: Int

    var isRed: Bool { red > 180 && green < 90 && blue < 90 }
    var description: String { "R \(red), G \(green), B \(blue)" }
}

/// El color del píxel del centro de una captura.
private func centerPixel(of image: UIImage) throws -> Pixel {
    let cgImage = try XCTUnwrap(image.cgImage)
    var rgba = [UInt8](repeating: 0, count: 4)
    let space = CGColorSpaceCreateDeviceRGB()
    let drawn = rgba.withUnsafeMutableBytes { buffer -> Bool in
        guard
            let context = CGContext(
                data: buffer.baseAddress, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: space,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return false }
        // Corre la imagen para que su píxel del centro caiga en el único píxel del contexto.
        let x = CGFloat(cgImage.width / 2)
        let y = CGFloat(cgImage.height / 2)
        context.draw(cgImage, in: CGRect(x: -x, y: -y, width: CGFloat(cgImage.width), height: CGFloat(cgImage.height)))
        return true
    }
    XCTAssertTrue(drawn)
    return Pixel(red: Int(rgba[0]), green: Int(rgba[1]), blue: Int(rgba[2]))
}
