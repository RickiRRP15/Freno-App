import SwiftUI

struct AjustesView: View {
    @AppStorage(K.nombre) private var nombre = "Ricky"
    @AppStorage(K.esperaNormal) private var esperaNormal = 10
    @AppStorage(K.pausaProgresiva) private var pausaProgresiva = true
    @AppStorage(K.maxSesion) private var maxSesion = 15
    @AppStorage(K.nocheActiva) private var nocheActiva = true
    @AppStorage(K.nocheInicio) private var nocheInicio = 22
    @AppStorage(K.nocheFin) private var nocheFin = 6
    @AppStorage(K.esperaNoche) private var esperaNoche = 30
    @AppStorage(K.maxSesionNoche) private var maxSesionNoche = 5
    @AppStorage(K.esperaLimite) private var esperaLimite = 45
    @AppStorage(K.avisarFin) private var avisarFin = true
    @AppStorage(K.pedirMotivo) private var pedirMotivo = true
    @AppStorage(K.vibrar) private var vibrar = true
    @AppStorage(K.irAInicio) private var irAInicio = true
    @AppStorage(K.habitosPrimero) private var habitosPrimero = false
    @AppStorage(K.avisarHabitos) private var avisarHabitos = true
    @AppStorage(K.horaAvisoHabitos) private var horaAvisoHabitos = 21 * 60
    @AppStorage(K.appsActivas) private var appsActivasRaw = ""
    @AppStorage(K.alternativas) private var alternativas = Ajustes.alternativasPorDefecto

