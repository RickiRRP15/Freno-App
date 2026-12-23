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
                VStack(spacing: 16) {
                    Picker("Rango", selection: $rango) {
                        Text("7 días").tag(7)
                        Text("30 días").tag(30)
                    }
                    .pickerStyle(.segmented)

                    resumen(total: total, dias: puntos.count)
                    grafica(puntos)
                    porApp(total)
                    motivos(total)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 32)
            }
            .scrollIndicators(.hidden)
            .background(Tema.fondo.ignoresSafeArea())
            .navigationTitle("Progreso")
        }
    }

    private func resumen(total: DiaStats, dias: Int) -> some View {
        let promedio = dias > 0 ? Double(total.totalAperturas) / Double(dias) : 0
        return Tarjeta {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    MiniDato(valor: "\(total.totalFrenos)", titulo: "Frenos", color: Tema.exito)
                    MiniDato(valor: "\(total.totalAperturas)", titulo: "Aperturas", color: Tema.acento)
                    MiniDato(valor: total.tasaTexto, titulo: "Tasa de freno", color: Tema.exito)
                }
                HStack(spacing: 8) {
                    MiniDato(valor: formatoMinutos(total.totalMinutos), titulo: "Tiempo dado", color: Tema.aviso)
                    MiniDato(valor: String(format: "%.1f", promedio), titulo: "Aperturas/día")
                    MiniDato(valor: "\(total.totalExcesos)", titulo: "Sobre límite", color: Tema.rosa)
                }
            }
        }
    }

    private func grafica(_ puntos: [PuntoDia]) -> some View {
        let formato: Date.FormatStyle = rango == 7
            ? Date.FormatStyle.dateTime.weekday(.abbreviated)
            : Date.FormatStyle.dateTime.day().month(.abbreviated)
        let paso = rango == 7 ? 1 : 6
        return Tarjeta {
            VStack(alignment: .leading, spacing: 12) {
                TituloSeccion(texto: "Aperturas vs. frenos")
                Chart {
                    ForEach(puntos) { punto in
                        BarMark(
                            x: .value("Día", punto.fecha, unit: .day),
                            y: .value("Veces", punto.stats.totalAperturas)
                        )
                        .foregroundStyle(by: .value("Tipo", "Aperturas"))
                        .position(by: .value("Tipo", "Aperturas"))
                        .cornerRadius(4)

                        BarMark(
                            x: .value("Día", punto.fecha, unit: .day),
                            y: .value("Veces", punto.stats.totalFrenos)
                        )
                        .foregroundStyle(by: .value("Tipo", "Frenos"))
                        .position(by: .value("Tipo", "Frenos"))
                        .cornerRadius(4)
                    }
                }
                .chartForegroundStyleScale([
                    "Aperturas": Tema.acento,
                    "Frenos": Tema.exito
                ])
                .chartXAxis {
                    AxisMarks(values: .stride(by: .day, count: paso)) { _ in
                        AxisGridLine()
                        AxisValueLabel(format: formato)
                    }
                }
                .chartLegend(position: .top, alignment: .leading)
                .frame(height: 230)
            }
        }
    }

    private func porApp(_ total: DiaStats) -> some View {
        let apps = AppObjetivo.allCases
            .filter { (total.intentos[$0.rawValue] ?? 0) + (total.aperturas[$0.rawValue] ?? 0) + (total.frenos[$0.rawValue] ?? 0) > 0 }
            .sorted { (total.aperturas[$0.rawValue] ?? 0) > (total.aperturas[$1.rawValue] ?? 0) }
        return Tarjeta {
            VStack(alignment: .leading, spacing: 14) {
                TituloSeccion(texto: "Por app")
                if apps.isEmpty {
                    Text("Todavía no hay datos. Cuando Freno frene tu primera app, la verás aquí.")
                        .font(.subheadline)
                        .foregroundStyle(Tema.texto2)
                } else {
                    ForEach(apps) { app in
                        HStack(spacing: 12) {
                            IconoApp(app: app, tamano: 38)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(app.nombre)
                                    .font(.system(.body, design: .rounded).weight(.semibold))
                                Text("\(total.aperturas[app.rawValue] ?? 0) aperturas · \(formatoMinutos(total.minutos[app.rawValue] ?? 0))")
                                    .font(.caption)
                                    .foregroundStyle(Tema.texto2)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 2) {
                                Text("\(total.frenos[app.rawValue] ?? 0)")
                                    .font(.system(.title3, design: .rounded).weight(.bold))
                                    .foregroundStyle(Tema.exito)
                                Text("frenos")
                                    .font(.caption2)
                                    .foregroundStyle(Tema.texto2)
                            }
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func motivos(_ total: DiaStats) -> some View {
        let lista = total.motivos.sorted { $0.value > $1.value }
        if !lista.isEmpty {
            Tarjeta {
                VStack(alignment: .leading, spacing: 12) {
                    TituloSeccion(texto: "¿Para qué entrabas?")
                    ForEach(lista, id: \.key) { item in
                        HStack {
                            Text(item.key)
                                .font(.system(.body, design: .rounded))
                            Spacer()
                            Text("\(item.value)")
                                .font(.system(.body, design: .rounded).weight(.bold))
                                .foregroundStyle(Tema.aviso)
                        }
                    }
                }
            }
        }
    }
}
