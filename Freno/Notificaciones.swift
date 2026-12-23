import Foundation
import UserNotifications

enum Notificaciones {
    @discardableResult
    static func pedirPermiso() async -> Bool {
        let centro = UNUserNotificationCenter.current()
        do {
            return try await centro.requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            return false
        }
    }

    static func programarFin(app: AppObjetivo, fecha: Date) {
        let centro = UNUserNotificationCenter.current()
        let id = "fin.\(app.rawValue)"
        centro.removePendingNotificationRequests(withIdentifiers: [id])
        guard Ajustes.avisarFin else { return }

        let contenido = UNMutableNotificationContent()
        contenido.title = "Se acabó tu tiempo en \(app.nombre)"
        contenido.body = "Lo que ibas a hacer, ¿ya lo hiciste? Cierra y sigue con lo tuyo."
        contenido.sound = .default

        let segundos = max(1, fecha.timeIntervalSinceNow)
        let disparador = UNTimeIntervalNotificationTrigger(timeInterval: segundos, repeats: false)
        centro.add(UNNotificationRequest(identifier: id, content: contenido, trigger: disparador), withCompletionHandler: nil)
    }

    static func programarFinEnfoque(fecha: Date, minutos: Int) {
        let centro = UNUserNotificationCenter.current()
        centro.removePendingNotificationRequests(withIdentifiers: ["fin.enfoque"])

        let contenido = UNMutableNotificationContent()
        contenido.title = "¡Enfoque completado!"
        contenido.body = "Terminaste tus \(minutos) minutos de enfoque. Buen trabajo."
        contenido.sound = .default

        let segundos = max(1, fecha.timeIntervalSinceNow)
        let disparador = UNTimeIntervalNotificationTrigger(timeInterval: segundos, repeats: false)
        centro.add(UNNotificationRequest(identifier: "fin.enfoque", content: contenido, trigger: disparador), withCompletionHandler: nil)
    }

    static func cancelarEnfoque() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["fin.enfoque"])
    }
}
