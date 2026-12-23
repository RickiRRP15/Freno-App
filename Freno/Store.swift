import Foundation
import Observation

// MARK: - Estadísticas de un día

struct DiaStats: Codable, Equatable {
    var intentos: [String: Int] = [:]   // veces que Freno interceptó la app
    var aperturas: [String: Int] = [:]  // veces que decidiste abrirla
    var frenos: [String: Int] = [:]     // veces que dijiste "mejor no"
    var minutos: [String: Int] = [:]    // minutos de pase que te diste
    var segundos: [String: Int] = [:]   // uso real medido (si conectaste la salida de la app)
    var excesos: [String: Int] = [:]    // aperturas por encima del límite
    var motivos: [String: Int] = [:]    // para qué ibas a entrar
    var horas: [String: Int] = [:]      // intentos por hora del día ("0"..."23")
    var enfoques: Int = 0               // bloques de enfoque completados
    var minutosEnfoque: Int = 0
    var distracciones: [String: Int] = [:]  // qué te sacó del enfoque

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        func mapa(_ k: CodingKeys) throws -> [String: Int] {
            try c.decodeIfPresent([String: Int].self, forKey: k) ?? [:]
        }
        intentos = try mapa(.intentos)
        aperturas = try mapa(.aperturas)
        frenos = try mapa(.frenos)
        minutos = try mapa(.minutos)
        segundos = try mapa(.segundos)
        excesos = try mapa(.excesos)
        motivos = try mapa(.motivos)
        horas = try mapa(.horas)
        enfoques = try c.decodeIfPresent(Int.self, forKey: .enfoques) ?? 0
        minutosEnfoque = try c.decodeIfPresent(Int.self, forKey: .minutosEnfoque) ?? 0
        distracciones = try mapa(.distracciones)
    }

    var totalIntentos: Int { intentos.values.reduce(0, +) }
    var totalAperturas: Int { aperturas.values.reduce(0, +) }
    var totalFrenos: Int { frenos.values.reduce(0, +) }
    var totalExcesos: Int { excesos.values.reduce(0, +) }
    var totalDistracciones: Int { distracciones.values.reduce(0, +) }

    /// Minutos en una app: los reales si se midieron; si no, los del pase que te diste.
    func minutosUso(_ clave: String) -> Int {
        if let s = segundos[clave], s > 0 { return max(1, Int((Double(s) / 60).rounded())) }
        return minutos[clave] ?? 0
    }

    var totalMinutos: Int {
        Set(minutos.keys).union(segundos.keys).reduce(0) { $0 + minutosUso($1) }
    }

    /// De cada 100 veces que intentaste entrar, cuántas frenaste. Sin datos es nil.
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
        r.segundos.merge(otro.segundos, uniquingKeysWith: +)
        r.excesos.merge(otro.excesos, uniquingKeysWith: +)
        r.motivos.merge(otro.motivos, uniquingKeysWith: +)
        r.horas.merge(otro.horas, uniquingKeysWith: +)
        r.enfoques += otro.enfoques
        r.minutosEnfoque += otro.minutosEnfoque
        r.distracciones.merge(otro.distracciones, uniquingKeysWith: +)
        return r
    }
}

struct PuntoDia: Identifiable {
    enum Estado { case sinDatos, cumplido, pasado }

    let fecha: Date
    let stats: DiaStats
    let estado: Estado
    var id: Date { fecha }
}

struct DatosGuardados: Codable {
    var dias: [String: DiaStats] = [:]
    var pases: [String: Double] = [:]
    var entradas: [String: Double]? = nil
    var bloque: BloqueEnfoque? = nil
    var primerDia: String? = nil
    var mejorRacha: Int? = nil
}

// MARK: - Almacén principal (todo se guarda en el teléfono)

@MainActor
@Observable
final class Store {
    static let shared = Store()

    private(set) var dias: [String: DiaStats] = [:]
    private(set) var pases: [String: Date] = [:]
    private(set) var entradas: [String: Date] = [:]
    /// Bloque de enfoque o descanso en curso; si ya terminó, espera a que decidas seguir.
    private(set) var bloque: BloqueEnfoque? = nil
    private(set) var primerDia: String = ""
    private(set) var mejorRacha: Int = 0
    /// Cambia a medianoche para que las pantallas abiertas pasen al día nuevo.
    private(set) var diaActual: String = ""

    private let claveDatos = "freno.datos.v1"

    private init() {
        Ajustes.registrar()
        cargar()
        diaActual = Store.clave(Date())
        if primerDia.isEmpty {
            primerDia = diaActual
            guardar()
        }
    }

    static func clave(_ fecha: Date) -> String { claveDia(fecha) }

    // MARK: Consultas

    var hoy: DiaStats {
        _ = diaActual
        return dias[Store.clave(Date())] ?? DiaStats()
    }

