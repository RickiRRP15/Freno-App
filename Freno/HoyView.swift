import SwiftUI

struct HoyView: View {
    @State private var store = Store.shared
    @State private var router = Router.shared
    @AppStorage(K.nombre) private var nombre = "Ricky"
    @AppStorage(K.appsActivas) private var appsActivasRaw = ""

    private var activas: [AppObjetivo] { Ajustes.parse(appsActivasRaw) }

    var body: some View {
        NavigationStack {
            ScrollViewReader { lector in
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        encabezado
                        resumen.parteGuia(.resumen)
                        HabitosHoyCard()
                        EnfoqueCard()
                        Group {
                            if activas.isEmpty { tarjetaConfigurar } else { appsDeHoy }
                        }
                        .parteGuia(.appsHoy)
                        racha
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 32)
                }
                .scrollIndicators(.hidden)
                .onChange(of: router.pasoRecorrido) { _, paso in
                    guard let paso, let parte = PasoRecorrido.todos[safe: paso]?.parte else { return }
                    withAnimation(.easeInOut(duration: 0.4)) { lector.scrollTo(parte, anchor: .center) }
                }
            }
            .background(FondoFreno(color: colorDia))
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    // MARK: Estado del día

    /// Parte del límite diario que ya gastaste, sumando todas las apps activas.
    private var gastado: Double {
        let tope = activas.reduce(0) { $0 + Ajustes.limite($1) }
        guard tope > 0 else { return 0 }
        return Double(activas.reduce(0) { $0 + store.aperturasHoy($1) }) / Double(tope)
    }

    private var algunaPasada: Bool {
        activas.contains { store.aperturasHoy($0) > Ajustes.limite($0) }
    }

    private var colorDia: Color {
        if algunaPasada { return Tema.rosa }
        return gastado > 0.7 ? Tema.aviso : Tema.exito
    }

    private var colorDia2: Color {
        if algunaPasada { return Tema.acento }
        return gastado > 0.7 ? Tema.acento : Tema.exito2
    }

    private var fraseDia: String {
        let hoy = store.hoy
        if algunaPasada { return "Te pasaste en una app. Mañana arrancas de cero." }
        if gastado > 0.7 { return "Te queda poco margen por hoy." }
        if hoy.totalIntentos == 0 { return "Todo tranquilo por ahora." }
        return hoy.totalFrenos >= hoy.totalAperturas ? "Vas ganando: frenas más de lo que entras." : "Vas dentro de tus límites."
    }

    private var saludo: String {
        switch Calendar.current.component(.hour, from: Date()) {
        case 5..<12: return "Buenos días"
        case 12..<19: return "Buenas tardes"
        default: return "Buenas noches"
        }
    }

    // MARK: Partes

    private var encabezado: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 2) {
                Text(formatoFecha(Date(), "EEEE d 'de' MMMM").prefix(1).uppercased()
                     + formatoFecha(Date(), "EEEE d 'de' MMMM").dropFirst())
                    .font(Tema.texto(.subheadline, .medium))
                    .foregroundStyle(Tema.texto2)
                Text("\(saludo), \(nombre)")
                    .font(Tema.titulo(30))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            Spacer(minLength: 8)
            if Ajustes.esHorarioNoche() {
                Image(systemName: "moon.fill")
                    .foregroundStyle(Tema.noche)
                    .padding(10)
                    .background(Circle().fill(Tema.noche.opacity(0.16)))
                    .accessibilityLabel("Modo noche activo")
            }
        }
        .padding(.top, 14)
    }

    private var resumen: some View {
        let hoy = store.hoy
        return VStack(spacing: 16) {
            ZStack {
                Orbe(
                    color: colorDia, color2: colorDia2,
                    llenado: 0.7, inquietud: 0.25 + 0.75 * min(1, gastado), tamano: 230
                )
                VStack(spacing: -4) {
                    Text("\(hoy.totalFrenos)")
                        .font(.system(size: 76, weight: .black, design: .rounded))
                        .monospacedDigit()
                        .contentTransition(.numericText())
                    Text(hoy.totalFrenos == 1 ? "freno hoy" : "frenos hoy")
                        .font(Tema.texto(.headline, .bold))
                }
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.35), radius: 8, y: 2)
                .accessibilityElement(children: .combine)
            }
            .frame(maxWidth: .infinity)

            Text(fraseDia)
                .font(Tema.texto(.headline, .semibold))
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)

            HStack(spacing: 12) {
                Dato(valor: "\(hoy.totalAperturas)", titulo: hoy.totalAperturas == 1 ? "apertura" : "aperturas")
                Dato(valor: formatoMinutos(hoy.totalMinutos), titulo: "en esas apps")
                Dato(valor: "~\(formatoMinutos(store.minutosRecuperados(hoy)))", titulo: "que no gastaste", color: Tema.exito)
            }
            .padding(.horizontal, 6)
        }
        .padding(.bottom, 6)
    }

    private var appsDeHoy: some View {
        Tarjeta {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    TituloSeccion(texto: "Tus apps")
                    Button("Ajustar") { router.irAApps() }
                        .font(Tema.texto(.subheadline, .semibold))
                        .foregroundStyle(Tema.acento)
                        .frame(minHeight: 32)
                }
                ForEach(activas) { app in FilaAppHoy(app: app) }
            }
        }
    }

    private var tarjetaConfigurar: some View {
        Tarjeta {
            VStack(alignment: .leading, spacing: 14) {
                Text("Conecta tu primera app").font(Tema.texto(.title3, .bold))
                Text("Freno aparece cuando abres Instagram, o la que quieras, gracias a una automatización de Atajos. Se hace una vez y toma un minuto.")
                    .font(.subheadline)
                    .foregroundStyle(Tema.texto2)
                NavigationLink {
                    GuiaAtajosView(app: .instagram)
                } label: {
                    Label("Ver los pasos", systemImage: "list.number")
                }
                .buttonStyle(EstiloBotonLleno(color: Tema.acento))
                Button {
                    withAnimation { Router.shared.probarPausa(.instagram) }
                } label: {
                    Label("Probar la pausa", systemImage: "play.fill")
                }
                .buttonStyle(EstiloBotonCristal())
            }
        }
    }

    private var racha: some View {
        let dias = store.racha
        return Tarjeta {
            HStack(spacing: 16) {
                Image(systemName: "flame.fill")
                    .font(.system(size: 36))
                    .foregroundStyle(dias > 0 ? AnyShapeStyle(Tema.gradiente) : AnyShapeStyle(Tema.texto2))
                    .symbolEffect(.breathe.plain, isActive: dias > 0)
                VStack(alignment: .leading, spacing: 3) {
                    Text(dias == 0 ? "Sin racha todavía" : plural(dias, "día de racha", "días de racha"))
                        .font(Tema.texto(.title3, .bold))
                    Text(store.mejorRacha > dias
                         ? "Tu mejor marca: \(plural(store.mejorRacha, "día", "días"))"
                         : "Días seguidos sin pasarte de tus límites")
                        .font(.caption)
                        .foregroundStyle(Tema.texto2)
                }
            }
        }
    }
}

