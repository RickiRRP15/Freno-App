import ActivityKit
import Foundation

/// Enciende y apaga las actividades en vivo (isla dinámica del iPhone 15 Pro).
@MainActor
enum Isla {
    static func mostrarPase(app: AppObjetivo, inicio: Date, fin: Date) {
        mostrar(
            ActividadFreno(
                clave: app.rawValue, titulo: app.nombre, simbolo: app.simbolo,
                rojo: app.rgb.0, verde: app.rgb.1, azul: app.rgb.2
            ),
            inicio: inicio, fin: fin
        )
    }

    static func mostrarEnfoque(inicio: Date, fin: Date) {
        mostrar(
            ActividadFreno(
                clave: "enfoque", titulo: "Enfoque", simbolo: "scope",
                rojo: 1.00, verde: 0.45, azul: 0.25
            ),
            inicio: inicio, fin: fin
        )
    }

    static func quitarPase(app: AppObjetivo) { quitar { $0.attributes.clave == app.rawValue } }
    static func quitarEnfoque() { quitar { $0.attributes.esEnfoque } }
    static func quitarTodo() { quitar { _ in true } }

    /// Las que ya terminaron no deben quedarse pegadas en la pantalla.
    static func quitarVencidas() {
        let ahora = Date()
        quitar { $0.content.state.fin <= ahora }
    }

    private static func mostrar(_ atributos: ActividadFreno, inicio: Date, fin: Date) {
        // Solo una a la vez: la isla no debe llenarse de contadores.
        quitarTodo()
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        let contenido = ActivityContent(
            state: ActividadFreno.ContentState(inicio: inicio, fin: fin),
            staleDate: fin
        )
        _ = try? Activity.request(attributes: atributos, content: contenido, pushType: nil)
    }

    private static func quitar(_ cual: (Activity<ActividadFreno>) -> Bool) {
        for actividad in Activity<ActividadFreno>.activities where cual(actividad) {
            Task { await actividad.end(nil, dismissalPolicy: .immediate) }
        }
    }
}
