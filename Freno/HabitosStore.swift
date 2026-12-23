import Foundation
import Observation
import UserNotifications

@MainActor
@Observable
final class Habitos {
    static let shared = Habitos()

    private(set) var datos: HistorialHabitos
    private static let clave = "freno.habitos.v1"

    private init() {
        if let data = UserDefaults.standard.data(forKey: Self.clave),
           let guardado = try? JSONDecoder().decode(HistorialHabitos.self, from: data) {
            datos = guardado
        } else {
            datos = .inicial(hoy: Date())
            escribir()
        }
    }

    // MARK: Consultas de hoy

    var pendientesHoy: [Habito] {
        _ = Store.shared.diaActual
        return datos.pendientes(Date())
    }

    /// Un hábito pendiente para proponer en la pausa, o una de las ideas propias.
    func propuesta() -> String {
        pendientesHoy.randomElement()?.propuesta ?? Ajustes.alternativas.randomElement() ?? "Respira"
    }

    // MARK: Cambios

    /// Marca como hecho; si ya lo estaba, lo desmarca.
    func alternar(_ h: Habito, _ fecha: Date) {
        poner(h, datos.hecho(h, fecha) ? 0 : max(datos.cantidad(h, fecha), h.plan(el: claveDia(fecha)).meta), fecha)
    }

    func poner(_ h: Habito, _ cantidad: Int, _ fecha: Date) {
        datos.anotar(h.id, max(0, cantidad), fecha)
        guardar()
    }

    /// Desde un widget, una notificación o Atajos: nunca desmarca.
    func completar(_ id: String, _ fecha: Date = Date()) {
        guard let h = datos.habitos.first(where: { $0.id == id }), !datos.hecho(h, fecha) else { return }
        poner(h, h.plan(el: claveDia(fecha)).meta, fecha)
    }

    func guardar(_ h: Habito, dias: [Int], meta: Int) {
        datos.guardar(h, dias: dias, meta: meta, hoy: Date())
        guardar()
    }

    func borrar(_ h: Habito) {
        datos.borrar(h.id)
        guardar()
    }

    func mover(_ h: Habito, _ paso: Int) {
        guard let i = datos.habitos.firstIndex(of: h), datos.habitos.indices.contains(i + paso) else { return }
        datos.habitos.swapAt(i, i + paso)
        guardar()
    }

    func aplicar(_ d: HistorialHabitos) { datos = d }

    private func guardar() {
        escribir()
        Store.shared.publicar()
        Recordatorios.programar()
    }

    private func escribir() {
        if let data = try? JSONEncoder().encode(datos) {
            UserDefaults.standard.set(data, forKey: Self.clave)
        }
    }

    // MARK: Para los widgets

    func resumen() -> [ResumenFreno.Habito] {
        let hoy = Date()
        return datos.habitos.map { h in
            ResumenFreno.Habito(
                id: h.id, nombre: h.nombre, icono: h.icono, rgb: h.rgb,
                dias: h.plan.dias, meta: h.plan.meta, unidad: h.unidad,
                cantidad: datos.cantidad(h, hoy), racha: datos.racha(h, hoy: hoy),
                ultimos: datos.ultimos(h, 14, hoy: hoy)
            )
        }
    }
}

// MARK: - Recordatorios

/// Los avisos se programan día por día, no repetidos: así el de hoy desaparece en cuanto cumples.
@MainActor
enum Recordatorios {
    static let categoria = "habito"
    static let accionHecho = "hecho"
    private static var tarea: Task<Void, Never>? = nil

    static func registrarAcciones() {
        let hecho = UNNotificationAction(identifier: accionHecho, title: "Hecho", options: [])
        UNUserNotificationCenter.current().setNotificationCategories([
            UNNotificationCategory(identifier: categoria, actions: [hecho], intentIdentifiers: [])
        ])
    }

    static func programar() {
        let nuevas = solicitudes()
        let anterior = tarea
        tarea = Task {
            // Una tanda a la vez: dos seguidas podrían dejar vivo un aviso ya cumplido.
            await anterior?.value
            let centro = UNUserNotificationCenter.current()
            let viejas = await centro.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix("habito") }
            centro.removePendingNotificationRequests(withIdentifiers: viejas)
            for s in nuevas { try? await centro.add(s) }
        }
    }

    private static func solicitudes() -> [UNNotificationRequest] {
        let datos = Habitos.shared.datos
        let ahora = Date()
        let conHora = datos.habitos.filter { $0.recordatorio != nil }.count
        // iOS guarda 64 avisos como máximo; se deja sitio para los pases y el enfoque.
        let dias = min(10, max(3, 50 / (conHora + 1)))
        var lista: [UNNotificationRequest] = []

        for adelante in 0..<dias {
            let fecha = HistorialHabitos.fecha(ahora, menos: -adelante)
            let pendientes = datos.pendientes(fecha)
            for h in pendientes {
                guard let minuto = h.recordatorio, let cuando = momento(fecha, minuto), cuando > ahora else { continue }
                let c = contenido(h.propuesta.capitalizado, racha(h, datos, ahora))
                c.categoryIdentifier = categoria
                c.userInfo = ["habito": h.id]
                lista.append(solicitud("habito.\(h.id).\(claveDia(fecha))", c, cuando))
            }
            if Ajustes.avisarHabitos, !pendientes.isEmpty,
               let cuando = momento(fecha, Ajustes.horaAvisoHabitos), cuando > ahora {
                let nombres = pendientes.map(\.propuesta)
                let texto = nombres.count == 1 ? nombres[0] : nombres.dropLast().joined(separator: ", ") + " y " + nombres[nombres.count - 1]
                let titulo = pendientes.count == 1 ? "Te falta un hábito hoy" : "Te faltan \(pendientes.count) hábitos hoy"
                lista.append(solicitud("habitos.noche.\(claveDia(fecha))", contenido(titulo, "\(texto). Todavía estás a tiempo."), cuando))
            }
        }
        return Array(lista.prefix(55))
    }

    private static func racha(_ h: Habito, _ datos: HistorialHabitos, _ hoy: Date) -> String {
        let n = datos.racha(h, hoy: hoy)
        return n > 0 ? "Llevas \(n) seguidos. No la cortes hoy." : "Hoy empieza la racha."
    }

    private static func momento(_ dia: Date, _ minuto: Int) -> Date? {
        Calendar.current.date(bySettingHour: minuto / 60, minute: minuto % 60, second: 0, of: dia)
    }

    private static func contenido(_ titulo: String, _ cuerpo: String) -> UNMutableNotificationContent {
        let c = UNMutableNotificationContent()
        c.title = titulo
        c.body = cuerpo
        c.sound = .default
        return c
    }

    private static func solicitud(_ id: String, _ c: UNMutableNotificationContent, _ cuando: Date) -> UNNotificationRequest {
        let partes = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: cuando)
        return UNNotificationRequest(identifier: id, content: c, trigger: UNCalendarNotificationTrigger(dateMatching: partes, repeats: false))
    }
}
