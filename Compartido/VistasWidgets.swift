import AppIntents
import SwiftUI
import WidgetKit

/// Tamaños que soportan los widgets de Freno. Los tres últimos son los de la pantalla bloqueada.
enum TamanoWidget { case chico, mediano, grande, circular, rectangular, linea }

// MARK: - Piezas

private struct BotonWidget<I: AppIntent>: View {
    let texto: String
    let icono: String
    var color: Color = Tema.acento
    let intent: I

    var body: some View {
        Button(intent: intent) {
            Label(texto, systemImage: icono)
                .font(Tema.texto(.footnote, .bold))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .foregroundStyle(.black)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 9)
                .padding(.horizontal, 6)
                .background(Capsule().fill(color.gradient))
        }
        .buttonStyle(.plain)
    }
}

private struct AnilloWidget: View {
    let bloque: BloqueEnfoque
    let fecha: Date
    let color: Color
    var grosor: CGFloat = 9

    var body: some View {
        let total = max(1, bloque.fin.timeIntervalSince(bloque.inicio))
        let parte = min(1, max(0, bloque.fin.timeIntervalSince(fecha) / total))
        ZStack {
            Circle().stroke(Color.white.opacity(0.10), lineWidth: grosor)
            Circle()
                .trim(from: 0, to: parte)
                .stroke(color.gradient, style: StrokeStyle(lineWidth: grosor, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .widgetAccentable()
        }
        .padding(grosor / 2)
    }
}

/// Cuenta atrás que el sistema mueve solo, sin despertar al widget.
private struct Cuenta: View {
    let bloque: BloqueEnfoque
    var alineada: TextAlignment = .center

    var body: some View {
        Text(timerInterval: bloque.inicio...max(bloque.inicio, bloque.fin), countsDown: true)
            .monospacedDigit()
            .multilineTextAlignment(alineada)
    }
}

struct PuntosRonda: View {
    let hechos: Int
    var lado: CGFloat = 9
    var color: Color = Tema.acento

    var body: some View {
        HStack(spacing: lado * 0.7) {
            ForEach(0..<BloqueEnfoque.bloquesPorRonda, id: \.self) { i in
                Circle().fill(i < hechos ? color : Color.white.opacity(0.16)).frame(width: lado, height: lado)
            }
        }
        .accessibilityLabel("\(hechos) de \(BloqueEnfoque.bloquesPorRonda) bloques")
    }
}

private struct BarrasSemana: View {
    let semana: [ResumenFreno.Dia]

    var body: some View {
        let mayor = max(1, semana.map { max($0.frenos, $0.aperturas) }.max() ?? 1)
        HStack(alignment: .bottom, spacing: 6) {
            ForEach(Array(semana.enumerated()), id: \.offset) { _, dia in
                VStack(spacing: 5) {
                    GeometryReader { g in
                        HStack(alignment: .bottom, spacing: 2) {
                            barra(dia.frenos, mayor, g.size.height, Tema.exito)
                            barra(dia.aperturas, mayor, g.size.height, Tema.acento)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                    }
                    Text(dia.letra).font(.system(size: 10, weight: .semibold)).foregroundStyle(Tema.texto2)
                }
            }
        }
    }

    private func barra(_ n: Int, _ mayor: Int, _ alto: CGFloat, _ color: Color) -> some View {
        Capsule().fill(color).frame(width: 7, height: max(4, alto * CGFloat(n) / CGFloat(mayor)))
    }
}

private struct FilaLimite: View {
    let app: ResumenFreno.App

    private var color: Color { Color(red: app.rgb[0], green: app.rgb[1], blue: app.rgb[2]) }

    var body: some View {
        HStack(spacing: 10) {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(color.gradient)
                .frame(width: 28, height: 28)
                .overlay(
                    Image(systemName: app.simbolo)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(app.dibujoNegro ? .black : .white)
                )
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(app.nombre).font(Tema.texto(.footnote, .semibold)).lineLimit(1)
                    Spacer()
                    Text("\(app.aperturas) de \(app.limite)")
                        .font(Tema.texto(.caption, .semibold))
                        .monospacedDigit()
                        .foregroundStyle(app.pasada ? Tema.rosa : Tema.texto2)
                }
                Capsule().fill(Color.white.opacity(0.10)).frame(height: 5).overlay(alignment: .leading) {
                    GeometryReader { g in
                        Capsule()
                            .fill(app.pasada ? Tema.rosa : color)
                            .frame(width: app.parte > 0 ? max(5, g.size.width * app.parte) : 0)
                    }
                }
            }
        }
    }
}

private struct DatoWidget: View {
    let valor: String
    let titulo: String
    var color: Color = .white

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(valor).font(Tema.texto(.headline, .bold)).foregroundStyle(color).monospacedDigit()
            Text(titulo).font(.caption2).foregroundStyle(Tema.texto2)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Enfoque

struct WidgetEnfoque: View {
    let resumen: ResumenFreno
    let fecha: Date
    let tamano: TamanoWidget
    /// nil = la última técnica que se usó.
    var tecnica: TecnicaEnfoque? = nil

