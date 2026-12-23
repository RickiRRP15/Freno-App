import AppIntents
import Foundation
import SwiftUI

// MARK: - Apps que Freno puede frenar

enum AppObjetivo: String, AppEnum, CaseIterable, Identifiable, Codable {
    case instagram, tiktok, youtube, facebook, x, threads, snapchat, reddit, whatsapp, netflix, pinterest, telegram
    case discord, twitch, linkedin, amazon, otra

    var id: String { rawValue }

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "App"

    static let caseDisplayRepresentations: [AppObjetivo: DisplayRepresentation] = [
        .instagram: "Instagram",
        .tiktok: "TikTok",
        .youtube: "YouTube",
        .facebook: "Facebook",
        .x: "X (Twitter)",
        .threads: "Threads",
        .snapchat: "Snapchat",
        .reddit: "Reddit",
        .whatsapp: "WhatsApp",
        .netflix: "Netflix",
        .pinterest: "Pinterest",
        .telegram: "Telegram",
        .discord: "Discord",
        .twitch: "Twitch",
        .linkedin: "LinkedIn",
        .amazon: "Amazon",
        .otra: "Otra app"
    ]

    var nombre: String {
        switch self {
        case .instagram: return "Instagram"
        case .tiktok: return "TikTok"
        case .youtube: return "YouTube"
        case .facebook: return "Facebook"
        case .x: return "X"
        case .threads: return "Threads"
        case .snapchat: return "Snapchat"
        case .reddit: return "Reddit"
        case .whatsapp: return "WhatsApp"
        case .netflix: return "Netflix"
        case .pinterest: return "Pinterest"
        case .telegram: return "Telegram"
        case .discord: return "Discord"
        case .twitch: return "Twitch"
        case .linkedin: return "LinkedIn"
        case .amazon: return "Amazon"
        case .otra: return "Otra app"
        }
    }

    /// Nombre dentro de una frase: «abrir Instagram», «abrir esta app».
    var enFrase: String { self == .otra ? "esta app" : nombre }

    /// Esquema de URL para volver a abrir la app después de la pausa.
    var url: URL? {
        let esquema: String
        switch self {
        case .instagram: esquema = "instagram://"
        case .tiktok: esquema = "snssdk1233://"
        case .youtube: esquema = "youtube://"
        case .facebook: esquema = "fb://"
        case .x: esquema = "twitter://"
        case .threads: esquema = "barcelona://"
        case .snapchat: esquema = "snapchat://"
        case .reddit: esquema = "reddit://"
        case .whatsapp: esquema = "whatsapp://"
        case .netflix: esquema = "nflx://"
        case .pinterest: esquema = "pinterest://"
        case .telegram: esquema = "tg://"
        case .discord: esquema = "discord://"
        case .twitch: esquema = "twitch://"
        case .linkedin: esquema = "linkedin://"
        case .amazon: esquema = "com.amazon.mobile.shopping://"
        case .otra: return nil
        }
        return URL(string: esquema)
    }

    var simbolo: String {
        switch self {
        case .instagram: return "camera.fill"
        case .tiktok: return "music.note"
        case .youtube: return "play.fill"
        case .facebook: return "person.2.fill"
        case .x: return "xmark"
        case .threads: return "at"
        case .snapchat: return "bolt.fill"
        case .reddit: return "bubble.left.and.bubble.right.fill"
        case .whatsapp: return "message.fill"
        case .netflix: return "film.fill"
        case .pinterest: return "pin.fill"
        case .telegram: return "paperplane.fill"
        case .discord: return "headphones"
        case .twitch: return "gamecontroller.fill"
        case .linkedin: return "briefcase.fill"
        case .amazon: return "cart.fill"
        case .otra: return "app.fill"
        }
    }

