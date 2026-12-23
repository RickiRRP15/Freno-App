import Foundation
import AppIntents
import SwiftUI

// MARK: - Apps que Freno puede frenar

enum AppObjetivo: String, AppEnum, CaseIterable, Identifiable, Codable {
    case instagram, tiktok, youtube, facebook, x, threads, snapchat, reddit, whatsapp, netflix, pinterest, telegram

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
        .telegram: "Telegram"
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
        }
    }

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
        }
        return URL(string: esquema)
    }

    var simbolo: String {
        switch self {
        case .instagram: return "camera.fill"
        case .tiktok: return "music.note"
        case .youtube: return "play.fill"
        case .facebook: return "f.square.fill"
        case .x: return "xmark"
        case .threads: return "at"
        case .snapchat: return "camera.circle.fill"
        case .reddit: return "bubble.left.and.bubble.right.fill"
        case .whatsapp: return "message.fill"
        case .netflix: return "film.fill"
        case .pinterest: return "pin.fill"
        case .telegram: return "paperplane.fill"
        }
    }

    var color: Color {
        switch self {
        case .instagram: return Color(red: 0.90, green: 0.20, blue: 0.45)
        case .tiktok: return Color(red: 0.16, green: 0.92, blue: 0.90)
        case .youtube: return Color(red: 1.00, green: 0.12, blue: 0.12)
        case .facebook: return Color(red: 0.10, green: 0.48, blue: 0.96)
        case .x: return Color(red: 0.86, green: 0.86, blue: 0.88)
        case .threads: return Color(red: 0.70, green: 0.70, blue: 0.76)
        case .snapchat: return Color(red: 1.00, green: 0.96, blue: 0.10)
        case .reddit: return Color(red: 1.00, green: 0.30, blue: 0.05)
        case .whatsapp: return Color(red: 0.16, green: 0.82, blue: 0.40)
        case .netflix: return Color(red: 0.90, green: 0.05, blue: 0.10)
        case .pinterest: return Color(red: 0.90, green: 0.02, blue: 0.16)
        case .telegram: return Color(red: 0.16, green: 0.64, blue: 0.90)
        }
    }

    /// Color del dibujo dentro del ícono (negro sobre fondos claros).
    var colorDibujo: Color {
        switch self {
        case .snapchat, .x, .threads, .tiktok: return .black
        default: return .white
        }
    }
}

// MARK: - Claves de ajustes

enum K {
    static let nombre = "nombre"
    static let esperaNormal = "esperaNormal"
    static let maxSesion = "maxSesion"
    static let nocheActiva = "nocheActiva"
    static let nocheInicio = "nocheInicio"
    static let nocheFin = "nocheFin"
    static let esperaNoche = "esperaNoche"
    static let maxSesionNoche = "maxSesionNoche"
    static let esperaLimite = "esperaLimite"
    static let avisarFin = "avisarFin"
    static let tutorialVisto = "tutorialVisto"
    static let appsActivas = "appsActivas"

    static func limite(_ app: AppObjetivo) -> String { "limite.\(app.rawValue)" }
}

// MARK: - Lectura de ajustes

enum Ajustes {
    static let limitePorDefecto = 10

    static func registrar() {
        var valores: [String: Any] = [
            K.nombre: "Ricky",
            K.esperaNormal: 10,
            K.maxSesion: 15,
            K.nocheActiva: true,
            K.nocheInicio: 22,
            K.nocheFin: 6,
            K.esperaNoche: 30,
            K.maxSesionNoche: 5,
            K.esperaLimite: 45,
            K.avisarFin: true,
            K.appsActivas: ""
        ]
        for app in AppObjetivo.allCases {
            valores[K.limite(app)] = limitePorDefecto
        }
        UserDefaults.standard.register(defaults: valores)
    }

    private static var d: UserDefaults { UserDefaults.standard }

    static var nombre: String { d.string(forKey: K.nombre) ?? "Ricky" }
    static var esperaNormal: Int { max(3, d.integer(forKey: K.esperaNormal)) }
    static var maxSesion: Int { max(1, d.integer(forKey: K.maxSesion)) }
    static var nocheActiva: Bool { d.bool(forKey: K.nocheActiva) }
    static var nocheInicio: Int { d.integer(forKey: K.nocheInicio) }
    static var nocheFin: Int { d.integer(forKey: K.nocheFin) }
    static var esperaNoche: Int { max(3, d.integer(forKey: K.esperaNoche)) }
    static var maxSesionNoche: Int { max(1, d.integer(forKey: K.maxSesionNoche)) }
    static var esperaLimite: Int { max(3, d.integer(forKey: K.esperaLimite)) }
    static var avisarFin: Bool { d.bool(forKey: K.avisarFin) }

    static func limite(_ app: AppObjetivo) -> Int {
        let valor = d.integer(forKey: K.limite(app))
        return valor > 0 ? valor : limitePorDefecto
    }

    // Apps activas: se guardan como texto "instagram,tiktok" para que la interfaz se actualice sola.
    static var appsActivas: [AppObjetivo] { parse(d.string(forKey: K.appsActivas) ?? "") }

    static func parse(_ texto: String) -> [AppObjetivo] {
        let nombres = Set(texto.split(separator: ",").map(String.init))
        return AppObjetivo.allCases.filter { nombres.contains($0.rawValue) }
    }

    static func serializar(_ apps: Set<AppObjetivo>) -> String {
        AppObjetivo.allCases.filter { apps.contains($0) }.map(\.rawValue).joined(separator: ",")
    }

    static func activar(_ app: AppObjetivo) {
        var conjunto = Set(appsActivas)
        guard !conjunto.contains(app) else { return }
        conjunto.insert(app)
        d.set(serializar(conjunto), forKey: K.appsActivas)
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
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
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

func formatoHora(_ hora: Int) -> String {
    String(format: "%02d:00", hora)
}
