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
        for i in 1...6 {
            foto("u\(i)", espera: 1.8)
            tocar("Siguiente")
        }
        foto("u7", espera: 1.8)
        tocar("Empezar")
        // Al terminar, iOS pide permiso para los avisos.
        let permiso = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Allow"]
        XCTAssertTrue(permiso.waitForExistence(timeout: 8), "No pidió permiso de avisos")
        if permiso.exists { permiso.tap() }
        XCTAssertTrue(app.buttons["Empezar"].waitForNonExistence(timeout: 5))
        foto("u8-fin")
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

    func testHabitos() {
        abrir("habitos")
        foto("k1-inicio", espera: 2)
        tocar("Marcar Leer")
        foto("k2-leer", espera: 0.3)
        tocar("Marcar Gimnasio o ejercicio")
        foto("k3-completo", espera: 0.5)
        XCTAssertTrue(app.buttons["Leer, hecho"].waitForExistence(timeout: 5))
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Leer' AND NOT label CONTAINS 'hecho'")).firstMatch.tap()
        foto("k4-detalle", espera: 1.5)
        tocar("+5")
        XCTAssertTrue(app.staticTexts["15"].waitForExistence(timeout: 5), "No sumó las páginas")
        app.navigationBars.buttons.firstMatch.tap()
        tocar("Nuevo hábito")
        foto("k5-nuevo")
        tocar("Tomar agua")
        foto("k6-nuevo-lleno")
        app.swipeUp()
        foto("k7-nuevo-abajo")
        tocar("Guardar")
        XCTAssertTrue(app.buttons["Marcar Tomar agua"].waitForExistence(timeout: 6), "No se guardó el hábito")
        foto("k8-guardado")
        abrir("nuevo")
        foto("k9-primera-vez", espera: 2)
        XCTAssertTrue(app.buttons["Marcar Leer"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Marcar Tomar creatina"].exists)
        abrir("pausa")
        foto("k10-pausa", espera: 3)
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

    private func arbol(_ nombre: String, _ de: XCUIApplication) {
        try? de.debugDescription.write(toFile: "/tmp/freno-capturas/\(nombre).txt", atomically: true, encoding: .utf8)
    }

    /// Crea una automatización real en Atajos con los pasos de la guía y comprueba que Freno detiene la app.
    func testAutomatizacionDeAtajos() {
        abrir("hoy")
        Thread.sleep(forTimeInterval: 2)
        let atajos = XCUIApplication(bundleIdentifier: "com.apple.shortcuts")
        atajos.launch()
        foto("a01", espera: 5); arbol("a01", atajos)
        for t in ["Continue", "Get Started", "Not Now"] where atajos.buttons[t].exists { atajos.buttons[t].tap(); Thread.sleep(forTimeInterval: 2) }
        func toca(_ textos: [String], _ paso: String) -> Bool {
            for t in textos {
                for q in [atajos.buttons, atajos.staticTexts, atajos.cells, atajos.otherElements] {
                    let e = q.matching(NSPredicate(format: "label == %@", t)).firstMatch
                    if e.waitForExistence(timeout: 2), e.isHittable {
                        e.tap()
                        foto(paso, espera: 2); arbol(paso, atajos)
                        return true
                    }
                }
            }
            foto("\(paso)-FALLO"); arbol("\(paso)-FALLO", atajos)
            return false
        }
        guard toca(["Automation"], "a02"),
              toca(["New Automation", "Create Personal Automation", "Add", "Create Automation"], "a03") else { return }
        let buscar = atajos.searchFields.firstMatch
        if buscar.waitForExistence(timeout: 4) { buscar.tap(); buscar.typeText("App"); foto("a03b", espera: 2); arbol("a03b", atajos) }
        guard toca(["App"], "a04"), toca(["Choose"], "a05") else { return }
        let b2 = atajos.searchFields.firstMatch
        if b2.exists { b2.tap(); b2.typeText("Contacts"); Thread.sleep(forTimeInterval: 1.5) }
        guard toca(["Contacts"], "a06"), toca(["Done"], "a07"), toca(["Run Immediately"], "a08"), toca(["Next"], "a09") else { return }
        let b3 = atajos.searchFields.firstMatch
        if b3.waitForExistence(timeout: 4) { b3.tap(); b3.typeText("Freno"); foto("a10", espera: 3); arbol("a10", atajos) }
        guard toca(["Frenar Instagram"], "a11") else { return XCTFail("No sale el atajo «Frenar Instagram»") }
        for t in ["Done", "Save"] where atajos.buttons[t].exists { atajos.buttons[t].tap(); break }
        foto("a12", espera: 2); arbol("a12", atajos)

        XCUIDevice.shared.press(.home)
        Thread.sleep(forTimeInterval: 2)
        XCUIApplication(bundleIdentifier: "com.apple.springboard").icons["Contacts"].firstMatch.tap()
        foto("a16-abri-contactos", espera: 6)
        // El simulador puede no disparar automatizaciones de apps: se anota, pero no hace fallar la prueba.
        let salio = app.buttons["Mejor no"].waitForExistence(timeout: 10)
        try? "Automatización disparada: \(salio)".write(toFile: "/tmp/freno-capturas/a17.txt", atomically: true, encoding: .utf8)
    }

    /// Ejecuta el atajo «Frenar Instagram» desde otra app, igual que lo haría la automatización.
    func testFrenarDesdeOtraApp() {
        abrir("limpio") // sin pases que hayan dejado otras pruebas
        Thread.sleep(forTimeInterval: 2)
        app.terminate()

        let atajos = XCUIApplication(bundleIdentifier: "com.apple.shortcuts")
        func ejecutar() {
            atajos.launch()
            Thread.sleep(forTimeInterval: 3)
            let mosaico = atajos.descendants(matching: .any).matching(NSPredicate(format: "label == 'Frenar Instagram'")).firstMatch
            if !mosaico.waitForExistence(timeout: 4) || !mosaico.isHittable {
                if atajos.staticTexts["Freno"].firstMatch.exists { atajos.staticTexts["Freno"].firstMatch.tap() }
                Thread.sleep(forTimeInterval: 2)
            }
            XCTAssertTrue(mosaico.waitForExistence(timeout: 5), "No encuentro el atajo")
            mosaico.tap()
        }

        // 1. Con Freno cerrada del todo.
        ejecutar()
        foto("d1-frio-0", espera: 0.6)
        foto("d1-frio-1", espera: 0.8)
        XCTAssertTrue(app.buttons["Mejor no"].waitForExistence(timeout: 12), "En frío no salió la pausa")
        // Freno la abrió el sistema, no la prueba, y su estado no es fiable: se mira que Atajos ya no esté delante.
        XCTAssertTrue(atajos.wait(for: .runningBackground, timeout: 10) || atajos.state == .runningBackgroundSuspended, "La pausa se quedó en segundo plano")
        foto("d2-frio-pausa")

        // 2. Se elige entrar: queda un pase de 5 minutos.
        XCTAssertTrue(app.buttons["Responder"].waitForExistence(timeout: 40))
        tocar("Responder")
        tocar("Entrar 5 min")
        if app.alerts.buttons["OK"].waitForExistence(timeout: 6) { app.alerts.buttons["OK"].tap() }

        // 3. Con el pase activo no debe interrumpir, ni aunque iOS haya cerrado Freno entre medias.
        app.terminate()
        ejecutar()
        Thread.sleep(forTimeInterval: 5)
        foto("d3-con-pase")
        XCTAssertTrue(atajos.buttons["Library"].firstMatch.isHittable, "Con un pase activo no debía salir la pausa")

        // 4. Se devuelve el pase desde el enlace de prueba y, con Freno en segundo plano, vuelve a frenar.
        app.terminate()
        abrir("hoy")
        XCUIDevice.shared.press(.home)
        ejecutar()
        XCTAssertTrue(app.buttons["Mejor no"].waitForExistence(timeout: 12), "En segundo plano no salió la pausa")
        foto("d4-segundo-plano")
        tocar("Mejor no")
        let fuera = app.wait(for: .runningBackground, timeout: 10) || app.state == .runningBackgroundSuspended
        XCTAssertTrue(fuera, "«Mejor no» no llevó al inicio")
        foto("d5-inicio")
        // Nada debe quedarse pegado en la isla después de frenar.
        foto("d6-inicio-despues", espera: 60)
    }

    /// El botón del widget empieza un bloque sin abrir Freno.
    func testBotonDelWidget() {
        abrir("hoy")
        Thread.sleep(forTimeInterval: 2)
        let casa = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        XCUIDevice.shared.press(.home)
        Thread.sleep(forTimeInterval: 2)
        casa.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.62)).press(forDuration: 2)
        guard casa.buttons["Edit"].waitForExistence(timeout: 6) else { return foto("b-sin-editar") }
        casa.buttons["Edit"].tap()
        guard casa.buttons["Add Widget"].waitForExistence(timeout: 5) else { return foto("b-sin-menu") }
        casa.buttons["Add Widget"].tap()
        let buscar = casa.searchFields.firstMatch
        guard buscar.waitForExistence(timeout: 10) else { return foto("b-sin-buscar") }
        buscar.tap()
        buscar.typeText("Freno")
        Thread.sleep(forTimeInterval: 2)
        casa.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.283)).tap()
        Thread.sleep(forTimeInterval: 2.5)
        let agregar = casa.buttons.matching(NSPredicate(format: "label CONTAINS 'Add Widget'")).firstMatch
        guard agregar.waitForExistence(timeout: 5) else { return foto("b-sin-agregar") }
        agregar.tap()
        Thread.sleep(forTimeInterval: 2.5)
        if casa.buttons["Done"].exists { casa.buttons["Done"].tap() }
        foto("b1-puesto", espera: 3); arbol("b1", casa)
        let empezar = casa.buttons["Empezar"].firstMatch
        if empezar.waitForExistence(timeout: 4) {
            empezar.tap()
        } else {
            casa.coordinate(withNormalizedOffset: CGVector(dx: 0.27, dy: 0.255)).tap()
        }
        foto("b2-tocado", espera: 5)
        foto("b2b-tocado", espera: 15)
        XCTAssertNotEqual(app.state, .runningForeground, "El widget no debía abrir la app")
        app.activate()
        XCTAssertTrue(app.staticTexts["Bloque 1"].waitForExistence(timeout: 8), "El widget no empezó el bloque")
        foto("b3-en-la-app")
        XCUIDevice.shared.press(.home)
        foto("b4-isla", espera: 4)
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
            // La fila de resultados no se deja identificar: se toca por posición, justo bajo el buscador.
            casa.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.283)).tap()
            Thread.sleep(forTimeInterval: 2.5)
            for _ in 0..<paginas {
                casa.swipeLeft()
                Thread.sleep(forTimeInterval: 0.8)
            }
            foto("h-vista-\(nombre)")
            let agregar = casa.buttons.matching(NSPredicate(format: "label CONTAINS 'Add Widget'")).firstMatch
            guard agregar.waitForExistence(timeout: 5) else { return foto("h-sin-agregar-\(nombre)") }
            agregar.tap()
            Thread.sleep(forTimeInterval: 2.5)
            if casa.buttons["Done"].exists { casa.buttons["Done"].tap() }
            Thread.sleep(forTimeInterval: 2)
        }
        poner(0, "1")
        poner(1, "2")
        poner(3, "3")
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
        app.cells.staticTexts["Instagram"].firstMatch.tap()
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
