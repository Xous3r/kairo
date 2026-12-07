import XCTest

@MainActor
final class AjustesTests: XCTestCase {
    func testAjustesListsTheThreeCores() {
        let app = XCUIApplication()
        app.launch()
        let ajustes = app.buttons["Ajustes"]
        XCTAssertTrue(ajustes.waitForExistence(timeout: UIWait.step), "falta la pestaña Ajustes")
        ajustes.tap()
        for name in ["mGBA", "Nestopia UE", "bsnes"] {
            XCTAssertTrue(app.staticTexts[name].waitForExistence(timeout: UIWait.step), "falta el motor \(name)")
        }
        XCTAssertTrue(app.staticTexts["Kairo no incluye juegos ni BIOS"].exists, "falta el aviso de juegos y BIOS")
        XCTAssertTrue(app.staticTexts["Usa solo copias de juegos que te pertenezcan."].exists, "falta el aviso de copias propias")
        XCTAssertFalse(app.staticTexts["No se pudo cargar"].exists, "algún motor no cargó")
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "05-acerca-de"
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }
}
