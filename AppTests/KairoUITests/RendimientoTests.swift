import KairoTestSupport
import XCTest

/// "Mostrar FPS" y el registro de rendimiento.
@MainActor
final class RendimientoTests: XCTestCase {
    private func launch(playing: Bool, arguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += arguments
        if playing {
            app.launchEnvironment["KAIRO_JUEGO_DE_PRUEBA"] = TestROM.gba().base64EncodedString()
        }
        app.launch()
        return app
    }

    func testShowFPSWhilePlaying() {
        let app = launch(playing: true, arguments: ["-kairo.mostrarFPS", "YES"])
        let fps = app.staticTexts["juego.fps"]
        XCTAssertTrue(fps.waitForExistence(timeout: 5), "no apareció el contador de FPS")
        // VoiceOver lee "60 cuadros por segundo" en vez de "60 FPS".
        XCTAssertNotNil(
            fps.label.range(of: #"^\d+ cuadros por segundo$"#, options: .regularExpression), "dice «\(fps.label)»")
    }

    func testAjustesHasShowFPS() {
        let app = launch(playing: false)
        let ajustes = app.buttons["Ajustes"]
        XCTAssertTrue(ajustes.waitForExistence(timeout: 5), "falta la pestaña Ajustes")
        ajustes.tap()
        let toggle = app.switches["Mostrar FPS"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 5), "falta el interruptor Mostrar FPS")
        let before = toggle.value as? String ?? ""
        toggle.tap()
        expectation(for: NSPredicate(format: "value != %@", before), evaluatedWith: toggle)
        waitForExpectations(timeout: 5)
        // Otra vez, para dejarlo como estaba: así no depende del orden de las pruebas.
        toggle.tap()
        expectation(for: NSPredicate(format: "value == %@", before), evaluatedWith: toggle)
        waitForExpectations(timeout: 5)
    }

    /// Cuánto se espera cada paso de `testLogCanBeSharedAfterPlaying`. Las Mac de GitHub a veces
    /// van muy lentas: el 7 de diciembre la app tardó 23 s en abrir y cada búsqueda de un botón
    /// tardaba 1 s, así que 5 s no alcanzaban para salir del juego y abrir Ajustes.
    private static let slowStep: TimeInterval = 15

    func testLogCanBeSharedAfterPlaying() {
        let app = launch(playing: true)
        let menu = app.buttons["Abrir el menú de pausa"]
        XCTAssertTrue(menu.waitForExistence(timeout: Self.slowStep), "no apareció el juego")
        // La capa de toques está encima del dibujo: se toca por coordenada.
        menu.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        let exit = app.buttons["Salir del juego"]
        XCTAssertTrue(exit.waitForExistence(timeout: Self.slowStep), "no se abrió la pausa")
        exit.tap()
        let ajustes = app.buttons["Ajustes"]
        XCTAssertTrue(ajustes.waitForExistence(timeout: Self.slowStep), "no volvió a las pestañas")
        ajustes.tap()
        // Primero Ajustes, así si falla se sabe si fue la pestaña o el registro.
        XCTAssertTrue(app.switches["Mostrar FPS"].waitForExistence(timeout: Self.slowStep), "no se abrió Ajustes")
        XCTAssertTrue(
            app.buttons["Compartir el registro de rendimiento"].waitForExistence(timeout: Self.slowStep),
            "no se puede compartir el registro")
    }
}