    func stats(_ fecha: Date) -> DiaStats { dias[Store.clave(fecha)] ?? DiaStats() }

    func aperturasHoy(_ app: AppObjetivo) -> Int { hoy.aperturas[app.rawValue] ?? 0 }

    func plan(_ app: AppObjetivo) -> PlanPausa {
        PlanPausa.calcular(
            aperturas: aperturasHoy(app),
            limite: Ajustes.limite(app),
            noche: Ajustes.esHorarioNoche(),
            frenoExtra: Ajustes.habitosPrimero && !Habitos.shared.pendientesHoy.isEmpty
        )
    }

    func paseActivo(_ app: AppObjetivo) -> Date? {
        guard let pase = pases[app.rawValue], pase > Date() else { return nil }
        return pase
    }

    var enfoqueActivo: Bool {
        guard let bloque else { return false }
        return bloque.esEnfoque && bloque.corriendo(Date())
    }

    /// La automatización deja pasar la app sin pausa solo si hay un pase vigente y no estás en enfoque.
    func debePasarSinPausa(_ app: AppObjetivo) -> Bool {
        !enfoqueActivo && paseActivo(app) != nil
    }

    func ultimosDias(_ cantidad: Int) -> [PuntoDia] {
        _ = diaActual
        let cal = Calendar.current
        let hoy = cal.startOfDay(for: Date())
        return (0..<cantidad).reversed().compactMap { atras in
            guard let fecha = cal.date(byAdding: .day, value: -atras, to: hoy) else { return nil }
            return PuntoDia(fecha: fecha, stats: stats(fecha), estado: estado(fecha))
        }
    }

    private var inicioUso: Date {
        let cal = Calendar.current
        let p = primerDia.split(separator: "-").compactMap { Int($0) }
        guard p.count == 3 else { return cal.startOfDay(for: Date()) }
        let fecha = Calendar(identifier: .gregorian).date(from: DateComponents(year: p[0], month: p[1], day: p[2]))
        return cal.startOfDay(for: fecha ?? Date())
    }

    private func estado(_ dia: Date) -> PuntoDia.Estado {
        if dia < inicioUso || Ajustes.appsActivas.isEmpty { return .sinDatos }
        // Se usa lo que se anotó ese día, no el límite de hoy: cambiar un límite no reescribe el pasado.
        return stats(dia).totalExcesos > 0 ? .pasado : .cumplido
    }

    /// Días seguidos (contando hoy) en los que no pasaste el límite de ninguna app.
    var racha: Int {
        _ = diaActual
        let cal = Calendar.current
        var dia = cal.startOfDay(for: Date())
        var cuenta = 0
        while cuenta < 400, estado(dia) == .cumplido {
            cuenta += 1
            guard let anterior = cal.date(byAdding: .day, value: -1, to: dia) else { break }
            dia = anterior
        }
        return cuenta
    }

    /// Tiempo que probablemente no gastaste: frenos × lo que sueles durar cada vez que entras. Es una estimación.
    func minutosRecuperados(_ s: DiaStats) -> Int {
        let historia = ultimosDias(30).reduce(DiaStats()) { $0.sumando($1.stats) }
        let promedio = historia.totalAperturas > 0
            ? Double(historia.totalMinutos) / Double(historia.totalAperturas)
            : 5
        return Int((Double(s.totalFrenos) * max(1, promedio)).rounded())
    }

    // MARK: Acciones de la pausa

    func registrarIntento(_ app: AppObjetivo) {
        let hora = String(Calendar.current.component(.hour, from: Date()))
        modificarHoy {
            $0.intentos[app.rawValue, default: 0] += 1
            $0.horas[hora, default: 0] += 1
        }
    }

    func abrir(_ app: AppObjetivo, minutos: Int, exceso: Bool, motivo: String?) {
        let ahora = Date()
        let duracion = max(1, minutos)
        let fin = ahora.addingTimeInterval(TimeInterval(duracion * 60))
        pases[app.rawValue] = fin
        entradas[app.rawValue] = ahora
        modificarHoy { dia in
            dia.aperturas[app.rawValue, default: 0] += 1
            dia.minutos[app.rawValue, default: 0] += duracion
            if exceso { dia.excesos[app.rawValue, default: 0] += 1 }
            if let motivo { dia.motivos[motivo, default: 0] += 1 }
        }
        Notificaciones.programarFin(app: app, fecha: fin)
        Isla.mostrarPase(app: app, inicio: ahora, fin: fin)
    }

    func frenar(_ app: AppObjetivo) {
        modificarHoy { $0.frenos[app.rawValue, default: 0] += 1 }
        mejorRacha = max(mejorRacha, racha)
    }

    // MARK: Entradas y salidas (uso real)

