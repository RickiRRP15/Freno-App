import SwiftUI

enum Tema {
    static let fondo = Color(red: 0.040, green: 0.036, blue: 0.055)
    static let tarjeta = Color.white.opacity(0.055)
    static let borde = Color.white.opacity(0.08)
    static let acento = Color(red: 1.00, green: 0.45, blue: 0.25)
    static let rosa = Color(red: 1.00, green: 0.30, blue: 0.48)
    static let exito = Color(red: 0.30, green: 0.90, blue: 0.66)
    static let exito2 = Color(red: 0.10, green: 0.62, blue: 0.70)
    static let aviso = Color(red: 1.00, green: 0.80, blue: 0.36)
    static let noche = Color(red: 0.55, green: 0.56, blue: 1.00)
    static let texto2 = Color.white.opacity(0.66)

    static var gradiente: LinearGradient {
        LinearGradient(colors: [acento, rosa], startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    static func titulo(_ tamano: CGFloat) -> Font {
        .system(size: tamano, weight: .heavy, design: .rounded)
    }

    static func texto(_ estilo: Font.TextStyle, _ peso: Font.Weight = .regular) -> Font {
        .system(estilo, design: .rounded).weight(peso)
    }
}

// MARK: - Fondo con resplandor

struct FondoFreno: View {
    var color: Color = Tema.acento
    var fuerza: Double = 0.16

    var body: some View {
        ZStack {
            Tema.fondo
            RadialGradient(
                colors: [color.opacity(fuerza), .clear],
                center: UnitPoint(x: 0.5, y: -0.05),
                startRadius: 0, endRadius: 520
            )
        }
        .ignoresSafeArea()
    }
}

// MARK: - Tarjeta

struct Tarjeta<Contenido: View>: View {
    var padding: CGFloat = 18
    @ViewBuilder var contenido: Contenido

    var body: some View {
        contenido
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(Tema.tarjeta))
            .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).strokeBorder(Tema.borde, lineWidth: 1))
    }
}

// MARK: - Ícono de cada app

struct IconoApp: View {
    let app: AppObjetivo
    var tamano: CGFloat = 44

    var body: some View {
        RoundedRectangle(cornerRadius: tamano * 0.28, style: .continuous)
            .fill(app.color.gradient)
            .frame(width: tamano, height: tamano)
            .overlay(
                Image(systemName: app.simbolo)
                    .font(.system(size: tamano * 0.42, weight: .bold))
                    .foregroundStyle(app.colorDibujo)
            )
            .accessibilityHidden(true)
    }
}

// MARK: - Botones

struct EstiloBotonLleno: ButtonStyle {
    var color: Color
    @Environment(\.isEnabled) private var activo

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Tema.texto(.headline, .bold))
            .foregroundStyle(Color.black)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 17)
            .background(Capsule().fill(color.gradient))
            .opacity(activo ? 1 : 0.35)
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

/// Botón secundario de cristal (Liquid Glass de iOS 26).
struct EstiloBotonCristal: ButtonStyle {
    var color: Color = .white
    @Environment(\.isEnabled) private var activo

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Tema.texto(.headline, .semibold))
            .foregroundStyle(color)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .contentShape(Capsule())
            .glassEffect(.regular.tint(color.opacity(0.10)).interactive(), in: .capsule)
            .opacity(activo ? 1 : 0.4)
    }
}

/// Hay que dejarlo presionado: así nadie rompe un enfoque por reflejo.
struct BotonMantener: View {
    let texto: String
    var segundos: Double = 3
    var color: Color = Tema.rosa
    let accion: () -> Void

    @State private var presionando = false
    @State private var progreso: CGFloat = 0
    @State private var completado = false

