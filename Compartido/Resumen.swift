import Foundation

/// Copia pequeña de los datos que la app deja lista para los widgets.
struct ResumenFreno: Codable, Hashable {
    struct Dia: Codable, Hashable {
        var letra: String
        var frenos: Int
        var aperturas: Int
    }

    struct App: Codable, Hashable, Identifiable {
        var id: String
        var nombre: String
        var simbolo: String
        var rgb: [Double]
        var dibujoNegro: Bool
        var aperturas: Int
        var limite: Int

        var parte: Double { min(1, Double(aperturas) / Double(max(1, limite))) }
        var pasada: Bool { aperturas >= limite }
    }

    struct Habito: Codable, Hashable, Identifiable {
        var id: String
        var nombre: String
        var icono: String
        var rgb: [Double]
        var dias: [Int]
        var meta: Int
        var unidad: String
        var cantidad: Int
        var racha: Int
        var ultimos: [HistorialHabitos.Estado]

        var hecho: Bool { cantidad >= max(1, meta) }
        var parte: Double { min(1, Double(cantidad) / Double(max(1, meta))) }
        func toca(_ fecha: Date) -> Bool { dias.contains(Calendar(identifier: .gregorian).component(.weekday, from: fecha)) }
    }

    var dia = ""
    var frenos = 0
    var aperturas = 0
    var minutos = 0
    var recuperados = 0
    var bloques = 0
    var minutosEnfoque = 0
    var racha = 0
    var mejorRacha = 0
    var semana: [Dia] = []
    var apps: [App] = []
    var bloque: BloqueEnfoque? = nil
    var tecnica: TecnicaEnfoque = .pomodoro
    var planPersonal = PlanEnfoque(enfoque: 45, descanso: 10, largo: 20)
    var habitos: [Habito] = []

    func habitosDe(_ fecha: Date) -> [Habito] { habitos.filter { $0.toca(fecha) } }

    func plan(_ t: TecnicaEnfoque) -> PlanEnfoque {
        t.plan(personalEnfoque: planPersonal.enfoque, personalDescanso: planPersonal.descanso)
    }

    /// Lo mismo visto en otra fecha: si ya es otro día, los contadores de hoy arrancan en cero.
    func visto(_ fecha: Date) -> ResumenFreno {
        guard !dia.isEmpty, claveDia(fecha) != dia else { return self }
        var r = self
        r.dia = claveDia(fecha)
        r.frenos = 0
        r.aperturas = 0
        r.minutos = 0
        r.recuperados = 0
        r.bloques = 0
        r.minutosEnfoque = 0
        r.habitos = habitos.map { h in
            var h = h
            // Si ayer tocaba y no se hizo, la racha ya se rompió.
            if h.ultimos.last == .falta { h.racha = 0 }
            h.cantidad = 0
            h.ultimos = Array(h.ultimos.dropFirst()) + [h.toca(fecha) ? .falta : .noToca]
            return h
        }
        r.apps = apps.map { var a = $0; a.aperturas = 0; return a }
        if !semana.isEmpty {
            r.semana = Array(semana.dropFirst()) + [Dia(letra: formatoFecha(fecha, "EEEEE").uppercased(), frenos: 0, aperturas: 0)]
        }
        return r
    }

    // MARK: Guardar y leer

    private static let clave = "freno.resumen"

