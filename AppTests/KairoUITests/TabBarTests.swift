import XCTest

/// Las pestañas en el orden de la barra: lo que dice el botón, el nombre del título de su
/// pantalla (`titulo.<id>`) y el título de su tarjeta vacía.
private let screens: [(tab: String, id: String, card: String?)] = [
    ("Inicio", "inicio", "Todavía no hay juegos"),
    ("Colección", "coleccion", "Tu colección está vacía"),
    ("Skins", "skins", "Las skins llegan pronto"),
    ("Ajustes", "ajustes", nil),
]

@MainActor
final class TabBarTests: XCTestCase {
    private func launchedApp() -> XCUIApplication {
        let app = XCUIApplication()
        app.launch()
        return app
    }

    func testFourTabsWithInicioSelected() {
        let app = launchedApp()
        for screen in screens {
            XCTAssertTrue(
                app.buttons[screen.tab].waitForExistence(timeout: UIWait.step), "falta la pestaña \(screen.tab)")
        }
        XCTAssertTrue(app.buttons["Inicio"].isSelected, "Inicio no está elegida al abrir")
        XCTAssertFalse(app.buttons["Importar un juego"].exists, "el botón de importar todavía no va")
    }

    func testEachTabShowsItsScreen() {
        let app = launchedApp()
        for (index, screen) in screens.enumerated() {
            let button = app.buttons[screen.tab]
            XCTAssertTrue(button.waitForExistence(timeout: UIWait.step), "falta la pestaña \(screen.tab)")
            button.tap()
            XCTAssertTrue(
                app.staticTexts["titulo.\(screen.id)"].waitForExistence(timeout: UIWait.step),
                "no se ve el título de \(screen.tab)")
            XCTAssertTrue(button.isSelected, "\(screen.tab) no quedó elegida")
            if let card = screen.card {
                XCTAssertTrue(app.staticTexts[card].exists, "falta la tarjeta «\(card)»")
            }
            let screenshot = XCTAttachment(screenshot: app.screenshot())
            screenshot.name = "0\(index + 1)-\(screen.id)"
            screenshot.lifetime = .keepAlways
            add(screenshot)
        }
    }

    func testTabBarSitsAboveTheHomeIndicator() {
        let app = launchedApp()
        let window = app.windows.firstMatch.frame
        for screen in screens {
            let button = app.buttons[screen.tab]
            XCTAssertTrue(button.waitForExistence(timeout: UIWait.step), "falta la pestaña \(screen.tab)")
            let frame = button.frame
            XCTAssertLessThanOrEqual(frame.maxY, window.maxY - 30, "\(screen.tab) queda encima del indicador de inicio")
            XCTAssertGreaterThanOrEqual(frame.width, 44, "\(screen.tab) mide menos de 44 de ancho")
            XCTAssertGreaterThanOrEqual(frame.height, 44, "\(screen.tab) mide menos de 44 de alto")
        }
    }
}
