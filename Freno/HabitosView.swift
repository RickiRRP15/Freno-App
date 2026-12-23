import SwiftUI

extension Habito {
    var tinte: Color { Color(red: rgb[0], green: rgb[1], blue: rgb[2]) }
}

struct HabitosView: View {
    @State private var habitos = Habitos.shared
    @State private var store = Store.shared
    @State private var atras = 0
    @State private var editando: Edicion? = nil
    @State private var celebrar = 0

    struct Edicion: Identifiable {
        let habito: Habito?
        var id: String { habito?.id ?? "nuevo" }
    }

    private var fecha: Date {
        _ = store.diaActual
        return HistorialHabitos.fecha(Date(), menos: atras)
    }

    var body: some View {
        let datos = habitos.datos
        let tocan = datos.delDia(fecha)
        let hechos = tocan.filter { datos.hecho($0, fecha) }.count
        let resto = datos.habitos.filter { !datos.toca($0, fecha) }

        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    semana(datos)
                    VStack(spacing: 12) {
                        orbe(hechos, tocan.count)
                        Text(frase(hechos, tocan.count))
                            .font(Tema.texto(.headline, .semibold))
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .parteGuia(.habitos)

                    ForEach(tocan) { fila($0) }
                    if !resto.isEmpty && !datos.habitos.isEmpty {
                        TituloSeccion(texto: atras == 0 ? "Hoy no toca" : "Ese día no tocaba").padding(.top, 6)
                        ForEach(resto) { fila($0).opacity(0.6) }
                    }
                    nuevo(datos.habitos.isEmpty)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 32)
            }
            .scrollIndicators(.hidden)
            .background(FondoFreno(color: hechos == tocan.count && !tocan.isEmpty ? Tema.exito : Tema.noche))
            .navigationTitle("Hábitos")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Nuevo hábito", systemImage: "plus") { editando = Edicion(habito: nil) }
                }
            }
            .animation(.spring(response: 0.5, dampingFraction: 0.82), value: habitos.datos)
            .animation(.spring(response: 0.4, dampingFraction: 0.85), value: atras)
            .sheet(item: $editando) { FormularioHabito(original: $0.habito) }
            .onChange(of: store.diaActual) { atras = 0 }
            .onChange(of: hechos) { antes, ahora in
                if atras == 0 && ahora > antes && ahora == tocan.count { celebrar += 1 }
            }
            .sensoryFeedback(.success, trigger: celebrar)
        }
    }

    // MARK: Semana

    /// Los últimos siete días: aquí también se corrige un día que se te olvidó anotar.
    private func semana(_ datos: HistorialHabitos) -> some View {
        HStack(spacing: 4) {
            ForEach((0..<7).reversed(), id: \.self) { n in
                let dia = HistorialHabitos.fecha(Date(), menos: n)
                let parte = datos.parte(dia)
                let elegido = n == atras
                Button { atras = n } label: {
                    VStack(spacing: 6) {
                        Text(formatoFecha(dia, "EEEEE").uppercased())
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(elegido ? .white : Tema.texto2)
                        ZStack {
                            Circle().stroke(Color.white.opacity(0.10), lineWidth: 4)
                            Circle()
                                .trim(from: 0, to: parte ?? 0)
                                .stroke(Tema.exito, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                                .rotationEffect(.degrees(-90))
                            if parte == 1 { Circle().fill(Tema.exito.opacity(0.22)).padding(4) }
                            Text(formatoFecha(dia, "d")).font(Tema.texto(.footnote, .bold)).monospacedDigit()
                        }
                        .frame(width: 36, height: 36)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(elegido ? Color.white.opacity(0.10) : .clear))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(formatoFecha(dia, "EEEE d"))
                .accessibilityAddTraits(elegido ? .isSelected : [])
            }
        }
        .sensoryFeedback(.selection, trigger: atras)
    }

    private func orbe(_ hechos: Int, _ total: Int) -> some View {
        let parte = total == 0 ? 0 : Double(hechos) / Double(total)
        let completo = total > 0 && hechos == total
        return ZStack {
            Orbe(
                color: completo ? Tema.exito : Tema.noche, color2: completo ? Tema.exito2 : Tema.rosa,
                llenado: 0.35 + 0.65 * parte, inquietud: completo ? 0.35 : 0.5, tamano: 210
            )
            if celebrar > 0 {
                Chispas(colores: [Tema.exito, Tema.aviso, .white]).id(celebrar).frame(width: 380, height: 380)
            }
            VStack(spacing: -4) {
                Text(total == 0 ? "0" : "\(hechos)")
                    .font(.system(size: 60, weight: .black, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                Text(total == 0 ? "tocan" : "de \(total)").font(Tema.texto(.headline, .bold))
            }
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.35), radius: 8, y: 2)
            .accessibilityElement(children: .combine)
        }
        .frame(width: 210, height: 210)
    }

    private func frase(_ hechos: Int, _ total: Int) -> String {
        if atras > 0 { return formatoFecha(fecha, "EEEE d 'de' MMMM").capitalizado }
        if total == 0 { return "Hoy no te toca ninguno." }
        if hechos == total {
            let n = habitos.datos.rachaPerfecta(hoy: Date())
            return n > 1 ? "Día completo. Ya son \(n) seguidos." : "Día completo. Mañana, otra vez."
        }
        if hechos == 0 { return "Empieza por el más fácil." }
        return total - hechos == 1 ? "Te falta uno solo." : "Vas bien. Faltan \(total - hechos)."
    }

    // MARK: Fila

    private func fila(_ h: Habito) -> some View {
        let datos = habitos.datos
        return Tarjeta(padding: 14) {
            VStack(spacing: 12) {
                HStack(spacing: 12) {
                    NavigationLink {
                        DetalleHabito(id: h.id)
                    } label: {
                        HStack(spacing: 12) {
                            IconoHabito(h: h, lado: 46)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(h.nombre).font(Tema.texto(.body, .bold)).lineLimit(1).minimumScaleFactor(0.8)
                                Text(detalle(h)).font(.caption).foregroundStyle(Tema.texto2).lineLimit(1)
                            }
                            Spacer(minLength: 4)
                            RachaChica(n: datos.racha(h, hoy: Date()))
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    BotonHabito(h: h, fecha: fecha)
                }
                Rayitas(estados: datos.ultimos(h, 21, hoy: Date()), color: h.tinte)
            }
        }
        .contextMenu {
            if !h.unidad.isEmpty {
                ForEach([1, 5, 10], id: \.self) { n in
                    Button("Sumar \(n) \(h.unidad)", systemImage: "plus") { habitos.poner(h, datos.cantidad(h, fecha) + n, fecha) }
                }
                Divider()
            }
            Button("Editar", systemImage: "pencil") { editando = Edicion(habito: h) }
            Button("Subir", systemImage: "arrow.up") { habitos.mover(h, -1) }
            Button("Bajar", systemImage: "arrow.down") { habitos.mover(h, 1) }
        }
    }

    private func detalle(_ h: Habito) -> String {
        guard !h.unidad.isEmpty else { return h.textoDias }
        return "\(habitos.datos.cantidad(h, fecha)) de \(h.plan(el: claveDia(fecha)).meta) \(h.unidad)"
    }

    private func nuevo(_ vacio: Bool) -> some View {
        Button { editando = Edicion(habito: nil) } label: {
            Label(vacio ? "Crear mi primer hábito" : "Añadir hábito", systemImage: "plus")
        }
        .buttonStyle(EstiloBotonCristal())
        .padding(.top, 4)
    }
}

// MARK: - Piezas

struct IconoHabito: View {
    let h: Habito
    var lado: CGFloat = 44

    var body: some View {
        RoundedRectangle(cornerRadius: lado * 0.3, style: .continuous)
            .fill(h.tinte.opacity(0.18))
            .frame(width: lado, height: lado)
            .overlay(Image(systemName: h.icono).font(.system(size: lado * 0.42, weight: .bold)).foregroundStyle(h.tinte))
            .accessibilityHidden(true)
    }
}

struct RachaChica: View {
    let n: Int

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: "flame.fill").font(.footnote)
            Text("\(n)").font(Tema.texto(.headline, .bold)).monospacedDigit().contentTransition(.numericText())
        }
        .foregroundStyle(n > 0 ? Tema.acento : Color.white.opacity(0.28))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Racha de \(n)")
    }
}

