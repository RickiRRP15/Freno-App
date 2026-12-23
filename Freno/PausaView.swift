import SwiftUI
import UIKit

/// La pantalla que aparece cuando abres una app frenada.
struct PausaView: View {
    let solicitud: SolicitudPausa
    let alCerrar: () -> Void

    enum Fase: Equatable { case respirando, decidiendo, frenado, enfoque }
    enum Modo: Equatable { case normal, noche, limite }

    @State private var store = Store.shared
    @AppStorage(K.nombre) private var nombre = "Ricky"
    @Environment(\.scenePhase) private var scenePhase

    @State private var fase: Fase
    @State private var modo: Modo
    @State private var total: Int
    @State private var restante: Int
    @State private var opciones: [Int]
    @State private var minutos: Int
    @State private var motivo: String? = nil
    @State private var decidido = false
    @State private var respirar = false
    @State private var alerta: String? = nil
    @State private var confirmarFinEnfoque = false

    private let motivos = ["Responder mensajes", "Publicar algo", "Buscar algo puntual", "Aburrimiento", "Pura costumbre"]

    private var app: AppObjetivo { solicitud.app }

    init(solicitud: SolicitudPausa, alCerrar: @escaping () -> Void) {
        self.solicitud = solicitud
        self.alCerrar = alCerrar

        let store = Store.shared
        let app = solicitud.app

        let modoInicial: Modo
        if store.superoLimite(app) {
            modoInicial = .limite
        } else if Ajustes.esHorarioNoche() {
            modoInicial = .noche
        } else {
            modoInicial = .normal
        }

        var espera: Int
        var lista: [Int]
        switch modoInicial {
        case .normal:
            espera = Ajustes.esperaNormal
            lista = [2, 5, 10, 15, 30].filter { $0 <= Ajustes.maxSesion }
        case .noche:
            espera = Ajustes.esperaNoche
            lista = [1, 2, 5, 10].filter { $0 <= Ajustes.maxSesionNoche }
        case .limite:
            espera = Ajustes.esperaLimite
            lista = [1, 2, 5].filter { $0 <= min(5, Ajustes.maxSesion) }
        }
        if lista.isEmpty { lista = [1] }
        if solicitud.esPrueba { espera = min(espera, 5) }
        espera = max(3, espera)

        _modo = State(initialValue: modoInicial)
        _total = State(initialValue: espera)
        _restante = State(initialValue: espera)
        _opciones = State(initialValue: lista)
        _minutos = State(initialValue: lista.contains(5) ? 5 : lista[lista.count / 2])
        _fase = State(initialValue: store.enfoqueActivo ? .enfoque : .respirando)
    }