    @State private var confirmarBorrado = false
    @State private var router = Router.shared

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    LabeledContent("Tu nombre") {
                        TextField("Nombre", text: $nombre)
                            .multilineTextAlignment(.trailing)
                            .textInputAutocapitalization(.words)
                    }
                }
                .listRowBackground(Tema.tarjeta)

                Section {
                    Button { router.mostrarApps = true } label: {
                        HStack {
                            Label("Apps frenadas", systemImage: "square.grid.2x2.fill")
                            Spacer()
                            Text("\(Ajustes.parse(appsActivasRaw).count)").foregroundStyle(Tema.texto2)
                            Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(.tertiary)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .parteGuia(.apps)
                    NavigationLink {
                        GaleriaWidgets()
                    } label: {
                        Label("Widgets", systemImage: "widget.small")
                    }
                }
                .listRowBackground(Tema.tarjeta)

                pausa
                habitos
                noche
                enVezDeEso
                ayuda
                datos
            }
            .scrollContentBackground(.hidden)
            .background(FondoFreno())
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Ajustes")
            .navigationDestination(isPresented: $router.mostrarApps) { AppsView() }
            .onChange(of: avisarFin) { _, activado in
                if activado { Task { await Notificaciones.pedirPermiso() } }
            }
            .confirmationDialog("¿Borrar todas tus estadísticas?", isPresented: $confirmarBorrado, titleVisibility: .visible) {
                Button("Borrar todo", role: .destructive) { Store.shared.borrarTodo() }
                Button("Cancelar", role: .cancel) {}
            } message: {
                Text("Se borran tus frenos, aperturas y racha. Tus ajustes se quedan igual.")
            }
        }
    }

    private var pausa: some View {
        Section {
            Stepper("Pausa: \(esperaNormal) s", value: $esperaNormal, in: 5...60, step: 5)
                .parteGuia(.ajustes)
            Toggle("Más larga cada vez que entras", isOn: $pausaProgresiva).tint(Tema.exito)
            Stepper("Pausa al pasar el límite: \(esperaLimite) s", value: $esperaLimite, in: 15...180, step: 15)
            Stepper("Pase máximo: \(maxSesion) min", value: $maxSesion, in: 5...60, step: 5)
            Toggle("Preguntar para qué entro", isOn: $pedirMotivo).tint(Tema.exito)
            Toggle("Vibrar al ritmo de la respiración", isOn: $vibrar).tint(Tema.exito)
            Toggle("Ir al inicio al decir «mejor no»", isOn: $irAInicio).tint(Tema.exito)
            Toggle("Avisar cuando se acabe el pase", isOn: $avisarFin).tint(Tema.exito)
        } header: {
            Text("La pausa")
        } footer: {
            Text("Con «Más larga cada vez», cada apertura del día suma 2 segundos, hasta 20.")
        }
        .listRowBackground(Tema.tarjeta)
    }

    private var habitos: some View {
        Section {
            Toggle("Primero mis hábitos", isOn: $habitosPrimero).tint(Tema.exito)
            Toggle("Avisar si me falta alguno", isOn: $avisarHabitos.animation()).tint(Tema.exito)
            if avisarHabitos {
                DatePicker("A las", selection: horaAviso, displayedComponents: .hourAndMinute)
            }
        } header: {
            Text("Hábitos")
        } footer: {
            Text("Con «Primero mis hábitos», mientras te falte alguno la pausa dura 15 segundos más y los pases son de 5 minutos o menos.")
        }
        .listRowBackground(Tema.tarjeta)
        .onChange(of: avisarHabitos) { Recordatorios.programar() }
        .onChange(of: horaAvisoHabitos) { Recordatorios.programar() }
    }

    private var horaAviso: Binding<Date> {
        Binding(
            get: { Calendar.current.date(bySettingHour: horaAvisoHabitos / 60, minute: horaAvisoHabitos % 60, second: 0, of: Date()) ?? Date() },
            set: {
                let c = Calendar.current.dateComponents([.hour, .minute], from: $0)
                horaAvisoHabitos = (c.hour ?? 21) * 60 + (c.minute ?? 0)
            }
        )
    }

    private var noche: some View {
        Section {
            Toggle("Modo noche", isOn: $nocheActiva.animation()).tint(Tema.noche)
            if nocheActiva {
                selectorHora("Empieza", $nocheInicio)
                selectorHora("Termina", $nocheFin)
                Stepper("Pausa de noche: \(esperaNoche) s", value: $esperaNoche, in: 10...120, step: 5)
                Stepper("Pase máximo de noche: \(maxSesionNoche) min", value: $maxSesionNoche, in: 1...15)
            }
        } header: {
            Text("Noche")
        } footer: {
            Text("En ese horario la pausa es más larga y los pases más cortos.")
        }
        .listRowBackground(Tema.tarjeta)
    }

    private func selectorHora(_ titulo: String, _ hora: Binding<Int>) -> some View {
        Picker(titulo, selection: hora) {
            ForEach(0..<24, id: \.self) { Text(formatoHora($0)).tag($0) }
        }
    }

    private var enVezDeEso: some View {
        Section {
            TextField("Una idea por línea", text: $alternativas, axis: .vertical)
                .lineLimit(3...10)
            if alternativas != Ajustes.alternativasPorDefecto {
                Button("Volver a las de fábrica") { alternativas = Ajustes.alternativasPorDefecto }
            }
        } header: {
            Text("En vez de eso")
        } footer: {
            Text("Cuando ya cumpliste tus hábitos del día, Freno te propone una de estas en vez de la app. Escribe una por línea.")
        }
        .listRowBackground(Tema.tarjeta)
    }

    private var ayuda: some View {
        Section("Ayuda") {
            Button {
                withAnimation(.easeInOut(duration: 0.3)) { Router.shared.mostrarTutorial = true }
            } label: {
                Label("Ver el tutorial desde el principio", systemImage: "graduationcap.fill")
            }
            NavigationLink {
                GuiaAtajosView(app: nil)
            } label: {
                Label("Cómo conectar una app", systemImage: "list.number")
            }
            Button {
                withAnimation { Router.shared.probarPausa(.instagram) }
            } label: {
                Label("Probar la pausa", systemImage: "play.fill")
            }
        }
        .listRowBackground(Tema.tarjeta)
    }

    private var datos: some View {
        Section {
            Button("Borrar estadísticas", role: .destructive) { confirmarBorrado = true }
        } footer: {
            Text("Todo se guarda solo en tu iPhone. Freno no usa internet.\n\nFreno \(Ajustes.versionApp)")
        }
        .listRowBackground(Tema.tarjeta)
    }
}
