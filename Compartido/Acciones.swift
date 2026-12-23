import AppIntents
import Foundation

// Acciones que usan la app, los widgets, la isla dinámica y el Centro de Control.
// Al ser `LiveActivityIntent`, iOS las ejecuta siempre dentro de Freno.

/// Inicia una sesión de enfoque.
struct IniciarEnfoqueIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Iniciar enfoque"
    static let description = IntentDescription("Empieza un bloque de enfoque. Tus apps frenadas no abren hasta que termine.")

    @Parameter(title: "Técnica", description: "Si la dejas vacía, usa la última que elegiste en Freno.")
    var tecnica: TecnicaEnfoque?

    static var parameterSummary: some ParameterSummary {
        Summary("Iniciar enfoque \(\.$tecnica)")
    }

    init() {}

    init(tecnica: TecnicaEnfoque?) {
        self.tecnica = tecnica
    }

    func perform() async throws -> some IntentResult {
        #if !FRENO_ISLA
        let elegida = tecnica
        await MainActor.run { Store.shared.empezarSesion(elegida ?? Ajustes.tecnica) }
        #endif
        return .result()
    }
}

/// Pasa del enfoque al descanso, o del descanso al bloque siguiente.
struct SiguienteBloqueIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Siguiente bloque"
    static let isDiscoverable = false

    init() {}

    func perform() async throws -> some IntentResult {
        #if !FRENO_ISLA
        await MainActor.run { Store.shared.siguienteBloque() }
        #endif
        return .result()
    }
}

/// Botón de la isla dinámica para devolver el pase de una app.
struct CerrarPaseIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Cerrar pase"
    static let isDiscoverable = false

    @Parameter(title: "App")
    var clave: String

    init() {}

    init(clave: String) {
        self.clave = clave
    }

    func perform() async throws -> some IntentResult {
        #if !FRENO_ISLA
        let clave = self.clave
        await MainActor.run {
            if let app = AppObjetivo(rawValue: clave) { Store.shared.terminarPase(app) }
        }
        #endif
        return .result()
    }
}

/// El botón de un hábito en los widgets: lo marca sin abrir la app.
struct MarcarHabitoIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Marcar hábito"
    static let isDiscoverable = false

    @Parameter(title: "Hábito")
    var habito: String

    init() {}

    init(habito: String) {
        self.habito = habito
    }

    func perform() async throws -> some IntentResult {
        #if !FRENO_ISLA
        let id = habito
        await MainActor.run { Habitos.shared.completar(id) }
        #endif
        return .result()
    }
}
