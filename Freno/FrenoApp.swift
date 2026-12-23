import SwiftUI
import UIKit
import UserNotifications

@main
struct FrenoApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    init() {
        Ajustes.registrar()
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
}

// MARK: - Raíz

struct RootView: View {
    @State private var router = Router.shared
    @State private var store = Store.shared
    @State private var mostrarTutorial = false
    @AppStorage(K.tutorialVisto) private var tutorialVisto = ""
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZStack {
            PestanasPrincipales()

            if let solicitud = router.pausa {
                PausaView(solicitud: solicitud) {
                    withAnimation(.easeInOut(duration: 0.25)) {
                        router.pausa = nil
                    }
                }
                .id(solicitud.id)
                .transition(.opacity)
                .zIndex(1)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: router.pausa)
        .fullScreenCover(isPresented: $mostrarTutorial) {
            TutorialView {
                tutorialVisto = Ajustes.versionApp
                mostrarTutorial = false
                Task { await Notificaciones.pedirPermiso() }
            }
        }
        .onAppear {
            store.refrescar()
            if tutorialVisto != Ajustes.versionApp && router.pausa == nil {
                mostrarTutorial = true
            }
        }
        .onChange(of: router.pausa) { _, nueva in
            // La pausa siempre tiene prioridad sobre el tutorial.
            if nueva != nil { mostrarTutorial = false }
        }
        .onChange(of: scenePhase) { _, fase in
            if fase == .active { store.refrescar() }
        }
        .onOpenURL { url in
            abrirEnlace(url)
        }
    }

    /// freno://pausa?app=instagram  ·  freno://prueba?app=instagram
    private func abrirEnlace(_ url: URL) {
        guard url.scheme == "freno" else { return }
        let componentes = URLComponents(url: url, resolvingAgainstBaseURL: false)
        let nombre = componentes?.queryItems?.first(where: { $0.name == "app" })?.value ?? "instagram"
        let app = AppObjetivo(rawValue: nombre) ?? .instagram
        switch url.host {
        case "pausa":
            if !store.debePasarSinPausa(app) { router.mostrarPausa(app) }
        case "prueba":
            router.mostrarPausa(app, prueba: true)
        default:
            break
        }
    }
}

struct PestanasPrincipales: View {
    var body: some View {
        TabView {
            Tab("Hoy", systemImage: "hand.raised.fill") {
                HoyView()
            }
            Tab("Progreso", systemImage: "chart.bar.fill") {
                ProgresoView()
            }
            Tab("Apps", systemImage: "square.grid.2x2.fill") {
                AppsView()
            }
            Tab("Ajustes", systemImage: "gearshape.fill") {
                AjustesView()
            }
        }
    }
}