    /// La app se abrió con un pase vigente.
    func entrar(_ app: AppObjetivo) {
        guard let fin = paseActivo(app) else { return }
        if entradas[app.rawValue] == nil {
            entradas[app.rawValue] = Date()
            guardar()
        }
        Notificaciones.programarFin(app: app, fecha: fin)
    }

    /// La app se cerró (automatización «Se cierra»). Mide el uso real y apaga los avisos.
    func salir(_ app: AppObjetivo) {
        Ajustes.agregar(app, a: K.salidasConectadas)
        Notificaciones.cancelarFin(app: app)
        guard let entrada = entradas.removeValue(forKey: app.rawValue) else { return }
        // Más de 6 horas seguidas es un cierre que nunca llegó, no uso de verdad.
        let segundos = Int(Date().timeIntervalSince(entrada))
        if segundos > 0 && segundos < 6 * 3600 {
            modificarHoy { $0.segundos[app.rawValue, default: 0] += segundos }
        } else {
            guardar()
        }
    }

    /// Devuelve el pase antes de tiempo.
    func terminarPase(_ app: AppObjetivo) {
        pases.removeValue(forKey: app.rawValue)
        guardar()
        Notificaciones.cancelarFin(app: app)
        Isla.quitarPase(app: app)
    }

    // MARK: Enfoque

    func empezarSesion(_ tecnica: TecnicaEnfoque) {
        let ahora = Date()
        cerrarBloque(ahora)
        UserDefaults.standard.set(tecnica.rawValue, forKey: K.tecnica)
        poner(.primero(tecnica, Ajustes.plan(tecnica), ahora))
    }

    /// Del enfoque al descanso, o del descanso al bloque siguiente.
    func siguienteBloque() {
        guard let actual = bloque else { return }
        let ahora = Date()
        cerrarBloque(ahora)
        poner(actual.siguiente(ahora))
    }

    func terminarSesion() {
        guard bloque != nil else { return }
        cerrarBloque(Date())
        bloque = nil
        guardar()
        Notificaciones.cancelarBloque()
        Isla.quitarSesion()
    }

    func anotarDistraccion(_ motivo: String) {
        modificarHoy { $0.distracciones[motivo, default: 0] += 1 }
    }

    private func poner(_ nuevo: BloqueEnfoque) {
        if nuevo.esEnfoque {
            for app in AppObjetivo.allCases where pases[app.rawValue] != nil {
                Notificaciones.cancelarFin(app: app)
            }
            pases.removeAll()
        }
        bloque = nuevo
        guardar()
        Notificaciones.programarBloque(nuevo)
        Isla.mostrarBloque(nuevo)
    }

    /// Suma el bloque actual a las estadísticas. Si se cortó antes, cuentan los minutos pero no el bloque.
    @discardableResult
    private func cerrarBloque(_ ahora: Date) -> Bool {
        guard let actual = bloque, actual.esEnfoque, !actual.anotado else { return false }
        let completo = actual.fin <= ahora
        let minutos = Int((min(actual.fin, ahora).timeIntervalSince(actual.inicio) / 60).rounded(.down))
        bloque?.anotado = true
        guard completo || minutos > 0 else { return true }
        modificar(Store.clave(min(actual.fin, ahora))) {
            if completo { $0.enfoques += 1 }
            $0.minutosEnfoque += minutos
        }
        return true
    }

    // MARK: Mantenimiento

    /// Limpia pases vencidos, cierra enfoques terminados y cambia de día (se llama al volver a la app).
    func refrescar() {
        let ahora = Date()
        diaActual = Store.clave(ahora)
        let vigentes = pases.filter { $0.value > ahora }
        var cambio = vigentes.count != pases.count
        if cambio { pases = vigentes }
        if let actual = bloque, !actual.corriendo(ahora) {
            if cerrarBloque(ahora) { cambio = true }
            // Un bloque que nadie siguió en dos horas ya no espera a nadie.
            if ahora.timeIntervalSince(actual.fin) > 2 * 3600 {
                bloque = nil
                cambio = true
                Isla.quitarSesion()
            }
        }
        let actual = racha
        if actual > mejorRacha {
            mejorRacha = actual
            cambio = true
        }
        if cambio { guardar() } else { publicar() }
        Isla.quitarPasesVencidos()
    }

    func borrarTodo() {
        for app in AppObjetivo.allCases { Notificaciones.cancelarFin(app: app) }
        Notificaciones.cancelarBloque()
        Isla.quitarTodo()
        dias = [:]
        pases = [:]
        entradas = [:]
        bloque = nil
        mejorRacha = 0
        primerDia = Store.clave(Date())
        guardar()
    }

    // MARK: Persistencia

    private func modificarHoy(_ cambio: (inout DiaStats) -> Void) {
        modificar(Store.clave(Date()), cambio)
    }

