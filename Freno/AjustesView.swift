import SwiftUI

struct AjustesView: View {
    @AppStorage(K.nombre) private var nombre = "Ricky"
    @AppStorage(K.esperaNormal) private var esperaNormal = 10
    @AppStorage(K.maxSesion) private var maxSesion = 15
    @AppStorage(K.nocheActiva) private var nocheActiva = true
    @AppStorage(K.nocheInicio) private var nocheInicio = 22
    @AppStorage(K.nocheFin) private var nocheFin = 6
    @AppStorage(K.esperaNoche) private var esperaNoche = 30
    @AppStorage(K.maxSesionNoche) private var maxSesionNoche = 5
    @AppStorage(K.esperaLimite) private var esperaLimite = 45
    @AppStorage(K.avisarFin) private var avisarFin = true

    @State private var mostrarTutorial = false
    @State private var confirmarBorrado = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Tú") {
                    TextField("Tu nombre", text: $nombre)
                        .textInputAutocapitalization(.words)
                }
                .listRowBackground(Tema.tarjeta)

                Section {
                    Stepper("Pausa: \(esperaNormal) s", value: $esperaNormal, in: 5...60, step: 5)
                    Stepper("Pase máximo: \(maxSesion) min", value: $maxSesion, in: 5...60, step: 5)
                    Stepper("Pausa al pasar el límite: \(esperaLimite) s", value: $esperaLimite, in: 15...180, step: 15)
                } header: {
                    Text("Pausa")
                } footer: {
                    Text("La pausa es la cuenta regresiva antes de poder abrir la app. El pase es el tiempo que te das para usarla.")
                }
                .listRowBackground(Tema.tarjeta)

                Section {
                    Toggle("Modo noche", isOn: $nocheActiva)
                        .tint(Tema.aviso)
                    if nocheActiva {
                        Picker("Empieza", selection: $nocheInicio) {
                            ForEach(0..<24, id: \.self) { hora in
                                Text(formatoHora(hora)).tag(hora)
                            }
                        }
                        Picker("Termina", selection: $nocheFin) {
                            ForEach(0..<24, id: \.self) { hora in
                                Text(formatoHora(hora)).tag(hora)
                            }
                        }
                        Stepper("Pausa de noche: \(esperaNoche) s", value: $esperaNoche, in: 10...120, step: 5)
                        Stepper("Pase máximo de noche: \(maxSesionNoche) min", value: $maxSesionNoche, in: 1...15)
                    }
                } header: {
                    Text("Modo noche")
                } footer: {
                    Text("En ese horario la pausa es más larga y los pases más cortos, para que no te quedes scrolleando antes de dormir.")
                }
                .listRowBackground(Tema.tarjeta)

                Section("Avisos") {
                    Toggle("Avisarme cuando se acabe mi pase", isOn: $avisarFin)
                        .tint(Tema.exito)
                }
                .listRowBackground(Tema.tarjeta)

                Section("Ayuda") {
                    Button {
                        mostrarTutorial = true
                    } label: {
                        Label("Ver el tutorial otra vez", systemImage: "play.rectangle.on.rectangle")
                    }
                    NavigationLink {
                        GuiaAtajosView(app: nil)
                    } label: {
                        Label("Guía de Atajos", systemImage: "list.number")
                    }
                    Button {
                        Router.shared.mostrarPausa(.instagram, prueba: true)
                    } label: {
                        Label("Probar la pausa", systemImage: "play.circle")
                    }
                }
                .listRowBackground(Tema.tarjeta)

                Section {
                    Button("Borrar estadísticas", role: .destructive) {
                        confirmarBorrado = true
                    }
                } header: {
                    Text("Datos")
                } footer: {
                    Text("Todo se guarda solo en tu iPhone. Freno no usa internet ni envía datos a ningún lado.\n\nFreno \(Ajustes.versionApp) · hecha a la medida para \(nombre)")
                }
                .listRowBackground(Tema.tarjeta)
            }
            .scrollContentBackground(.hidden)
            .background(Tema.fondo.ignoresSafeArea())
            .navigationTitle("Ajustes")
            .onChange(of: avisarFin) { _, activado in
                if activado { Task { await Notificaciones.pedirPermiso() } }
            }
            .confirmationDialog("¿Borrar todas tus estadísticas?", isPresented: $confirmarBorrado, titleVisibility: .visible) {
                Button("Borrar todo", role: .destructive) { Store.shared.borrarTodo() }
                Button("Cancelar", role: .cancel) {}
            } message: {
                Text("Se borran tus frenos, aperturas y racha. Tus ajustes se quedan igual.")
            }
            .fullScreenCover(isPresented: $mostrarTutorial) {
                TutorialView { mostrarTutorial = false }
            }
        }
    }
}
