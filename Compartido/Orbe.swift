import SwiftUI

/// El orbe es la cara de Freno: una gota viva que respira contigo y cambia de color según el momento.
struct Orbe: View {
    var color: Color
    var color2: Color
    /// 0 = vacío, 1 = lleno. Lo controla la respiración.
    var llenado: Double = 0.5
    /// Cuánto se deforma el borde: 0 es un círculo casi perfecto.
    var inquietud: Double = 0.5
    var tamano: CGFloat = 240
    /// Los widgets no pueden animar: usan un instante fijo.
    var quieto = false

    @Environment(\.accessibilityReduceMotion) private var menosMovimiento

    var body: some View {
        Group {
            if quieto || menosMovimiento {
                cuadro(3.2)
            } else {
                TimelineView(.animation(minimumInterval: 1.0 / 60)) { cuadro($0.date.timeIntervalSinceReferenceDate) }
            }
        }
        .frame(width: tamano, height: tamano)
        .accessibilityHidden(true)
    }

    private func cuadro(_ t: Double) -> some View {
        OrbeCuadro(
            t: t, color: color, color2: color2,
            llenado: llenado, inquietud: inquietud, tamano: tamano
        )
    }
}

/// Un instante del orbe.
private struct OrbeCuadro: View {
    let t: Double
    let color: Color
    let color2: Color
    let llenado: Double
    let inquietud: Double
    let tamano: CGFloat

    private var escala: CGFloat { 0.62 + 0.38 * CGFloat(llenado) }

    var body: some View {
        ZStack {
            halo
            capa(fase: 1.7, escala: 0.98, opacidad: 0.16)
            capa(fase: 0.6, escala: 0.88, opacidad: 0.26)
            nucleo
        }
        .scaleEffect(escala)
    }

    private var halo: some View {
        Circle()
            .fill(color)
            .blur(radius: tamano * 0.20)
            .opacity(0.22 + 0.28 * llenado)
            .scaleEffect(0.86)
    }

    private func capa(fase: Double, escala: CGFloat, opacidad: Double) -> some View {
        Gota(t: t * 0.8 + fase * 10, amplitud: 0.045 + 0.05 * inquietud)
            .fill(color)
            .opacity(opacidad)
            .scaleEffect(escala)
    }

    private var nucleo: some View {
        MeshGradient(width: 3, height: 3, points: puntos, colors: colores)
            .clipShape(Gota(t: t, amplitud: 0.02 + 0.035 * inquietud))
            .overlay(brillo)
            .frame(width: tamano * 0.76, height: tamano * 0.76)
    }

    private var brillo: some View {
        Ellipse()
            .fill(Color.white.opacity(0.34))
            .frame(width: tamano * 0.30, height: tamano * 0.15)
            .blur(radius: tamano * 0.045)
            .rotationEffect(.degrees(-24))
            .offset(x: -tamano * 0.13, y: -tamano * 0.22)
    }

    private var puntos: [SIMD2<Float>] {
        func onda(_ base: Double, _ velocidad: Double, _ fase: Double) -> Float {
            Float(base + 0.14 * sin(t * velocidad + fase))
        }
        return [
            [0, 0], [onda(0.5, 0.7, 0), 0], [1, 0],
            [0, onda(0.5, 0.6, 1)], [onda(0.5, 0.9, 2), onda(0.5, 0.8, 3)], [1, onda(0.5, 0.7, 4)],
            [0, 1], [onda(0.5, 0.8, 5), 1], [1, 1]
        ]
    }

    private var colores: [Color] {
        let claro = color.mix(with: .white, by: 0.35)
        let oscuro = color2.mix(with: .black, by: 0.35)
        return [
            claro, color, color2,
            color, claro, color2,
            color2, color, oscuro
        ]
    }
}

/// Círculo con el borde ondulado.
struct Gota: Shape {
    var t: Double
    var amplitud: Double

    func path(in rect: CGRect) -> Path {
        let centro = CGPoint(x: rect.midX, y: rect.midY)
        let radio = Double(min(rect.width, rect.height)) / 2 / (1 + amplitud)
        let pasos = 90
        var camino = Path()
        for i in 0..<pasos {
            let a = Double(i) / Double(pasos) * 2 * .pi
            let o1 = sin(a * 3 + t * 1.1) * 0.5
            let o2 = sin(a * 2 - t * 0.7) * 0.3
            let o3 = sin(a * 5 + t * 1.6) * 0.2
            let r = radio * (1 + amplitud * (o1 + o2 + o3))
            let punto = CGPoint(x: centro.x + r * cos(a), y: centro.y + r * sin(a))
            if i == 0 { camino.move(to: punto) } else { camino.addLine(to: punto) }
        }
        camino.closeSubpath()
        return camino
    }
}

// MARK: - Celebración

/// Chispas que salen del centro cuando dices «mejor no».
struct Chispas: View {
    var colores: [Color]

    private struct Chispa {
        let angulo: Double
        let distancia: Double
        let tamano: Double
        let retraso: Double
        let color: Int
    }

    @State private var inicio = Date()
    @State private var viva = true
    @Environment(\.accessibilityReduceMotion) private var menosMovimiento

    private static let lista: [Chispa] = (0..<56).map { i in
        // Reparto fijo por ángulo dorado: se ve natural y sale igual siempre.
        let a = Double(i) * 2.39996
        let v = Double((i * 37) % 56) / 56
        return Chispa(angulo: a, distancia: 0.45 + 0.55 * v, tamano: 3 + 6 * (1 - v), retraso: 0.12 * v, color: i)
    }

    var body: some View {
        if !menosMovimiento && viva {
            TimelineView(.animation) { linea in
                Canvas { contexto, area in
                    dibujar(contexto, area, linea.date.timeIntervalSince(inicio))
                }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            // Al terminar se quita: una animación invisible también gasta batería.
            .task {
                try? await Task.sleep(for: .seconds(1.8))
                if !Task.isCancelled { viva = false }
            }
        }
    }

    private func dibujar(_ contexto: GraphicsContext, _ area: CGSize, _ t: Double) {
        let duracion = 1.5
        guard t < duracion + 0.2, !colores.isEmpty else { return }
        let radio = Double(min(area.width, area.height)) * 0.62
        for c in Self.lista {
            let p = (t - c.retraso) / duracion
            guard p > 0, p < 1 else { continue }
            let avance = 1 - pow(1 - p, 3)
            let x = Double(area.width) / 2 + cos(c.angulo) * radio * c.distancia * avance
            let y = Double(area.height) / 2 + sin(c.angulo) * radio * c.distancia * avance + 70 * p * p
            let lado = c.tamano * (1 - p * 0.6)
            let caja = CGRect(x: x - lado / 2, y: y - lado / 2, width: lado, height: lado)
            contexto.fill(
                Path(ellipseIn: caja),
                with: .color(colores[c.color % colores.count].opacity(1 - p * p))
            )
        }
    }
}
