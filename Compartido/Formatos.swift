import Foundation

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
