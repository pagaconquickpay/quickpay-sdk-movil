import XCTest

/// El mismo recorrido de flujos/vuelta.yaml para las apps de iOS (nativa, React Native y Expo).
/// La app ya está instalada; su identificador llega en APP (TEST_RUNNER_APP para xcodebuild).
final class Recorrido: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication(bundleIdentifier: ProcessInfo.processInfo.environment["APP"]!)
        app.launch()
        esperar("sin resultado", 90)
    }

    func testVuelta() {
        // 1. Pagado, con el aviso del sistema «… quiere utilizar … para iniciar sesión».
        tocar("Pagar pagado")
        let aviso = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Continue"]
        XCTAssertTrue(aviso.waitForExistence(timeout: 30), "no salió el aviso de iOS")
        aviso.tap()
        volver()
        esperar("resultado=pagado ref=PRUEBA01 link=lnk_prueba")
        // 2. Rechazado, con sesionPrivada (sin aviso).
        tocar("Pagar rechazado")
        volver()
        esperar("resultado=rechazado ref=PRUEBA01 link=lnk_prueba")
        // 3. La persona cierra la hoja.
        tocar("Pagar rechazado")
        XCTAssertTrue(enlace.waitForExistence(timeout: 60), "no abrió la página\n\(app.debugDescription)")
        let cerrar = app.buttons.matching(NSPredicate(format: "label IN {'Cancel', 'Close', 'Done'}")).firstMatch
        XCTAssertTrue(cerrar.waitForExistence(timeout: 10), "no hay botón de cerrar\n\(app.debugDescription)")
        cerrar.tap()
        esperar("resultado=cancelado ref=null link=null")
        // 4. La app cierra la hoja con cerrar() a los 40 segundos.
        tocar("Pagar y cerrar sola")
        XCTAssertTrue(enlace.waitForExistence(timeout: 38), "no abrió la página")
        esperar("resultado=cancelado ref=null link=null", 60)
    }

    private var enlace: XCUIElement { app.links["Volver a la app"].firstMatch }

    private func volver() {
        XCTAssertTrue(enlace.waitForExistence(timeout: 60), "no abrió la página\n\(app.debugDescription)")
        enlace.tap()
    }

    private func tocar(_ titulo: String) {
        let e = app.descendants(matching: .any)[titulo].firstMatch
        XCTAssertTrue(e.waitForExistence(timeout: 20), "falta \(titulo)\n\(app.debugDescription)")
        e.tap()
    }

    private func esperar(_ texto: String, _ segundos: TimeInterval = 45, linea: UInt = #line) {
        XCTAssertTrue(app.staticTexts[texto].waitForExistence(timeout: segundos), "falta «\(texto)»\n\(app.debugDescription)", line: linea)
    }
}