/// Una rayita por día: color si cumpliste, gris si faltaste, un punto si no tocaba.
struct Rayitas: View {
    let estados: [HistorialHabitos.Estado]
    let color: Color

    var body: some View {
        HStack(spacing: 4) {
            ForEach(Array(estados.enumerated()), id: \.offset) { i, e in
                Capsule()
                    .fill(e == .hecho ? color : Color.white.opacity(e == .falta ? 0.16 : 0.07))
                    .frame(maxWidth: .infinity)
                    .frame(height: e == .noToca ? 5 : 20)
                    .overlay {
                        if i == estados.count - 1 && e == .falta { Capsule().strokeBorder(color.opacity(0.8), lineWidth: 1.2) }
                    }
            }
        }
        .frame(height: 20)
        .accessibilityHidden(true)
    }
}

/// El botón de cumplir. Se llena de color con un rebote y chispas.
struct BotonHabito: View {
    let h: Habito
    let fecha: Date
    var lado: CGFloat = 46

    @State private var habitos = Habitos.shared
    @State private var fiesta = 0

    var body: some View {
        let hecho = habitos.datos.hecho(h, fecha)
        let meta = Double(max(1, h.plan(el: claveDia(fecha)).meta))
        let parte = min(1, Double(habitos.datos.cantidad(h, fecha)) / meta)
        Button {
            if !hecho { fiesta += 1 }
            withAnimation(.spring(response: 0.38, dampingFraction: 0.58)) { habitos.alternar(h, fecha) }
        } label: {
            ZStack {
                Circle().stroke(Color.white.opacity(0.14), lineWidth: 3.5)
                Circle()
                    .trim(from: 0, to: parte)
                    .stroke(h.tinte, style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Circle().fill(h.tinte.gradient).scaleEffect(hecho ? 1 : 0.01).opacity(hecho ? 1 : 0)
                Image(systemName: "checkmark")
                    .font(.system(size: lado * 0.38, weight: .black))
                    .foregroundStyle(hecho ? .black : .white.opacity(0.28))
                    .symbolEffect(.bounce, value: fiesta)
            }
            .frame(width: lado, height: lado)
            .overlay {
                if fiesta > 0 { Chispas(colores: [h.tinte, .white]).id(fiesta).frame(width: lado * 3, height: lado * 3) }
            }
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.impact(weight: .medium, intensity: 0.9), trigger: fiesta)
        .accessibilityLabel(hecho ? "\(h.nombre), hecho" : "Marcar \(h.nombre)")
    }
}

// MARK: - Detalle

struct DetalleHabito: View {
    let id: String
    @State private var habitos = Habitos.shared
    @State private var editar = false
    @State private var borrar = false
    @Environment(\.dismiss) private var cerrar