    /// Al firmar la app, AltStore y Sideloadly pueden cambiarle el nombre al grupo.
    /// AltStore deja el nombre final en Info.plist; el permiso de instalación lo trae siempre.
    private static let grupo: String = {
        let original = "group.com.rickyricardo.freno"
        let deAltStore = Bundle.main.object(forInfoDictionaryKey: "ALTAppGroups") as? [String] ?? []
        let candidatos = (deAltStore + gruposDelPermiso()).filter { $0.lowercased().contains("freno") } + [original]
        return candidatos.first {
            FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: $0) != nil
        } ?? original
    }()

    /// Lee los grupos de `embedded.mobileprovision`, que es una lista de propiedades dentro de una firma.
    private static func gruposDelPermiso() -> [String] {
        guard let url = Bundle.main.url(forResource: "embedded", withExtension: "mobileprovision"),
              let datos = try? Data(contentsOf: url) else { return [] }
        return grupos(enPermiso: datos)
    }

    static func grupos(enPermiso datos: Data) -> [String] {
        guard let inicio = datos.range(of: Data("<?xml".utf8)),
              let fin = datos.range(of: Data("</plist>".utf8), in: inicio.lowerBound..<datos.endIndex),
              let lista = try? PropertyListSerialization.propertyList(
                from: datos.subdata(in: inicio.lowerBound..<fin.upperBound), format: nil) as? [String: Any],
              let permisos = lista["Entitlements"] as? [String: Any]
        else { return [] }
        return permisos["com.apple.security.application-groups"] as? [String] ?? []
    }

    private static var cajon: UserDefaults? {
        guard FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: grupo) != nil else { return nil }
        return UserDefaults(suiteName: grupo)
    }

    /// `true` si la app y los widgets comparten datos de verdad.
    static var conectado: Bool { cajon != nil }

    static func leer() -> ResumenFreno? {
        guard let data = cajon?.data(forKey: clave) else { return nil }
        return try? JSONDecoder().decode(ResumenFreno.self, from: data)
    }

    /// Devuelve `true` si algo cambió.
    @discardableResult
    func guardar() -> Bool {
        guard let cajon = Self.cajon, self != Self.leer(), let data = try? JSONEncoder().encode(self) else { return false }
        cajon.set(data, forKey: Self.clave)
        return true
    }

    /// Datos de muestra para la galería de widgets.
    static let ejemplo = ResumenFreno(
        dia: "", frenos: 9, aperturas: 5, minutos: 43, recuperados: 63, bloques: 2, minutosEnfoque: 50,
        racha: 6, mejorRacha: 13,
        semana: zip(["J", "V", "S", "D", "L", "M", "M"], [(10, 8), (12, 5), (10, 9), (12, 6), (11, 11), (13, 8), (9, 5)])
            .map { Dia(letra: $0, frenos: $1.0, aperturas: $1.1) },
        apps: [
            App(id: "instagram", nombre: "Instagram", simbolo: "camera.fill", rgb: [0.93, 0.25, 0.50], dibujoNegro: false, aperturas: 7, limite: 10),
            App(id: "tiktok", nombre: "TikTok", simbolo: "music.note", rgb: [0.16, 0.92, 0.90], dibujoNegro: true, aperturas: 3, limite: 6),
            App(id: "youtube", nombre: "YouTube", simbolo: "play.fill", rgb: [1.00, 0.22, 0.20], dibujoNegro: false, aperturas: 2, limite: 8)
        ],
        habitos: [
            Habito(id: "leer", nombre: "Leer", icono: "book.fill", rgb: coloresHabito[0], dias: [1, 2, 3, 4, 5, 6, 7], meta: 10, unidad: "páginas",
                   cantidad: 10, racha: 6, ultimos: [.hecho, .hecho, .falta, .hecho, .hecho, .hecho, .falta, .falta, .hecho, .hecho, .hecho, .hecho, .hecho, .hecho]),
            Habito(id: "ejercicio", nombre: "Gimnasio o ejercicio", icono: "dumbbell.fill", rgb: coloresHabito[1], dias: [1, 2, 3, 4, 5, 6, 7], meta: 1, unidad: "",
                   cantidad: 0, racha: 4, ultimos: [.hecho, .noToca, .noToca, .hecho, .falta, .hecho, .hecho, .hecho, .noToca, .noToca, .hecho, .hecho, .hecho, .falta]),
            Habito(id: "creatina", nombre: "Tomar creatina", icono: "waterbottle.fill", rgb: coloresHabito[2], dias: [1, 2, 3, 4, 5, 6, 7], meta: 1, unidad: "",
                   cantidad: 1, racha: 14, ultimos: Array(repeating: .hecho, count: 14))
        ]
    )
}

func claveDia(_ fecha: Date) -> String {
    let c = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: fecha)
    return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
}