    private var elegida: TecnicaEnfoque { tecnica ?? resumen.tecnica }

    private enum Estado { case libre, corriendo(BloqueEnfoque), terminado(BloqueEnfoque) }

    private var estado: Estado {
        guard let b = resumen.bloque else { return .libre }
        return b.corriendo(fecha) ? .corriendo(b) : .terminado(b)
    }

    private func color(_ b: BloqueEnfoque) -> Color { b.esEnfoque ? Tema.acento : Tema.exito }

    var body: some View {
        switch tamano {
        case .mediano, .grande: mediano
        case .circular: circular
        case .rectangular: rectangular
        case .linea: linea
        case .chico: chico
        }
    }

    // Pantalla de inicio

    @ViewBuilder
    private var chico: some View {
        switch estado {
        case .libre:
            let plan = resumen.plan(elegida)
            VStack(alignment: .leading, spacing: 0) {
                Text(elegida.nombre).font(Tema.texto(.subheadline, .semibold)).foregroundStyle(Tema.texto2)
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("\(plan.enfoque)").font(Tema.titulo(50)).widgetAccentable()
                    Text("min").font(Tema.texto(.headline, .bold)).foregroundStyle(Tema.texto2)
                }
                Spacer(minLength: 4)
                BotonWidget(texto: "Empezar", icono: "play.fill", intent: IniciarEnfoqueIntent(tecnica: tecnica))
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        case .corriendo(let b):
            ZStack {
                AnilloWidget(bloque: b, fecha: fecha, color: color(b), grosor: 10)
                VStack(spacing: 2) {
                    Cuenta(bloque: b).font(Tema.titulo(27)).minimumScaleFactor(0.6).lineLimit(1)
                    Text(b.titulo).font(Tema.texto(.caption, .semibold)).foregroundStyle(Tema.texto2)
                }
                .padding(.horizontal, 20)
            }
        case .terminado(let b):
            VStack(alignment: .leading, spacing: 6) {
                Image(systemName: b.esEnfoque ? "checkmark.circle.fill" : "cup.and.saucer.fill")
                    .font(.title)
                    .foregroundStyle(Tema.exito)
                Text(b.esEnfoque ? "Bloque \(b.numero) completado" : "Se acabó el descanso")
                    .font(Tema.texto(.headline, .bold))
                    .minimumScaleFactor(0.8)
                Spacer(minLength: 0)
                BotonWidget(
                    texto: b.esEnfoque ? "Descansar" : "Seguir", icono: "play.fill",
                    color: b.esEnfoque ? Tema.exito : Tema.acento, intent: SiguienteBloqueIntent()
                )
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }

    @ViewBuilder
    private var mediano: some View {
        switch estado {
        case .libre:
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Enfoque").font(Tema.texto(.headline, .bold))
                    Text("Hoy").font(.caption).foregroundStyle(Tema.texto2)
                    Spacer(minLength: 0)
                    Text(formatoMinutos(resumen.minutosEnfoque))
                        .font(Tema.titulo(25))
                        .minimumScaleFactor(0.7)
                        .widgetAccentable()
                    Text(plural(resumen.bloques, "bloque", "bloques")).font(.caption).foregroundStyle(Tema.texto2)
                }
                .lineLimit(1)
                .frame(width: 104, alignment: .leading)
                VStack(spacing: 7) {
                    ForEach([TecnicaEnfoque.pomodoro, .profundo, .ultradiano]) { t in botonTecnica(t) }
                }
            }
        case .corriendo(let b):
            HStack(spacing: 18) {
                ZStack {
                    AnilloWidget(bloque: b, fecha: fecha, color: color(b), grosor: 11)
                    Image(systemName: b.esEnfoque ? "scope" : "cup.and.saucer.fill")
                        .font(.title.weight(.bold))
                        .foregroundStyle(color(b))
                }
                .aspectRatio(1, contentMode: .fit)
                VStack(alignment: .leading, spacing: 4) {
                    Text(b.esEnfoque ? "\(b.titulo), \(b.tecnica.nombre)" : b.titulo)
                        .font(Tema.texto(.subheadline, .semibold))
                        .foregroundStyle(Tema.texto2)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Cuenta(bloque: b, alineada: .leading)
                        .font(Tema.titulo(42))
                        .minimumScaleFactor(0.6)
                        .lineLimit(1)
                    PuntosRonda(hechos: b.hechosEnRonda(fecha), color: color(b))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        case .terminado(let b):
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: b.esEnfoque ? "checkmark.circle.fill" : "cup.and.saucer.fill").foregroundStyle(Tema.exito)
                    Text(b.esEnfoque ? "Bloque \(b.numero) completado" : "Se acabó el descanso")
                }
                .font(Tema.texto(.title3, .bold))
                Text("Hoy llevas \(plural(resumen.bloques, "bloque", "bloques")), \(formatoMinutos(resumen.minutosEnfoque)).")
                    .font(.subheadline)
                    .foregroundStyle(Tema.texto2)
                Spacer(minLength: 0)
                BotonWidget(
                    texto: b.textoSiguiente, icono: "play.fill",
                    color: b.esEnfoque ? Tema.exito : Tema.acento, intent: SiguienteBloqueIntent()
                )
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }

    private func botonTecnica(_ t: TecnicaEnfoque) -> some View {
        let plan = resumen.plan(t)
        let marcada = t == elegida
        return Button(intent: IniciarEnfoqueIntent(tecnica: t)) {
            HStack {
                Text(t.nombre).font(Tema.texto(.footnote, .bold))
                Spacer()
                Text("\(plan.enfoque)/\(plan.descanso)").font(Tema.texto(.footnote, .semibold)).monospacedDigit()
                Image(systemName: "play.fill").font(.caption2)
            }
            .foregroundStyle(marcada ? .black : .white)
            .padding(.horizontal, 13)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Capsule().fill(marcada ? AnyShapeStyle(Tema.acento.gradient) : AnyShapeStyle(Color.white.opacity(0.10))))
        }
        .buttonStyle(.plain)
    }

