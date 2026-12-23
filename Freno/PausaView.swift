import SwiftUI
import UIKit

/// La pantalla que aparece cuando abres una app frenada.
struct PausaView: View {
    let solicitud: SolicitudPausa
    let alCerrar: () -> Void

    enum Fase: Equatable { case respirando, eligiendo, frenado, enfoque }

    @State private var store = Store.shared
    @AppStorage(K.nombre) private var nombre = "Ricky"
    @AppStorage(K.pedirMotivo) private var pedirMotivo = true
    @Environment(\.scenePhase) private var fasePantalla

    @State private var fase: Fase
    @State private var plan: PlanPausa
    @State private var minutos: Int
    @State private var motivo: Motivo? = nil
    @State private var alternativa: String
    @State private var decidido = false
    @State private var estuvoActiva = false
    @State private var alerta: String? = nil

    // Reloj de la pausa: solo avanza mientras la estás mirando.
    @State private var acumulado: Double = 0
    @State private var desde: Date? = nil
    @State private var haptica = Haptica()

    private var app: AppObjetivo { solicitud.app }
    private var respiracion: Respiracion { Respiracion(total: Double(plan.espera)) }

    init(solicitud: SolicitudPausa, alCerrar: @escaping () -> Void) {
        self.solicitud = solicitud
        self.alCerrar = alCerrar
        let store = Store.shared
        var plan = store.plan(solicitud.app)
        if solicitud.esPrueba {
            plan = PlanPausa(modo: plan.modo, espera: min(8, plan.espera), opciones: plan.opciones)
        }
        _plan = State(initialValue: plan)
        _minutos = State(initialValue: plan.sugerida)
        _alternativa = State(initialValue: Habitos.shared.propuesta())
        let enEnfoque = store.enfoqueActivo && !solicitud.esPrueba
        _fase = State(initialValue: enEnfoque ? .enfoque : .respirando)
        #if DEBUG
        if let forzada = Demo.fasePausa { _fase = State(initialValue: forzada) }
        #endif
    }

    var body: some View {
        ZStack {
            FondoFreno(color: colorOrbe, fuerza: 0.34)
                .animation(.easeInOut(duration: 0.7), value: fase)

            VStack(spacing: 0) {
                cabecera
                Spacer(minLength: 8)
                contenido
                Spacer(minLength: 8)
                pie
            }
            .padding(.horizontal, 24)
            .padding(.top, 8)
            .padding(.bottom, 8)
        }
        .task(id: desde) { await esperar() }
        .onChange(of: fasePantalla, initial: true) { _, nueva in cambioPantalla(nueva) }
        .onDisappear { haptica.parar() }
        .sensoryFeedback(.success, trigger: fase) { _, nueva in nueva == .frenado }
        .sensoryFeedback(.impact(weight: .light), trigger: fase) { _, nueva in nueva == .eligiendo }
        .alert(solicitud.esPrueba ? "Modo prueba" : "Freno", isPresented: hayAlerta) {
            Button("OK") { alCerrar() }
        } message: {
            Text(alerta ?? "")
        }
    }

    private var hayAlerta: Binding<Bool> {
        Binding(get: { alerta != nil }, set: { if !$0 { alerta = nil } })
    }

    // MARK: - Colores

    private var colorOrbe: Color {
        switch fase {
        case .frenado: return Tema.exito
        case .enfoque: return Tema.acento
        case .respirando, .eligiendo:
            switch plan.modo {
            case .limite: return Tema.rosa
            case .noche: return Tema.noche
            case .normal: return app.color
            }
        }
    }

    private var colorOrbe2: Color {
        switch fase {
        case .frenado: return Tema.exito2
        case .enfoque: return Tema.rosa
        case .respirando, .eligiendo: return plan.modo == .limite ? Tema.acento : Tema.noche
        }
    }

    // MARK: - Cabecera

    private var cabecera: some View {
        HStack(spacing: 10) {
            IconoApp(app: app, tamano: 34)
            Text(app.nombre).font(Tema.texto(.headline, .bold))
            Spacer()
            if solicitud.esPrueba {
                Etiqueta(texto: "Prueba", icono: "eye.fill", color: Tema.aviso)
            } else if fase == .enfoque {
                Etiqueta(texto: "Enfoque", icono: "lock.fill", color: Tema.acento)
            } else if fase != .frenado {
                etiquetaModo
            }
        }
        .frame(minHeight: 44)
    }

