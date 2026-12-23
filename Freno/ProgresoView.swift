import Charts
import SwiftUI

struct ProgresoView: View {
    @State private var store = Store.shared
    @State private var rango = 7

    var body: some View {
        let puntos = store.ultimosDias(rango)
        let total = puntos.reduce(DiaStats()) { $0.sumando($1.stats) }

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Picker("Rango", selection: $rango.animation(.spring(response: 0.5, dampingFraction: 0.85))) {
                        Text("7 días").tag(7)
                        Text("30 días").tag(30)
                    }
                    .pickerStyle(.segmented)

                    resumen(total).parteGuia(.progreso)
                    if total.totalIntentos + total.totalAperturas + total.totalFrenos == 0 {
                        vacio
                    } else {
                        GraficaDias(puntos: puntos, rango: rango)
                        GraficaHoras(horas: total.horas)
                    }
                    CalendarioRacha(puntos: store.ultimosDias(35), racha: store.racha, mejor: store.mejorRacha)
                    porApp(total)
                    motivos(total)
                    distracciones(total)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 32)
            }
            .scrollIndicators(.hidden)
            .background(FondoFreno(color: Tema.exito))
            .navigationTitle("Progreso")
        }
    }

    private func resumen(_ total: DiaStats) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 0) {
                Text("~\(formatoMinutos(store.minutosRecuperados(total)))")
                    .font(.system(size: 52, weight: .black, design: .rounded))
                    .foregroundStyle(Tema.exito)
                    .contentTransition(.numericText())
                Text("que no se te fueron en el teléfono")
                    .font(Tema.texto(.headline, .semibold))
                Text("Estimado: tus frenos por lo que sueles durar cada vez que entras.")
                    .font(.caption)
                    .foregroundStyle(Tema.texto2)
                    .padding(.top, 4)
            }
            Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 14) {
                GridRow {
                    Dato(valor: "\(total.totalFrenos)", titulo: "frenos", color: Tema.exito)
                    Dato(valor: "\(total.totalAperturas)", titulo: "aperturas", color: Tema.acento)
                }
                GridRow {
                    Dato(valor: formatoMinutos(total.totalMinutos), titulo: "en apps frenadas")
                    Dato(valor: formatoMinutos(total.minutosEnfoque), titulo: "enfocado")
                }
            }
        }
        .padding(.top, 4)
    }

    private var vacio: some View {
        Tarjeta {
            VStack(alignment: .leading, spacing: 8) {
                Text("Aquí verás tus gráficas").font(Tema.texto(.title3, .bold))
                Text("Empiezan a llenarse la primera vez que Freno te detenga antes de abrir una app.")
                    .font(.subheadline)
                    .foregroundStyle(Tema.texto2)
            }
        }
    }

    @ViewBuilder
    private func porApp(_ total: DiaStats) -> some View {
        let apps = AppObjetivo.allCases
            .filter { (total.aperturas[$0.rawValue] ?? 0) + (total.frenos[$0.rawValue] ?? 0) > 0 }
            .sorted { total.minutosUso($0.rawValue) > total.minutosUso($1.rawValue) }
        if !apps.isEmpty {
            Tarjeta {
                VStack(alignment: .leading, spacing: 16) {
                    TituloSeccion(texto: "Por app")
                    ForEach(apps) { app in filaApp(app, total) }
                }
            }
        }
    }

    private func filaApp(_ app: AppObjetivo, _ total: DiaStats) -> some View {
        let aperturas = total.aperturas[app.rawValue] ?? 0
        let frenos = total.frenos[app.rawValue] ?? 0
        return HStack(spacing: 12) {
            IconoApp(app: app, tamano: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text(app.nombre).font(Tema.texto(.body, .semibold))
                Text("\(plural(aperturas, "apertura", "aperturas")), \(plural(frenos, "freno", "frenos"))")
                    .font(.caption)
                    .foregroundStyle(Tema.texto2)
            }
            Spacer()
            Text(formatoMinutos(total.minutosUso(app.rawValue)))
                .font(Tema.texto(.headline, .bold))
                .monospacedDigit()
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func motivos(_ total: DiaStats) -> some View {
        ListaBarras(titulo: "Para qué entrabas", datos: total.motivos) { motivo in
            Motivo.todos.first { $0.texto == motivo }?.esExcusa == true ? Tema.rosa : Tema.aviso
        }
    }

    @ViewBuilder
    private func distracciones(_ total: DiaStats) -> some View {
        ListaBarras(titulo: "Qué te saca del enfoque", datos: total.distracciones) { _ in Tema.noche }
    }
}

private struct ListaBarras: View {
    let titulo: String
    let datos: [String: Int]
    let color: (String) -> Color

    var body: some View {
        let lista = datos.sorted { $0.value == $1.value ? $0.key < $1.key : $0.value > $1.value }
        let mayor = max(1, lista.first?.value ?? 1)
        if !lista.isEmpty {
            Tarjeta {
                VStack(alignment: .leading, spacing: 14) {
                    TituloSeccion(texto: titulo)
                    ForEach(lista, id: \.key) { item in
                        VStack(alignment: .leading, spacing: 5) {
                            HStack {
                                Text(item.key).font(Tema.texto(.subheadline, .semibold))
                                Spacer()
                                Text("\(item.value)").font(Tema.texto(.subheadline, .bold)).monospacedDigit()
                            }
                            GeometryReader { g in
                                Capsule()
                                    .fill(color(item.key).gradient)
                                    .frame(width: max(6, g.size.width * CGFloat(item.value) / CGFloat(mayor)))
                            }
                            .frame(height: 6)
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Gráfica por día

private struct GraficaDias: View {
    let puntos: [PuntoDia]
    let rango: Int
    @State private var elegido: Date? = nil

    private var seleccionado: PuntoDia? {
        guard let elegido else { return nil }
        return puntos.first { Calendar.current.isDate($0.fecha, inSameDayAs: elegido) }
    }

    var body: some View {
        Tarjeta {
            VStack(alignment: .leading, spacing: 14) {
                encabezado
                grafica.frame(height: 210)
            }
        }
        .sensoryFeedback(.selection, trigger: seleccionado?.fecha)
    }

    private var encabezado: some View {
        VStack(alignment: .leading, spacing: 6) {
            TituloSeccion(texto: seleccionado.map { formatoFecha($0.fecha, "EEEE d 'de' MMMM").capitalizado } ?? "Frenos y aperturas")
            HStack(spacing: 16) {
                leyenda("Frenos", seleccionado?.stats.totalFrenos, Tema.exito)
                leyenda("Aperturas", seleccionado?.stats.totalAperturas, Tema.acento)
            }
        }
    }

    private func leyenda(_ texto: String, _ valor: Int?, _ color: Color) -> some View {
        HStack(spacing: 6) {
            Circle().fill(color).frame(width: 9, height: 9)
            Text(valor.map { "\(texto): \($0)" } ?? texto)
                .font(Tema.texto(.footnote, .medium))
                .foregroundStyle(Tema.texto2)
        }
    }

    private var grafica: some View {
        Chart(puntos) { punto in
            BarMark(
                x: .value("Día", punto.fecha, unit: .day),
                y: .value("Aperturas", punto.stats.totalAperturas),
                width: .ratio(0.62)
            )
            .foregroundStyle(Tema.acento.gradient)
            .opacity(opacidad(punto))
            BarMark(
                x: .value("Día", punto.fecha, unit: .day),
                y: .value("Frenos", punto.stats.totalFrenos),
                width: .ratio(0.62)
            )
            .foregroundStyle(Tema.exito.gradient)
            .cornerRadius(4)
            .opacity(opacidad(punto))
        }
        .chartXSelection(value: $elegido)
        .chartXAxis {
            AxisMarks(values: .stride(by: .day, count: rango == 7 ? 1 : 7)) { valor in
                AxisValueLabel(centered: rango == 7) {
                    if let fecha = valor.as(Date.self) {
                        Text(formatoFecha(fecha, rango == 7 ? "EEEEE" : "d MMM").uppercased())
                    }
                }
            }
        }
        .chartYAxis {
            AxisMarks(values: .automatic(desiredCount: 4)) { _ in
                AxisGridLine().foregroundStyle(Color.white.opacity(0.07))
                AxisValueLabel()
            }
        }
    }

    private func opacidad(_ punto: PuntoDia) -> Double {
        guard let seleccionado else { return 1 }
        return seleccionado.fecha == punto.fecha ? 1 : 0.35
    }
}

extension String {
    var capitalizado: String { prefix(1).uppercased() + dropFirst() }
}

// MARK: - Horas del día

private struct GraficaHoras: View {
    let horas: [String: Int]

    private var pico: Int? {
        guard let mayor = horas.max(by: { $0.value < $1.value }), mayor.value > 1 else { return nil }
        return Int(mayor.key)
    }

    var body: some View {
        if let pico {
            Tarjeta {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 3) {
                        TituloSeccion(texto: "Tu hora débil: \(formatoHora(pico))")
                        Text("Cuándo intentas entrar a tus apps frenadas.")
                            .font(.subheadline)
                            .foregroundStyle(Tema.texto2)
                    }
                    Chart(0..<24, id: \.self) { hora in
                        BarMark(
                            x: .value("Hora", hora),
                            y: .value("Intentos", horas[String(hora)] ?? 0),
                            width: .fixed(8)
                        )
                        .cornerRadius(4)
                        .foregroundStyle(hora == pico ? Tema.rosa : Color.white.opacity(0.28))
                    }
                    .chartXScale(domain: -2...25)
                    .chartYAxis(.hidden)
                    .chartXAxis {
                        AxisMarks(values: [0, 6, 12, 18]) { valor in
                            AxisValueLabel(anchor: .top) {
                                if let h = valor.as(Int.self) { Text(formatoHora(h)).fixedSize() }
                            }
                        }
                    }
                    .frame(height: 110)
                }
            }
        }
    }
}

// MARK: - Calendario de racha

private struct CalendarioRacha: View {
    let puntos: [PuntoDia]
    let racha: Int
    let mejor: Int

    /// Rellena el principio para que cada columna sea siempre el mismo día de la semana (lunes primero).
    private var celdas: [PuntoDia?] {
        guard let primero = puntos.first else { return [] }
        let dia = Calendar.current.component(.weekday, from: primero.fecha)
        return Array(repeating: nil, count: (dia + 5) % 7) + puntos.map(Optional.some)
    }

    var body: some View {
        Tarjeta {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 3) {
                    TituloSeccion(texto: racha == 0 ? "Tu racha" : plural(racha, "día de racha", "días de racha"))
                    Text(mejor > 0 ? "Tu mejor marca: \(plural(mejor, "día", "días"))" : "Un día cuenta si no te pasas de ningún límite.")
                        .font(.subheadline)
                        .foregroundStyle(Tema.texto2)
                }
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 7), spacing: 6) {
                    ForEach(Array(["L", "M", "M", "J", "V", "S", "D"].enumerated()), id: \.offset) { _, letra in
                        Text(letra).font(.caption2.weight(.semibold)).foregroundStyle(Tema.texto2)
                    }
                    ForEach(Array(celdas.enumerated()), id: \.offset) { _, punto in celda(punto) }
                }
            }
        }
    }

    @ViewBuilder
    private func celda(_ punto: PuntoDia?) -> some View {
        if let punto {
            let hoy = Calendar.current.isDateInToday(punto.fecha)
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(relleno(punto.estado))
                .frame(height: 34)
                .overlay {
                    Text(formatoFecha(punto.fecha, "d"))
                        .font(Tema.texto(.caption, .semibold))
                        .foregroundStyle(punto.estado == .sinDatos ? Tema.texto2 : Color.black)
                }
                .overlay {
                    if hoy { RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(.white, lineWidth: 2) }
                }
        } else {
            Color.clear.frame(height: 34)
        }
    }

    private func relleno(_ estado: PuntoDia.Estado) -> Color {
        switch estado {
        case .sinDatos: return Color.white.opacity(0.05)
        case .cumplido: return Tema.exito
        case .pasado: return Tema.rosa
        }
    }
}