    /// Rojo, verde y azul (0 a 1). Se guardan sueltos para poder mandarlos a la isla dinámica.
    var rgb: (Double, Double, Double) {
        switch self {
        case .instagram: return (0.93, 0.25, 0.50)
        case .tiktok: return (0.16, 0.92, 0.90)
        case .youtube: return (1.00, 0.22, 0.20)
        case .facebook: return (0.20, 0.55, 1.00)
        case .x: return (0.86, 0.86, 0.88)
        case .threads: return (0.70, 0.70, 0.76)
        case .snapchat: return (1.00, 0.92, 0.10)
        case .reddit: return (1.00, 0.38, 0.12)
        case .whatsapp: return (0.16, 0.82, 0.40)
        case .netflix: return (0.95, 0.15, 0.18)
        case .pinterest: return (0.95, 0.16, 0.26)
        case .telegram: return (0.20, 0.68, 0.94)
        case .discord: return (0.45, 0.52, 1.00)
        case .twitch: return (0.66, 0.42, 1.00)
        case .linkedin: return (0.20, 0.56, 0.90)
        case .amazon: return (1.00, 0.64, 0.12)
        case .otra: return (0.62, 0.66, 0.78)
        }
    }

    var color: Color { Color(red: rgb.0, green: rgb.1, blue: rgb.2) }

    /// Color del dibujo dentro del ícono (negro sobre fondos claros).
    var colorDibujo: Color {
        switch self {
        case .snapchat, .x, .threads, .tiktok, .amazon, .otra: return .black
        default: return .white
        }
    }
}

// MARK: - Motivos

/// Para qué ibas a entrar. `esExcusa` marca los que no son una razón de verdad.
struct Motivo: Identifiable, Equatable {
    let texto: String
    let icono: String
    let esExcusa: Bool
    var id: String { texto }

    static let todos: [Motivo] = [
        Motivo(texto: "Responder", icono: "message.fill", esExcusa: false),
        Motivo(texto: "Publicar", icono: "square.and.arrow.up.fill", esExcusa: false),
        Motivo(texto: "Buscar algo", icono: "magnifyingglass", esExcusa: false),
        Motivo(texto: "Trabajo", icono: "briefcase.fill", esExcusa: false),
        Motivo(texto: "Aburrimiento", icono: "zzz", esExcusa: true),
        Motivo(texto: "Costumbre", icono: "repeat", esExcusa: true)
    ]
}

// MARK: - Claves de ajustes

enum K {
    static let nombre = "nombre"
    static let esperaNormal = "esperaNormal"
    static let pausaProgresiva = "pausaProgresiva"
    static let maxSesion = "maxSesion"
    static let nocheActiva = "nocheActiva"
    static let nocheInicio = "nocheInicio"
    static let nocheFin = "nocheFin"
    static let esperaNoche = "esperaNoche"
    static let maxSesionNoche = "maxSesionNoche"
    static let esperaLimite = "esperaLimite"
    static let avisarFin = "avisarFin"
    static let pedirMotivo = "pedirMotivo"
    static let vibrar = "vibrarRespiracion"
    static let irAInicio = "irAInicio"
    static let alternativas = "alternativas"
    static let tutorialVisto = "tutorialVisto"
    static let appsActivas = "appsActivas"
    static let salidasConectadas = "salidasConectadas"

    static func limite(_ app: AppObjetivo) -> String { "limite.\(app.rawValue)" }
}

// MARK: - Lectura de ajustes

enum Ajustes {
    static let limitePorDefecto = 10
    static let alternativasPorDefecto = "Toma un vaso de agua\nLevántate y estira la espalda\nEscribe esa idea que tienes en la cabeza\nAvanza cinco minutos de lo que estás dejando para después\nSal a mirar lejos un momento"

