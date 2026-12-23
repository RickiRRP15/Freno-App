import UIKit
import SwiftUI

struct AppsView: View {
    @AppStorage(K.appsActivas) private var activasRaw = ""

    private var activas: [AppObjetivo] { Ajustes.parse(activasRaw) }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Elige qué apps frenar")
                            .font(.system(.title3, design: .rounded).weight(.bold))
                        Text("Activa una app, ajusta su límite diario y crea su automatización en Atajos. Sin la automatización, Freno no se entera de que la abriste.")
                            .font(.subheadline)
                            .foregroundStyle(Tema.texto2)
                    }
                    .padding(.vertical, 6)
                }
                .listRowBackground(Tema.tarjeta)

                Section("Apps") {
                    ForEach(AppObjetivo.allCases) { app in
                        NavigationLink {
                            AppDetalleView(app: app)
                        } label: {
                            FilaApp(app: app, activa: activas.contains(app))
                        }
                    }
                }
                .listRowBackground(Tema.tarjeta)

                Section {
                    NavigationLink {
                        GuiaAtajosView(app: nil)
                    } label: {
                        Label("Guía completa de Atajos", systemImage: "list.number")
                    }
                }
                .listRowBackground(Tema.tarjeta)
            }
            .scrollContentBackground(.hidden)
            .background(Tema.fondo.ignoresSafeArea())
            .navigationTitle("Apps")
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
            IconoApp(app: app, tamano: 38)
                .opacity(activa ? 1 : 0.45)
            VStack(alignment: .leading, spacing: 2) {
                Text(app.nombre)
                    .font(.system(.body, design: .rounded).weight(.semibold))
                Text(activa ? "Frenada · límite \(limite) al día" : "Sin frenar")
                    .font(.caption)
                    .foregroundStyle(activa ? Tema.exito : Tema.texto2)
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
        List {
            Section {
                HStack(spacing: 14) {
                    IconoApp(app: app, tamano: 56)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(app.nombre)
                            .font(.system(.title2, design: .rounded).weight(.bold))
                        Text("Hoy: \(store.aperturasHoy(app)) aperturas · \(store.hoy.frenos[app.rawValue] ?? 0) frenos")
                            .font(.caption)
                            .foregroundStyle(Tema.texto2)
                    }
                }
                .padding(.vertical, 6)
                Toggle("Frenar esta app", isOn: activa)
                    .tint(Tema.exito)
            }
            .listRowBackground(Tema.tarjeta)

            Section {
                Stepper(value: $limite, in: 1...50) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Límite diario: \(limite) aperturas")
                        Text("Después del límite la pausa dura más y solo puedes darte pases cortos.")
                            .font(.caption)
                            .foregroundStyle(Tema.texto2)
                    }
                }
            } header: {
                Text("Límite")
            }
            .listRowBackground(Tema.tarjeta)

            Section {
                PasosAtajos(nombreApp: app.nombre)
                Button {
                    if let url = URL(string: "shortcuts://") { UIApplication.shared.open(url) }
                } label: {
                    Label("Abrir Atajos", systemImage: "arrow.up.forward.app")
                }
                Button {
                    Router.shared.mostrarPausa(app, prueba: true)
                } label: {
                    Label("Probar la pausa de \(app.nombre)", systemImage: "play.circle")
                }
            } header: {
                Text("Automatización")
            }
            .listRowBackground(Tema.tarjeta)
        }
        .scrollContentBackground(.hidden)
        .background(Tema.fondo.ignoresSafeArea())
        .navigationTitle(app.nombre)
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Guía de Atajos

struct PasosAtajos: View {
    let nombreApp: String

    private var pasos: [String] {
        [
            "Abre la app **Atajos** y entra en la pestaña **Automatización**.",
            "Toca **+** (o **Nueva automatización**).",
            "Elige **App**.",
            "Toca **Elegir**, selecciona **\(nombreApp)** y deja marcado solo **Se abre**.",
            "Marca **Ejecutar inmediatamente** y desactiva **Notificar al ejecutar**. Toca **Siguiente**.",
            "Toca **Nueva automatización en blanco** y luego **Añadir acción**.",
            "Busca **Freno** y elige la acción **Frenar app**.",
            "En la acción, toca **App** y elige **\(nombreApp)**. Toca **OK**. ¡Listo!"
        ]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            ForEach(Array(pasos.enumerated()), id: \.offset) { indice, paso in
                HStack(alignment: .top, spacing: 12) {
                    Text("\(indice + 1)")
                        .font(.system(.subheadline, design: .rounded).weight(.heavy))
                        .foregroundStyle(Color.black)
                        .frame(width: 26, height: 26)
                        .background(Circle().fill(Tema.acento))
                    Text(LocalizedStringKey(paso))
                        .font(.system(.subheadline, design: .rounded))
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
            VStack(alignment: .leading, spacing: 16) {
                Tarjeta {
                    VStack(alignment: .leading, spacing: 10) {
                        Image(systemName: "bolt.circle.fill")
                            .font(.system(size: 40))
                            .foregroundStyle(Tema.gradiente)
                        Text("Conecta Freno con Atajos")
                            .font(.system(.title2, design: .rounded).weight(.heavy))
                        Text("Atajos avisa a Freno cada vez que abres una app. Si tienes un pase activo, la app abre directo; si no, aparece la pausa. Haz esto una vez por cada app que quieras frenar.")
                            .font(.subheadline)
                            .foregroundStyle(Tema.texto2)
                    }
                }

                Tarjeta {
                    PasosAtajos(nombreApp: app?.nombre ?? "la app (por ejemplo, Instagram)")
                }

                Tarjeta {
                    VStack(alignment: .leading, spacing: 10) {
                        Label("Consejos", systemImage: "lightbulb.fill")
                            .font(.system(.headline, design: .rounded))
                            .foregroundStyle(Tema.aviso)
                        Text("• Crea una automatización separada para cada app.\n• Si la primera vez iOS te pide permiso para que Freno se abra, tócale **Permitir**.\n• Para probar, cierra Freno y abre la app: debe aparecer la pausa.\n• Puedes poner la acción **Iniciar modo enfoque** en el botón de Acción de tu iPhone.")
                            .font(.subheadline)
                            .foregroundStyle(Tema.texto2)
                    }
                }

                Button {
                    if let url = URL(string: "shortcuts://") { UIApplication.shared.open(url) }
                } label: {
                    Label("Abrir Atajos", systemImage: "arrow.up.forward.app")
                }
                .buttonStyle(EstiloBotonLleno(color: Tema.acento))
            }
            .padding(16)
        }
        .scrollIndicators(.hidden)
        .background(Tema.fondo.ignoresSafeArea())
        .navigationTitle("Guía de Atajos")
        .navigationBarTitleDisplayMode(.inline)
    }
}