    var body: some View {
        ZStack {
            fondo

            VStack(spacing: 0) {
                cabecera
                    .padding(.top, 10)
                Spacer(minLength: 16)
                centro
                Spacer(minLength: 16)
                pie
                    .padding(.bottom, 10)
            }
            .padding(.horizontal, 22)
        }
        .task(id: fase) {
            if fase == .respirando { await cuentaRegresiva() }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 4).repeatForever(autoreverses: true)) {
                respirar = true
            }
        }
        .onChange(of: scenePhase) { _, nueva in
            guard nueva == .background else { return }
            // Si te fuiste sin abrir la app, cuenta como freno.
            if !decidido && !solicitud.esPrueba { store.frenar(app) }
            alCerrar()
        }
        .sensoryFeedback(.success, trigger: fase) { _, nueva in nueva == .frenado }
        .sensoryFeedback(.impact(weight: .light), trigger: fase) { _, nueva in nueva == .decidiendo }
        .alert("Freno", isPresented: Binding(
            get: { alerta != nil },
            set: { if !$0 { alerta = nil } }
        )) {
            Button("OK") { alCerrar() }
        } message: {
            Text(alerta ?? "")
        }
        .confirmationDialog("¿Terminar el modo enfoque?", isPresented: $confirmarFinEnfoque, titleVisibility: .visible) {
            Button("Terminar enfoque", role: .destructive) {
                store.terminarEnfoque()
                withAnimation { fase = .respirando }
            }
            Button("Seguir enfocado", role: .cancel) {}
        } message: {
            Text("Romper el enfoque a mitad no suma a tu racha.")
        }
    }

    // MARK: - Partes

    private var colorModo: Color {
        switch fase {
        case .frenado: return Tema.exito
        case .enfoque: return Tema.acento
        default: return modo == .limite ? Tema.rosa : app.color
        }
    }

    private var fondo: some View {
        ZStack {
            Tema.fondo
            RadialGradient(
                colors: [colorModo.opacity(0.32), .clear],
                center: .top,
                startRadius: 20,
                endRadius: 560
            )
            .animation(.easeInOut(duration: 0.6), value: fase)
        }
        .ignoresSafeArea()
    }

    private var cabecera: some View {
        VStack(spacing: 14) {
            HStack(spacing: 10) {
                IconoApp(app: app, tamano: 34)
                Text(app.nombre)
                    .font(.system(.headline, design: .rounded))
                Spacer()
                if solicitud.esPrueba {
                    Text("PRUEBA")
                        .font(.system(.caption2, design: .rounded).weight(.heavy))
                        .foregroundStyle(Color.black)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(Tema.aviso))
                }
            }
            etiquetaModo
        }
    }

    @ViewBuilder
    private var etiquetaModo: some View {
        if fase == .enfoque {
            EtiquetaModo(texto: "Modo enfoque activo", icono: "lock.fill", color: Tema.acento)
        } else if fase == .frenado {
            EmptyView()
        } else if modo == .limite {
            EtiquetaModo(texto: "Pasaste tu límite de hoy", icono: "exclamationmark.triangle.fill", color: Tema.rosa)
        } else if modo == .noche {
            EtiquetaModo(texto: "Modo noche: pausa más larga", icono: "moon.fill", color: Tema.aviso)
        }
    }

    @ViewBuilder
    private var centro: some View {
        switch fase {
        case .respirando: vistaRespirando
        case .decidiendo: vistaDecidiendo
        case .frenado: vistaFrenado
        case .enfoque: vistaEnfoque
        }
    }

    private var textoRespiracion: String {
        let transcurrido = total - restante
        return (transcurrido / 4) % 2 == 0 ? "Inhala…" : "Exhala…"
    }

    private var vistaRespirando: some View {
        VStack(spacing: 26) {
            Text(modo == .limite ? "Ya llegaste a tu límite" : "Respira antes de entrar")
                .font(.system(size: 28, weight: .heavy, design: .rounded))
                .multilineTextAlignment(.center)

            ZStack {
                Circle()
                    .fill(colorModo.opacity(0.10))
                    .frame(width: 260, height: 260)
                    .scaleEffect(respirar ? 1.0 : 0.70)
                Circle()
                    .fill(colorModo.opacity(0.20))
                    .frame(width: 190, height: 190)
                    .scaleEffect(respirar ? 1.0 : 0.82)
                Circle()
                    .stroke(Color.white.opacity(0.08), lineWidth: 6)
                    .frame(width: 206, height: 206)
                Circle()
                    .trim(from: 0, to: CGFloat(restante) / CGFloat(max(total, 1)))
                    .stroke(colorModo, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .frame(width: 206, height: 206)
                    .animation(.linear(duration: 1), value: restante)
                VStack(spacing: 2) {
                    Text("\(restante)")
                        .font(.system(size: 76, weight: .black, design: .rounded))
                        .monospacedDigit()
                        .contentTransition(.numericText(countsDown: true))
                        .animation(.snappy, value: restante)
                    Text(textoRespiracion)
                        .font(.system(.subheadline, design: .rounded).weight(.medium))
                        .foregroundStyle(Tema.texto2)
                }
            }
            .frame(height: 270)

            Text(modo == .limite
                 ? "Hoy ya abriste \(app.nombre) \(store.aperturasHoy(app)) veces. ¿Seguro que hace falta otra?"
                 : "¿De verdad necesitas abrir \(app.nombre) ahora?")
                .font(.system(.body, design: .rounded))
                .foregroundStyle(Tema.texto2)
                .multilineTextAlignment(.center)

            lineaHoy
        }
    }

    private var vistaDecidiendo: some View {
        VStack(alignment: .leading, spacing: 22) {
            Text("¿Para qué la vas a abrir?")
                .font(.system(size: 26, weight: .heavy, design: .rounded))

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                ForEach(motivos, id: \.self) { m in
                    Chip(texto: m, seleccionado: motivo == m, color: Tema.aviso) {
                        motivo = (motivo == m) ? nil : m
                    }
                }
            }

            VStack(alignment: .leading, spacing: 10) {
                Text("¿Cuánto tiempo?")
                    .font(.system(.headline, design: .rounded))
                HStack(spacing: 8) {
                    ForEach(opciones, id: \.self) { m in
                        Chip(texto: "\(m) min", seleccionado: minutos == m, color: colorModo) {
                            minutos = m
                        }
                    }
                }
                Text("Cuando se acabe te aviso. Mientras tanto \(app.nombre) abre directo.")
                    .font(.caption)
                    .foregroundStyle(Tema.texto2)
            }

            lineaHoy
        }
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }

    private var vistaFrenado: some View {
        VStack(spacing: 20) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 96, weight: .bold))
                .foregroundStyle(Tema.exito)
                .symbolEffect(.bounce, value: fase)
            Text("¡Bien hecho, \(nombre)!")
                .font(.system(size: 30, weight: .heavy, design: .rounded))
                .multilineTextAlignment(.center)
            Text(textoFrenos)
                .font(.system(.body, design: .rounded))
                .foregroundStyle(Tema.texto2)
                .multilineTextAlignment(.center)
            Text("Ya puedes salir deslizando hacia arriba.")
                .font(.footnote)
                .foregroundStyle(Tema.texto2.opacity(0.8))
                .padding(.top, 6)
        }
        .transition(.scale(scale: 0.9).combined(with: .opacity))
    }

    private var textoFrenos: String {
        let n = store.hoy.totalFrenos
        if solicitud.esPrueba { return "Esto era una prueba, no cuenta en tus estadísticas." }
        return n == 1 ? "Es tu primer freno de hoy. Cada «no» cuenta." : "Llevas \(n) frenos hoy. Cada «no» cuenta."
    }

    private var vistaEnfoque: some View {
        VStack(spacing: 24) {
            TimelineView(.periodic(from: .now, by: 1)) { contexto in
                let fin = store.enfoqueFin ?? contexto.date
                let inicio = store.enfoqueInicio ?? fin.addingTimeInterval(-1500)
                let duracion = max(1, fin.timeIntervalSince(inicio))
                let queda = max(0, fin.timeIntervalSince(contexto.date))
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.08), lineWidth: 12)
                    Circle()
                        .trim(from: 0, to: queda / duracion)
                        .stroke(Tema.gradiente, style: StrokeStyle(lineWidth: 12, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    VStack(spacing: 6) {
                        Image(systemName: "lock.fill")
                            .font(.title)
                            .foregroundStyle(Tema.acento)
                        Text(formatoReloj(queda))
                            .font(.system(size: 44, weight: .heavy, design: .rounded))
                            .monospacedDigit()
                        Text("para terminar")
                            .font(.caption)
                            .foregroundStyle(Tema.texto2)
                    }
                }
                .frame(width: 230, height: 230)
            }

            Text("Estás en modo enfoque")
                .font(.system(size: 28, weight: .heavy, design: .rounded))
            Text("Vuelve a lo tuyo, \(nombre). \(app.nombre) estará disponible cuando termines.")
                .font(.system(.body, design: .rounded))
                .foregroundStyle(Tema.texto2)
                .multilineTextAlignment(.center)
        }
    }

    private var lineaHoy: some View {
        let aperturas = store.aperturasHoy(app)
        let limite = Ajustes.limite(app)
        let mins = store.hoy.minutos[app.rawValue] ?? 0
        let frenos = store.hoy.frenos[app.rawValue] ?? 0
        return HStack(spacing: 8) {
            MiniDato(valor: "\(aperturas)/\(limite)", titulo: "aperturas hoy", color: aperturas >= limite ? Tema.rosa : .white)
            MiniDato(valor: formatoMinutos(mins), titulo: "tiempo dado", color: Tema.aviso)
            MiniDato(valor: "\(frenos)", titulo: "frenos", color: Tema.exito)
        }
    }

    @ViewBuilder
    private var pie: some View {
        switch fase {
        case .respirando:
            VStack(spacing: 12) {
                Button("Mejor no") { frenar() }
                    .buttonStyle(EstiloBotonLleno(color: Tema.exito))
                Text("Podrás decidir en \(restante) s")
                    .font(.system(.footnote, design: .rounded))
                    .foregroundStyle(Tema.texto2)
                    .monospacedDigit()
            }
        case .decidiendo:
            VStack(spacing: 12) {
                Button {
                    abrir()
                } label: {
                    Text("Abrir \(app.nombre) · \(minutos) min")
                }
                .buttonStyle(EstiloBotonBorde(color: colorModo))
                Button("Mejor no, gracias") { frenar() }
                    .buttonStyle(EstiloBotonLleno(color: Tema.exito))
            }
        case .frenado:
            Button("Listo") { alCerrar() }
                .buttonStyle(EstiloBotonLleno(color: Tema.exito))
        case .enfoque:
            VStack(spacing: 12) {
                Button("Volver a lo mío") { frenar() }
                    .buttonStyle(EstiloBotonLleno(color: Tema.acento))
                Button("Terminar enfoque") { confirmarFinEnfoque = true }
                    .font(.system(.footnote, design: .rounded).weight(.semibold))
                    .foregroundStyle(Tema.texto2)
                    .padding(.vertical, 6)
            }
        }
    }

    // MARK: - Lógica

    private func cuentaRegresiva() async {
        while restante > 0 {
            try? await Task.sleep(for: .seconds(1))
            if Task.isCancelled { return }
            restante -= 1
        }
        withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
            fase = .decidiendo
        }
    }

    private func frenar() {
        decidido = true
        if !solicitud.esPrueba { store.frenar(app) }
        withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
            fase = .frenado
        }
    }

    private func abrir() {
        decidido = true
        if solicitud.esPrueba {
            alerta = "Modo prueba: aquí se abriría \(app.nombre) con un pase de \(minutos) min."
            return
        }
        store.abrir(app, minutos: minutos, exceso: modo == .limite, motivo: motivo)
        guard let url = app.url else {
            alCerrar()
            return
        }
        let elegido = minutos
        let nombreApp = app.nombre
        UIApplication.shared.open(url, options: [:]) { abrio in
            if abrio {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { alCerrar() }
            } else {
                alerta = "No pude abrir \(nombreApp). Ábrela desde tu pantalla de inicio: tienes un pase de \(elegido) min."
            }
        }
    }
}
