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
        XCTAssertTrue(app.buttons["Abrir el menú de pausa"].waitForExistence(timeout: 10), "no apareció el juego")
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
        XCTAssertTrue(app.staticTexts["Pausa"].waitForExistence(timeout: 5), "no se abrió la pausa")
        XCTAssertTrue(app.buttons["Volver al juego"].exists, "falta «Volver al juego»")
        XCTAssertTrue(app.buttons["Salir del juego"].exists, "falta «Salir del juego»")
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "07-pausa"
        screenshot.lifetime = .keepAlways
        add(screenshot)

        app.buttons["Volver al juego"].tap()
        expectation(for: NSPredicate(format: "exists == false"), evaluatedWith: app.staticTexts["Pausa"])
        waitForExpectations(timeout: 5)
    }

    func testExitReturnsToInicio() {
        let app = playingApp()
        tapMenu(in: app)
        let exit = app.buttons["Salir del juego"]
        XCTAssertTrue(exit.waitForExistence(timeout: 5), "no se abrió la pausa")
        exit.tap()
        XCTAssertTrue(app.staticTexts["titulo.inicio"].waitForExistence(timeout: 5), "no volvió a Inicio")
    }

    func testGoingToBackgroundShowsPause() {
        let app = playingApp()
        XCUIDevice.shared.press(.home)
        app.activate()
        XCTAssertTrue(app.buttons["Volver al juego"].waitForExistence(timeout: 10), "no quedó en pausa")
    }
}
