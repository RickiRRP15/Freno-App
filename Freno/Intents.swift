import AppIntents
import Foundation
import UIKit

/// Acción de Atajos para la automatización «Cuando se abre Instagram».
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
        let dejarPasar = await MainActor.run {
            let pasa = Store.shared.debePasarSinPausa(objetivo)
            if pasa { Store.shared.entrar(objetivo) }
            return pasa
        }
        if dejarPasar { return .result() }

        // La pausa se prepara antes de venir al frente: así Freno abre ya en ella, sin parpadeo.
        await MainActor.run { Router.shared.prepararPausa(objetivo) }

        if systemContext.currentMode.canContinueInForeground {
            do {
                try await continueInForeground(alwaysConfirm: false)
            } catch {
                // iOS no dejó traer Freno al frente. Si de verdad se quedó atrás, no dejamos
                // una pausa vieja esperando para cuando abras Freno más tarde.
                try? await Task.sleep(for: .milliseconds(600))
                let atras = await MainActor.run { UIApplication.shared.applicationState == .background }
                if atras {
                    await MainActor.run { Router.shared.descartarPausa() }
                    return .result()
                }
            }
        }
        await MainActor.run { Router.shared.confirmarPausa(objetivo) }
        return .result()
    }
}

/// Acción opcional para la automatización «Cuando se cierra Instagram»: mide el tiempo real.
struct SalirDeAppIntent: AppIntent {
    static let title: LocalizedStringResource = "Salí de la app"
    static let description = IntentDescription("Le dice a Freno que cerraste una app, para medir cuánto tiempo la usaste de verdad. Ponla en una automatización del tipo «Cuando se cierra Instagram».")

    @Parameter(title: "App")
    var app: AppObjetivo

    static var parameterSummary: some ParameterSummary {
        Summary("Salí de \(\.$app)")
    }

    init() {}

    func perform() async throws -> some IntentResult {
        let objetivo = app
        await MainActor.run { Store.shared.salir(objetivo) }
        return .result()
    }
}

/// Inicia el modo enfoque desde Atajos, Siri o el botón de Acción del iPhone.
struct IniciarEnfoqueIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Iniciar modo enfoque"
    static let description = IntentDescription("Cierra tus apps frenadas durante los minutos que elijas.")

    @Parameter(title: "Minutos", default: 25, inclusiveRange: (1, 240))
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

/// Pone las acciones de Freno en Spotlight, Siri y el botón de Acción sin configurar nada.
struct AtajosDeFreno: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: IniciarEnfoqueIntent(),
            phrases: [
                "Iniciar enfoque con \(.applicationName)",
                "Modo enfoque con \(.applicationName)"
            ],
            shortTitle: "Iniciar enfoque",
            systemImageName: "scope"
        )
    }
}
