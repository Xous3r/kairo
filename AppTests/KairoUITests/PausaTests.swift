import KairoTestSupport
import XCTest

/// El menú de pausa, con la ROM de prueba.
@MainActor
final class PausaTests: XCTestCase {
    /// Abre la app con la ROM de prueba y espera a que el juego esté en pantalla.
    private func playingApp() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment["KAIRO_JUEGO_DE_PRUEBA"] = TestROM.gba().base64EncodedString()
        app.launch()
        XCTAssertTrue(
            app.buttons["Abrir el menú de pausa"].waitForExistence(timeout: UIWait.step), "no apareció el juego")
        return app
    }

    /// Toca el menú donde está dibujado. Encima está la capa de toques, que es la que lo recibe,
    /// así que se toca por coordenada y no por el elemento.
    private func tapMenu(in app: XCUIApplication) {
        app.buttons["Abrir el menú de pausa"].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
    }

    func testMenuOpensPauseAndBackResumes() {
        let app = playingApp()
        tapMenu(in: app)
        XCTAssertTrue(app.staticTexts["Pausa"].waitForExistence(timeout: UIWait.step), "no se abrió la pausa")
        XCTAssertTrue(app.buttons["Volver al juego"].exists, "falta «Volver al juego»")
        XCTAssertTrue(app.buttons["Salir del juego"].exists, "falta «Salir del juego»")
        XCTAssertTrue(app.buttons["Guardar estado ahora"].exists, "falta «Guardar estado ahora»")
        for speed in ["1x", "2x", "4x", "8x"] {
            XCTAssertTrue(app.buttons[speed].exists, "falta la velocidad «\(speed)»")
        }
        XCTAssertTrue(app.buttons["1x"].isSelected, "1x no está elegida")
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "07-pausa"
        screenshot.lifetime = .keepAlways
        add(screenshot)

        app.buttons["Volver al juego"].tap()
        expectation(for: NSPredicate(format: "exists == false"), evaluatedWith: app.staticTexts["Pausa"])
        waitForExpectations(timeout: UIWait.step)
    }

    func testExitReturnsToInicio() {
        let app = playingApp()
        tapMenu(in: app)
        let exit = app.buttons["Salir del juego"]
        XCTAssertTrue(exit.waitForExistence(timeout: UIWait.step), "no se abrió la pausa")
        exit.tap()
        XCTAssertTrue(app.staticTexts["titulo.inicio"].waitForExistence(timeout: UIWait.step), "no volvió a Inicio")
    }

    func testGoingToBackgroundShowsPause() {
        let app = playingApp()
        XCUIDevice.shared.press(.home)
        app.activate()
        XCTAssertTrue(app.buttons["Volver al juego"].waitForExistence(timeout: UIWait.step), "no quedó en pausa")
    }
    /// Elegir 2x en Pausa llega al botón de velocidad del juego.
    func testSpeedFromPause() {
        let app = playingApp()
        tapMenu(in: app)
        let double = app.buttons["2x"]
        XCTAssertTrue(double.waitForExistence(timeout: UIWait.step), "no se abrió la pausa")
        double.tap()
        XCTAssertTrue(double.isSelected, "2x no quedó elegida")
        app.buttons["Volver al juego"].tap()
        XCTAssertTrue(
            app.buttons["Avance rápido: 2x. Toca para cambiar"].waitForExistence(timeout: UIWait.step),
            "el juego no quedó a 2x")
    }

    /// Guardar desde Pausa deja la tarjeta del guardado rápido, con su hora.
    func testSaveFromPauseShowsTheCard() {
        let app = playingApp()
        tapMenu(in: app)
        let save = app.buttons["Guardar estado ahora"]
        XCTAssertTrue(save.waitForExistence(timeout: UIWait.step), "no se abrió la pausa")
        let card = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Cargar el guardado rápido de las "))
        XCTAssertEqual(card.count, 0, "la tarjeta está antes de guardar")
        save.tap()
        XCTAssertTrue(
            card.firstMatch.waitForExistence(timeout: UIWait.step), "no apareció la tarjeta del guardado rápido")
    }

    /// En horizontal, la Pausa es el panel de la derecha.
    func testPauseInLandscape() {
        let app = playingApp()
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }
        let title = app.staticTexts["titulo.jugando"]
        expectation(for: NSPredicate(format: "label == %@", "Jugando Prueba, en horizontal"), evaluatedWith: title)
        waitForExpectations(timeout: UIWait.step)

        tapMenu(in: app)
        XCTAssertTrue(app.staticTexts["Pausa"].waitForExistence(timeout: UIWait.step), "no se abrió la pausa")
        XCTAssertTrue(app.buttons["Volver al juego"].exists, "falta «Volver al juego»")
        XCTAssertTrue(app.buttons["Salir del juego"].exists, "falta «Salir del juego»")
        XCTAssertTrue(app.buttons["Guardar estado ahora"].exists, "falta «Guardar estado ahora»")
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "09-pausa-horizontal"
        screenshot.lifetime = .keepAlways
        add(screenshot)

        app.buttons["Volver al juego"].tap()
        expectation(for: NSPredicate(format: "exists == false"), evaluatedWith: app.staticTexts["Pausa"])
        waitForExpectations(timeout: UIWait.step)
    }

    /// Salir del juego en horizontal deja Inicio en vertical.
    func testExitInLandscapeReturnsToPortrait() {
        let app = playingApp()
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }
        let title = app.staticTexts["titulo.jugando"]
        expectation(for: NSPredicate(format: "label == %@", "Jugando Prueba, en horizontal"), evaluatedWith: title)
        waitForExpectations(timeout: UIWait.step)

        tapMenu(in: app)
        let exit = app.buttons["Salir del juego"]
        XCTAssertTrue(exit.waitForExistence(timeout: UIWait.step), "no se abrió la pausa")
        exit.tap()
        XCTAssertTrue(app.staticTexts["titulo.inicio"].waitForExistence(timeout: UIWait.step), "no volvió a Inicio")

        // El giro de vuelta se anima: se espera a que la ventana quede más alta que ancha.
        let deadline = Date().addingTimeInterval(UIWait.step)
        var size = app.windows.firstMatch.frame.size
        while size.width > size.height, Date() < deadline {
            RunLoop.current.run(until: Date().addingTimeInterval(0.25))
            size = app.windows.firstMatch.frame.size
        }
        XCTAssertGreaterThan(size.height, size.width, "Inicio quedó en horizontal: \(size)")
    }
}
