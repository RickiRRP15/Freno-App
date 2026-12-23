import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

struct IslaWidget: Widget {
    private static let alerta = Color(red: 1.00, green: 0.30, blue: 0.42)

    var body: some WidgetConfiguration {
        ActivityConfiguration(for: ActividadFreno.self) { contexto in
            PantallaBloqueada(contexto: contexto)
                .activityBackgroundTint(Color.black.opacity(0.72))
                .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { contexto in
            let a = contexto.attributes
            let s = contexto.state
            let vencido = contexto.isStale
            let tinte = color(a, vencido: vencido)
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Image(systemName: a.simbolo)
                        .font(.title2.weight(.bold))
                        .foregroundStyle(tinte)
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(tinte.opacity(0.18)))
                        .padding(.leading, 4)
                }
                DynamicIslandExpandedRegion(.center) {
                    Text(vencido ? a.tituloFin : a.titulo)
                        .font(.system(.subheadline, design: .rounded).weight(.semibold))
                        .lineLimit(1)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Reloj(estado: s, vencido: vencido)
                        .font(.system(.title2, design: .rounded).weight(.bold))
                        .foregroundStyle(tinte)
                        .frame(maxWidth: 76, alignment: .trailing)
                        .padding(.trailing, 4)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    HStack(spacing: 14) {
                        Barra(estado: s, vencido: vencido, tinte: tinte)
                        if vencido || a.clase == .pase {
                            BotonActividad(atributos: a, texto: vencido ? a.boton : "Ya terminé", tinte: tinte)
                        }
                    }
                    .padding(.horizontal, 4)
                }
            } compactLeading: {
                Image(systemName: simbolo(a, vencido: vencido))
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(tinte)
            } compactTrailing: {
                Reloj(estado: s, vencido: vencido)
                    .font(.system(.footnote, design: .rounded).weight(.bold))
                    .foregroundStyle(tinte)
                    .frame(maxWidth: 46)
            } minimal: {
                Image(systemName: simbolo(a, vencido: vencido))
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(tinte)
            }
            .keylineTint(tinte)
        }
    }

    private func color(_ a: ActividadFreno, vencido: Bool) -> Color {
        if vencido && a.clase == .pase { return Self.alerta }
        return Color(red: a.rojo, green: a.verde, blue: a.azul)
    }
}

private func simbolo(_ a: ActividadFreno, vencido: Bool) -> String {
    guard vencido else { return a.simbolo }
    return a.clase == .pase ? "hand.raised.fill" : "checkmark"
}

/// En un pase lo devuelve; en una sesión pasa al bloque que toca.
private struct BotonActividad: View {
    let atributos: ActividadFreno
    let texto: String
    let tinte: Color

    var body: some View {
        if atributos.clase == .pase {
            Button(intent: CerrarPaseIntent(clave: atributos.clave)) { etiqueta }.tint(tinte)
        } else {
            Button(intent: SiguienteBloqueIntent()) { etiqueta }.tint(tinte)
        }
    }

    private var etiqueta: some View {
        Text(texto)
            .font(.system(.footnote, design: .rounded).weight(.bold))
            .lineLimit(1)
            .minimumScaleFactor(0.8)
    }
}

private struct Reloj: View {
    let estado: ActividadFreno.ContentState
    let vencido: Bool

    var body: some View {
        if vencido {
            Text("0:00")
                .monospacedDigit()
                .multilineTextAlignment(.trailing)
        } else {
            Text(timerInterval: estado.inicio...max(estado.inicio, estado.fin), countsDown: true)
                .monospacedDigit()
                .multilineTextAlignment(.trailing)
        }
    }
}

private struct Barra: View {
    let estado: ActividadFreno.ContentState
    let vencido: Bool
    let tinte: Color

    var body: some View {
        if vencido {
            Capsule().fill(tinte).frame(height: 5)
        } else {
            ProgressView(
                timerInterval: estado.inicio...max(estado.inicio, estado.fin),
                countsDown: true,
                label: { EmptyView() },
                currentValueLabel: { EmptyView() }
            )
            .tint(tinte)
        }
    }
}

private struct PantallaBloqueada: View {
    let contexto: ActivityViewContext<ActividadFreno>

    var body: some View {
        let a = contexto.attributes
        let vencido = contexto.isStale
        let tinte = vencido && a.clase == .pase
            ? Color(red: 1.00, green: 0.30, blue: 0.42)
            : Color(red: a.rojo, green: a.verde, blue: a.azul)
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                Image(systemName: simbolo(a, vencido: vencido))
                    .font(.title3.weight(.bold))
                    .foregroundStyle(tinte)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(tinte.opacity(0.18)))
                VStack(alignment: .leading, spacing: 2) {
                    Text(vencido ? a.tituloFin : a.titulo)
                        .font(.system(.headline, design: .rounded))
                    Text(vencido ? a.detalleFin : a.detalle)
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.65))
                }
                Spacer(minLength: 8)
                if vencido {
                    BotonActividad(atributos: a, texto: a.boton, tinte: tinte)
                } else {
                    Reloj(estado: contexto.state, vencido: false)
                        .font(.system(.title, design: .rounded).weight(.bold))
                        .foregroundStyle(tinte)
                        .frame(maxWidth: 96, alignment: .trailing)
                }
            }
            Barra(estado: contexto.state, vencido: vencido, tinte: tinte)
        }
        .foregroundStyle(.white)
        .padding(16)
    }
}
