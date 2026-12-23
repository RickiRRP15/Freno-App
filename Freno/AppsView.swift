import SwiftUI
import UIKit

struct AppsView: View {
    @AppStorage(K.appsActivas) private var activasRaw = ""

    var body: some View {
        let activas = Ajustes.parse(activasRaw)
        let resto = AppObjetivo.allCases.filter { !activas.contains($0) }
        Group {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Elige qué apps frenar").font(Tema.texto(.title3, .bold))
                        Text("Toca una app, ponle su límite y conéctala con Atajos. Sin esa conexión Freno no se entera de que la abriste.")
                            .font(.subheadline)
                            .foregroundStyle(Tema.texto2)
                    }
                    .padding(.vertical, 6)
                }
                .listRowBackground(Tema.tarjeta)

                if !activas.isEmpty {
                    Section("Frenadas") { ForEach(activas) { fila($0, activa: true) } }
                        .listRowBackground(Tema.tarjeta)
                }
                Section(activas.isEmpty ? "Apps" : "Las demás") { ForEach(resto) { fila($0, activa: false) } }
                    .listRowBackground(Tema.tarjeta)
            }
            .scrollContentBackground(.hidden)
            .background(FondoFreno())
            .navigationTitle("Apps frenadas")
        }
    }

    private func fila(_ app: AppObjetivo, activa: Bool) -> some View {
        NavigationLink {
            AppDetalleView(app: app)
        } label: {
            FilaApp(app: app, activa: activa)
        }
    }
}

struct FilaApp: View {
    let app: AppObjetivo
    let activa: Bool
    @AppStorage private var limite: Int

    init(app: AppObjetivo, activa: Bool) {
        self.app = app
        self.activa = activa
        _limite = AppStorage(wrappedValue: Ajustes.limitePorDefecto, K.limite(app))
    }

    var body: some View {
        HStack(spacing: 12) {
            IconoApp(app: app, tamano: 38).saturation(activa ? 1 : 0.35).opacity(activa ? 1 : 0.7)
            VStack(alignment: .leading, spacing: 2) {
                Text(app.nombre).font(Tema.texto(.body, .semibold))
                if activa {
                    Text("Límite: \(plural(limite, "apertura", "aperturas")) al día")
                        .font(.caption)
                        .foregroundStyle(Tema.exito)
                }
            }
        }
        .padding(.vertical, 2)
    }
}

// MARK: - Detalle de una app

struct AppDetalleView: View {
    let app: AppObjetivo
    @State private var store = Store.shared
    @AppStorage(K.appsActivas) private var activasRaw = ""
    @AppStorage(K.salidasConectadas) private var salidasRaw = ""
    @AppStorage private var limite: Int

    init(app: AppObjetivo) {
        self.app = app
        _limite = AppStorage(wrappedValue: Ajustes.limitePorDefecto, K.limite(app))
    }

    private var activa: Binding<Bool> {
        Binding(
            get: { Ajustes.parse(activasRaw).contains(app) },
            set: { nuevo in
                var conjunto = Set(Ajustes.parse(activasRaw))
                if nuevo { conjunto.insert(app) } else { conjunto.remove(app) }
                activasRaw = Ajustes.serializar(conjunto)
            }
        )
    }

    var body: some View {
        let midiendo = Ajustes.parse(salidasRaw).contains(app)
        List {
            Section {
                HStack(spacing: 14) {
                    IconoApp(app: app, tamano: 56)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(app.nombre).font(Tema.texto(.title2, .bold))
                        Text("Hoy: \(plural(store.aperturasHoy(app), "apertura", "aperturas")), \(plural(store.hoy.frenos[app.rawValue] ?? 0, "freno", "frenos"))")
                            .font(.subheadline)
                            .foregroundStyle(Tema.texto2)
                    }
                }
                .padding(.vertical, 6)
                Toggle("Contarla en mis límites", isOn: activa).tint(Tema.exito)
                Stepper(value: $limite, in: 1...50) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Límite: \(plural(limite, "apertura", "aperturas")) al día")
                        Text("Al pasarlo, la pausa dura más y los pases son de 5 min o menos.")
                            .font(.caption)
                            .foregroundStyle(Tema.texto2)
                    }
                }
                Button {
                    withAnimation { Router.shared.probarPausa(app) }
                } label: {
                    Label("Probar la pausa", systemImage: "play.fill")
                }
            }
            .listRowBackground(Tema.tarjeta)

            Section("Conectar con Atajos") {
                PasosAtajos(app: app, tipo: .abrir)
                BotonAtajos()
            }
            .listRowBackground(Tema.tarjeta)

            Section {
                DisclosureGroup {
                    PasosAtajos(app: app, tipo: .cerrar)
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Label(
                            midiendo ? "Midiendo tu tiempo real" : "Medir el tiempo real (opcional)",
                            systemImage: midiendo ? "checkmark.circle.fill" : "stopwatch"
                        )
                        .foregroundStyle(midiendo ? Tema.exito : .white)
                        Text("Una segunda automatización, para cuando cierras la app. Así Freno sabe cuánto duraste de verdad y te insiste si te pasas del pase.")
                            .font(.caption)
                            .foregroundStyle(Tema.texto2)
                    }
                }
            }
            .listRowBackground(Tema.tarjeta)
        }
        .scrollContentBackground(.hidden)
        .background(FondoFreno(color: app.color))
        .navigationTitle(app.nombre)
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct BotonAtajos: View {
    var body: some View {
        Button {
            if let url = URL(string: "shortcuts://") { UIApplication.shared.open(url) }
        } label: {
            Label(Ajustes.iphoneEnEspanol ? "Abrir Atajos" : "Abrir Shortcuts", systemImage: "arrow.up.forward.app")
        }
    }
}

