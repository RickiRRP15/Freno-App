import SwiftUI
import UIKit
import UserNotifications

@main
struct FrenoApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    init() {
        Ajustes.registrar()
        #if DEBUG
        Demo.preparar()
        #endif
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .preferredColorScheme(.dark)
                .tint(Tema.acento)
        }
    }
}

final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        Recordatorios.registrarAcciones()
        return true
    }

    // Muestra el aviso aunque Freno esté abierta.
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound])
    }

    /// «Hecho» en el aviso marca el hábito sin abrir la app; tocar el aviso lleva a su pestaña.
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let accion = response.actionIdentifier
        let aviso = response.notification
        let habito = aviso.request.content.userInfo["habito"] as? String
        let esHabito = aviso.request.identifier.hasPrefix("habito")
        let esBloque = aviso.request.identifier == "fin.bloque"
        let fecha = aviso.date
        Task { @MainActor in
            if accion == Recordatorios.accionHecho, let habito {
                Habitos.shared.completar(habito, fecha)
            } else if esHabito {
                Router.shared.pestana = .habitos
            } else if esBloque {
                Router.shared.pestana = .enfoque
            }
            completionHandler()
        }
    }
}

// MARK: - Raíz

struct RootView: View {
    @State private var router = Router.shared
    @State private var store = Store.shared
    @AppStorage(K.tutorialVisto) private var tutorialVisto = ""
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZStack {
            Pestanas(router: router)

            if router.pasoRecorrido != nil && router.pausa == nil {
                RecorridoView { terminarTutorial() }
                    .transition(.opacity)
                    .zIndex(1)
            }

            if router.mostrarTutorial && router.pausa == nil {
                TutorialView(
                    alSeguir: {
                        withAnimation(.easeInOut(duration: 0.35)) {
                            router.mostrarTutorial = false
                            router.pestana = .hoy
                            router.pasoRecorrido = 0
                        }
                    },
                    alSaltar: { terminarTutorial() }
                )
                .transition(.opacity)
                .zIndex(2)
            }

            if router.mostrarRespiracion && router.pausa == nil {
                RespiracionView(empezarDespues: Ajustes.respirarAntes && store.bloque == nil) {
                    withAnimation(.easeInOut(duration: 0.3)) { router.mostrarRespiracion = false }
                }
                .transition(.opacity)
                .zIndex(2)
            }

            // La pausa siempre va por encima de todo.
            if let solicitud = router.pausa {
                PausaView(solicitud: solicitud) {
                    if router.pausa?.id == solicitud.id {
                        withAnimation(.easeInOut(duration: 0.3)) { router.pausa = nil }
                    }
                }
                .id(solicitud.id)
                .transition(.opacity)
                .zIndex(3)
            }
        }
        .onChange(of: scenePhase, initial: true) { _, fase in
            if fase == .background { store.publicar() }
            guard fase == .active else { return }
            store.refrescar()
            Recordatorios.programar()
            if tutorialVisto != Ajustes.versionApp && router.pausa == nil && router.pasoRecorrido == nil {
                router.mostrarTutorial = true
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in
            store.refrescar()
        }
        .onOpenURL { abrirEnlace($0) }
    }

    private func terminarTutorial() {
        tutorialVisto = Ajustes.versionApp
        withAnimation(.easeInOut(duration: 0.3)) {
            router.mostrarTutorial = false
            router.pasoRecorrido = nil
            router.pestana = .hoy
        }
        Task { await Notificaciones.pedirPermiso() }
    }

    /// freno://pausa?app=instagram, freno://prueba?app=instagram, y las pestañas: freno://enfoque
    private func abrirEnlace(_ url: URL) {
        guard url.scheme == "freno" else { return }
        let componentes = URLComponents(url: url, resolvingAgainstBaseURL: false)
        let nombre = componentes?.queryItems?.first(where: { $0.name == "app" })?.value ?? ""
        let app = AppObjetivo(rawValue: nombre) ?? .instagram
        switch url.host {
        case "pausa":
            guard !store.debePasarSinPausa(app) else { return }
            router.prepararPausa(app)
            router.confirmarPausa(app)
        case "prueba":
            router.probarPausa(app)
        case "hoy": router.pestana = .hoy
        case "enfoque": router.pestana = .enfoque
        case "progreso": router.pestana = .progreso
        case "habitos": router.pestana = .habitos
        case "apps": router.irAApps()
        default:
            break
        }
    }
}

private struct Pestanas: View {
    @Bindable var router: Router

    var body: some View {
        TabView(selection: $router.pestana) {
            Tab("Hoy", systemImage: "hand.raised.fill", value: Pestana.hoy) { HoyView() }
            Tab("Hábitos", systemImage: "checkmark.circle.fill", value: Pestana.habitos) { HabitosView() }
            Tab("Enfoque", systemImage: "scope", value: Pestana.enfoque) { EnfoqueView() }
            Tab("Progreso", systemImage: "chart.bar.fill", value: Pestana.progreso) { ProgresoView() }
            Tab("Ajustes", systemImage: "gearshape.fill", value: Pestana.ajustes) { AjustesView() }
        }
        .tabBarMinimizeBehavior(.onScrollDown)
    }
}
