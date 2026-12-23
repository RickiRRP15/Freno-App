import XCTest

/// Usa Freno como lo haría una persona y guarda una captura de cada momento.
final class RecorridoCompleto: XCTestCase {
    private let app = XCUIApplication()

    override func setUp() {
        continueAfterFailure = true
    }

    private func abrir(_ demo: String) {
        app.terminate()
        app.launchArguments = ["-demo", demo]
        app.launch()
    }

    private func foto(_ nombre: String, espera: Double = 1.2) {
        Thread.sleep(forTimeInterval: espera)
        let carpeta = "/tmp/freno-capturas"
        try? FileManager.default.createDirectory(atPath: carpeta, withIntermediateDirectories: true)
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(carpeta)/\(nombre).png"))
    }

    private func tocar(_ texto: String, _ linea: UInt = #line) {
        let boton = app.buttons[texto].firstMatch
        XCTAssertTrue(boton.waitForExistence(timeout: 12), "No aparece «\(texto)»", line: linea)
        if boton.exists { boton.tap() }
    }

    func testTutorialDePrincipioAFin() {
        abrir("tutorial")
        for i in 1...4 {
            foto("t\(i)", espera: 2)
            tocar("Siguiente")
        }
        foto("t5", espera: 4)
        tocar("Conocer la app")
        for i in 1...5 {
            foto("u\(i)", espera: 1.8)
            tocar("Siguiente")
        }
        foto("u6", espera: 1.8)
        tocar("Empezar")
        // Al terminar, iOS pide permiso para los avisos.
        let permiso = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Allow"]
        XCTAssertTrue(permiso.waitForExistence(timeout: 8), "No pidió permiso de avisos")
        if permiso.exists { permiso.tap() }
        XCTAssertTrue(app.staticTexts["Modo enfoque"].waitForExistence(timeout: 5))
    }

    func testMejorNoLlevaAlInicio() {
        abrir("pausa")
        tocar("Mejor no")
        foto("p1-frenado", espera: 0.5)
        let salio = app.wait(for: .runningBackground, timeout: 10) || app.state == .runningBackgroundSuspended
        XCTAssertTrue(salio, "Freno no se fue a la pantalla de inicio")
        app.activate()
        XCTAssertTrue(app.staticTexts["Modo enfoque"].waitForExistence(timeout: 6), "La pausa se quedó pegada al volver")
        foto("p2-vuelta")
    }

    func testElegirMotivoYEntrar() {
        abrir("pausa")
        XCTAssertTrue(app.buttons["Aburrimiento"].waitForExistence(timeout: 30), "La cuenta no terminó")
        XCTAssertFalse(app.buttons["Elige para qué entras"].isEnabled)
        tocar("Aburrimiento")
        foto("p3-excusa")
        tocar("Responder")
        tocar("10 min")
        foto("p4-elegido")
        tocar("Entrar 10 min")
        // En el simulador no está Instagram: tiene que explicarlo, no quedarse mudo.
        XCTAssertTrue(app.alerts.firstMatch.waitForExistence(timeout: 8))
        foto("p5-sin-app")
        app.alerts.buttons["OK"].tap()
        XCTAssertTrue(app.staticTexts["Modo enfoque"].waitForExistence(timeout: 6))
    }

    func testEnfoqueSoloSeRompeManteniendo() {
        abrir("hoy")
        tocar("Empezar")
        let romper = app.buttons["Mantén presionado para terminar"].firstMatch
        XCTAssertTrue(romper.waitForExistence(timeout: 6))
        romper.tap()
        foto("e1-activo")
        XCTAssertTrue(romper.exists, "Un toque corto rompió el enfoque")
        romper.press(forDuration: 3.6)
        XCTAssertTrue(app.buttons["Empezar"].waitForExistence(timeout: 6), "Mantener presionado no lo terminó")
    }

    func testPantallasSecundarias() {
        abrir("limite")
        foto("s1-limite", espera: 3)
        abrir("progreso")
        foto("s2-progreso")
        app.swipeUp()
        foto("s3-progreso")
        app.swipeUp()
        foto("s4-progreso")
        abrir("apps")
        app.staticTexts["Instagram"].firstMatch.tap()
        foto("s5-detalle")
        app.swipeUp()
        foto("s6-detalle")
        abrir("nuevo")
        app.swipeUp()
        tocar("Ver los pasos")
        foto("s7-guia")
        abrir("hoy")
        app.swipeUp()
        foto("s8-hoy-abajo")
        abrir("ajustes")
        app.swipeUp()
        foto("s9-ajustes")
    }
}