    // Pantalla bloqueada

    @ViewBuilder
    private var circular: some View {
        switch estado {
        case .corriendo(let b):
            ZStack {
                AnilloWidget(bloque: b, fecha: fecha, color: .white, grosor: 5)
                Cuenta(bloque: b)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                    .padding(.horizontal, 8)
            }
        case .terminado:
            Image(systemName: "checkmark").font(.title2.weight(.heavy)).widgetAccentable()
        case .libre:
            VStack(spacing: 0) {
                Image(systemName: "scope").font(.system(size: 17, weight: .bold)).widgetAccentable()
                Text("\(resumen.plan(elegida).enfoque)").font(.system(size: 17, weight: .heavy, design: .rounded))
            }
        }
    }

    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 2) {
            switch estado {
            case .corriendo(let b):
                Label(b.titulo, systemImage: b.esEnfoque ? "scope" : "cup.and.saucer.fill")
                    .font(Tema.texto(.headline, .bold))
                    .widgetAccentable()
                Cuenta(bloque: b, alineada: .leading).font(Tema.texto(.title2, .heavy))
                ProgressView(timerInterval: b.inicio...max(b.inicio, b.fin), countsDown: true, label: { EmptyView() }, currentValueLabel: { EmptyView() })
            case .terminado(let b):
                Label(b.esEnfoque ? "Bloque \(b.numero) listo" : "Fin del descanso", systemImage: "checkmark.circle.fill")
                    .font(Tema.texto(.headline, .bold))
                    .widgetAccentable()
                Text(b.textoSiguiente).font(Tema.texto(.subheadline))
            case .libre:
                Label("Enfoque", systemImage: "scope").font(Tema.texto(.headline, .bold)).widgetAccentable()
                Text("Hoy \(plural(resumen.bloques, "bloque", "bloques")), \(formatoMinutos(resumen.minutosEnfoque))")
                    .font(Tema.texto(.subheadline))
                Text("Toca para empezar").font(Tema.texto(.caption)).opacity(0.7)
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.8)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private var linea: some View {
        switch estado {
        case .corriendo(let b):
            Label { Text(timerInterval: b.inicio...max(b.inicio, b.fin), countsDown: true) } icon: { Image(systemName: "scope") }
        case .terminado(let b):
            Label(b.esEnfoque ? "Bloque \(b.numero) listo" : "Fin del descanso", systemImage: "checkmark.circle")
        case .libre:
            Label("\(formatoMinutos(resumen.minutosEnfoque)) de enfoque hoy", systemImage: "scope")
        }
    }
}

// MARK: - Frenos de hoy

struct WidgetFrenos: View {
    let resumen: ResumenFreno
    let tamano: TamanoWidget

