import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

@main
struct FrenoIslaBundle: WidgetBundle {
    var body: some Widget {
        IslaWidget()
    }
}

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
                    Text(mensaje(a, vencido: vencido))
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
                        if vencido || !a.esEnfoque {
                            Button(intent: CerrarActividadIntent(clave: a.clave)) {
                                Text(vencido ? "Listo" : "Ya terminé")
                                    .font(.system(.footnote, design: .rounded).weight(.bold))
                            }
                            .tint(tinte)
                        }
                    }
                    .padding(.horizontal, 4)
                }
            } compactLeading: {
                Image(systemName: vencido ? "hand.raised.fill" : a.simbolo)
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(tinte)
            } compactTrailing: {
                Reloj(estado: s, vencido: vencido)
                    .font(.system(.footnote, design: .rounded).weight(.bold))
                    .foregroundStyle(tinte)
                    .frame(maxWidth: 46)
            } minimal: {
                Image(systemName: vencido ? "hand.raised.fill" : a.simbolo)
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(tinte)
            }
            .keylineTint(tinte)
        }
    }

    private func color(_ a: ActividadFreno, vencido: Bool) -> Color {
        if vencido && !a.esEnfoque { return Self.alerta }
        return Color(red: a.rojo, green: a.verde, blue: a.azul)
    }
}

private func mensaje(_ a: ActividadFreno, vencido: Bool) -> String {
    if a.esEnfoque { return vencido ? "¡Enfoque completado!" : "Modo enfoque" }
    return vencido ? "Se acabó tu pase" : "Pase de \(a.titulo)"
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
        let tinte = vencido && !a.esEnfoque
            ? Color(red: 1.00, green: 0.30, blue: 0.42)
            : Color(red: a.rojo, green: a.verde, blue: a.azul)
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                Image(systemName: vencido && !a.esEnfoque ? "hand.raised.fill" : a.simbolo)
                    .font(.title3.weight(.bold))
                    .foregroundStyle(tinte)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(tinte.opacity(0.18)))
                VStack(alignment: .leading, spacing: 2) {
                    Text(mensaje(a, vencido: vencido))
                        .font(.system(.headline, design: .rounded))
                    Text(vencido
                         ? (a.esEnfoque ? "Buen trabajo." : "Cierra y sigue con lo tuyo.")
                         : (a.esEnfoque ? "Tus apps frenadas esperan." : "Haz lo que ibas a hacer y sal."))
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.65))
                }
                Spacer(minLength: 8)
                if vencido {
                    Button(intent: CerrarActividadIntent(clave: a.clave)) {
                        Text("Listo").font(.system(.subheadline, design: .rounded).weight(.bold))
                    }
                    .tint(tinte)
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
