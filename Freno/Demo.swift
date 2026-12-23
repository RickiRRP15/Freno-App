#if DEBUG
import Foundation

/// Solo para las capturas automáticas en el simulador (`-demo pausa`). No existe en la app que se instala.
@MainActor
enum Demo {
    static var pantalla: String? {
        let a = ProcessInfo.processInfo.arguments
        guard let i = a.firstIndex(of: "-demo"), i + 1 < a.count else { return nil }
        return a[i + 1]
    }

    static var fasePausa: PausaView.Fase? {
        switch pantalla {
        case "elegir": return .eligiendo
        case "frenado": return .frenado
        default: return nil
        }
    }

    static func preparar() {
        guard let pantalla else { return }
        let d = UserDefaults.standard
        d.set(pantalla == "tutorial" ? "" : Ajustes.versionApp, forKey: K.tutorialVisto)
        d.set(22, forKey: K.nocheInicio)
        d.set(6, forKey: K.nocheFin)
        d.set(false, forKey: K.nocheActiva)
        d.set("", forKey: K.salidasConectadas)
        d.set(pantalla == "limite" ? 2 : 10, forKey: K.limite(.instagram))
        d.set(pantalla == "nuevo" ? "" : "instagram,tiktok,youtube", forKey: K.appsActivas)
        Store.shared.aplicar(pantalla == "nuevo" ? DatosGuardados(primerDia: Store.clave(Date())) : datos())

        Habitos.shared.aplicar(pantalla == "nuevo" ? .inicial(hoy: Date()) : habitos())

        let router = Router.shared
        switch pantalla {
        case "limpio": Store.shared.guardarParaPruebas()
        case "progreso": router.pestana = .progreso
        case "apps": router.irAApps()
        case "habitos": router.pestana = .habitos
        case "ajustes": router.pestana = .ajustes
        case "pausa", "elegir", "frenado", "limite": router.prepararPausa(.instagram)
        case "enfoque":
            Store.shared.empezarSesion(.pomodoro)
            router.prepararPausa(.tiktok)
        case "tecnicas": router.pestana = .enfoque
        case "bloque":
            router.pestana = .enfoque
            Store.shared.empezarSesion(.ultradiano)
        case "bloquefin":
            router.pestana = .enfoque
            var g = datos()
            var b = BloqueEnfoque.primero(.pomodoro, Ajustes.plan(.pomodoro), Date().addingTimeInterval(-1497))
            b.numero = 4
            g.bloque = b
            Store.shared.aplicar(g)
        case "bloquecorto":
            var b = BloqueEnfoque.primero(.pomodoro, Ajustes.plan(.pomodoro), Date().addingTimeInterval(-600))
            b.numero = 2
            Store.shared.aplicar({ var g = datos(); g.bloque = b; return g }())
            router.pestana = .ajustes
        case "isla": Store.shared.abrir(.instagram, minutos: 10, exceso: false, motivo: nil)
        case "vencido": Store.shared.abrir(.instagram, minutos: 1, exceso: false, motivo: nil)
        case "recorrido": router.pasoRecorrido = 0
        case "recorrido2":
            router.pasoRecorrido = 3
            router.pestana = .progreso
        default: break
        }
    }

    private static func habitos() -> HistorialHabitos {
        let hoy = Date()
        let inicio = claveDia(HistorialHabitos.fecha(hoy, menos: 100))
        var g = HistorialHabitos.inicial(hoy: hoy)
        for i in g.habitos.indices {
            g.habitos[i].creado = inicio
            g.habitos[i].planes[0].desde = inicio
            // En las capturas todos tocan todos los días, para que no dependan de la fecha.
            if g.habitos[i].id == "ejercicio" { g.habitos[i].planes.append(.init(desde: claveDia(hoy), dias: Habito.todos, meta: 1)) }
        }
        for atras in 1...100 {
            let fecha = HistorialHabitos.fecha(hoy, menos: atras)
            if atras % 17 != 13 { g.anotar("leer", 10 + (atras * 5) % 9, fecha) }
            if g.toca(g.habitos[1], fecha), atras % 23 != 12 { g.anotar("ejercicio", 1, fecha) }
            if atras % 41 != 38 { g.anotar("creatina", 1, fecha) }
        }
        g.anotar("creatina", 1, hoy)
        return g
    }

    private static func datos() -> DatosGuardados {
        let cal = Calendar.current
        var g = DatosGuardados()
        for atras in 0..<32 {
            guard let fecha = cal.date(byAdding: .day, value: -atras, to: Date()) else { continue }
            var s = DiaStats()
            let n = (atras * 7) % 5
            s.aperturas = ["instagram": 2 + n, "tiktok": 1 + n / 2, "youtube": 2]
            s.frenos = ["instagram": 5 + (atras * 3) % 6, "tiktok": 3, "youtube": 1 + n / 2]
            s.minutos = ["instagram": 12 + n * 5, "tiktok": 9 + n, "youtube": 22]
            s.intentos = ["instagram": 9, "tiktok": 5, "youtube": 4]
            s.horas = ["8": 2, "12": 3, "13": 2, "17": 1, "20": 3, "21": 4 + n, "22": 8, "23": 5]
            s.distracciones = ["El celular": 2, "Un pensamiento": 1 + n % 2]
            s.motivos = ["Responder": 3, "Aburrimiento": 2 + n, "Costumbre": 1, "Publicar": 1]
            if atras % 3 == 0 {
                s.enfoques = 1
                s.minutosEnfoque = 50
            }
            if atras == 13 || atras == 24 { s.excesos = ["instagram": 2] }
            g.dias[Store.clave(fecha)] = s
        }
        g.primerDia = cal.date(byAdding: .day, value: -31, to: Date()).map { Store.clave($0) }
        g.mejorRacha = 13
        return g
    }
}
#endif