    @ViewBuilder
    private var etiquetaModo: some View {
        switch plan.modo {
        case .limite: Etiqueta(texto: "Límite pasado", icono: "exclamationmark.triangle.fill", color: Tema.rosa)
        case .noche: Etiqueta(texto: "Modo noche", icono: "moon.fill", color: Tema.noche)
        case .normal: EmptyView()
        }
    }

    // MARK: - Contenido

    @ViewBuilder
    private var contenido: some View {
        if fase == .enfoque {
            vistaEnfoque
        } else {
            VStack(spacing: fase == .eligiendo ? 18 : 28) {
                orbe
                switch fase {
                case .respirando: textoRespirando.transition(.opacity)
                case .eligiendo: vistaEligiendo.transition(.move(edge: .bottom).combined(with: .opacity))
                default: textoFrenado.transition(.scale(scale: 0.92).combined(with: .opacity))
                }
            }
        }
    }

    private func transcurrido(_ ahora: Date) -> Double {
        let vivo = desde.map { ahora.timeIntervalSince($0) } ?? 0
        return min(Double(plan.espera), max(0, acumulado + vivo))
    }

    /// Un solo orbe para toda la pantalla: cambia de tamaño y color, pero nunca desaparece.
    private var orbe: some View {
        let chico = fase == .eligiendo
        return ZStack {
            TimelineView(.animation(paused: fase != .respirando)) { linea in
                let t = transcurrido(linea.date)
                ZStack {
                    Orbe(
                        color: colorOrbe, color2: colorOrbe2,
                        llenado: fase == .respirando ? respiracion.llenado(t) : 0.8,
                        inquietud: plan.modo == .limite && fase != .frenado ? 1 : 0.45,
                        tamano: 290
                    )
                    if fase == .respirando { numero(t) }
                }
            }
            if fase == .frenado {
                Chispas(colores: [Tema.exito, Tema.aviso, .white, Tema.exito2])
                    .frame(width: 420, height: 420)
                Image(systemName: "checkmark")
                    .font(.system(size: 84, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.25), radius: 10, y: 4)
                    .transition(.scale(scale: 0.2).combined(with: .opacity))
            }
        }
        .frame(width: 290, height: 290)
        .scaleEffect(chico ? 0.34 : 1)
        .frame(height: chico ? 96 : 290)
    }

    private func numero(_ t: Double) -> some View {
        let restante = max(1, Int((Double(plan.espera) - t).rounded(.up)))
        return VStack(spacing: 0) {
            Text("\(restante)")
                .font(.system(size: 78, weight: .black, design: .rounded))
                .monospacedDigit()
                .contentTransition(.numericText(countsDown: true))
                .animation(.snappy, value: restante)
            Text(respiracion.inhalando(t) ? "Inhala" : "Exhala")
                .font(Tema.texto(.title3, .semibold))
                .contentTransition(.opacity)
        }
        .foregroundStyle(.white)
        .shadow(color: .black.opacity(0.35), radius: 8, y: 2)
        .accessibilityElement(children: .combine)
    }

    private var textoRespirando: some View {
        VStack(spacing: 22) {
            VStack(spacing: 8) {
                Text(plan.modo == .limite ? "Ya llegaste a tu límite" : "Respira antes de entrar")
                    .font(Tema.titulo(29))
                Text(preguntaInicial)
                    .font(Tema.texto(.body))
                    .foregroundStyle(Tema.texto2)
            }
            .multilineTextAlignment(.center)
            lineaHoy
            if let texto = textoHabitos {
                Label(texto, systemImage: "checkmark.circle")
                    .font(Tema.texto(.subheadline, .semibold))
                    .foregroundStyle(Tema.aviso)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
            }
        }
    }

    private var textoHabitos: String? {
        let faltan = Habitos.shared.pendientesHoy
        guard let primero = faltan.first else { return nil }
        return faltan.count == 1 ? "Hoy te falta: \(primero.propuesta)" : "Hoy te faltan \(faltan.count) hábitos"
    }

    private var preguntaInicial: String {
        let n = store.aperturasHoy(app)
        if plan.modo == .limite {
            return "Hoy ya abriste \(app.enFrase) \(plural(n, "vez", "veces")). ¿Hace falta otra?"
        }
        if n == 0 { return "¿De verdad necesitas abrir \(app.enFrase) ahora?" }
        return "Sería tu apertura número \(n + 1) de hoy."
    }

