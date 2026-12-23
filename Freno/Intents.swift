import AppIntents
import Foundation
import UIKit
import os

let marcas = Logger(subsystem: "freno.marcas", category: "t")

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
        await detener(app)
        return .result()
    }
}

private actor PeticionFrente {
    private(set) var resultado: Bool?
    func terminar(_ bien: Bool) { resultado = bien }
}

extension AppIntent {
    /// Deja pasar la app si tiene un pase vigente; si no, trae Freno al frente con la pausa.
    func detener(_ objetivo: AppObjetivo) async {
        marcas.notice("M detener empieza")
        let dejarPasar = await MainActor.run {
            let pasa = Store.shared.debePasarSinPausa(objetivo)
            if pasa { Store.shared.entrar(objetivo) }
            return pasa
        }
        if dejarPasar { return }

        marcas.notice("M sin pase")
        // La pausa se prepara antes de venir al frente: así Freno abre ya en ella, sin parpadeo.
        await MainActor.run { Router.shared.prepararPausa(objetivo) }

        if systemContext.currentMode.canContinueInForeground {
            guard await traerAlFrente() else {
                // iOS no dejó traer Freno al frente: no dejamos una pausa vieja
                // esperando para cuando abras Freno más tarde.
                await MainActor.run { Router.shared.descartarPausa() }
                return
            }
        }
        await MainActor.run { Router.shared.confirmarPausa(objetivo) }
        marcas.notice("M detener termina")
    }

    /// Trae Freno al frente y vuelve en cuanto está en pantalla.
    /// Con la app recién abierta, `continueInForeground` puede tardar 15 segundos de más en volver;
    /// si en ese rato tocas «Mejor no», Atajos se quedaría esperando una respuesta.
    private func traerAlFrente() async -> Bool {
        let peticion = PeticionFrente()
        Task {
            do {
                marcas.notice("M pido frente")
                try await continueInForeground(alwaysConfirm: false)
                marcas.notice("M continue volvio bien")
                await peticion.terminar(true)
            } catch {
                marcas.notice("M continue fallo \(String(describing: error), privacy: .public)")
                await peticion.terminar(false)
            }
        }
        var activa = 0
        for _ in 0..<200 {
            let resultado = await peticion.resultado
            if resultado == true { return true }
            let estado = await MainActor.run { UIApplication.shared.applicationState }
            activa = estado == .active ? activa + 1 : 0
            marcas.notice("M vuelta estado=\(estado.rawValue) activa=\(activa)")
            // Medio segundo seguido en pantalla: ya llegó, aunque iOS no lo haya confirmado.
            if activa >= 5 { return true }
            if resultado == false {
                // Dijo que no; se da un margen por si aun así Freno está entrando.
                try? await Task.sleep(for: .milliseconds(600))
                return await MainActor.run { UIApplication.shared.applicationState != .background }
            }
            try? await Task.sleep(for: .milliseconds(100))
        }
        return await MainActor.run { UIApplication.shared.applicationState != .background }
    }
}

// MARK: - Un atajo ya hecho para cada app

// iOS los muestra listos al crear la automatización, sin buscar la acción ni elegir la app.
// Cada uno necesita su propio tipo, porque el sistema lee los títulos al compilar.

struct FrenarInstagramIntent: AppIntent {
    static let title: LocalizedStringResource = "Frenar Instagram"
    static let supportedModes: IntentModes = [.background, .foreground(.dynamic)]
    init() {}
    func perform() async throws -> some IntentResult {
        await detener(.instagram)
        return .result()
    }
}

struct FrenarTikTokIntent: AppIntent {
    static let title: LocalizedStringResource = "Frenar TikTok"
    static let supportedModes: IntentModes = [.background, .foreground(.dynamic)]
    init() {}
    func perform() async throws -> some IntentResult {
        await detener(.tiktok)
        return .result()
    }
}

struct FrenarYouTubeIntent: AppIntent {
    static let title: LocalizedStringResource = "Frenar YouTube"
    static let supportedModes: IntentModes = [.background, .foreground(.dynamic)]
    init() {}
    func perform() async throws -> some IntentResult {
        await detener(.youtube)
        return .result()
    }
}

struct FrenarFacebookIntent: AppIntent {
    static let title: LocalizedStringResource = "Frenar Facebook"
    static let supportedModes: IntentModes = [.background, .foreground(.dynamic)]
    init() {}
    func perform() async throws -> some IntentResult {
        await detener(.facebook)
        return .result()
    }
}

struct FrenarXIntent: AppIntent {
    static let title: LocalizedStringResource = "Frenar X"
    static let supportedModes: IntentModes = [.background, .foreground(.dynamic)]
    init() {}
    func perform() async throws -> some IntentResult {
        await detener(.x)
        return .result()
    }
}