    static func registrar() {
        var valores: [String: Any] = [
            K.nombre: "Ricky",
            K.esperaNormal: 10,
            K.pausaProgresiva: true,
            K.maxSesion: 15,
            K.nocheActiva: true,
            K.nocheInicio: 22,
            K.nocheFin: 6,
            K.esperaNoche: 30,
            K.maxSesionNoche: 5,
            K.esperaLimite: 45,
            K.avisarFin: true,
            K.pedirMotivo: true,
            K.vibrar: true,
            K.irAInicio: true,
            K.alternativas: alternativasPorDefecto,
            K.appsActivas: "",
            K.salidasConectadas: ""
        ]
        for app in AppObjetivo.allCases {
            valores[K.limite(app)] = limitePorDefecto
        }
        UserDefaults.standard.register(defaults: valores)
    }

    private static var d: UserDefaults { UserDefaults.standard }

    static var esperaNormal: Int { max(3, d.integer(forKey: K.esperaNormal)) }
    static var pausaProgresiva: Bool { d.bool(forKey: K.pausaProgresiva) }
    static var maxSesion: Int { max(1, d.integer(forKey: K.maxSesion)) }
    static var nocheActiva: Bool { d.bool(forKey: K.nocheActiva) }
    static var nocheInicio: Int { d.integer(forKey: K.nocheInicio) }
    static var nocheFin: Int { d.integer(forKey: K.nocheFin) }
    static var esperaNoche: Int { max(3, d.integer(forKey: K.esperaNoche)) }
    static var maxSesionNoche: Int { max(1, d.integer(forKey: K.maxSesionNoche)) }
    static var esperaLimite: Int { max(3, d.integer(forKey: K.esperaLimite)) }
    static var avisarFin: Bool { d.bool(forKey: K.avisarFin) }
    static var pedirMotivo: Bool { d.bool(forKey: K.pedirMotivo) }
    static var vibrar: Bool { d.bool(forKey: K.vibrar) }
    static var irAInicio: Bool { d.bool(forKey: K.irAInicio) }

    /// Una alternativa por línea; si la lista queda vacía se usan las de fábrica.
    static var alternativas: [String] {
        let propias = lineas(d.string(forKey: K.alternativas) ?? "")
        return propias.isEmpty ? lineas(alternativasPorDefecto) : propias
    }

    private static func lineas(_ texto: String) -> [String] {
        texto.split(separator: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
    }

    static func limite(_ app: AppObjetivo) -> Int {
        let valor = d.integer(forKey: K.limite(app))
        return valor > 0 ? valor : limitePorDefecto
    }

    // Las listas de apps se guardan como texto "instagram,tiktok" para que la interfaz se actualice sola.
    static var appsActivas: [AppObjetivo] { parse(d.string(forKey: K.appsActivas) ?? "") }
    static var salidasConectadas: [AppObjetivo] { parse(d.string(forKey: K.salidasConectadas) ?? "") }

    static func parse(_ texto: String) -> [AppObjetivo] {
        let nombres = Set(texto.split(separator: ",").map(String.init))
        return AppObjetivo.allCases.filter { nombres.contains($0.rawValue) }
    }

    static func serializar(_ apps: Set<AppObjetivo>) -> String {
        AppObjetivo.allCases.filter { apps.contains($0) }.map(\.rawValue).joined(separator: ",")
    }

    static func agregar(_ app: AppObjetivo, a clave: String) {
        var conjunto = Set(parse(d.string(forKey: clave) ?? ""))
        guard conjunto.insert(app).inserted else { return }
        d.set(serializar(conjunto), forKey: clave)
    }

    /// ¿Estamos dentro del horario de modo noche?
    static func esHorarioNoche(_ fecha: Date = Date()) -> Bool {
        guard nocheActiva else { return false }
        let hora = Calendar.current.component(.hour, from: fecha)
        let inicio = nocheInicio
        let fin = nocheFin
        if inicio == fin { return false }
        if inicio < fin { return hora >= inicio && hora < fin }
        return hora >= inicio || hora < fin
    }

    static var versionApp: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.1"
    }

    /// Idioma del iPhone (no el de Freno): sirve para nombrar los botones de Atajos como se ven en pantalla.
    static var iphoneEnEspanol: Bool {
        (Locale.preferredLanguages.first ?? "en").lowercased().hasPrefix("es")
    }
}

