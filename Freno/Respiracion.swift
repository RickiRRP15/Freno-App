import Foundation

/// Un ritmo de respiración: cuánto dura y cómo de lleno está el pecho en cada momento.
protocol Ritmo {
    var total: Double { get }
    /// 0 = vacío, 1 = lleno. Mueve el orbe.
    func llenado(_ t: Double) -> Double
    /// Fuerza de la vibración, de 0 a 1.
    func fuerza(_ t: Double) -> Double
}

/// La pausa: ciclos de unos 8 s que terminan justo con la cuenta regresiva.
struct Respiracion: Ritmo {
    let total: Double

    var ciclo: Double { total / max(1, (total / 8).rounded()) }

    func inhalando(_ t: Double) -> Bool {
        t.truncatingRemainder(dividingBy: ciclo) < ciclo / 2
    }

    func llenado(_ t: Double) -> Double {
        let fase = t.truncatingRemainder(dividingBy: ciclo) / ciclo
        return (1 - cos(fase * 2 * .pi)) / 2
    }

    func fuerza(_ t: Double) -> Double { pow(llenado(t), 1.6) }
}

/// Técnica 4-7-8: inhala 4 s, sostén 7 s, exhala 8 s.
struct Respiracion478: Ritmo {
    enum Fase: String { case inhala = "Inhala", sosten = "Sostén", exhala = "Exhala" }

    static let ciclo: Double = 19
    let ciclos: Int

    var total: Double { Double(ciclos) * Self.ciclo }

    func numeroCiclo(_ t: Double) -> Int { min(ciclos, Int(t / Self.ciclo) + 1) }

    /// En qué fase va y cuántos segundos le quedan a esa fase.
    func fase(_ t: Double) -> (fase: Fase, queda: Double) {
        let s = max(0, t).truncatingRemainder(dividingBy: Self.ciclo)
        if s < 4 { return (.inhala, 4 - s) }
        if s < 11 { return (.sosten, 11 - s) }
        return (.exhala, Self.ciclo - s)
    }

    func llenado(_ t: Double) -> Double {
        let (fase, queda) = fase(t)
        switch fase {
        case .inhala: return suave((4 - queda) / 4)
        case .sosten: return 1
        case .exhala: return suave(queda / 8)
        }
    }

    /// Al sostener casi no vibra: así se nota cuándo toca soltar el aire.
    func fuerza(_ t: Double) -> Double {
        fase(t).fase == .sosten ? 0.06 : pow(llenado(t), 1.4)
    }

    private func suave(_ x: Double) -> Double { (1 - cos(min(1, max(0, x)) * .pi)) / 2 }
}
