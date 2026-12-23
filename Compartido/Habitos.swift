import Foundation

// MARK: - Un hábito

struct Habito: Codable, Hashable, Identifiable {
    /// Qué días toca y cuánto, a partir de una fecha. Así, cambiar el plan hoy no rompe la racha de ayer.
    struct Plan: Codable, Hashable {
        var desde: String
        /// 1 = domingo … 7 = sábado, como los cuenta el iPhone.
        var dias: [Int]
        var meta: Int
    }

    var id: String
    var nombre: String
    var icono: String
    /// Posición en `coloresHabito`.
    var color: Int
    /// «páginas», «vasos»… Vacío si solo es hecho o no hecho.
    var unidad: String = ""
    var planes: [Plan]
    /// Minutos desde medianoche; nil si no avisa.
    var recordatorio: Int? = nil
    var creado: String

    var plan: Plan { planes.last ?? Plan(desde: creado, dias: Self.todos, meta: 1) }

    func plan(el dia: String) -> Plan { planes.last { $0.desde <= dia } ?? planes.first ?? plan }

    var rgb: [Double] { coloresHabito[((color % coloresHabito.count) + coloresHabito.count) % coloresHabito.count] }

    /// «Leer 10 páginas», para proponerlo en vez de abrir Instagram.
    var propuesta: String { unidad.isEmpty ? nombre : "\(nombre) \(plan.meta) \(unidad)" }

    var textoDias: String { Self.texto(dias: plan.dias) }

    static let todos = [1, 2, 3, 4, 5, 6, 7]
    static let laborables = [2, 3, 4, 5, 6]
    /// Lunes primero, como se lee aquí la semana.
    static let ordenSemana = [2, 3, 4, 5, 6, 7, 1]

    static func letra(_ dia: Int) -> String { ["D", "L", "M", "M", "J", "V", "S"][(dia - 1) % 7] }

    static func texto(dias: [Int]) -> String {
        let s = Set(dias)
        if s.count == 7 { return "Todos los días" }
        if s == Set(laborables) { return "De lunes a viernes" }
        if s == [1, 7] { return "Fines de semana" }
        let nombres = ["dom", "lun", "mar", "mié", "jue", "vie", "sáb"]
        return ordenSemana.filter { s.contains($0) }.map { nombres[$0 - 1] }.joined(separator: ", ").capitalizado
    }
}

let coloresHabito: [[Double]] = [
    [1.00, 0.80, 0.36], // ámbar
    [1.00, 0.45, 0.25], // naranja
    [0.36, 0.72, 1.00], // azul
    [0.30, 0.90, 0.66], // verde
    [1.00, 0.36, 0.56], // rosa
    [0.66, 0.60, 1.00], // violeta
    [0.24, 0.86, 0.90], // turquesa
    [0.90, 0.92, 0.96]  // blanco
]

extension String {
    var capitalizado: String { prefix(1).uppercased() + dropFirst() }
}

// MARK: - Historial

/// Hábitos y lo que se hizo cada día. Es lógica pura, para poder probarla sin iPhone.
struct HistorialHabitos: Codable, Hashable {
    enum Estado: Int, Codable { case noToca, falta, hecho }

    var habitos: [Habito] = []
    /// día → hábito → cantidad
    var registros: [String: [String: Int]] = [:]

    private static let calendario = Calendar(identifier: .gregorian)

    static func fecha(_ base: Date, menos dias: Int) -> Date {
        calendario.date(byAdding: .day, value: -dias, to: calendario.startOfDay(for: base)) ?? base
    }

    // MARK: Un día

    func cantidad(_ h: Habito, _ fecha: Date) -> Int { registros[claveDia(fecha)]?[h.id] ?? 0 }

    func toca(_ h: Habito, _ fecha: Date) -> Bool {
        let dia = claveDia(fecha)
        guard dia >= h.creado else { return false }
        return h.plan(el: dia).dias.contains(Self.calendario.component(.weekday, from: fecha))
    }

    func hecho(_ h: Habito, _ fecha: Date) -> Bool {
        cantidad(h, fecha) >= max(1, h.plan(el: claveDia(fecha)).meta)
    }

    func estado(_ h: Habito, _ fecha: Date) -> Estado {
        if hecho(h, fecha) { return .hecho }
        return toca(h, fecha) ? .falta : .noToca
    }

    func delDia(_ fecha: Date) -> [Habito] { habitos.filter { toca($0, fecha) } }
    func pendientes(_ fecha: Date) -> [Habito] { delDia(fecha).filter { !hecho($0, fecha) } }

    /// Parte del día completada, de 0 a 1. nil si ese día no tocaba nada.
    func parte(_ fecha: Date) -> Double? {
        let tocan = delDia(fecha)
        guard !tocan.isEmpty else { return nil }
        return Double(tocan.filter { hecho($0, fecha) }.count) / Double(tocan.count)
    }

    // MARK: Rachas