    var body: some View {
        Text(presionando ? "Sigue presionando…" : texto)
            .font(Tema.texto(.subheadline, .semibold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(relleno)
            .overlay(Capsule().strokeBorder(Tema.borde, lineWidth: 1))
            .contentShape(Capsule())
            .onLongPressGesture(minimumDuration: segundos, maximumDistance: 60) {
                completado = true
                accion()
            } onPressingChanged: { activo in
                presionando = activo
                withAnimation(activo ? .linear(duration: segundos) : .easeOut(duration: 0.25)) {
                    progreso = activo ? 1 : 0
                }
            }
            .sensoryFeedback(.impact(weight: .medium), trigger: presionando) { _, nuevo in nuevo }
            .sensoryFeedback(.warning, trigger: completado)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { accion() }
    }

    private var relleno: some View {
        Capsule()
            .fill(Color.white.opacity(0.07))
            .overlay(alignment: .leading) {
                Rectangle()
                    .fill(color.opacity(0.55))
                    .scaleEffect(x: progreso, y: 1, anchor: .leading)
            }
            .clipShape(Capsule())
    }
}

struct Chip: View {
    let texto: String
    var icono: String? = nil
    let seleccionado: Bool
    var color: Color = Tema.acento
    let accion: () -> Void

    var body: some View {
        Button(action: accion) {
            HStack(spacing: 7) {
                if let icono { Image(systemName: icono).font(.footnote.weight(.bold)) }
                Text(texto).lineLimit(1).minimumScaleFactor(0.8)
            }
            .font(Tema.texto(.subheadline, .semibold))
            .padding(.horizontal, 10)
            .padding(.vertical, 13)
            .frame(maxWidth: .infinity)
            .foregroundStyle(seleccionado ? Color.black : Color.white)
            .background(Capsule().fill(seleccionado ? color : Color.white.opacity(0.08)))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .animation(.spring(response: 0.3, dampingFraction: 0.75), value: seleccionado)
        .sensoryFeedback(.selection, trigger: seleccionado)
        .accessibilityAddTraits(seleccionado ? .isSelected : [])
    }
}

// MARK: - Datos pequeños

/// Dato suelto, sin caja: número grande y su nombre debajo.
struct Dato: View {
    let valor: String
    let titulo: String
    var color: Color = .white

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(valor)
                .font(Tema.texto(.title2, .bold))
                .foregroundStyle(color)
                .monospacedDigit()
                .contentTransition(.numericText())
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(titulo)
                .font(.caption)
                .foregroundStyle(Tema.texto2)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

struct Etiqueta: View {
    let texto: String
    let icono: String
    let color: Color

    var body: some View {
        Label(texto, systemImage: icono)
            .font(Tema.texto(.footnote, .semibold))
            .foregroundStyle(color)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(Capsule().fill(color.opacity(0.15)))
    }
}

struct TituloSeccion: View {
    let texto: String

    var body: some View {
        Text(texto)
            .font(Tema.texto(.title3, .bold))
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }
}

/// Anillo de cuenta regresiva del modo enfoque.
struct AnilloEnfoque<Centro: View>: View {
    let inicio: Date
    let fin: Date
    var grosor: CGFloat = 10
    @ViewBuilder var centro: (TimeInterval) -> Centro

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { linea in
            let queda = max(0, fin.timeIntervalSince(linea.date))
            let parte = CGFloat(queda / max(1, fin.timeIntervalSince(inicio)))
            ZStack {
                Circle().stroke(Color.white.opacity(0.08), lineWidth: grosor)
                Circle()
                    .trim(from: 0, to: parte)
                    .stroke(Tema.gradiente, style: StrokeStyle(lineWidth: grosor, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.linear(duration: 1), value: parte)
                centro(queda)
            }
        }
    }
}

// MARK: - Marcas para el recorrido guiado

extension View {
    /// Anota dónde está esta parte en la pantalla para que el recorrido la pueda señalar.
    func parteGuia(_ parte: ParteGuia) -> some View {
        onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { marco in
            Router.shared.marcos[parte] = marco
        }
        .id(parte)
    }
}
