import SwiftUI
import UIKit

struct EnfoqueView: View {
    @State private var store = Store.shared
    @State private var router = Router.shared
    @AppStorage(K.tecnica) private var tecnicaRaw = TecnicaEnfoque.pomodoro.rawValue
    @AppStorage(K.personalEnfoque) private var personalEnfoque = 45
    @AppStorage(K.personalDescanso) private var personalDescanso = 10
    @AppStorage(K.respirarAntes) private var respirarAntes = false

    @State private var decidirFin = false
    @State private var elegirDistraccion = false

    private var tecnica: TecnicaEnfoque { TecnicaEnfoque(rawValue: tecnicaRaw) ?? .pomodoro }
    private var plan: PlanEnfoque { tecnica.plan(personalEnfoque: personalEnfoque, personalDescanso: personalDescanso) }

    var body: some View {
        NavigationStack {
            // El reloj decide si el bloque sigue o ya terminó, aunque nadie toque nada.
            TimelineView(.periodic(from: .now, by: 1)) { linea in
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        if let bloque = store.bloque {
                            SesionEnCurso(
                                bloque: bloque, ahora: linea.date,
                                alDistraerse: { elegirDistraccion = true },
                                alParar: { decidirFin = true }
                            )
                        } else {
                            elegir.parteGuia(.enfoque)
                            empezar
                        }
                        respiracion
                        hoy
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 32)
                }
                .scrollIndicators(.hidden)
            }
            .background(FondoFreno(color: store.bloque?.esEnfoque == false ? Tema.exito : Tema.acento))
            .navigationTitle("Enfoque")
            .animation(.spring(response: 0.5, dampingFraction: 0.86), value: store.bloque)
            .confirmationDialog("¿Qué te sacó?", isPresented: $elegirDistraccion, titleVisibility: .visible) {
                ForEach(["El celular", "Ruido", "Un pensamiento", "Otra persona"], id: \.self) { motivo in
                    Button(motivo) { store.anotarDistraccion(motivo) }
                }
                Button("Cancelar", role: .cancel) {}
            } message: {
                Text("Se anota y el reloj sigue. Vuelve a lo que hacías.")
            }
            .confirmationDialog("¿Parar este bloque?", isPresented: $decidirFin, titleVisibility: .visible) {
                Button("Pasar al descanso") { store.siguienteBloque() }
                Button("Terminar la sesión", role: .destructive) { store.terminarSesion() }
                Button("Seguir enfocado", role: .cancel) {}
            } message: {
                Text("Cuentan los minutos que hiciste, pero no el bloque completo.")
            }
        }
        .onChange(of: tecnicaRaw) { store.publicar() }
        .onChange(of: personalEnfoque) { store.publicar() }
        .onChange(of: personalDescanso) { store.publicar() }
        .sensoryFeedback(.success, trigger: store.bloque) { _, nuevo in nuevo?.esEnfoque == true && nuevo?.anotado == false }
    }

    // MARK: Elegir técnica

    private var elegir: some View {
        VStack(spacing: 10) {
            LazyVGrid(columns: [GridItem(spacing: 10), GridItem(spacing: 10)], spacing: 10) {
                ForEach(TecnicaEnfoque.allCases) { tarjeta($0) }
            }
            if tecnica == .personal {
                Tarjeta {
                    VStack(spacing: 14) {
                        Stepper("Enfoque: \(personalEnfoque) min", value: $personalEnfoque, in: 5...180, step: 5)
                        Stepper("Descanso: \(personalDescanso) min", value: $personalDescanso, in: 1...60)
                    }
                    .font(Tema.texto(.body, .semibold))
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.85), value: tecnica)
    }

    private func tarjeta(_ t: TecnicaEnfoque) -> some View {
        let si = t == tecnica
        let p = t.plan(personalEnfoque: personalEnfoque, personalDescanso: personalDescanso)
        return Button {
            tecnicaRaw = t.rawValue
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                Text(t.nombre).font(Tema.texto(.subheadline, .bold))
                Text("\(p.enfoque)/\(p.descanso)").font(Tema.titulo(30)).monospacedDigit()
                Text(t.descripcion)
                    .font(.caption)
                    .opacity(0.75)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .foregroundStyle(si ? .black : .white)
            .padding(15)
            .frame(maxWidth: .infinity, minHeight: 138, alignment: .topLeading)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(si ? AnyShapeStyle(Tema.acento.gradient) : AnyShapeStyle(Tema.tarjeta))
            )
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(si ? .clear : Tema.borde))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.selection, trigger: si)
        .accessibilityAddTraits(si ? .isSelected : [])
    }

    private var empezar: some View {
        VStack(spacing: 14) {
            Button {
                if respirarAntes {
                    withAnimation(.easeInOut(duration: 0.35)) { router.mostrarRespiracion = true }
                } else {
                    store.empezarSesion(tecnica)
                }
            } label: {
                Label("Empezar \(plan.enfoque) min", systemImage: "play.fill")
            }
            .buttonStyle(EstiloBotonLleno(color: Tema.acento))
            Toggle("Respirar 4-7-8 antes de empezar", isOn: $respirarAntes)
                .font(Tema.texto(.subheadline, .medium))
                .tint(Tema.exito)
                .padding(.horizontal, 6)
        }
    }

    // MARK: Lo demás

    private var respiracion: some View {
        Button {
            withAnimation(.easeInOut(duration: 0.35)) { router.mostrarRespiracion = true }
        } label: {
            Tarjeta(padding: 14) {
                HStack(spacing: 14) {
                    Orbe(color: Tema.noche, color2: Tema.rosa, llenado: 0.9, inquietud: 0.4, tamano: 74)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Respiración 4-7-8").font(Tema.texto(.headline, .bold))
                        Text("Inhala 4, sostén 7, exhala 8. Un minuto y pico para bajar revoluciones.")
                            .font(.caption)
                            .foregroundStyle(Tema.texto2)
                            .multilineTextAlignment(.leading)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right").font(.footnote.weight(.bold)).foregroundStyle(Tema.texto2)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Respiración 4-7-8")
    }

    private var hoy: some View {
        let s = store.hoy
        return VStack(alignment: .leading, spacing: 12) {
            TituloSeccion(texto: "Hoy")
            HStack(spacing: 12) {
                Dato(valor: "\(s.enfoques)", titulo: s.enfoques == 1 ? "bloque" : "bloques", color: Tema.acento)
                Dato(valor: formatoMinutos(s.minutosEnfoque), titulo: "enfocado")
                Dato(valor: "\(s.totalDistracciones)", titulo: s.totalDistracciones == 1 ? "distracción" : "distracciones")
            }
        }
        .padding(.horizontal, 6)
        .padding(.top, 6)
    }
}

// MARK: - Sesión en curso

private struct SesionEnCurso: View {
    let bloque: BloqueEnfoque
    let ahora: Date
    let alDistraerse: () -> Void
    let alParar: () -> Void

    @State private var store = Store.shared

    private static let consejos = [
        "Levántate y camina un par de minutos.",
        "Toma un vaso de agua.",
        "Mira algo a seis metros durante 20 segundos: descansa la vista.",
        "Estira el cuello, los hombros y las muñecas."
    ]

    private var corriendo: Bool { bloque.corriendo(ahora) }
    private var color: Color { bloque.esEnfoque ? Tema.acento : Tema.exito }

    var body: some View {
        VStack(spacing: 24) {
            if corriendo { anillo } else { terminado }
            PuntosRonda(hechos: bloque.hechosEnRonda(ahora), lado: 12, color: Tema.acento)
            botones
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 10)
        .onChange(of: corriendo) { _, sigue in if !sigue { store.refrescar() } }
    }

    private var anillo: some View {
        let queda = max(0, bloque.fin.timeIntervalSince(ahora))
        let parte = queda / max(1, bloque.fin.timeIntervalSince(bloque.inicio))
        return VStack(spacing: 20) {
            ZStack {
                Circle().fill(color).blur(radius: 60).opacity(0.18)
                Circle().stroke(Color.white.opacity(0.08), lineWidth: 16)
                Circle()
                    .trim(from: 0, to: parte)
                    .stroke(color.gradient, style: StrokeStyle(lineWidth: 16, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.linear(duration: 1), value: parte)
                VStack(spacing: 2) {
                    Text(bloque.titulo).font(Tema.texto(.headline, .semibold)).foregroundStyle(Tema.texto2)
                    Text(formatoReloj(queda))
                        .font(.system(size: 62, weight: .black, design: .rounded))
                        .monospacedDigit()
                        .contentTransition(.numericText(countsDown: true))
                        .animation(.snappy, value: Int(queda))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    Text(bloque.tecnica.nombre).font(Tema.texto(.subheadline)).foregroundStyle(Tema.texto2)
                }
                .padding(.horizontal, 34)
            }
            .frame(width: 280, height: 280)
            Text(bloque.esEnfoque
                 ? "Celular boca abajo y en No molestar. Tus apps frenadas no abren."
                 : Self.consejos[bloque.numero % Self.consejos.count])
                .font(Tema.texto(.body))
                .foregroundStyle(Tema.texto2)
                .multilineTextAlignment(.center)
        }
    }

    private var terminado: some View {
        VStack(spacing: 10) {
            ZStack {
                Orbe(color: Tema.exito, color2: Tema.exito2, llenado: 0.85, inquietud: 0.4, tamano: 240)
                if bloque.esEnfoque { Chispas(colores: [Tema.exito, Tema.aviso, .white]).frame(width: 360, height: 360) }
                Image(systemName: bloque.esEnfoque ? "checkmark" : "cup.and.saucer.fill")
                    .font(.system(size: 64, weight: .black))
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.25), radius: 8)
            }
            .frame(width: 240, height: 240)
            Text(bloque.esEnfoque ? "Bloque \(bloque.numero) completado" : "Se acabó el descanso")
                .font(Tema.titulo(28))
            Text(bloque.esEnfoque ? "\(formatoMinutos(bloque.minutos)) sin soltar el hilo." : "Cuando quieras, seguimos.")
                .font(Tema.texto(.body))
                .foregroundStyle(Tema.texto2)
        }
        .multilineTextAlignment(.center)
    }

    @ViewBuilder
    private var botones: some View {
        VStack(spacing: 12) {
            if corriendo && bloque.esEnfoque {
                Button(action: alDistraerse) { Label("Me distraje", systemImage: "bubble.left.and.exclamationmark.bubble.right.fill") }
                    .buttonStyle(EstiloBotonCristal())
                BotonMantener(texto: "Mantén presionado para parar", segundos: 3, accion: alParar)
            } else {
                Button { store.siguienteBloque() } label: { Label(bloque.textoSiguiente, systemImage: "play.fill") }
                    .buttonStyle(EstiloBotonLleno(color: bloque.esEnfoque ? Tema.exito : Tema.acento))
                Button("Terminar la sesión") { store.terminarSesion() }
                    .buttonStyle(EstiloBotonCristal())
            }
        }
    }
}

