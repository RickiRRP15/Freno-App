import AppIntents
import SwiftUI
import WidgetKit

@main
struct FrenoIslaBundle: WidgetBundle {
    var body: some Widget {
        IslaWidget()
        EnfoqueWidget()
        FrenosWidget()
        LimitesWidget()
        RachaWidget()
        HabitosWidget()
        ControlEnfoque()
    }
}

// MARK: - Datos en el tiempo

struct Momento: TimelineEntry {
    let date: Date
    let resumen: ResumenFreno
    var tecnica: TecnicaEnfoque? = nil
}

/// Reparte los datos guardados en momentos: cada minuto si hay un bloque corriendo, y a medianoche siempre.
private func linea(_ tecnica: TecnicaEnfoque? = nil) -> Timeline<Momento> {
    let ahora = Date()
    let datos = ResumenFreno.leer() ?? ResumenFreno()
    let manana = Calendar.current.startOfDay(for: ahora.addingTimeInterval(26 * 3600))
    let medianoche = Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: ahora)) ?? manana

    var fechas = [ahora]
    if let b = datos.bloque, b.corriendo(ahora) {
        var t = b.fin
        var minutos: [Date] = []
        while t > ahora && minutos.count < 240 {
            minutos.append(t)
            t = t.addingTimeInterval(-60)
        }
        fechas += minutos.reversed()
    }
    fechas.append(medianoche)
    let momentos = Set(fechas).sorted().map { Momento(date: $0, resumen: datos.visto($0), tecnica: tecnica) }
    return Timeline(entries: momentos, policy: .after(medianoche.addingTimeInterval(60)))
}

struct Proveedor: TimelineProvider {
    func placeholder(in context: Context) -> Momento { Momento(date: Date(), resumen: .ejemplo) }

    func getSnapshot(in context: Context, completion: @escaping (Momento) -> Void) {
        let datos = context.isPreview ? .ejemplo : (ResumenFreno.leer() ?? .ejemplo)
        completion(Momento(date: Date(), resumen: datos.visto(Date())))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<Momento>) -> Void) {
        completion(linea())
    }
}

/// Al mantener presionado el widget de enfoque se puede fijar una técnica.
struct ConfigEnfoque: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Enfoque"
    static let description = IntentDescription("Elige con qué técnica empieza este widget.")

    @Parameter(title: "Técnica", description: "Vacío: la última que usaste.")
    var tecnica: TecnicaEnfoque?
}

struct ProveedorEnfoque: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> Momento { Momento(date: Date(), resumen: .ejemplo) }

    func snapshot(for configuration: ConfigEnfoque, in context: Context) async -> Momento {
        let datos = context.isPreview ? .ejemplo : (ResumenFreno.leer() ?? .ejemplo)
        return Momento(date: Date(), resumen: datos.visto(Date()), tecnica: configuration.tecnica)
    }

    func timeline(for configuration: ConfigEnfoque, in context: Context) async -> Timeline<Momento> {
        linea(configuration.tecnica)
    }
}

// MARK: - Envoltura común

private struct Marco<Contenido: View>: View {
    @Environment(\.widgetFamily) private var familia
    let enlace: String
    var color: Color = Tema.acento
    @ViewBuilder var contenido: (TamanoWidget) -> Contenido

    private var tamano: TamanoWidget {
        switch familia {
        case .systemSmall: return .chico
        case .systemMedium: return .mediano
        case .systemLarge, .systemExtraLarge: return .grande
        case .accessoryCircular: return .circular
        case .accessoryRectangular: return .rectangular
        case .accessoryInline: return .linea
        default: return .chico
        }
    }

    var body: some View {
        ZStack {
            if familia == .accessoryCircular { AccessoryWidgetBackground() }
            contenido(tamano)
        }
        .foregroundStyle(.white)
        .widgetURL(URL(string: "freno://\(enlace)"))
        .containerBackground(for: .widget) { FondoWidget(color: color) }
    }
}

// MARK: - Los widgets

struct EnfoqueWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "enfoque", intent: ConfigEnfoque.self, provider: ProveedorEnfoque()) { m in
            Marco(enlace: "enfoque") { WidgetEnfoque(resumen: m.resumen, fecha: m.date, tamano: $0, tecnica: m.tecnica) }
        }
        .configurationDisplayName("Enfoque")
        .description("Empieza un bloque sin abrir la app y mira cuánto falta.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

struct FrenosWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "frenos", provider: Proveedor()) { m in
            Marco(enlace: "hoy", color: Tema.exito) { WidgetFrenos(resumen: m.resumen, tamano: $0) }
        }
        .configurationDisplayName("Frenos de hoy")
        .description("Tus frenos, tus aperturas y cómo va tu semana.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

struct LimitesWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "limites", provider: Proveedor()) { m in
            Marco(enlace: "apps") { WidgetLimites(resumen: m.resumen, tamano: $0) }
        }
        .configurationDisplayName("Tus límites")
        .description("Cuántas aperturas te quedan hoy en cada app.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular])
    }
}

struct RachaWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "racha", provider: Proveedor()) { m in
            Marco(enlace: "progreso") { WidgetRacha(resumen: m.resumen, tamano: $0) }
        }
        .configurationDisplayName("Racha")
        .description("Días seguidos sin pasarte de tus límites.")
        .supportedFamilies([.systemSmall, .accessoryCircular, .accessoryInline])
    }
}

struct HabitosWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "habitos", provider: Proveedor()) { m in
            Marco(enlace: "habitos", color: Tema.noche) { WidgetHabitos(resumen: m.resumen, fecha: m.date, tamano: $0) }
        }
        .configurationDisplayName("Hábitos")
        .description("Marca tus hábitos desde aquí y no rompas la racha.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

/// Botón para el Centro de Control, las esquinas de la pantalla bloqueada o el botón de Acción.
struct ControlEnfoque: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "control.enfoque") {
            ControlWidgetButton(action: IniciarEnfoqueIntent()) {
                Label("Iniciar enfoque", systemImage: "scope")
            }
        }
        .displayName("Iniciar enfoque")
        .description("Empieza un bloque con la última técnica que usaste.")
    }
}
