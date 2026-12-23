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
        XCTAssertTrue(app.buttons["Empezar"].waitForNonExistence(timeout: 5))
        foto("u7-fin")
    }

    func testMejorNoLlevaAlInicio() {
        abrir("pausa")
        tocar("Mejor no")
        foto("p1-frenado", espera: 0.5)
        let salio = app.wait(for: .runningBackground, timeout: 10) || app.state == .runningBackgroundSuspended
        XCTAssertTrue(salio, "Freno no se fue a la pantalla de inicio")
        app.activate()
        XCTAssertTrue(app.buttons["Listo"].waitForNonExistence(timeout: 6), "La pausa se quedó pegada al volver")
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
        XCTAssertTrue(app.buttons["Entrar 10 min"].waitForNonExistence(timeout: 6))
    }

    func testSesionDeEnfoque() {
        abrir("tecnicas")
        foto("e1-tecnicas")
        app.buttons.matching(NSPredicate(format: "label CONTAINS 'A tu medida'")).firstMatch.tap()
        foto("e2-personal")
        app.buttons.matching(NSPredicate(format: "label CONTAINS 'Pomodoro'")).firstMatch.tap()
        tocar("Empezar 25 min")
        tocar("Me distraje")
        foto("e3-distraccion")
        tocar("Ruido")
        let parar = app.buttons["Mantén presionado para parar"].firstMatch
        XCTAssertTrue(parar.waitForExistence(timeout: 6))
        parar.tap()
        XCTAssertFalse(app.buttons["Terminar la sesión"].waitForExistence(timeout: 2), "Un toque corto paró el bloque")
        parar.press(forDuration: 3.8)
        foto("e4-parar")
        tocar("Pasar al descanso")
        foto("e5-descanso")
        tocar("Empezar bloque 2")
        XCTAssertTrue(app.staticTexts["Bloque 2"].waitForExistence(timeout: 6))
    }

    func testBloqueCompletado() {
        abrir("bloquefin")
        XCTAssertTrue(app.buttons["Descansar 15 min"].waitForExistence(timeout: 15), "El bloque 4 debe dar descanso largo")
        foto("e6-completado", espera: 0.6)
        tocar("Descansar 15 min")
        XCTAssertTrue(app.staticTexts["Descanso largo"].waitForExistence(timeout: 6))
    }

    func testRespiracion() {
        abrir("tecnicas")
        tocar("Respiración 4-7-8")
        foto("r1-inicio")
        tocar("2 ciclos")
        tocar("Comenzar")
        foto("r2-inhala", espera: 1.5)
        foto("r3-sosten", espera: 5)
        foto("r4-exhala", espera: 7)
        XCTAssertTrue(app.buttons["Listo"].waitForExistence(timeout: 45), "La respiración no terminó")
        foto("r5-fin")
        tocar("Listo")
        XCTAssertTrue(app.buttons["Empezar 25 min"].waitForExistence(timeout: 6))
    }

    func testGaleriaDeWidgets() {
        abrir("ajustes")
        tocar("Widgets")
        foto("w1")
        XCTAssertFalse(app.staticTexts["Esta instalación no comparte datos con los widgets"].exists)
        for i in 2...5 {
            app.swipeUp()
            foto("w\(i)")
        }
        abrir("bloquecorto")
        tocar("Widgets")
        foto("w6-corriendo")
    }

    /// Pone los widgets en la pantalla de inicio de verdad. El diálogo de iOS cambia entre versiones:
    /// si algo no aparece, deja la foto y sigue.
    func testWidgetsEnLaPantallaDeInicio() {
        abrir("bloquecorto")
        Thread.sleep(forTimeInterval: 2)
        let casa = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        XCUIDevice.shared.press(.home)
        Thread.sleep(forTimeInterval: 2)
        func poner(_ paginas: Int, _ nombre: String) {
            casa.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.62)).press(forDuration: 2)
            guard casa.buttons["Edit"].waitForExistence(timeout: 6) else { return foto("h-sin-editar-\(nombre)") }
            casa.buttons["Edit"].tap()
            guard casa.buttons["Add Widget"].waitForExistence(timeout: 5) else { return foto("h-sin-menu-\(nombre)") }
            casa.buttons["Add Widget"].tap()
            let buscar = casa.searchFields.firstMatch
            guard buscar.waitForExistence(timeout: 10) else { return foto("h-sin-buscar-\(nombre)") }
            buscar.tap()
            buscar.typeText("Freno")
            Thread.sleep(forTimeInterval: 2)
            foto("h-galeria-\(nombre)")
            let fila = casa.descendants(matching: .any).matching(NSPredicate(format: "label == 'Freno' AND elementType != 49")).allElementsBoundByIndex.last
            guard let fila, fila.isHittable else { return foto("h-sin-fila-\(nombre)") }
            fila.tap()
            Thread.sleep(forTimeInterval: 2)
            for _ in 0..<paginas {
                casa.swipeLeft()
                Thread.sleep(forTimeInterval: 0.8)
            }
            foto("h-vista-\(nombre)")
            let agregar = casa.buttons.matching(NSPredicate(format: "label CONTAINS 'Add Widget'")).firstMatch
            guard agregar.waitForExistence(timeout: 5) else { return foto("h-sin-agregar-\(nombre)") }
            agregar.tap()
            Thread.sleep(forTimeInterval: 2)
            XCUIDevice.shared.press(.home)
            Thread.sleep(forTimeInterval: 2)
        }
        poner(1, "1")
        poner(3, "2")
        foto("h1-inicio", espera: 4)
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