    var body: some View {
        if let h = habitos.datos.habitos.first(where: { $0.id == id }) { contenido(h) } else { Color.clear }
    }

    private func contenido(_ h: Habito) -> some View {
        let datos = habitos.datos
        let hoy = Date()
        let racha = datos.racha(h, hoy: hoy)
        return ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack(spacing: 16) {
                    IconoHabito(h: h, lado: 68)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(h.nombre).font(Tema.titulo(27)).fixedSize(horizontal: false, vertical: true)
                        Text(h.unidad.isEmpty ? h.textoDias : "\(h.plan.meta) \(h.unidad), \(h.textoDias.lowercased())")
                            .font(Tema.texto(.subheadline))
                            .foregroundStyle(Tema.texto2)
                    }
                    Spacer(minLength: 0)
                }
                if h.unidad.isEmpty { marcar(h) } else { contador(h) }

                VStack(alignment: .leading, spacing: 0) {
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Text("\(racha)").font(.system(size: 64, weight: .black, design: .rounded)).foregroundStyle(h.tinte).contentTransition(.numericText())
                        Text(racha == 1 ? "vez seguida" : "veces seguidas").font(Tema.texto(.title3, .bold))
                    }
                    Text(racha == 0 ? "La racha empieza con la próxima que marques." : "Los días que no toca no la rompen.")
                        .font(.caption)
                        .foregroundStyle(Tema.texto2)
                }
                HStack(spacing: 12) {
                    Dato(valor: "\(datos.mejorRacha(h, hoy: hoy))", titulo: "mejor racha")
                    Dato(valor: datos.cumplimiento(h, dias: 30, hoy: hoy).map { "\(Int(($0 * 100).rounded()))%" } ?? "—", titulo: "últimos 30 días")
                    Dato(valor: "\(datos.total(h))", titulo: h.unidad.isEmpty ? "veces en total" : "\(h.unidad) en total")
                }
                Tarjeta {
                    VStack(alignment: .leading, spacing: 14) {
                        TituloSeccion(texto: "Últimas 16 semanas")
                        MapaHabito(h: h, datos: datos)
                    }
                }
                VStack(spacing: 12) {
                    Button { editar = true } label: { Label("Editar", systemImage: "pencil") }.buttonStyle(EstiloBotonCristal())
                    Button("Borrar hábito", role: .destructive) { borrar = true }
                        .font(Tema.texto(.subheadline, .semibold))
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .confirmationDialog("¿Borrar «\(h.nombre)»?", isPresented: $borrar, titleVisibility: .visible) {
                            Button("Borrar con su historial", role: .destructive) {
                                cerrar()
                                habitos.borrar(h)
                            }
                            Button("Cancelar", role: .cancel) {}
                        } message: {
                            Text("Se pierde su racha y no se puede recuperar.")
                        }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 32)
        }
        .scrollIndicators(.hidden)
        .background(FondoFreno(color: h.tinte))
        .navigationBarTitleDisplayMode(.inline)
        .animation(.spring(response: 0.45, dampingFraction: 0.85), value: habitos.datos)
        .sheet(isPresented: $editar) { FormularioHabito(original: h) }
    }

    private func marcar(_ h: Habito) -> some View {
        let hecho = habitos.datos.hecho(h, Date())
        return Button { habitos.alternar(h, Date()) } label: {
            Label(hecho ? "Hecho hoy" : "Marcar como hecho hoy", systemImage: hecho ? "checkmark.circle.fill" : "circle")
        }
        .buttonStyle(EstiloBotonLleno(color: hecho ? Tema.exito : h.tinte))
        .sensoryFeedback(.success, trigger: hecho) { _, nuevo in nuevo }
    }

    private func contador(_ h: Habito) -> some View {
        let n = habitos.datos.cantidad(h, Date())
        return Tarjeta {
            VStack(spacing: 14) {
                HStack {
                    redondo("minus", h) { habitos.poner(h, n - 1, Date()) }.disabled(n == 0)
                    Spacer()
                    VStack(spacing: 0) {
                        Text("\(n)").font(Tema.titulo(46)).monospacedDigit().contentTransition(.numericText())
                        Text("de \(h.plan.meta) \(h.unidad) hoy").font(.caption).foregroundStyle(Tema.texto2)
                    }
                    Spacer()
                    redondo("plus", h) { habitos.poner(h, n + 1, Date()) }
                }
                HStack(spacing: 8) {
                    ForEach([5, 10, 20], id: \.self) { paso in
                        Chip(texto: "+\(paso)", seleccionado: false) { habitos.poner(h, n + paso, Date()) }
                    }
                }
            }
        }
        .sensoryFeedback(.selection, trigger: n)
        .sensoryFeedback(.success, trigger: n >= h.plan.meta) { _, nuevo in nuevo }
    }

    private func redondo(_ icono: String, _ h: Habito, _ accion: @escaping () -> Void) -> some View {
        Button(action: accion) {
            Image(systemName: icono).font(.title2.weight(.bold)).foregroundStyle(h.tinte).frame(width: 56, height: 56)
        }
        .glassEffect(.regular.interactive(), in: .circle)
        .buttonRepeatBehavior(.enabled)
        .accessibilityLabel(icono == "plus" ? "Sumar uno" : "Restar uno")
    }
}

