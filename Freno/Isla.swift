import ActivityKit
import Foundation
import WidgetKit

/// Enciende y apaga las actividades en vivo (isla dinámica del iPhone 15 Pro).
@MainActor
enum Isla {
    static func mostrarPase(app: AppObjetivo, inicio: Date, fin: Date) {
        mostrar(
            ActividadFreno(
                clase: .pase, clave: app.rawValue,
                titulo: app == .otra ? "Pase activo" : "Pase de \(app.nombre)",
                tituloFin: "Se acabó tu pase",
                detalle: "Haz lo que ibas a hacer y sal.",
                detalleFin: "Cierra y sigue con lo tuyo.",
                boton: "Listo", simbolo: app.simbolo,
                rojo: app.rgb.0, verde: app.rgb.1, azul: app.rgb.2
            ),
            inicio: inicio, fin: fin
        )
    }

    static func mostrarBloque(_ b: BloqueEnfoque) {
        let e = b.esEnfoque
        mostrar(
            ActividadFreno(
                clase: e ? .enfoque : .descanso, clave: "",
                titulo: e ? "Enfoque, bloque \(b.numero)" : b.titulo,
                tituloFin: e ? "Bloque \(b.numero) completado" : "Se acabó el descanso",
                detalle: e ? "Tus apps frenadas esperan." : "Levántate, toma agua, mira lejos.",
                detalleFin: e ? "Te ganaste el descanso." : "Cuando quieras, seguimos.",
                boton: b.textoSiguiente, simbolo: e ? "scope" : "cup.and.saucer.fill",
                rojo: e ? 1.00 : 0.30, verde: e ? 0.45 : 0.90, azul: e ? 0.25 : 0.66
            ),
            inicio: b.inicio, fin: b.fin
        )
    }

    static func quitarPase(app: AppObjetivo) { quitar { $0.attributes.clave == app.rawValue } }
    static func quitarSesion() { quitar { $0.attributes.clase != .pase } }
    static func quitarTodo() { quitar { _ in true } }

    /// Un pase vencido no debe quedarse pegado. Un bloque terminado sí se queda: espera tu decisión.
    static func quitarPasesVencidos() {
        let ahora = Date()
        quitar { $0.attributes.clase == .pase && $0.content.state.fin <= ahora }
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

enum Widgets {
    static func refrescar() { WidgetCenter.shared.reloadAllTimelines() }
}