extension Array {
    subscript(safe i: Int) -> Element? { indices.contains(i) ? self[i] : nil }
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
            IconoApp(app: app, tamano: 44)
            VStack(alignment: .leading, spacing: 7) {
                HStack {
                    Text(app.nombre).font(Tema.texto(.body, .semibold))
                    Spacer()
                    if let pase = store.paseActivo(app) {
                        Label {
                            Text(timerInterval: min(Date(), pase)...pase, countsDown: true).monospacedDigit()
                        } icon: {
                            Image(systemName: "timer")
                        }
                        .font(Tema.texto(.subheadline, .semibold))
                        .foregroundStyle(Tema.aviso)
                    } else {
                        Text("\(aperturas) de \(tope)")
                            .font(Tema.texto(.subheadline, .semibold))
                            .monospacedDigit()
                            .foregroundStyle(pasado ? Tema.rosa : Tema.texto2)
                    }
                }
                barra(parte: min(1, Double(aperturas) / Double(tope)), color: pasado ? Tema.rosa : app.color)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func barra(parte: Double, color: Color) -> some View {
        Capsule()
            .fill(Color.white.opacity(0.08))
            .frame(height: 7)
            .overlay(alignment: .leading) {
                GeometryReader { g in
                    Capsule()
                        .fill(color.gradient)
                        .frame(width: parte > 0 ? max(7, g.size.width * parte) : 0)
                        .animation(.spring(response: 0.6, dampingFraction: 0.8), value: parte)
                }
            }
    }
}

// MARK: - Acceso rápido al enfoque

struct EnfoqueCard: View {
    @State private var store = Store.shared
    @AppStorage(K.tecnica) private var tecnicaRaw = TecnicaEnfoque.pomodoro.rawValue

    var body: some View {
        Button {
            Router.shared.pestana = .enfoque
        } label: {
            Tarjeta {
                if let bloque = store.bloque { enCurso(bloque) } else { libre }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func enCurso(_ bloque: BloqueEnfoque) -> some View {
        HStack(spacing: 16) {
            AnilloEnfoque(inicio: bloque.inicio, fin: bloque.fin, grosor: 7) { queda in
                Image(systemName: queda == 0 ? "checkmark" : (bloque.esEnfoque ? "lock.fill" : "cup.and.saucer.fill"))
                    .font(.headline.weight(.bold))
                    .foregroundStyle(queda > 0 && bloque.esEnfoque ? Tema.acento : Tema.exito)
            }
            .frame(width: 58, height: 58)
            VStack(alignment: .leading, spacing: 0) {
                Text(bloque.titulo).font(Tema.texto(.subheadline, .semibold)).foregroundStyle(Tema.texto2)
                TimelineView(.periodic(from: .now, by: 1)) { linea in
                    Text(formatoReloj(max(0, bloque.fin.timeIntervalSince(linea.date))))
                        .font(Tema.titulo(32))
                        .monospacedDigit()
                }
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(.footnote.weight(.bold)).foregroundStyle(Tema.texto2)
        }
    }

    private var libre: some View {
        let tecnica = TecnicaEnfoque(rawValue: tecnicaRaw) ?? .pomodoro
        return HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Modo enfoque").font(Tema.texto(.title3, .bold))
                Text("\(tecnica.nombre), \(Ajustes.plan(tecnica).enfoque) minutos")
                    .font(.subheadline)
                    .foregroundStyle(Tema.texto2)
            }
            Spacer(minLength: 0)
            Button {
                Router.shared.pestana = .enfoque
                store.empezarSesion(tecnica)
            } label: {
                Image(systemName: "play.fill")
                    .font(.title3)
                    .foregroundStyle(.black)
                    .frame(width: 54, height: 54)
                    .background(Circle().fill(Tema.acento.gradient))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Empezar enfoque")
        }
    }
}
