import Foundation
import UserNotifications

enum Notificaciones {
    @discardableResult
    static func pedirPermiso() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    private static func ids(_ app: AppObjetivo) -> [String] {
        (0..<3).map { "fin.\(app.rawValue).\($0)" }
    }

    static func programarFin(app: AppObjetivo, fecha: Date) {
        cancelarFin(app: app)
        guard Ajustes.avisarFin else { return }

        programar(
            id: ids(app)[0], fecha: fecha,
            titulo: "Se acabó tu pase de \(app.nombre)",
            cuerpo: "Lo que ibas a hacer, ¿ya lo hiciste? Cierra y sigue con lo tuyo."
        )
        // Insistir solo tiene sentido si Freno se entera de cuándo sales; si no, molestaría de más.
        guard Ajustes.salidasConectadas.contains(app) else { return }
        programar(
            id: ids(app)[1], fecha: fecha.addingTimeInterval(3 * 60),
            titulo: "Sigues en \(app.nombre)",
            cuerpo: "Ya vas 3 minutos por encima de lo que te diste."
        )
        programar(
            id: ids(app)[2], fecha: fecha.addingTimeInterval(8 * 60),
            titulo: "8 minutos de más en \(app.nombre)",
            cuerpo: "Este es un buen momento para salir."
        )
    }

    static func cancelarFin(app: AppObjetivo) {
        let centro = UNUserNotificationCenter.current()
        centro.removePendingNotificationRequests(withIdentifiers: ids(app))
        centro.removeDeliveredNotifications(withIdentifiers: ids(app))
    }

    static func programarBloque(_ b: BloqueEnfoque) {
        cancelarBloque()
        programar(
            id: idBloque, fecha: b.fin,
            titulo: b.esEnfoque ? "Bloque \(b.numero) completado" : "Se acabó el descanso",
            cuerpo: b.esEnfoque
                ? "\(b.siguiente(b.fin).minutos) minutos de descanso. Levántate y mira lejos un rato."
                : "Cuando quieras, empieza el bloque \(b.numero + 1)."
        )
    }

    static func cancelarBloque() {
        let centro = UNUserNotificationCenter.current()
        centro.removePendingNotificationRequests(withIdentifiers: [idBloque])
        centro.removeDeliveredNotifications(withIdentifiers: [idBloque])
    }

    private static let idBloque = "fin.bloque"

    private static func programar(id: String, fecha: Date, titulo: String, cuerpo: String) {
        let contenido = UNMutableNotificationContent()
        contenido.title = titulo
        contenido.body = cuerpo
        contenido.sound = .default
        let disparador = UNTimeIntervalNotificationTrigger(
            timeInterval: max(1, fecha.timeIntervalSinceNow), repeats: false
        )
        UNUserNotificationCenter.current().add(
            UNNotificationRequest(identifier: id, content: contenido, trigger: disparador),
            withCompletionHandler: nil
        )
    }
}
