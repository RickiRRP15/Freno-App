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

/// Fondo de los widgets de la pantalla de inicio.
struct FondoWidget: View {
    var color: Color = Tema.acento

    var body: some View {
        ZStack {
            Tema.fondo
            RadialGradient(
                colors: [color.opacity(0.26), .clear],
                center: .topLeading, startRadius: 0, endRadius: 260
            )
        }
    }
}