    private var peor: Double { resumen.apps.map { Double($0.aperturas) / Double(max(1, $0.limite)) }.max() ?? 0 }
    private var color: Color { peor > 1 ? Tema.rosa : (peor > 0.7 ? Tema.aviso : Tema.exito) }
    private var color2: Color { peor > 0.7 ? Tema.acento : Tema.exito2 }
    private var parte: Double {
        let total = resumen.frenos + resumen.aperturas
        return total == 0 ? 0 : Double(resumen.frenos) / Double(total)
    }

    var body: some View {
        switch tamano {
        case .chico: orbe(132).frame(maxWidth: .infinity, maxHeight: .infinity)
        case .mediano:
            HStack(spacing: 14) {
                orbe(124)
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        DatoWidget(valor: "\(resumen.aperturas)", titulo: "aperturas")
                        DatoWidget(valor: "~\(formatoMinutos(resumen.recuperados))", titulo: "sin gastar", color: Tema.exito)
                    }
                    BarrasSemana(semana: resumen.semana)
                }
            }
        case .grande:
            VStack(spacing: 14) {
                HStack(spacing: 14) {
                    orbe(126)
                    VStack(alignment: .leading, spacing: 9) {
                        DatoWidget(valor: "\(resumen.aperturas)", titulo: "aperturas hoy")
                        DatoWidget(valor: formatoMinutos(resumen.minutos), titulo: "en esas apps")
                        DatoWidget(valor: plural(resumen.racha, "día", "días"), titulo: "de racha", color: Tema.acento)
                    }
                }
                BarrasSemana(semana: resumen.semana).frame(height: 66)
                VStack(spacing: 10) {
                    ForEach(resumen.apps.sorted { $0.parte > $1.parte }.prefix(3)) { FilaLimite(app: $0) }
                }
                Spacer(minLength: 0)
            }
        case .circular:
            Gauge(value: parte) {
                Image(systemName: "hand.raised.fill")
            } currentValueLabel: {
                Text("\(resumen.frenos)").font(.system(.title2, design: .rounded).weight(.heavy))
            }
            .gaugeStyle(.accessoryCircular)
            .widgetAccentable()
        case .rectangular:
            VStack(alignment: .leading, spacing: 1) {
                Label(plural(resumen.frenos, "freno hoy", "frenos hoy"), systemImage: "hand.raised.fill")
                    .font(Tema.texto(.headline, .bold))
                    .widgetAccentable()
                Text("\(plural(resumen.aperturas, "apertura", "aperturas")), \(formatoMinutos(resumen.minutos))")
                    .font(Tema.texto(.subheadline))
                Text(plural(resumen.racha, "día de racha", "días de racha")).font(Tema.texto(.caption)).opacity(0.7)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .frame(maxWidth: .infinity, alignment: .leading)
        case .linea:
            Label(plural(resumen.frenos, "freno hoy", "frenos hoy"), systemImage: "hand.raised.fill")
        }
    }

