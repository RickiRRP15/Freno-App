import SwiftUI

struct HoyView: View {
    @State private var store = Store.shared
    @AppStorage(K.nombre) private var nombre = "Ricky"
    @AppStorage(K.appsActivas) private var appsActivasRaw = ""

    private var activas: [AppObjetivo] { Ajustes.parse(appsActivasRaw) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    encabezado
                    resumen
                    EnfoqueCard()
                    if activas.isEmpty {
                        tarjetaConfigurar
                    } else {
                        appsDeHoy
                    }
                    racha
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 32)
            }
            .scrollIndicators(.hidden)
            .background(Tema.fondo.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private var saludo: String {
        let hora = Calendar.current.component(.hour, from: Date())
        switch hora {
        case 5..<12: return "Buenos días"
        case 12..<19: return "Buenas tardes"
        default: return "Buenas noches"
        }
    }

    private var encabezado: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(Date().formatted(.dateTime.weekday(.wide).day().month(.wide)).capitalized)
                .font(.system(.subheadline, design: .rounded).weight(.medium))
                .foregroundStyle(Tema.texto2)
            Text("\(saludo), \(nombre)")
                .font(.system(size: 32, weight: .heavy, design: .rounded))
                .lineLimit(2)
                .minimumScaleFactor(0.8)
            if Ajustes.esHorarioNoche() {
                EtiquetaModo(texto: "Modo noche activo", icono: "moon.fill", color: Tema.aviso)
                    .padding(.top, 2)
            }
        }
        .padding(.top, 14)
    }

    private var resumen: some View {
        let hoy = store.hoy
        return Tarjeta {
            VStack(alignment: .leading, spacing: 18) {
                HStack(alignment: .center, spacing: 14) {
                    Text("\(hoy.totalFrenos)")
                        .font(.system(size: 66, weight: .black, design: .rounded))
                        .foregroundStyle(Tema.exito)
                        .contentTransition(.numericText())
                        .monospacedDigit()
                    VStack(alignment: .leading, spacing: 3) {
                        Text(hoy.totalFrenos == 1 ? "freno hoy" : "frenos hoy")
                            .font(.system(.title3, design: .rounded).weight(.bold))
                        Text("Veces que dijiste «mejor no»")
                            .font(.caption)
                            .foregroundStyle(Tema.texto2)
                    }
                    Spacer(minLength: 0)
                }
                HStack(spacing: 8) {
                    MiniDato(valor: "\(hoy.totalAperturas)", titulo: "Aperturas", color: Tema.acento)
                    MiniDato(valor: formatoMinutos(hoy.totalMinutos), titulo: "Tiempo dado", color: Tema.aviso)
                    MiniDato(valor: hoy.tasaTexto, titulo: "Tasa de freno", color: Tema.exito)
                }
            }
        }
    }

    private var appsDeHoy: some View {
        Tarjeta {
            VStack(alignment: .leading, spacing: 14) {
                TituloSeccion(texto: "Tus apps hoy")
                ForEach(activas) { app in
                    FilaAppHoy(app: app)
                    if app != activas.last {
                        Divider().overlay(Tema.borde)
                    }
                }
            }
        }
    }

    private var tarjetaConfigurar: some View {
        Tarjeta {
            VStack(alignment: .leading, spacing: 14) {
                Image(systemName: "bolt.circle.fill")
                    .font(.system(size: 34))
                    .foregroundStyle(Tema.gradiente)
                Text("Conecta tu primera app")
                    .font(.system(.title3, design: .rounded).weight(.bold))
                Text("Para que Freno aparezca cuando abres Instagram (o la que quieras), crea una automatización en Atajos. Toma un minuto.")
                    .font(.subheadline)
                    .foregroundStyle(Tema.texto2)
                NavigationLink {
                    GuiaAtajosView(app: .instagram)
                } label: {
                    Label("Ver la guía paso a paso", systemImage: "list.number")
                }
                .buttonStyle(EstiloBotonLleno(color: Tema.acento))
                Button {
                    Router.shared.mostrarPausa(.instagram, prueba: true)
                } label: {
                    Label("Probar cómo se ve la pausa", systemImage: "play.circle")
                }
                .buttonStyle(EstiloBotonBorde(color: Tema.acento))
            }
        }
    }

    private var racha: some View {
        let dias = store.racha
        return Tarjeta {
            HStack(spacing: 14) {
                Image(systemName: "flame.fill")
                    .font(.system(size: 34))
                    .foregroundStyle(dias > 0 ? Tema.acento : Tema.texto2)
                    .symbolEffect(.pulse, isActive: dias > 0)
                VStack(alignment: .leading, spacing: 3) {
                    Text(dias == 1 ? "1 día de racha" : "\(dias) días de racha")
                        .font(.system(.title3, design: .rounded).weight(.bold))
                    Text("Días seguidos sin pasarte de tus límites")
                        .font(.caption)
                        .foregroundStyle(Tema.texto2)
                }
                Spacer(minLength: 0)
            }
        }
    }
}

