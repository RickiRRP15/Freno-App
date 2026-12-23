import SwiftUI

/// Muestra los widgets con tus datos y explica cómo ponerlos.
struct GaleriaWidgets: View {
    private var resumen: ResumenFreno {
        let r = Store.shared.resumen()
        guard r.apps.isEmpty else { return r }
        // Sin apps conectadas los widgets saldrían en cero: se muestran con datos de ejemplo.
        var ejemplo = ResumenFreno.ejemplo
        ejemplo.habitos = r.habitos
        return ejemplo
    }

    var body: some View {
        let es = Ajustes.iphoneEnEspanol
        let r = resumen
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                if !ResumenFreno.conectado {
                    Etiqueta(texto: "Esta instalación no comparte datos con los widgets", icono: "exclamationmark.triangle.fill", color: Tema.aviso)
                }
                pasos(
                    "En la pantalla de inicio",
                    ["Mantén presionado un espacio vacío.",
                     "Toca **\(es ? "Editar" : "Edit")** arriba y luego **\(es ? "Añadir widget" : "Add Widget")**.",
                     "Busca **Freno** y elige el tamaño."]
                )
                HStack(spacing: 14) {
                    casa(.chico) { WidgetEnfoque(resumen: r, fecha: Date(), tamano: .chico) }
                    casa(.chico, color: Tema.exito) { WidgetFrenos(resumen: r, tamano: .chico) }
                }
                casa(.mediano, color: Tema.noche) { WidgetHabitos(resumen: r, fecha: Date(), tamano: .mediano) }
                casa(.mediano) { WidgetEnfoque(resumen: r, fecha: Date(), tamano: .mediano) }
                casa(.mediano, color: Tema.exito) { WidgetFrenos(resumen: r, tamano: .mediano) }
                HStack(spacing: 14) {
                    casa(.chico) { WidgetLimites(resumen: r, tamano: .chico) }
                    casa(.chico) { WidgetRacha(resumen: r, tamano: .chico) }
                }
                casa(.mediano) { WidgetLimites(resumen: r, tamano: .mediano) }
                casa(.grande, color: Tema.noche) { WidgetHabitos(resumen: r, fecha: Date(), tamano: .grande) }
                casa(.grande, color: Tema.exito) { WidgetFrenos(resumen: r, tamano: .grande) }

                pasos(
                    "En la pantalla bloqueada",
                    ["Bloquea el iPhone y mantén presionada la pantalla.",
                     "Toca **\(es ? "Personalizar" : "Customize")** y elige la pantalla bloqueada.",
                     "Toca la zona bajo la hora y busca **Freno**."]
                )
                bloqueada(r)

                pasos(
                    "En el Centro de Control",
                    ["Abre el Centro de Control y toca **+** arriba a la izquierda.",
                     "Toca **\(es ? "Añadir un control" : "Add a Control")** y busca **Freno**.",
                     "También sirve para el botón de Acción: **\(es ? "Ajustes → Botón de acción" : "Settings → Action Button")**."]
                )
            }
            .padding(16)
        }
        .scrollIndicators(.hidden)
        .background(FondoFreno())
        .navigationTitle("Widgets")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func pasos(_ titulo: String, _ lista: [String]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(titulo).font(Tema.texto(.title2, .heavy))
            ForEach(Array(lista.enumerated()), id: \.offset) { i, paso in
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text("\(i + 1)").font(Tema.texto(.subheadline, .heavy)).foregroundStyle(Tema.acento)
                    Text(LocalizedStringKey(paso)).font(Tema.texto(.subheadline)).foregroundStyle(Color.white.opacity(0.85))
                }
            }
        }
        .padding(.top, 6)
    }

    private func casa<V: View>(_ t: TamanoWidget, color: Color = Tema.acento, @ViewBuilder _ vista: () -> V) -> some View {
        let alto: CGFloat = t == .grande ? 362 : 164
        return vista()
            .foregroundStyle(.white)
            .padding(16)
            .frame(maxWidth: t == .chico ? 164 : .infinity)
            .frame(height: alto)
            .background(FondoWidget(color: color))
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(Tema.borde))
            .allowsHitTesting(false)
    }

    private func bloqueada(_ r: ResumenFreno) -> some View {
        VStack(spacing: 16) {
            WidgetFrenos(resumen: r, tamano: .linea).font(Tema.texto(.headline, .semibold))
            HStack(spacing: 16) {
                redondo { WidgetEnfoque(resumen: r, fecha: Date(), tamano: .circular) }
                redondo { WidgetFrenos(resumen: r, tamano: .circular) }
                redondo { WidgetHabitos(resumen: r, fecha: Date(), tamano: .circular) }
            }
            HStack(spacing: 18) {
                WidgetEnfoque(resumen: r, fecha: Date(), tamano: .rectangular)
                WidgetHabitos(resumen: r, fecha: Date(), tamano: .rectangular)
            }
            .frame(height: 66)
        }
        .foregroundStyle(.white)
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(
            LinearGradient(colors: [Tema.noche.opacity(0.55), Tema.rosa.opacity(0.35)], startPoint: .top, endPoint: .bottom),
            in: RoundedRectangle(cornerRadius: 28, style: .continuous)
        )
        .allowsHitTesting(false)
    }

    private func redondo<V: View>(@ViewBuilder _ vista: () -> V) -> some View {
        vista().frame(width: 72, height: 72).background(Circle().fill(Color.black.opacity(0.22)))
    }
}
