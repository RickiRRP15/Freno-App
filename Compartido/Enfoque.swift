import AppIntents
import Foundation

// MARK: - Técnicas

struct PlanEnfoque: Codable, Hashable {
    var enfoque: Int
    var descanso: Int
    var largo: Int
}

enum TecnicaEnfoque: String, AppEnum, CaseIterable, Identifiable, Codable {
    case pomodoro, profundo, ultradiano, personal

    var id: String { rawValue }

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Técnica"

    static let caseDisplayRepresentations: [TecnicaEnfoque: DisplayRepresentation] = [
        .pomodoro: "Pomodoro 25/5",
        .profundo: "Trabajo profundo 50/10",
        .ultradiano: "Ultradiano 90/20",
        .personal: "Personalizado"
    ]

    var nombre: String {
        switch self {
        case .pomodoro: return "Pomodoro"
        case .profundo: return "Profundo"
        case .ultradiano: return "Ultradiano"
        case .personal: return "A tu medida"
        }
    }

    var descripcion: String {
        switch self {
        case .pomodoro: return "Bloques cortos. Para arrancar con lo que te da pereza."
        case .profundo: return "Bloques largos. Para editar o escribir sin cortes."
        case .ultradiano: return "Noventa minutos y un descanso de verdad."
        case .personal: return "Tú decides cuánto dura cada bloque."
        }
    }

    func plan(personalEnfoque: Int, personalDescanso: Int) -> PlanEnfoque {
        switch self {
        case .pomodoro: return PlanEnfoque(enfoque: 25, descanso: 5, largo: 15)
        case .profundo: return PlanEnfoque(enfoque: 50, descanso: 10, largo: 30)
        case .ultradiano: return PlanEnfoque(enfoque: 90, descanso: 20, largo: 30)
        case .personal:
            let descanso = max(1, personalDescanso)
            return PlanEnfoque(enfoque: max(1, personalEnfoque), descanso: descanso, largo: min(30, max(15, descanso * 2)))
        }
    }
}

// MARK: - Bloque en curso

/// Un tramo de la sesión: enfoque, descanso o el descanso largo de cada cuatro bloques.
struct BloqueEnfoque: Codable, Hashable {
    enum Tipo: String, Codable { case enfoque, descanso, largo }

    static let bloquesPorRonda = 4

    var tipo: Tipo
    var tecnica: TecnicaEnfoque
    var plan: PlanEnfoque
    /// Número de bloque de enfoque de esta sesión, desde 1.
    var numero: Int
    var inicio: Date
    var fin: Date
    /// Ya se sumó a las estadísticas.
    var anotado = false

    var esEnfoque: Bool { tipo == .enfoque }
    func corriendo(_ ahora: Date) -> Bool { fin > ahora }

    static func primero(_ tecnica: TecnicaEnfoque, _ plan: PlanEnfoque, _ ahora: Date) -> BloqueEnfoque {
        BloqueEnfoque(
            tipo: .enfoque, tecnica: tecnica, plan: plan, numero: 1,
            inicio: ahora, fin: ahora.addingTimeInterval(Double(plan.enfoque) * 60)
        )
    }

    /// Lo que toca después: tras enfocar se descansa, tras descansar viene el bloque siguiente.
    func siguiente(_ ahora: Date) -> BloqueEnfoque {
        var b = self
        b.anotado = false
        b.inicio = ahora
        if esEnfoque {
            b.tipo = tocaLargo ? .largo : .descanso
        } else {
            b.tipo = .enfoque
            b.numero += 1
        }
        b.fin = ahora.addingTimeInterval(Double(b.minutos) * 60)
        return b
    }

    private var tocaLargo: Bool { numero % Self.bloquesPorRonda == 0 }

    var minutos: Int {
        switch tipo {
        case .enfoque: return plan.enfoque
        case .descanso: return plan.descanso
        case .largo: return plan.largo
        }
    }

    /// Bloques completos de la ronda actual (0 a 4), para los puntitos.
    func hechosEnRonda(_ ahora: Date) -> Int {
        let previos = (numero - 1) % Self.bloquesPorRonda
        return esEnfoque && corriendo(ahora) ? previos : previos + 1
    }

    var titulo: String {
        switch tipo {
        case .enfoque: return "Bloque \(numero)"
        case .descanso: return "Descanso"
        case .largo: return "Descanso largo"
        }
    }

    var textoSiguiente: String {
        esEnfoque
            ? "Descansar \(tocaLargo ? plan.largo : plan.descanso) min"
            : "Empezar bloque \(numero + 1)"
    }
}