    /// Veces seguidas cumplidas. Los días que no toca ni suman ni rompen, y hoy no rompe hasta que se acabe.
    func racha(_ h: Habito, hoy: Date) -> Int {
        var cuenta = 0
        for atras in 0..<800 {
            let fecha = Self.fecha(hoy, menos: atras)
            if claveDia(fecha) < h.creado { break }
            guard toca(h, fecha) else { continue }
            if hecho(h, fecha) { cuenta += 1 } else if atras > 0 { break }
        }
        return cuenta
    }

    func mejorRacha(_ h: Habito, hoy: Date) -> Int {
        var mejor = 0
        var actual = 0
        for atras in 0..<800 {
            let fecha = Self.fecha(hoy, menos: atras)
            if claveDia(fecha) < h.creado { break }
            guard toca(h, fecha) else { continue }
            if hecho(h, fecha) {
                actual += 1
                mejor = max(mejor, actual)
            } else if atras > 0 {
                actual = 0
            }
        }
        return mejor
    }

    /// Días seguidos con todo hecho.
    func rachaPerfecta(hoy: Date) -> Int {
        var cuenta = 0
        for atras in 0..<800 {
            let fecha = Self.fecha(hoy, menos: atras)
            guard let primero = habitos.map(\.creado).min(), claveDia(fecha) >= primero else { break }
            guard let parte = parte(fecha) else { continue }
            if parte >= 1 { cuenta += 1 } else if atras > 0 { break }
        }
        return cuenta
    }

    /// De las veces que tocaba en los últimos días, cuántas se cumplieron. Hoy solo cuenta si ya está hecho.
    func cumplimiento(_ h: Habito, dias: Int, hoy: Date) -> Double? {
        var tocaba = 0
        var hechos = 0
        for atras in 0..<dias {
            let fecha = Self.fecha(hoy, menos: atras)
            guard toca(h, fecha) else { continue }
            let si = hecho(h, fecha)
            if atras == 0 && !si { continue }
            tocaba += 1
            if si { hechos += 1 }
        }
        return tocaba == 0 ? nil : Double(hechos) / Double(tocaba)
    }

    /// Suma de todo lo anotado: páginas leídas, veces en el gimnasio…
    func total(_ h: Habito) -> Int {
        registros.values.reduce(0) { $0 + ($1[h.id] ?? 0) }
    }

    func ultimos(_ h: Habito, _ dias: Int, hoy: Date) -> [Estado] {
        (0..<dias).reversed().map { estado(h, Self.fecha(hoy, menos: $0)) }
    }

    // MARK: Cambios

    mutating func anotar(_ id: String, _ cantidad: Int, _ fecha: Date) {
        let dia = claveDia(fecha)
        var r = registros[dia] ?? [:]
        r[id] = cantidad > 0 ? cantidad : nil
        registros[dia] = r.isEmpty ? nil : r
    }

    /// Añade el hábito o lo actualiza. Los días y la meta nuevos valen desde hoy.
    mutating func guardar(_ nuevo: Habito, dias: [Int], meta: Int, hoy: Date) {
        let dia = claveDia(hoy)
        let plan = Habito.Plan(desde: dia, dias: dias.sorted(), meta: max(1, meta))
        var h = nuevo
        if let i = habitos.firstIndex(where: { $0.id == nuevo.id }) {
            var planes = habitos[i].planes
            if let ultimo = planes.last, ultimo.dias != plan.dias || ultimo.meta != plan.meta {
                if ultimo.desde == dia { planes[planes.count - 1] = plan } else { planes.append(plan) }
            }
            h.planes = planes
            h.creado = habitos[i].creado
            habitos[i] = h
        } else {
            h.planes = [plan]
            h.creado = dia
            habitos.append(h)
        }
    }

    mutating func borrar(_ id: String) {
        habitos.removeAll { $0.id == id }
        for (dia, r) in registros where r[id] != nil {
            var r = r
            r[id] = nil
            registros[dia] = r.isEmpty ? nil : r
        }
    }

    /// Los tres con los que arranca Ricky.
    static func inicial(hoy: Date) -> HistorialHabitos {
        let dia = claveDia(hoy)
        func nuevo(_ id: String, _ nombre: String, _ icono: String, _ color: Int, _ dias: [Int], _ meta: Int, _ unidad: String) -> Habito {
            Habito(id: id, nombre: nombre, icono: icono, color: color, unidad: unidad,
                   planes: [Habito.Plan(desde: dia, dias: dias, meta: meta)], creado: dia)
        }
        return HistorialHabitos(habitos: [
            nuevo("leer", "Leer", "book.fill", 0, Habito.todos, 10, "páginas"),
            nuevo("ejercicio", "Gimnasio o ejercicio", "dumbbell.fill", 1, Habito.laborables, 1, ""),
            nuevo("creatina", "Tomar creatina", "waterbottle.fill", 2, Habito.todos, 1, "")
        ])
    }
}
