import Foundation
import Observation

// MARK: - Estadísticas de un día

struct DiaStats: Codable, Equatable {
    var intentos: [String: Int] = [:]   // veces que Freno interceptó la app
    var aperturas: [String: Int] = [:]  // veces que decidiste abrirla
    var frenos: [String: Int] = [:]     // veces que dijiste "mejor no"
    var minutos: [String: Int] = [:]    // minutos de pase que te diste
    var excesos: [String: Int] = [:]    // aperturas por encima del límite
    var motivos: [String: Int] = [:]    // para qué ibas a entrar

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        intentos = try c.decodeIfPresent([String: Int].self, forKey: .intentos) ?? [:]
        aperturas = try c.decodeIfPresent([String: Int].self, forKey: .aperturas) ?? [:]
        frenos = try c.decodeIfPresent([String: Int].self, forKey: .frenos) ?? [:]
        minutos = try c.decodeIfPresent([String: Int].self, forKey: .minutos) ?? [:]
        excesos = try c.decodeIfPresent([String: Int].self, forKey: .excesos) ?? [:]
        motivos = try c.decodeIfPresent([String: Int].self, forKey: .motivos) ?? [:]
    }

    var totalIntentos: Int { intentos.values.reduce(0, +) }
    var totalAperturas: Int { aperturas.values.reduce(0, +) }
    var totalFrenos: Int { frenos.values.reduce(0, +) }
    var totalMinutos: Int { minutos.values.reduce(0, +) }
    var totalExcesos: Int { excesos.values.reduce(0, +) }

    var tasaFreno: Double? {
        let total = totalAperturas + totalFrenos
        guard total > 0 else { return nil }
        return Double(totalFrenos) / Double(total)
    }

    var tasaTexto: String {
        guard let tasa = tasaFreno else { return "—" }
        return "\(Int((tasa * 100).rounded()))%"
    }

    func sumando(_ otro: DiaStats) -> DiaStats {
        var r = self
        r.intentos.merge(otro.intentos, uniquingKeysWith: +)
        r.aperturas.merge(otro.aperturas, uniquingKeysWith: +)
        r.frenos.merge(otro.frenos, uniquingKeysWith: +)
        r.minutos.merge(otro.minutos, uniquingKeysWith: +)
        r.excesos.merge(otro.excesos, uniquingKeysWith: +)
        r.motivos.merge(otro.motivos, uniquingKeysWith: +)
        return r
    }
}

struct PuntoDia: Identifiable {
    let fecha: Date
    let stats: DiaStats
    var id: Date { fecha }
}

private struct DatosGuardados: Codable {
    var dias: [String: DiaStats]
    var pases: [String: Double]
    var enfoqueInicio: Double?
    var enfoqueFin: Double?
    var primerDia: String?
}

// MARK: - Almacén principal (todo se guarda en el teléfono)

@MainActor
@Observable
final class Store {
    static let shared = Store()

    private(set) var dias: [String: DiaStats] = [:]
    private(set) var pases: [String: Date] = [:]
    private(set) var enfoqueInicio: Date? = nil
    private(set) var enfoqueFin: Date? = nil
    private(set) var primerDia: String = ""

    private let claveDatos = "freno.datos.v1"

    private static let formatoDia: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone.current
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    private init() {
        Ajustes.registrar()
        cargar()
        if primerDia.isEmpty {
            primerDia = Store.clave(Date())
            guardar()
        }
    }

    static func clave(_ fecha: Date) -> String {
        formatoDia.string(from: fecha)
    }

    // MARK: Consultas

    var hoy: DiaStats { dias[Store.clave(Date())] ?? DiaStats() }

    func stats(_ fecha: Date) -> DiaStats { dias[Store.clave(fecha)] ?? DiaStats() }

    func aperturasHoy(_ app: AppObjetivo) -> Int { hoy.aperturas[app.rawValue] ?? 0 }

    func superoLimite(_ app: AppObjetivo) -> Bool { aperturasHoy(app) >= Ajustes.limite(app) }

    func paseActivo(_ app: AppObjetivo) -> Date? {
        guard let pase = pases[app.rawValue], pase > Date() else { return nil }
        return pase
    }

    var enfoqueActivo: Bool {
        guard let fin = enfoqueFin else { return false }
        return fin > Date()
    }

    /// La automatización deja pasar la app sin pausa solo si hay un pase vigente y no estás en enfoque.
    func debePasarSinPausa(_ app: AppObjetivo) -> Bool {
        !enfoqueActivo && paseActivo(app) != nil
    }

    func ultimosDias(_ cantidad: Int) -> [PuntoDia] {
        let cal = Calendar.current
        let hoy = cal.startOfDay(for: Date())
        return (0..<cantidad).reversed().compactMap { atras in
            guard let fecha = cal.date(byAdding: .day, value: -atras, to: hoy) else { return nil }
            return PuntoDia(fecha: fecha, stats: stats(fecha))
        }
    }