    private func orbe(_ lado: CGFloat) -> some View {
        ZStack {
            Orbe(color: color, color2: color2, llenado: 1, inquietud: 0.4, tamano: lado, quieto: true)
            VStack(spacing: -2) {
                Text("\(resumen.frenos)").font(.system(size: lado * 0.33, weight: .black, design: .rounded)).monospacedDigit()
                Text(resumen.frenos == 1 ? "freno" : "frenos").font(Tema.texto(.caption, .bold))
            }
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.35), radius: 5, y: 1)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(plural(resumen.frenos, "freno hoy", "frenos hoy"))
    }
}

// MARK: - Límites

struct WidgetLimites: View {
    let resumen: ResumenFreno
    let tamano: TamanoWidget

    private var apps: [ResumenFreno.App] { resumen.apps.sorted { $0.parte > $1.parte } }

    var body: some View {
        if apps.isEmpty {
            Label("Elige tus apps en Freno", systemImage: "square.grid.2x2.fill")
                .font(Tema.texto(.subheadline, .semibold))
                .multilineTextAlignment(.center)
        } else if tamano == .rectangular {
            VStack(alignment: .leading, spacing: 4) {
                ForEach(apps.prefix(3)) { app in
                    HStack(spacing: 6) {
                        Text(app.nombre).font(.system(size: 12, weight: .semibold, design: .rounded)).lineLimit(1)
                        Spacer(minLength: 4)
                        Text("\(app.aperturas)/\(app.limite)").font(.system(size: 12, weight: .bold, design: .rounded)).monospacedDigit().widgetAccentable()
                    }
                }
            }
        } else if tamano == .chico, let app = apps.first {
            let quedan = max(0, app.limite - app.aperturas)
            VStack(alignment: .leading, spacing: 2) {
                Text(app.nombre).font(Tema.texto(.subheadline, .semibold)).foregroundStyle(Tema.texto2)
                Text("\(quedan)")
                    .font(Tema.titulo(52))
                    .foregroundStyle(quedan == 0 ? Tema.rosa : .white)
                    .widgetAccentable()
                Text(quedan == 1 ? "apertura te queda hoy" : "aperturas te quedan hoy")
                    .font(Tema.texto(.caption, .semibold))
                    .foregroundStyle(Tema.texto2)
                Spacer(minLength: 0)
                Capsule().fill(Color.white.opacity(0.12)).frame(height: 8).overlay(alignment: .leading) {
                    GeometryReader { g in
                        Capsule()
                            .fill(app.pasada ? Tema.rosa : Color(red: app.rgb[0], green: app.rgb[1], blue: app.rgb[2]))
                            .frame(width: g.size.width * app.parte)
                    }
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        } else {
            VStack(spacing: 12) {
                ForEach(apps.prefix(3)) { FilaLimite(app: $0) }
            }
            .frame(maxHeight: .infinity)
        }
    }
}

// MARK: - Racha

struct WidgetRacha: View {
    let resumen: ResumenFreno
    let tamano: TamanoWidget

    var body: some View {
        switch tamano {
        case .circular:
            VStack(spacing: 0) {
                Image(systemName: "flame.fill").font(.system(size: 17, weight: .bold)).widgetAccentable()
                Text("\(resumen.racha)").font(.system(size: 20, weight: .heavy, design: .rounded))
            }
        case .linea:
            Label(plural(resumen.racha, "día de racha", "días de racha"), systemImage: "flame.fill")
        default:
            VStack(alignment: .leading, spacing: 0) {
                Image(systemName: "flame.fill").font(.system(size: 34)).foregroundStyle(Tema.gradiente).widgetAccentable()
                Spacer(minLength: 0)
                Text("\(resumen.racha)").font(Tema.titulo(54)).monospacedDigit()
                Text(resumen.racha == 1 ? "día de racha" : "días de racha").font(Tema.texto(.subheadline, .bold))
                Text("Tu marca: \(max(resumen.mejorRacha, resumen.racha))").font(.caption).foregroundStyle(Tema.texto2)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }
}

// MARK: - Hábitos

struct WidgetHabitos: View {
    let resumen: ResumenFreno
    let fecha: Date
    let tamano: TamanoWidget

    private var tocan: [ResumenFreno.Habito] { resumen.habitosDe(fecha) }
    private var hechos: Int { tocan.filter(\.hecho).count }
    private var completo: Bool { !tocan.isEmpty && hechos == tocan.count }
    private var parte: Double { tocan.isEmpty ? 0 : Double(hechos) / Double(tocan.count) }
    /// Primero lo que falta.
    private var ordenados: [ResumenFreno.Habito] { tocan.filter { !$0.hecho } + tocan.filter(\.hecho) }

    var body: some View {
        switch tamano {
        case .chico: chico
        case .mediano: lista(3, rayitas: false)
        case .grande: lista(6, rayitas: tocan.count <= 5)
        case .circular:
            Gauge(value: parte) {
                Image(systemName: "checkmark")
            } currentValueLabel: {
                Text("\(hechos)/\(tocan.count)").font(.system(.headline, design: .rounded).weight(.heavy))
            }
            .gaugeStyle(.accessoryCircularCapacity)
            .widgetAccentable()
        case .rectangular:
            VStack(alignment: .leading, spacing: 1) {
                Label(titulo, systemImage: completo ? "checkmark.circle.fill" : "checkmark.circle")
                    .font(Tema.texto(.headline, .bold))
                    .widgetAccentable()
                ForEach(tocan.filter { !$0.hecho }.prefix(2)) { h in
                    Text(h.unidad.isEmpty ? h.nombre : "\(h.nombre) \(h.meta) \(h.unidad)").font(Tema.texto(.subheadline))
                }
                if completo { Text("Día completo").font(Tema.texto(.subheadline)) }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .frame(maxWidth: .infinity, alignment: .leading)
        case .linea:
            Label(titulo, systemImage: "checkmark.circle")
        }
    }

    private var titulo: String { tocan.isEmpty ? "Hoy no toca" : "\(hechos) de \(plural(tocan.count, "hábito", "hábitos"))" }

    private var chico: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Hábitos").font(Tema.texto(.subheadline, .semibold)).foregroundStyle(Tema.texto2)
            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Text("\(hechos)").font(Tema.titulo(42)).foregroundStyle(completo ? Tema.exito : .white).widgetAccentable()
                Text("de \(tocan.count)").font(Tema.texto(.headline, .bold)).foregroundStyle(Tema.texto2)
            }
            Spacer(minLength: 4)
            HStack(spacing: 8) {
                ForEach(ordenados.prefix(3)) { boton($0, lado: 38, icono: true) }
                Spacer(minLength: 0)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    @ViewBuilder
    private func lista(_ maximo: Int, rayitas: Bool) -> some View {
        if tocan.isEmpty {
            Label(resumen.habitos.isEmpty ? "Crea tus hábitos en Freno" : "Hoy no te toca ninguno", systemImage: "checkmark.circle")
                .font(Tema.texto(.subheadline, .semibold))
        } else {
            // Con pocos hábitos el widget grande agranda las filas y las reparte, para no dejar un hueco abajo.
            let holgado = tamano == .grande && tocan.count <= 4
            VStack(alignment: .leading, spacing: holgado ? 0 : (tamano == .grande ? 14 : 8)) {
                if tamano == .grande {
                    HStack {
                        Text(completo ? "Día completo" : "Hábitos de hoy").font(Tema.texto(.headline, .bold))
                        Spacer()
                        Text("\(hechos) de \(tocan.count)").font(Tema.texto(.headline, .bold)).foregroundStyle(completo ? Tema.exito : Tema.texto2)
                    }
                }
                ForEach(ordenados.prefix(maximo)) { h in
                    if holgado { Spacer(minLength: 6) }
                    VStack(spacing: holgado ? 10 : 6) {
                        HStack(spacing: 10) {
                            Image(systemName: h.icono).font(.system(size: holgado ? 20 : 16, weight: .bold)).foregroundStyle(tinte(h)).frame(width: holgado ? 30 : 24)
                            Text(h.unidad.isEmpty ? h.nombre : "\(h.nombre) \(h.meta) \(h.unidad)")
                                .font(Tema.texto(holgado ? .headline : .subheadline, .semibold))
                                .foregroundStyle(h.hecho ? Tema.texto2 : .white)
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                            Spacer(minLength: 4)
                            HStack(spacing: 2) {
                                Image(systemName: "flame.fill").font(.caption2)
                                Text("\(h.racha)").font(Tema.texto(.footnote, .bold)).monospacedDigit()
                            }
                            .foregroundStyle(h.racha > 0 ? Tema.acento : Color.white.opacity(0.3))
                            boton(h, lado: holgado ? 42 : 34, icono: false)
                        }
                        if rayitas { rayas(h, alto: holgado ? 14 : 10) }
                    }
                }
                if tamano == .grande, !holgado { Spacer(minLength: 0) }
            }
            .frame(maxHeight: .infinity)
        }
    }

    private func rayas(_ h: ResumenFreno.Habito, alto: CGFloat) -> some View {
        HStack(spacing: 4) {
            ForEach(Array(h.ultimos.enumerated()), id: \.offset) { _, e in
                Capsule()
                    .fill(e == .hecho ? tinte(h) : Color.white.opacity(e == .falta ? 0.18 : 0.08))
                    .frame(height: e == .noToca ? 4 : alto)
                    .frame(maxWidth: .infinity)
            }
        }
        .frame(height: alto)
    }

    private func boton(_ h: ResumenFreno.Habito, lado: CGFloat, icono: Bool) -> some View {
        Button(intent: MarcarHabitoIntent(habito: h.id)) {
            ZStack {
                Circle().stroke(Color.white.opacity(0.16), lineWidth: 3)
                Circle()
                    .trim(from: 0, to: h.parte)
                    .stroke(tinte(h), style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                if h.hecho { Circle().fill(tinte(h).gradient) }
                Image(systemName: h.hecho || !icono ? "checkmark" : h.icono)
                    .font(.system(size: lado * 0.38, weight: .black))
                    .foregroundStyle(h.hecho ? .black : (icono ? tinte(h) : .white.opacity(0.35)))
            }
            .frame(width: lado, height: lado)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(h.hecho ? "\(h.nombre), hecho" : "Marcar \(h.nombre)")
    }

    private func tinte(_ h: ResumenFreno.Habito) -> Color { Color(red: h.rgb[0], green: h.rgb[1], blue: h.rgb[2]) }
}
