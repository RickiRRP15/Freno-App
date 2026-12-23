import ActivityKit
import Foundation

/// Lo que se ve en la isla dinámica y en la pantalla bloqueada: un pase corriendo o un bloque de enfoque.
struct ActividadFreno: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var inicio: Date
        var fin: Date
    }

    enum Clase: String, Codable { case pase, enfoque, descanso }

    var clase: Clase
    /// Identificador de la app frenada (solo en los pases).
    var clave: String
    var titulo: String
    var tituloFin: String
    var detalle: String
    var detalleFin: String
    var boton: String
    var simbolo: String
    var rojo: Double
    var verde: Double
    var azul: Double
}
