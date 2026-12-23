import ActivityKit
import AppIntents
import Foundation

/// Lo que se ve en la isla dinámica y en la pantalla bloqueada: un pase corriendo o una sesión de enfoque.
struct ActividadFreno: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var inicio: Date
        var fin: Date
    }

    /// Identificador de la app frenada, o «enfoque».
    var clave: String
    var titulo: String
    var simbolo: String
    var rojo: Double
    var verde: Double
    var azul: Double

    var esEnfoque: Bool { clave == "enfoque" }
}

/// Botón «Listo» de la actividad en vivo: devuelve el pase o termina el enfoque vencido.
/// iOS lo ejecuta dentro de Freno, no dentro de la isla.
struct CerrarActividadIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Cerrar pase de Freno"
    static let isDiscoverable = false

    @Parameter(title: "Clave")
    var clave: String

    init() {}

    init(clave: String) {
        self.clave = clave
    }

    func perform() async throws -> some IntentResult {
        #if !FRENO_ISLA
        let clave = self.clave
        await MainActor.run {
            if let app = AppObjetivo(rawValue: clave) {
                Store.shared.terminarPase(app)
            } else {
                Store.shared.terminarEnfoque()
            }
        }
        #endif
        return .result()
    }
}
