import SwiftUI

enum Tema {
    static let fondo = Color(red: 0.035, green: 0.035, blue: 0.05)
    static let tarjeta = Color.white.opacity(0.06)
    static let borde = Color.white.opacity(0.08)
    static let acento = Color(red: 1.00, green: 0.38, blue: 0.20)
    static let rosa = Color(red: 1.00, green: 0.24, blue: 0.46)
    static let exito = Color(red: 0.22, green: 0.88, blue: 0.62)
    static let aviso = Color(red: 1.00, green: 0.78, blue: 0.28)
    static let texto2 = Color.white.opacity(0.62)

    static var gradiente: LinearGradient {
        LinearGradient(colors: [acento, rosa], startPoint: .topLeading, endPoint: .bottomTrailing)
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
            .background(
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .fill(Tema.tarjeta)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .strokeBorder(Tema.borde, lineWidth: 1)
            )
    }
}

// MARK: - Ícono de cada app

struct IconoApp: View {
    let app: AppObjetivo
    var tamano: CGFloat = 44

    var body: some View {
        RoundedRectangle(cornerRadius: tamano * 0.28, style: .continuous)
            .fill(
                LinearGradient(
                    colors: [app.color, app.color.opacity(0.7)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .frame(width: tamano, height: tamano)
            .overlay(
                Image(systemName: app.simbolo)
                    .font(.system(size: tamano * 0.45, weight: .bold))
                    .foregroundStyle(app.colorDibujo)
            )
    }
}

// MARK: - Botones

struct EstiloBotonLleno: ButtonStyle {
    var color: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.headline, design: .rounded).weight(.bold))
            .foregroundStyle(Color.black)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 17)
            .background(Capsule().fill(color))
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.88 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

struct EstiloBotonBorde: ButtonStyle {
    var color: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.headline, design: .rounded).weight(.semibold))
            .foregroundStyle(color)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(Capsule().fill(color.opacity(0.10)))
            .overlay(Capsule().strokeBorder(color.opacity(0.65), lineWidth: 1.5))
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

struct Chip: View {
    let texto: String
    let seleccionado: Bool
    var color: Color = Tema.acento
    let accion: () -> Void

    var body: some View {
        Button(action: accion) {
            Text(texto)
                .font(.system(.subheadline, design: .rounded).weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity)
                .foregroundStyle(seleccionado ? Color.black : Color.white)
                .background(Capsule().fill(seleccionado ? color : Color.white.opacity(0.08)))
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.selection, trigger: seleccionado)
    }
}

// MARK: - Datos pequeños

struct MiniDato: View {
    let valor: String
    let titulo: String
    var color: Color = .white

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(valor)
                .font(.system(.title3, design: .rounded).weight(.bold))
                .foregroundStyle(color)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(titulo)
                .font(.caption)
                .foregroundStyle(Tema.texto2)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.white.opacity(0.05)))
    }
}

struct EtiquetaModo: View {
    let texto: String
    let icono: String
    let color: Color

    var body: some View {
        Label(texto, systemImage: icono)
            .font(.system(.footnote, design: .rounded).weight(.semibold))
            .foregroundStyle(color)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(Capsule().fill(color.opacity(0.14)))
    }
}

struct TituloSeccion: View {
    let texto: String

    var body: some View {
        Text(texto)
            .font(.system(.title3, design: .rounded).weight(.bold))
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}