// MARK: - Respiración 4-7-8

struct RespiracionView: View {
    /// Si viene de «respirar antes de empezar», al final arranca la sesión.
    let empezarDespues: Bool
    let alCerrar: () -> Void

    @Environment(\.scenePhase) private var fasePantalla
    @State private var ciclos = 4
    @State private var acumulado: Double = 0
    @State private var desde: Date? = nil
    @State private var terminado = false
    @State private var haptica = Haptica()

    private var ritmo: Respiracion478 { Respiracion478(ciclos: ciclos) }
    private var empezado: Bool { desde != nil || acumulado > 0 }

    var body: some View {
        ZStack {
            FondoFreno(color: terminado ? Tema.exito : Tema.noche, fuerza: 0.32)
                .animation(.easeInOut(duration: 0.8), value: terminado)
            VStack(spacing: 0) {
                HStack {
                    Text("Respiración 4-7-8").font(Tema.texto(.headline, .bold))
                    Spacer()
                    Button(action: salir) {
                        Image(systemName: "xmark").font(.headline).frame(width: 44, height: 44)
                    }
                    .foregroundStyle(.white)
                    .glassEffect(.regular.interactive(), in: .circle)
                    .accessibilityLabel("Cerrar")
                }
                Spacer()
                TimelineView(.animation(paused: desde == nil)) { linea in orbe(transcurrido(linea.date)) }
                Spacer()
                pie
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 8)
        }
        .task(id: desde) { await esperar() }
        .onChange(of: fasePantalla) { _, nueva in if nueva != .active { pausar() } }
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            haptica.parar()
        }
        .sensoryFeedback(.success, trigger: terminado)
    }

    private func transcurrido(_ ahora: Date) -> Double {
        min(ritmo.total - 0.001, max(0, acumulado + (desde.map { ahora.timeIntervalSince($0) } ?? 0)))
    }

    private func orbe(_ t: Double) -> some View {
        let (fase, queda) = ritmo.fase(t)
        return VStack(spacing: 30) {
            ZStack {
                Orbe(
                    color: terminado ? Tema.exito : Tema.noche, color2: terminado ? Tema.exito2 : Tema.rosa,
                    llenado: empezado && !terminado ? ritmo.llenado(t) : 0.55,
                    inquietud: fase == .sosten && empezado ? 0.12 : 0.45, tamano: 320
                )
                VStack(spacing: 0) {
                    if terminado {
                        Image(systemName: "checkmark").font(.system(size: 76, weight: .black))
                    } else if empezado {
                        Text("\(max(1, Int(queda.rounded(.up))))")
                            .font(.system(size: 78, weight: .black, design: .rounded))
                            .monospacedDigit()
                        Text(fase.rawValue).font(Tema.texto(.title3, .bold))
                    } else {
                        Text("4-7-8").font(Tema.titulo(48))
                    }
                }
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.35), radius: 8, y: 2)
            }
            .frame(width: 320, height: 320)
            Text(texto(t))
                .font(Tema.texto(.title3, .semibold))
                .foregroundStyle(Tema.texto2)
                .multilineTextAlignment(.center)
                .frame(minHeight: 54, alignment: .top)
        }
    }

    private func texto(_ t: Double) -> String {
        if terminado { return "Listo. Quédate con esa calma." }
        if empezado { return desde == nil ? "En pausa" : "Ciclo \(ritmo.numeroCiclo(t)) de \(ciclos)" }
        return "Inhala por la nariz, sostén y suelta por la boca. Si te mareas, para y respira normal."
    }

    @ViewBuilder
    private var pie: some View {
        VStack(spacing: 14) {
            if terminado {
                Button(empezarDespues ? "Empezar a enfocarme" : "Listo") {
                    if empezarDespues { Store.shared.empezarSesion(Ajustes.tecnica) }
                    alCerrar()
                }
                .buttonStyle(EstiloBotonLleno(color: Tema.exito))
            } else if desde != nil {
                Button("Pausar") { pausar() }.buttonStyle(EstiloBotonCristal())
            } else {
                if !empezado {
                    HStack(spacing: 8) {
                        ForEach([2, 4, 6], id: \.self) { n in
                            Chip(texto: "\(n) ciclos", seleccionado: ciclos == n, color: Tema.noche) { ciclos = n }
                        }
                    }
                }
                Button(empezado ? "Seguir" : "Comenzar") { reanudar() }
                    .buttonStyle(EstiloBotonLleno(color: Tema.noche))
                if empezarDespues && !empezado {
                    Button("Saltar y empezar ya") {
                        Store.shared.empezarSesion(Ajustes.tecnica)
                        alCerrar()
                    }
                    .buttonStyle(EstiloBotonCristal())
                }
            }
        }
    }

    private func reanudar() {
        desde = Date()
        haptica.respirar(desde: acumulado, ritmo)
    }

    private func pausar() {
        if let inicio = desde { acumulado += Date().timeIntervalSince(inicio) }
        desde = nil
        haptica.parar()
    }

    private func salir() {
        pausar()
        alCerrar()
    }

    private func esperar() async {
        guard desde != nil else { return }
        try? await Task.sleep(for: .seconds(max(0, ritmo.total - acumulado)))
        guard !Task.isCancelled else { return }
        haptica.parar()
        withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) {
            desde = nil
            terminado = true
        }
    }
}