/// Cada columna es una semana, de lunes a domingo.
private struct MapaHabito: View {
    let h: Habito
    let datos: HistorialHabitos

    var body: some View {
        let semanas = 16
        let hoy = Date()
        let dia = Calendar(identifier: .gregorian).component(.weekday, from: hoy)
        let desdeLunes = (dia + 5) % 7
        HStack(alignment: .top, spacing: 4) {
            VStack(spacing: 4) {
                ForEach(Habito.ordenSemana, id: \.self) { d in
                    Text(Habito.letra(d)).font(.system(size: 9, weight: .semibold)).foregroundStyle(Tema.texto2).frame(width: 12).frame(maxHeight: .infinity)
                }
            }
            ForEach((0..<semanas).reversed(), id: \.self) { s in
                VStack(spacing: 4) {
                    ForEach(0..<7, id: \.self) { fila in celda(atras: s * 7 + desdeLunes - fila, hoy) }
                }
            }
        }
        .frame(height: 158)
        .accessibilityLabel("Mapa de las últimas 16 semanas")
    }

    @ViewBuilder
    private func celda(atras: Int, _ hoy: Date) -> some View {
        let forma = RoundedRectangle(cornerRadius: 4, style: .continuous)
        if atras < 0 {
            Color.clear.frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            let fecha = HistorialHabitos.fecha(hoy, menos: atras)
            switch datos.estado(h, fecha) {
            case .hecho: forma.fill(h.tinte).frame(maxWidth: .infinity, maxHeight: .infinity)
            case .falta: forma.fill(Color.white.opacity(0.13)).frame(maxWidth: .infinity, maxHeight: .infinity)
                .overlay { if atras == 0 { forma.strokeBorder(h.tinte, lineWidth: 1.5) } }
            case .noToca: forma.fill(Color.white.opacity(0.04)).frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }
}

// MARK: - Crear o editar

struct FormularioHabito: View {
    let original: Habito?

    @Environment(\.dismiss) private var cerrar
    @State private var nombre: String
    @State private var icono: String
    @State private var color: Int
    @State private var dias: Set<Int>
    @State private var conCantidad: Bool
    @State private var meta: Int
    @State private var unidad: String
    @State private var conAviso: Bool
    @State private var hora: Date
    @FocusState private var escribiendo: Bool

    private static let iconos = [
        "book.fill", "dumbbell.fill", "waterbottle.fill", "drop.fill", "bed.double.fill", "figure.run",
        "figure.walk", "figure.mind.and.body", "brain.head.profile", "pencil", "music.note", "leaf.fill",
        "fork.knife", "pills.fill", "sunrise.fill", "moon.fill", "cup.and.saucer.fill", "dollarsign.circle.fill",
        "camera.fill", "house.fill", "heart.fill", "phone.fill", "paintbrush.fill", "star.fill"
    ]

    private struct Idea { let nombre: String; let icono: String; let color: Int; let meta: Int; let unidad: String }
    private static let ideas = [
        Idea(nombre: "Tomar agua", icono: "drop.fill", color: 6, meta: 8, unidad: "vasos"),
        Idea(nombre: "Dormir temprano", icono: "bed.double.fill", color: 5, meta: 1, unidad: ""),
        Idea(nombre: "Practicar inglés", icono: "brain.head.profile", color: 4, meta: 15, unidad: "minutos"),
        Idea(nombre: "Caminar", icono: "figure.walk", color: 3, meta: 30, unidad: "minutos")
    ]

    init(original: Habito?) {
        self.original = original
        let h = original
        _nombre = State(initialValue: h?.nombre ?? "")
        _icono = State(initialValue: h?.icono ?? "star.fill")
        _color = State(initialValue: h?.color ?? 3)
        _dias = State(initialValue: Set(h?.plan.dias ?? Habito.todos))
        _conCantidad = State(initialValue: !(h?.unidad.isEmpty ?? true))
        _meta = State(initialValue: h?.plan.meta ?? 10)
        _unidad = State(initialValue: h?.unidad ?? "")
        _conAviso = State(initialValue: h?.recordatorio != nil)
        let minuto = h?.recordatorio ?? 8 * 60
        _hora = State(initialValue: Calendar.current.date(bySettingHour: minuto / 60, minute: minuto % 60, second: 0, of: Date()) ?? Date())
    }

    private var tinte: Color {
        let c = coloresHabito[color % coloresHabito.count]
        return Color(red: c[0], green: c[1], blue: c[2])
    }

    private var nombreLimpio: String { nombre.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var unidadLimpia: String { unidad.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var valido: Bool { !nombreLimpio.isEmpty && !dias.isEmpty && (!conCantidad || !unidadLimpia.isEmpty) }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Nombre, por ejemplo «Leer»", text: $nombre)
                        .font(Tema.texto(.title3, .semibold))
                        .focused($escribiendo)
                    if original == nil && nombre.isEmpty {
                        ScrollView(.horizontal) {
                            HStack(spacing: 8) {
                                ForEach(Self.ideas, id: \.nombre) { idea in
                                    Button { usar(idea) } label: {
                                        Label(idea.nombre, systemImage: idea.icono)
                                            .font(Tema.texto(.footnote, .semibold))
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 9)
                                            .background(Capsule().fill(Color.white.opacity(0.09)))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                        .scrollIndicators(.hidden)
                    }
                }
                .listRowBackground(Tema.tarjeta)

                Section("Qué días") {
                    HStack(spacing: 6) {
                        ForEach(Habito.ordenSemana, id: \.self) { d in
                            let si = dias.contains(d)
                            Button {
                                if si { dias.remove(d) } else { dias.insert(d) }
                            } label: {
                                Text(Habito.letra(d))
                                    .font(Tema.texto(.subheadline, .bold))
                                    .foregroundStyle(si ? .black : .white)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 42)
                                    .background(Circle().fill(si ? tinte : Color.white.opacity(0.09)))
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(["domingo", "lunes", "martes", "miércoles", "jueves", "viernes", "sábado"][d - 1])
                            .accessibilityAddTraits(si ? .isSelected : [])
                        }
                    }
                    .sensoryFeedback(.selection, trigger: dias)
                    Text(dias.isEmpty ? "Elige al menos un día" : Habito.texto(dias: Array(dias)))
                        .font(.subheadline)
                        .foregroundStyle(dias.isEmpty ? Tema.rosa : Tema.texto2)
                }
                .listRowBackground(Tema.tarjeta)

                Section {
                    Toggle("Contar una cantidad", isOn: $conCantidad.animation()).tint(tinte)
                    if conCantidad {
                        Stepper("Mínimo: \(meta)", value: $meta, in: 1...500)
                        LabeledContent("De qué") {
                            TextField("páginas, vasos…", text: $unidad)
                                .multilineTextAlignment(.trailing)
                                .textInputAutocapitalization(.never)
                        }
                    }
                }
                .listRowBackground(Tema.tarjeta)

                Section {
                    Toggle("Recordármelo", isOn: $conAviso.animation()).tint(tinte)
                    if conAviso { DatePicker("A las", selection: $hora, displayedComponents: .hourAndMinute) }
                } footer: {
                    Text("El aviso trae un botón «Hecho», así que lo marcas sin abrir la app.")
                }
                .listRowBackground(Tema.tarjeta)

                Section("Aspecto") {
                    HStack(spacing: 8) {
                        ForEach(coloresHabito.indices, id: \.self) { i in
                            let c = coloresHabito[i]
                            Button { color = i } label: {
                                Circle()
                                    .fill(Color(red: c[0], green: c[1], blue: c[2]))
                                    .frame(height: 30)
                                    .frame(maxWidth: .infinity)
                                    .overlay { if i == color { Image(systemName: "checkmark").font(.footnote.weight(.black)).foregroundStyle(.black) } }
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Color \(i + 1)")
                        }
                    }
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 6), spacing: 8) {
                        ForEach(Self.iconos, id: \.self) { i in
                            Button { icono = i } label: {
                                Image(systemName: i)
                                    .font(.system(size: 19, weight: .semibold))
                                    .foregroundStyle(i == icono ? .black : .white)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 44)
                                    .background(RoundedRectangle(cornerRadius: 13, style: .continuous).fill(i == icono ? tinte : Color.white.opacity(0.07)))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .listRowBackground(Tema.tarjeta)
            }
            .scrollContentBackground(.hidden)
            .background(FondoFreno(color: tinte))
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(original == nil ? "Nuevo hábito" : "Editar hábito")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { cerrar() } }
                ToolbarItem(placement: .confirmationAction) { Button("Guardar") { guardar() }.disabled(!valido) }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func usar(_ idea: Idea) {
        withAnimation {
            nombre = idea.nombre
            icono = idea.icono
            color = idea.color
            conCantidad = !idea.unidad.isEmpty
            unidad = idea.unidad
            meta = idea.meta
        }
    }

    private func guardar() {
        let partes = Calendar.current.dateComponents([.hour, .minute], from: hora)
        var h = original ?? Habito(id: UUID().uuidString, nombre: "", icono: icono, color: color, planes: [], creado: "")
        h.nombre = nombreLimpio
        h.icono = icono
        h.color = color
        h.unidad = conCantidad ? unidadLimpia : ""
        h.recordatorio = conAviso ? (partes.hour ?? 8) * 60 + (partes.minute ?? 0) : nil
        Habitos.shared.guardar(h, dias: Array(dias), meta: conCantidad ? meta : 1)
        if conAviso { Task { await Notificaciones.pedirPermiso() } }
        cerrar()
    }
}

// MARK: - Tarjeta para «Hoy»

struct HabitosHoyCard: View {
    @State private var habitos = Habitos.shared
    @State private var store = Store.shared

    var body: some View {
        _ = store.diaActual
        let hoy = Date()
        let tocan = habitos.datos.delDia(hoy)
        let hechos = tocan.filter { habitos.datos.hecho($0, hoy) }.count
        return Tarjeta {
            VStack(alignment: .leading, spacing: 14) {
                Button { Router.shared.pestana = .habitos } label: {
                    HStack {
                        Text("Hábitos de hoy").font(Tema.texto(.title3, .bold))
                        Spacer()
                        Text(tocan.isEmpty ? "Ver" : "\(hechos) de \(tocan.count)")
                            .font(Tema.texto(.subheadline, .semibold))
                            .foregroundStyle(hechos == tocan.count && !tocan.isEmpty ? Tema.exito : Tema.texto2)
                        Image(systemName: "chevron.right").font(.footnote.weight(.bold)).foregroundStyle(Tema.texto2)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                if tocan.isEmpty {
                    Text(habitos.datos.habitos.isEmpty ? "Crea uno y empieza tu racha." : "Hoy no te toca ninguno.")
                        .font(.subheadline)
                        .foregroundStyle(Tema.texto2)
                }
                ForEach(tocan) { h in
                    HStack(spacing: 12) {
                        IconoHabito(h: h, lado: 40)
                        Text(h.propuesta).font(Tema.texto(.body, .semibold)).lineLimit(1).minimumScaleFactor(0.8)
                        Spacer(minLength: 4)
                        RachaChica(n: habitos.datos.racha(h, hoy: hoy))
                        BotonHabito(h: h, fecha: hoy, lado: 40)
                    }
                }
            }
        }
    }
}