    private var lineaHoy: some View {
        let hoy = store.hoy
        let aperturas = store.aperturasHoy(app)
        let limite = Ajustes.limite(app)
        return HStack(spacing: 12) {
            Dato(valor: "\(aperturas) de \(limite)", titulo: "aperturas hoy", color: aperturas >= limite ? Tema.rosa : .white)
            Dato(valor: formatoMinutos(hoy.minutosUso(app.rawValue)), titulo: "tiempo hoy")
            Dato(valor: "\(hoy.frenos[app.rawValue] ?? 0)", titulo: "frenos hoy", color: Tema.exito)
        }
        .padding(.top, 14)
        .overlay(alignment: .top) { Rectangle().fill(Tema.borde).frame(height: 1) }
    }

    // MARK: Elegir

    private var vistaEligiendo: some View {
        VStack(alignment: .leading, spacing: 22) {
            VStack(alignment: .leading, spacing: 12) {
                Text("¿Para qué vas a entrar?").font(Tema.titulo(26))
                LazyVGrid(columns: [GridItem(spacing: 8), GridItem(spacing: 8)], spacing: 8) {
                    ForEach(Motivo.todos) { m in
                        Chip(texto: m.texto, icono: m.icono, seleccionado: motivo == m, color: m.esExcusa ? Tema.rosa : Tema.aviso) {
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                                motivo = motivo == m ? nil : m
                            }
                        }
                    }
                }
            }
            if motivo?.esExcusa == true {
                consejo.transition(.opacity.combined(with: .scale(scale: 0.96)))
            } else {
                selectorTiempo.transition(.opacity)
            }
        }
    }

    private var consejo: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("\(app == .otra ? "Esta app" : app.nombre) no te lo va a quitar. Mejor:")
                .font(Tema.texto(.subheadline))
                .foregroundStyle(Tema.texto2)
            Text(alternativa)
                .font(Tema.texto(.title3, .bold))
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, minHeight: 84, alignment: .leading)
    }

    private var selectorTiempo: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("¿Cuánto tiempo?").font(Tema.texto(.headline, .bold))
            HStack(spacing: 8) {
                ForEach(plan.opciones, id: \.self) { m in
                    Chip(texto: "\(m) min", seleccionado: minutos == m, color: .white) { minutos = m }
                }
            }
        }
        .frame(minHeight: 84, alignment: .top)
    }

    // MARK: Frenado

    private var textoFrenado: some View {
        VStack(spacing: 10) {
            Text("Bien hecho, \(nombre)")
                .font(Tema.titulo(31))
            Text(textoFrenos)
                .font(Tema.texto(.body))
                .foregroundStyle(Tema.texto2)
            Text(alternativa)
                .font(Tema.texto(.title3, .bold))
                .foregroundStyle(Tema.exito)
                .padding(.top, 14)
        }
        .multilineTextAlignment(.center)
    }

    private var textoFrenos: String {
        if solicitud.esPrueba { return "Esto fue una prueba: no cuenta en tus estadísticas." }
        let n = store.hoy.totalFrenos
        return n <= 1 ? "Tu primer freno de hoy. Ahora aprovecha:" : "Ya son \(n) frenos hoy. Ahora aprovecha:"
    }

    // MARK: Enfoque

    private var vistaEnfoque: some View {
        VStack(spacing: 28) {
            AnilloEnfoque(
                inicio: store.bloque?.inicio ?? Date(),
                fin: store.bloque?.fin ?? Date(),
                grosor: 14
            ) { queda in
                VStack(spacing: 4) {
                    Text(formatoReloj(queda))
                        .font(.system(size: 52, weight: .black, design: .rounded))
                        .monospacedDigit()
                    Text(queda > 0 ? "para terminar" : "completado")
                        .font(Tema.texto(.subheadline))
                        .foregroundStyle(Tema.texto2)
                }
            }
            .frame(width: 250, height: 250)
            VStack(spacing: 8) {
                Text("Estás en modo enfoque").font(Tema.titulo(29))
                Text("Vuelve a lo tuyo, \(nombre). \(app == .otra ? "Esta app" : app.nombre) te espera cuando termines.")
                    .font(Tema.texto(.body))
                    .foregroundStyle(Tema.texto2)
            }
            .multilineTextAlignment(.center)
        }
    }

    // MARK: - Pie

    private var puedeAbrir: Bool { motivo != nil || !pedirMotivo }

    @ViewBuilder
    private var pie: some View {
        switch fase {
        case .respirando:
            Button("Mejor no") { frenar() }
                .buttonStyle(EstiloBotonLleno(color: Tema.exito))
        case .eligiendo:
            VStack(spacing: 12) {
                Button("Mejor no") { frenar() }
                    .buttonStyle(EstiloBotonLleno(color: Tema.exito))
                Button(textoAbrir) { abrir() }
                    .buttonStyle(EstiloBotonCristal())
                    .disabled(!puedeAbrir)
            }
        case .frenado:
            Button("Listo") { salirAInicio() }
                .buttonStyle(EstiloBotonLleno(color: Tema.exito))
        case .enfoque:
            VStack(spacing: 12) {
                Button("Volver a lo mío") { frenar() }
                    .buttonStyle(EstiloBotonLleno(color: Tema.acento))
                BotonMantener(texto: "Mantén presionado para romper el enfoque", segundos: 5) { romperEnfoque() }
            }
        }
    }

    private var textoAbrir: String {
        if !puedeAbrir { return "Elige para qué entras" }
        let verbo = motivo?.esExcusa == true ? "Entrar igual" : "Entrar"
        return "\(verbo) \(minutos) min"
    }

    // MARK: - Lógica

    private func cambioPantalla(_ nueva: ScenePhase) {
        switch nueva {
        case .active:
            estuvoActiva = true
            reanudar()
        case .background:
            pausar()
            guard estuvoActiva else { return }
            // Si te fuiste sin abrir la app, cuenta como freno.
            if !decidido && !solicitud.esPrueba { store.frenar(app) }
            decidido = true
            alCerrar()
        default:
            pausar()
        }
    }

    private func reanudar() {
        guard fase == .respirando, desde == nil else { return }
        desde = Date()
        haptica.respirar(desde: acumulado, respiracion)
    }

    private func pausar() {
        if let inicio = desde { acumulado += Date().timeIntervalSince(inicio) }
        desde = nil
        haptica.parar()
    }

    private func esperar() async {
        guard desde != nil, fase == .respirando else { return }
        let queda = Double(plan.espera) - acumulado
        try? await Task.sleep(for: .seconds(max(0, queda)))
        guard !Task.isCancelled, fase == .respirando else { return }
        haptica.parar()
        withAnimation(.spring(response: 0.6, dampingFraction: 0.82)) { fase = .eligiendo }
    }

    private func frenar() {
        guard !decidido else { return }
        decidido = true
        pausar()
        if !solicitud.esPrueba { store.frenar(app) }
        withAnimation(.spring(response: 0.55, dampingFraction: 0.72)) { fase = .frenado }
        guard !solicitud.esPrueba, Ajustes.irAInicio else { return }
        Task {
            try? await Task.sleep(for: .seconds(2.6))
            salirAInicio()
        }
    }

    /// Lleva a la pantalla de inicio del iPhone, como si deslizaras hacia arriba.
    private func salirAInicio() {
        if solicitud.esPrueba || !Ajustes.irAInicio {
            alCerrar()
        } else if UIApplication.shared.applicationState == .active, Router.shared.pausa?.id == solicitud.id {
            // Al irse al fondo, `cambioPantalla` cierra la pausa.
            UIApplication.shared.perform(NSSelectorFromString("suspend"))
        }
    }

    private func romperEnfoque() {
        store.terminarSesion()
        withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) { fase = .respirando }
        reanudar()
    }

    private func abrir() {
        guard !decidido, puedeAbrir else { return }
        if solicitud.esPrueba {
            decidido = true
            alerta = "Aquí se abriría \(app.enFrase) con un pase de \(minutos) min, y verías la cuenta en la isla dinámica."
            return
        }
        decidido = true
        store.abrir(app, minutos: minutos, exceso: plan.modo == .limite, motivo: motivo?.texto)
        let pase = "Tienes un pase de \(minutos) min."
        Task {
            if let url = app.url, await UIApplication.shared.open(url) {
                try? await Task.sleep(for: .seconds(0.8))
                alCerrar()
            } else {
                alerta = "Abre \(app.enFrase) desde tu pantalla de inicio. \(pase)"
            }
        }
    }
}
