import AppIntents
import Foundation

/// Acción de Atajos que se pone en la automatización «Cuando se abre Instagram».
/// Corre en segundo plano: si tienes un pase vigente deja pasar la app;
/// si no, trae Freno al frente y muestra la pausa (iOS 26).
struct FrenarAppIntent: AppIntent {
    static let title: LocalizedStringResource = "Frenar app"
    static let description = IntentDescription("Muestra la pausa de Freno antes de usar una app. Ponla en una automatización de Atajos del tipo «Cuando se abre Instagram».")

    static let supportedModes: IntentModes = [.background, .foreground(.dynamic)]

    @Parameter(title: "App")
    var app: AppObjetivo

    static var parameterSummary: some ParameterSummary {
        Summary("Frenar \(\.$app)")
    }

    init() {}

    init(app: AppObjetivo) {
        self.app = app
    }

    func perform() async throws -> some IntentResult {
        let objetivo = app
        let dejarPasar = await MainActor.run { Store.shared.debePasarSinPausa(objetivo) }
        if dejarPasar {
            return .result()
        }

        if systemContext.currentMode.canContinueInForeground {
            try? await continueInForeground(alwaysConfirm: false)
        }

        await MainActor.run {
            Router.shared.mostrarPausa(objetivo)
        }
        return .result()
    }
}

/// Acción para iniciar el modo enfoque desde Atajos o el botón de Acción del iPhone.
struct IniciarEnfoqueIntent: AppIntent {
    static let title: LocalizedStringResource = "Iniciar modo enfoque"
    static let description = IntentDescription("Bloquea con Freno las apps frenadas durante los minutos que elijas.")

    @Parameter(title: "Minutos", default: 25)
    var minutos: Int

    static var parameterSummary: some ParameterSummary {
        Summary("Iniciar enfoque de \(\.$minutos) minutos")
    }

    init() {}

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let duracion = max(1, minutos)
        await MainActor.run { Store.shared.iniciarEnfoque(minutos: duracion) }
        return .result(dialog: "Modo enfoque activado por \(duracion) minutos.")
    }
}

/// Acción para terminar el modo enfoque.
struct TerminarEnfoqueIntent: AppIntent {
    static let title: LocalizedStringResource = "Terminar modo enfoque"
    static let description = IntentDescription("Termina la sesión de enfoque de Freno.")

    init() {}

    func perform() async throws -> some IntentResult & ProvidesDialog {
        await MainActor.run { Store.shared.terminarEnfoque() }
        return .result(dialog: "Modo enfoque terminado.")
    }
}
