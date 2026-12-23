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

    static func programarFinEnfoque(fecha: Date, minutos: Int) {
        cancelarEnfoque()
        programar(
            id: "fin.enfoque", fecha: fecha,
            titulo: "¡Enfoque completado!",
            cuerpo: "Terminaste \(formatoMinutos(minutos)) sin distracciones."
        )
    }

    static func cancelarEnfoque() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["fin.enfoque"])
    }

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