// MARK: - Guía de Atajos

/// Los pasos nombran los botones en el idioma en que está el iPhone, porque así aparecen en Atajos.
struct PasosAtajos: View {
    enum Tipo { case abrir, cerrar }

    let app: AppObjetivo?
    let tipo: Tipo

    private var pasos: [String] {
        let es = Ajustes.iphoneEnEspanol
        let nombre = app.map { $0 == .otra ? "la app" : $0.nombre } ?? "la app"
        let evento = tipo == .abrir
            ? (es ? "Se abre" : "Is Opened")
            : (es ? "Se cierra" : "Is Closed")
        let quitar = tipo == .cerrar ? " Quita **\(es ? "Se abre" : "Is Opened")**." : ""
        let comunes = [
            "Abre \(es ? "**Atajos**" : "**Shortcuts**") y toca **\(es ? "Automatización" : "Automation")** abajo.",
            "Toca **\(es ? "Nueva automatización" : "New Automation")**, o **+** si ya tienes otras. En el buscador escribe **App** y elígela.",
            "En **\(es ? "Seleccionar" : "Choose")**, marca **\(nombre)** y confirma con ✓. Deja marcado **\(evento)**.\(quitar)",
            "Marca **\(es ? "Ejecutar inmediatamente" : "Run Immediately")** y toca **\(es ? "Siguiente" : "Next")**."
        ]
        // Con atajo propio se elige directo; las demás necesitan la acción y decirle qué app es.
        if tipo == .abrir, app?.tieneAtajo ?? true {
            return comunes + ["En el buscador escribe **Freno** y toca **Frenar \(app?.nombre ?? "Instagram")**. Ya está."]
        }
        return comunes + [
            "Toca **\(es ? "Crear atajo nuevo" : "Create New Shortcut")**, busca **Freno** y elige la acción **\(tipo == .abrir ? "Frenar app" : "Salí de la app")**.",
            "En la acción, toca **App** y elige **\(nombre == "la app" ? "la misma app" : nombre)**. Confirma con ✓."
        ]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            ForEach(Array(pasos.enumerated()), id: \.offset) { indice, paso in
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Text("\(indice + 1)")
                        .font(Tema.texto(.headline, .heavy))
                        .foregroundStyle(Tema.acento)
                        .frame(width: 18)
                    Text(LocalizedStringKey(paso))
                        .font(Tema.texto(.subheadline))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(.vertical, 6)
    }
}

struct GuiaAtajosView: View {
    let app: AppObjetivo?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Conecta \(app?.nombre ?? "tus apps")").font(Tema.titulo(30))
                    Text("Atajos le avisa a Freno cada vez que abres la app. Se hace una sola vez por app.")
                        .font(Tema.texto(.body))
                        .foregroundStyle(Tema.texto2)
                }
                Tarjeta { PasosAtajos(app: app, tipo: .abrir) }
                Tarjeta {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Para comprobarlo").font(Tema.texto(.headline, .bold))
                        Text("Sal de Freno y abre \(app?.nombre ?? "la app"): debe aparecer la pausa. Si el iPhone te pide permiso la primera vez, acéptalo.")
                            .font(.subheadline)
                            .foregroundStyle(Tema.texto2)
                    }
                }
                Button {
                    if let url = URL(string: "shortcuts://") { UIApplication.shared.open(url) }
                } label: {
                    Label(Ajustes.iphoneEnEspanol ? "Abrir Atajos" : "Abrir Shortcuts", systemImage: "arrow.up.forward.app")
                }
                .buttonStyle(EstiloBotonLleno(color: Tema.acento))
            }
            .padding(16)
        }
        .scrollIndicators(.hidden)
        .background(FondoFreno())
        .navigationBarTitleDisplayMode(.inline)
    }
}