// MARK: - Fila de app

struct FilaAppHoy: View {
    let app: AppObjetivo
    @State private var store = Store.shared
    @AppStorage private var limite: Int

    init(app: AppObjetivo) {
        self.app = app
        _limite = AppStorage(wrappedValue: Ajustes.limitePorDefecto, K.limite(app))
    }

    var body: some View {
        let aperturas = store.aperturasHoy(app)
        let tope = max(1, limite)
        let pasado = aperturas >= tope
        HStack(spacing: 12) {
            IconoApp(app: app, tamano: 42)
            VStack(alignment: .leading, spacing: 7) {
                HStack {
                    Text(app.nombre)
                        .font(.system(.body, design: .rounded).weight(.semibold))
                    Spacer()
                    Text("\(aperturas)/\(tope)")
                        .font(.system(.subheadline, design: .rounded).weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(pasado ? Tema.rosa : Tema.texto2)
                }
                ProgressView(value: min(1, Double(aperturas) / Double(tope)))
                    .tint(pasado ? Tema.rosa : app.color)
                if let pase = store.paseActivo(app) {
                    HStack(spacing: 4) {
                        Image(systemName: "ticket.fill")
                        Text("Pase activo:")
                        Text(timerInterval: Date()...pase, countsDown: true)
                            .monospacedDigit()
                    }
                    .font(.caption)
                    .foregroundStyle(Tema.aviso)
                }
            }
        }
    }
}

// MARK: - Modo enfoque

struct EnfoqueCard: View {
    @State private var store = Store.shared
    @State private var minutos = 25
    @State private var confirmarFin = false

    var body: some View {
        Tarjeta {
            if store.enfoqueActivo, let fin = store.enfoqueFin {
                activo(fin: fin)
            } else {
                inactivo
            }
        }
        .confirmationDialog("¿Terminar el modo enfoque?", isPresented: $confirmarFin, titleVisibility: .visible) {
            Button("Terminar enfoque", role: .destructive) { store.terminarEnfoque() }
            Button("Seguir enfocado", role: .cancel) {}
        }
    }

    private func activo(fin: Date) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            TimelineView(.periodic(from: .now, by: 1)) { contexto in
                let inicio = store.enfoqueInicio ?? fin.addingTimeInterval(-1500)
                let duracion = max(1, fin.timeIntervalSince(inicio))
                let queda = max(0, fin.timeIntervalSince(contexto.date))
                HStack(spacing: 18) {
                    ZStack {
                        Circle()
                            .stroke(Color.white.opacity(0.08), lineWidth: 9)
                        Circle()
                            .trim(from: 0, to: queda / duracion)
                            .stroke(Tema.gradiente, style: StrokeStyle(lineWidth: 9, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        Image(systemName: queda > 0 ? "lock.fill" : "checkmark")
                            .font(.title3.weight(.bold))
                            .foregroundStyle(queda > 0 ? Tema.acento : Tema.exito)
                    }
                    .frame(width: 80, height: 80)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(queda > 0 ? "Modo enfoque" : "¡Enfoque completado!")
                            .font(.system(.headline, design: .rounded))
                        Text(formatoReloj(queda))
                            .font(.system(size: 34, weight: .heavy, design: .rounded))
                            .monospacedDigit()
                        Text("Termina a las \(fin.formatted(date: .omitted, time: .shortened))")
                            .font(.caption)
                            .foregroundStyle(Tema.texto2)
                    }
                    Spacer(minLength: 0)
                }
            }
            Button("Terminar antes") { confirmarFin = true }
                .buttonStyle(EstiloBotonBorde(color: Tema.texto2))
        }
    }

    private var inactivo: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Image(systemName: "scope")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(Tema.acento)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Modo enfoque")
                        .font(.system(.title3, design: .rounded).weight(.bold))
                    Text("Tus apps frenadas quedan cerradas hasta que termine.")
                        .font(.caption)
                        .foregroundStyle(Tema.texto2)
                }
            }
            HStack(spacing: 8) {
                ForEach([25, 50, 90], id: \.self) { m in
                    Chip(texto: "\(m) min", seleccionado: minutos == m) { minutos = m }
                }
            }
            Button {
                store.iniciarEnfoque(minutos: minutos)
            } label: {
                Label("Iniciar \(minutos) min", systemImage: "play.fill")
            }
            .buttonStyle(EstiloBotonLleno(color: Tema.acento))
        }
    }
}