// MARK: - Reglas de la pausa

/// Cuánto dura la pausa y qué pases se ofrecen, según el momento.
struct PlanPausa: Equatable {
    enum Modo: Equatable { case normal, noche, limite }

    let modo: Modo
    let espera: Int
    let opciones: [Int]

    /// La opción marcada de entrada: la segunda más corta.
    var sugerida: Int { opciones.count > 1 ? opciones[1] : opciones[0] }

    static func calcular(aperturas: Int, limite: Int, noche: Bool) -> PlanPausa {
        let modo: Modo = aperturas >= limite ? .limite : (noche ? .noche : .normal)
        // Cada apertura del día suma 2 s, hasta 20 s más.
        let extra = Ajustes.pausaProgresiva ? min(20, aperturas * 2) : 0
        let base = Ajustes.esperaNormal + extra

        let espera: Int
        let tope: Int
        switch modo {
        case .normal:
            espera = base
            tope = Ajustes.maxSesion
        case .noche:
            espera = max(base, Ajustes.esperaNoche)
            tope = min(Ajustes.maxSesion, Ajustes.maxSesionNoche)
        case .limite:
            espera = max(base, Ajustes.esperaLimite, noche ? Ajustes.esperaNoche : 0)
            tope = min(5, Ajustes.maxSesion, noche ? Ajustes.maxSesionNoche : 5)
        }
        let menu = modo == .normal ? [2, 5, 10, 15, 30, 45, 60] : [1, 2, 3, 5, 10, 15]
        var opciones = menu.filter { $0 <= tope }
        if opciones.isEmpty { opciones = [1] }
        // Cuatro botones caben bien en la pantalla: los dos más cortos y los dos más largos.
        if opciones.count > 4 { opciones = Array(opciones.prefix(2) + opciones.suffix(2)) }
        return PlanPausa(modo: modo, espera: espera, opciones: opciones)
    }
}

/// Ritmo de respiración: ciclos de unos 8 s que terminan justo con la cuenta regresiva.
struct Respiracion {
    let total: Double

    var ciclo: Double { total / max(1, (total / 8).rounded()) }

    func inhalando(_ t: Double) -> Bool {
        t.truncatingRemainder(dividingBy: ciclo) < ciclo / 2
    }

    /// 0 = vacío, 1 = lleno.
    func llenado(_ t: Double) -> Double {
        let fase = t.truncatingRemainder(dividingBy: ciclo) / ciclo
        return (1 - cos(fase * 2 * .pi)) / 2
    }
}

// MARK: - Formatos

func formatoMinutos(_ minutos: Int) -> String {
    if minutos < 60 { return "\(minutos) min" }
    let horas = minutos / 60
    let resto = minutos % 60
    return resto == 0 ? "\(horas) h" : "\(horas) h \(resto) min"
}

func formatoReloj(_ segundos: TimeInterval) -> String {
    let total = max(0, Int(segundos.rounded(.up)))
    let h = total / 3600
    let m = (total % 3600) / 60
    let s = total % 60
    if h > 0 { return String(format: "%d:%02d:%02d", h, m, s) }
    return String(format: "%02d:%02d", m, s)
}

/// 0 → «12 a. m.», 15 → «3 p. m.»
func formatoHora(_ hora: Int) -> String {
    let h = ((hora % 24) + 24) % 24
    let doce = h % 12 == 0 ? 12 : h % 12
    return "\(doce) \(h < 12 ? "a. m." : "p. m.")"
}

/// Fechas siempre en español, aunque el iPhone esté en inglés.
func formatoFecha(_ fecha: Date, _ patron: String) -> String {
    let f = DateFormatter()
    f.locale = Locale(identifier: "es_DO")
    f.dateFormat = patron
    return f.string(from: fecha)
}

func plural(_ n: Int, _ uno: String, _ varios: String) -> String {
    "\(n) \(n == 1 ? uno : varios)"
}