    /// Días seguidos (contando hoy) en los que no pasaste el límite de ninguna app activa.
    var racha: Int {
        let activas = Ajustes.appsActivas
        guard !activas.isEmpty else { return 0 }
        let cal = Calendar.current
        var dia = cal.startOfDay(for: Date())
        let inicio = Store.formatoDia.date(from: primerDia).map { cal.startOfDay(for: $0) } ?? dia
        var cuenta = 0
        while dia >= inicio && cuenta < 366 {
            let s = stats(dia)
            let cumplio = activas.allSatisfy { (s.aperturas[$0.rawValue] ?? 0) <= Ajustes.limite($0) }
            guard cumplio else { break }
            cuenta += 1
            guard let anterior = cal.date(byAdding: .day, value: -1, to: dia) else { break }
            dia = anterior
        }
        return cuenta
    }

    // MARK: Acciones

    func registrarIntento(_ app: AppObjetivo) {
        modificarHoy { $0.intentos[app.rawValue, default: 0] += 1 }
    }

    func abrir(_ app: AppObjetivo, minutos: Int, exceso: Bool, motivo: String?) {
        let fin = Date().addingTimeInterval(TimeInterval(max(1, minutos) * 60))
        pases[app.rawValue] = fin
        modificarHoy { dia in
            dia.aperturas[app.rawValue, default: 0] += 1
            dia.minutos[app.rawValue, default: 0] += minutos
            if exceso { dia.excesos[app.rawValue, default: 0] += 1 }
            if let motivo { dia.motivos[motivo, default: 0] += 1 }
        }
        Notificaciones.programarFin(app: app, fecha: fin)
    }

    func frenar(_ app: AppObjetivo) {
        modificarHoy { $0.frenos[app.rawValue, default: 0] += 1 }
    }

    func iniciarEnfoque(minutos: Int) {
        let ahora = Date()
        let fin = ahora.addingTimeInterval(TimeInterval(max(1, minutos) * 60))
        enfoqueInicio = ahora
        enfoqueFin = fin
        pases.removeAll()
        guardar()
        Notificaciones.programarFinEnfoque(fecha: fin, minutos: minutos)
    }

    func terminarEnfoque() {
        enfoqueInicio = nil
        enfoqueFin = nil
        guardar()
        Notificaciones.cancelarEnfoque()
    }

    /// Limpia pases vencidos y enfoques terminados (se llama al volver a la app).
    func refrescar() {
        let ahora = Date()
        let vigentes = pases.filter { $0.value > ahora }
        var cambio = vigentes.count != pases.count
        pases = vigentes
        if let fin = enfoqueFin, fin <= ahora {
            enfoqueFin = nil
            enfoqueInicio = nil
            cambio = true
        }
        if cambio { guardar() }
    }

    func borrarTodo() {
        dias = [:]
        pases = [:]
        enfoqueInicio = nil
        enfoqueFin = nil
        primerDia = Store.clave(Date())
        guardar()
    }

    // MARK: Persistencia

    private func modificarHoy(_ cambio: (inout DiaStats) -> Void) {
        let clave = Store.clave(Date())
        var dia = dias[clave] ?? DiaStats()
        cambio(&dia)
        dias[clave] = dia
        guardar()
    }

    private func cargar() {
        guard let data = UserDefaults.standard.data(forKey: claveDatos),
              let guardado = try? JSONDecoder().decode(DatosGuardados.self, from: data) else { return }
        dias = guardado.dias
        pases = guardado.pases.mapValues { Date(timeIntervalSince1970: $0) }
        enfoqueInicio = guardado.enfoqueInicio.map { Date(timeIntervalSince1970: $0) }
        enfoqueFin = guardado.enfoqueFin.map { Date(timeIntervalSince1970: $0) }
        primerDia = guardado.primerDia ?? ""
    }

    private func guardar() {
        // Conserva solo los últimos 400 días.
        if dias.count > 400 {
            let claves = dias.keys.sorted()
            for clave in claves.prefix(dias.count - 400) { dias.removeValue(forKey: clave) }
        }
        let guardado = DatosGuardados(
            dias: dias,
            pases: pases.mapValues { $0.timeIntervalSince1970 },
            enfoqueInicio: enfoqueInicio?.timeIntervalSince1970,
            enfoqueFin: enfoqueFin?.timeIntervalSince1970,
            primerDia: primerDia
        )
        if let data = try? JSONEncoder().encode(guardado) {
            UserDefaults.standard.set(data, forKey: claveDatos)
        }
    }
}

// MARK: - Navegación hacia la pantalla de pausa

struct SolicitudPausa: Identifiable, Equatable {
    let id = UUID()
    let app: AppObjetivo
    var esPrueba: Bool = false
}

@MainActor
@Observable
final class Router {
    static let shared = Router()

    var pausa: SolicitudPausa? = nil

    private init() {}

    func mostrarPausa(_ app: AppObjetivo, prueba: Bool = false) {
        if !prueba {
            Ajustes.activar(app)
            Store.shared.registrarIntento(app)
        }
        pausa = SolicitudPausa(app: app, esPrueba: prueba)
    }
}