    private func modificar(_ clave: String, _ cambio: (inout DiaStats) -> Void) {
        var dia = dias[clave] ?? DiaStats()
        cambio(&dia)
        dias[clave] = dia
        guardar()
    }

    private func cargar() {
        guard let data = UserDefaults.standard.data(forKey: claveDatos),
              let guardado = try? JSONDecoder().decode(DatosGuardados.self, from: data) else { return }
        aplicar(guardado)
    }

    func aplicar(_ g: DatosGuardados) {
        dias = g.dias
        pases = g.pases.mapValues { Date(timeIntervalSince1970: $0) }
        entradas = (g.entradas ?? [:]).mapValues { Date(timeIntervalSince1970: $0) }
        bloque = g.bloque
        primerDia = g.primerDia ?? ""
        mejorRacha = g.mejorRacha ?? 0
    }

    #if DEBUG
    /// Deja en disco los datos de prueba, sin pases que hayan quedado de otra prueba.
    func guardarParaPruebas() { guardar() }
    #endif

    private func guardar() {
        // Conserva solo los últimos 400 días.
        if dias.count > 400 {
            let claves = dias.keys.sorted()
            for clave in claves.prefix(dias.count - 400) { dias.removeValue(forKey: clave) }
        }
        let guardado = DatosGuardados(
            dias: dias,
            pases: pases.mapValues { $0.timeIntervalSince1970 },
            entradas: entradas.mapValues { $0.timeIntervalSince1970 },
            bloque: bloque,
            primerDia: primerDia,
            mejorRacha: mejorRacha
        )
        if let data = try? JSONEncoder().encode(guardado) {
            UserDefaults.standard.set(data, forKey: claveDatos)
        }
        publicar()
    }

    // MARK: Widgets

    /// Deja los datos al día para los widgets y los refresca si algo cambió.
    func publicar() {
        if resumen().guardar() { Widgets.refrescar() }
    }

    func resumen() -> ResumenFreno {
        let hoy = self.hoy
        return ResumenFreno(
            dia: Store.clave(Date()),
            frenos: hoy.totalFrenos,
            aperturas: hoy.totalAperturas,
            minutos: hoy.totalMinutos,
            recuperados: minutosRecuperados(hoy),
            bloques: hoy.enfoques,
            minutosEnfoque: hoy.minutosEnfoque,
            racha: racha,
            mejorRacha: mejorRacha,
            semana: ultimosDias(7).map {
                ResumenFreno.Dia(
                    letra: formatoFecha($0.fecha, "EEEEE").uppercased(),
                    frenos: $0.stats.totalFrenos, aperturas: $0.stats.totalAperturas
                )
            },
            apps: Ajustes.appsActivas.map { app in
                ResumenFreno.App(
                    id: app.rawValue, nombre: app.nombre, simbolo: app.simbolo,
                    rgb: [app.rgb.0, app.rgb.1, app.rgb.2], dibujoNegro: app.dibujoNegro,
                    aperturas: aperturasHoy(app), limite: Ajustes.limite(app)
                )
            },
            bloque: bloque,
            tecnica: Ajustes.tecnica,
            planPersonal: Ajustes.plan(.personal),
            habitos: Habitos.shared.resumen()
        )
    }
}

// MARK: - Navegación

struct SolicitudPausa: Identifiable, Equatable {
    let id = UUID()
    let app: AppObjetivo
    var esPrueba: Bool = false
}

enum Pestana: Hashable { case hoy, habitos, enfoque, progreso, ajustes }

@MainActor
@Observable
final class Router {
    static let shared = Router()

    var pausa: SolicitudPausa? = nil
    var pestana: Pestana = .hoy
    var mostrarTutorial = false
    var mostrarRespiracion = false
    /// Lista de apps frenadas, dentro de Ajustes.
    var mostrarApps = false
    /// Paso del recorrido por la interfaz; nil si no está activo.
    var pasoRecorrido: Int? = nil
    /// Posición en pantalla de las partes que señala el recorrido.
    var marcos: [ParteGuia: CGRect] = [:]

    private init() {}

    func prepararPausa(_ app: AppObjetivo) {
        pausa = SolicitudPausa(app: app)
    }

    func confirmarPausa(_ app: AppObjetivo) {
        Ajustes.agregar(app, a: K.appsActivas)
        Store.shared.registrarIntento(app)
    }

    func descartarPausa() {
        pausa = nil
    }

    func irAApps() {
        pestana = .ajustes
        mostrarApps = true
    }

    func probarPausa(_ app: AppObjetivo) {
        pausa = SolicitudPausa(app: app, esPrueba: true)
    }
}

enum ParteGuia: Hashable { case resumen, habitos, enfoque, appsHoy, progreso, apps, ajustes }