struct FrenarThreadsIntent: AppIntent {
    static let title: LocalizedStringResource = "Frenar Threads"
    static let supportedModes: IntentModes = [.background, .foreground(.dynamic)]
    init() {}
    func perform() async throws -> some IntentResult {
        await detener(.threads)
        return .result()
    }
}

struct FrenarSnapchatIntent: AppIntent {
    static let title: LocalizedStringResource = "Frenar Snapchat"
    static let supportedModes: IntentModes = [.background, .foreground(.dynamic)]
    init() {}
    func perform() async throws -> some IntentResult {
        await detener(.snapchat)
        return .result()
    }
}

struct FrenarRedditIntent: AppIntent {
    static let title: LocalizedStringResource = "Frenar Reddit"
    static let supportedModes: IntentModes = [.background, .foreground(.dynamic)]
    init() {}
    func perform() async throws -> some IntentResult {
        await detener(.reddit)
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

// MARK: - Hábitos en Atajos

struct HabitoEntidad: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Hábito"
    static let defaultQuery = HabitoConsulta()

    let id: String
    let nombre: String

    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(nombre)") }
}

struct HabitoConsulta: EntityQuery {
    func entities(for identifiers: [String]) async throws -> [HabitoEntidad] {
        await todas().filter { identifiers.contains($0.id) }
    }

    func suggestedEntities() async throws -> [HabitoEntidad] { await todas() }

    private func todas() async -> [HabitoEntidad] {
        await MainActor.run { Habitos.shared.datos.habitos.map { HabitoEntidad(id: $0.id, nombre: $0.nombre) } }
    }
}

/// Para Atajos: por ejemplo, marcar «Gimnasio» solo al llegar al gimnasio.
struct CompletarHabitoIntent: AppIntent {
    static let title: LocalizedStringResource = "Completar hábito"
    static let description = IntentDescription("Marca un hábito como hecho hoy. Úsalo en una automatización, por ejemplo al llegar al gimnasio.")

    @Parameter(title: "Hábito")
    var habito: HabitoEntidad

    static var parameterSummary: some ParameterSummary {
        Summary("Completar \(\.$habito)")
    }

    init() {}

    func perform() async throws -> some IntentResult {
        let id = habito.id
        await MainActor.run { Habitos.shared.completar(id) }
        return .result()
    }
}

/// Lo que aparece solo en Atajos, Spotlight, Siri y el botón de Acción. iOS admite 10 como máximo.
struct AtajosDeFreno: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: IniciarEnfoqueIntent(),
            phrases: ["Iniciar enfoque con \(.applicationName)", "Modo enfoque con \(.applicationName)"],
            shortTitle: "Iniciar enfoque",
            systemImageName: "scope"
        )
        AppShortcut(
            intent: FrenarInstagramIntent(),
            phrases: ["Frenar Instagram con \(.applicationName)"],
            shortTitle: "Frenar Instagram",
            systemImageName: "camera.fill"
        )
        AppShortcut(
            intent: FrenarTikTokIntent(),
            phrases: ["Frenar TikTok con \(.applicationName)"],
            shortTitle: "Frenar TikTok",
            systemImageName: "music.note"
        )
        AppShortcut(
            intent: FrenarYouTubeIntent(),
            phrases: ["Frenar YouTube con \(.applicationName)"],
            shortTitle: "Frenar YouTube",
            systemImageName: "play.fill"
        )
        AppShortcut(
            intent: FrenarFacebookIntent(),
            phrases: ["Frenar Facebook con \(.applicationName)"],
            shortTitle: "Frenar Facebook",
            systemImageName: "person.2.fill"
        )
        AppShortcut(
            intent: FrenarXIntent(),
            phrases: ["Frenar X con \(.applicationName)"],
            shortTitle: "Frenar X",
            systemImageName: "xmark"
        )
        AppShortcut(
            intent: FrenarThreadsIntent(),
            phrases: ["Frenar Threads con \(.applicationName)"],
            shortTitle: "Frenar Threads",
            systemImageName: "at"
        )
        AppShortcut(
            intent: FrenarSnapchatIntent(),
            phrases: ["Frenar Snapchat con \(.applicationName)"],
            shortTitle: "Frenar Snapchat",
            systemImageName: "bolt.fill"
        )
        AppShortcut(
            intent: FrenarRedditIntent(),
            phrases: ["Frenar Reddit con \(.applicationName)"],
            shortTitle: "Frenar Reddit",
            systemImageName: "bubble.left.and.bubble.right.fill"
        )
    }
}
