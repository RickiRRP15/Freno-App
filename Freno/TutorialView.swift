import SwiftUI

// MARK: - Parte 1: cómo funciona, con demostraciones que se mueven solas

struct TutorialView: View {
    let alSeguir: () -> Void
    let alSaltar: () -> Void

    @State private var pagina = 0

    private struct Pagina {
        let titulo: String
        let texto: String
        let color: Color
    }

    private let paginas: [Pagina] = [
        Pagina(titulo: "Freno te hace decidir",
               texto: "No te prohíbe nada. Pone unos segundos entre tú y las apps que abres sin darte cuenta.",
               color: Tema.acento),
        Pagina(titulo: "Primero respiras",
               texto: "Al abrir Instagram aparece esta pausa. El orbe crece y se encoge para marcarte el ritmo, y el teléfono vibra contigo.",
               color: AppObjetivo.instagram.color),
        Pagina(titulo: "Después eliges",
               texto: "Dices para qué entras y por cuántos minutos. O tocas «Mejor no», y eso suma un freno.",
               color: Tema.exito),
        Pagina(titulo: "Tu tiempo, siempre a la vista",
               texto: "Mientras dure tu pase, la cuenta corre en la isla dinámica. Cuando se acaba, se pone roja.",
               color: Tema.rosa),
        Pagina(titulo: "Conéctalo con Atajos",
               texto: "El iPhone le avisa a Freno con una automatización de Atajos. Haces una por cada app; los pasos están en Ajustes, en «Apps frenadas».",
               color: Tema.aviso)
    ]

    var body: some View {
        ZStack {
            FondoFreno(color: paginas[pagina].color, fuerza: 0.30)
                .animation(.easeInOut(duration: 0.6), value: pagina)
            VStack(spacing: 0) {
                HStack {
                    Spacer()
                    Button("Saltar", action: alSaltar)
                        .font(Tema.texto(.subheadline, .semibold))
                        .foregroundStyle(Tema.texto2)
                        .frame(minWidth: 60, minHeight: 44)
                }
                .padding(.horizontal, 16)

                TabView(selection: $pagina) {
                    ForEach(paginas.indices, id: \.self) { i in vista(i).tag(i) }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))

                indicador.padding(.bottom, 20)

                Button(pagina == paginas.count - 1 ? "Conocer la app" : "Siguiente") {
                    if pagina == paginas.count - 1 {
                        alSeguir()
                    } else {
                        withAnimation(.spring(response: 0.5, dampingFraction: 0.9)) { pagina += 1 }
                    }
                }
                .buttonStyle(EstiloBotonLleno(color: Tema.acento))
                .padding(.horizontal, 24)
                .padding(.bottom, 10)
            }
        }
        .sensoryFeedback(.selection, trigger: pagina)
    }

    private func vista(_ i: Int) -> some View {
        VStack(spacing: 30) {
            demo(i)
                .frame(maxWidth: .infinity)
                .frame(height: 300)
            VStack(alignment: .leading, spacing: 10) {
                Text(paginas[i].titulo).font(Tema.titulo(33))
                Text(paginas[i].texto)
                    .font(Tema.texto(.title3))
                    .foregroundStyle(Tema.texto2)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 28)
    }

    @ViewBuilder
    private func demo(_ i: Int) -> some View {
        switch i {
        case 0: Orbe(color: Tema.acento, color2: Tema.rosa, llenado: 0.9, inquietud: 0.5, tamano: 290)
        case 1: DemoRespirar()
        case 2: DemoElegir()
        case 3: DemoIsla(activa: pagina == 3)
        default: DemoAtajos()
        }
    }

    private var indicador: some View {
        HStack(spacing: 7) {
            ForEach(paginas.indices, id: \.self) { i in
                Capsule()
                    .fill(i == pagina ? Color.white : Color.white.opacity(0.22))
                    .frame(width: i == pagina ? 24 : 7, height: 7)
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: pagina)
        .accessibilityLabel("Página \(pagina + 1) de \(paginas.count)")
    }
}

private struct DemoRespirar: View {
    private let ritmo = Respiracion(total: 8)

    var body: some View {
        TimelineView(.animation) { linea in
            let t = linea.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 8)
            ZStack {
                Orbe(color: AppObjetivo.instagram.color, color2: Tema.noche, llenado: ritmo.llenado(t), tamano: 290)
                Text(ritmo.inhalando(t) ? "Inhala" : "Exhala")
                    .font(Tema.titulo(30))
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.3), radius: 6)
            }
        }
    }
}

private struct DemoElegir: View {
    var body: some View {
        TimelineView(.periodic(from: .now, by: 1.6)) { linea in
            let paso = Int(linea.date.timeIntervalSinceReferenceDate / 1.6) % 3
            VStack(spacing: 10) {
                HStack(spacing: 8) {
                    muestra("Responder", "message.fill", paso == 0)
                    muestra("Publicar", "square.and.arrow.up.fill", paso == 1)
                }
                HStack(spacing: 8) {
                    muestra("2 min", nil, paso == 0)
                    muestra("5 min", nil, paso == 1)
                    muestra("10 min", nil, false)
                }
                Text("Mejor no")
                    .font(Tema.texto(.headline, .bold))
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 17)
                    .background(Capsule().fill(Tema.exito.gradient))
                    .scaleEffect(paso == 2 ? 1.05 : 1)
                    .shadow(color: Tema.exito.opacity(paso == 2 ? 0.6 : 0), radius: 22)
                    .padding(.top, 10)
            }
            .animation(.spring(response: 0.45, dampingFraction: 0.7), value: paso)
        }
        .accessibilityHidden(true)
    }

    private func muestra(_ texto: String, _ icono: String?, _ si: Bool) -> some View {
        Chip(texto: texto, icono: icono, seleccionado: si, color: icono == nil ? .white : Tema.aviso) {}
            .allowsHitTesting(false)
    }
}

/// Dibujo de la isla dinámica: cuenta atrás y luego se pone roja.
private struct DemoIsla: View {
    let activa: Bool
    @State private var inicio = Date()

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.5)) { linea in
            let t = Int(linea.date.timeIntervalSince(inicio)) % 9
            let queda = max(0, 5 - t)
            let vencido = queda == 0
            let color = vencido ? Tema.rosa : AppObjetivo.instagram.color
            VStack(spacing: 34) {
                HStack {
                    Image(systemName: vencido ? "hand.raised.fill" : "camera.fill")
                    Spacer()
                    Text("0:0\(queda)").monospacedDigit().contentTransition(.numericText(countsDown: true))
                }
                .font(Tema.texto(.title3, .bold))
                .foregroundStyle(color)
                .padding(.horizontal, 22)
                .frame(width: vencido ? 310 : 250, height: 62)
                .background(Capsule().fill(.black))
                .overlay(Capsule().strokeBorder(color.opacity(vencido ? 0.9 : 0.25), lineWidth: 2))
                Text(vencido ? "Se acabó tu pase" : "Pase de Instagram")
                    .font(Tema.texto(.headline, .semibold))
                    .foregroundStyle(vencido ? Tema.rosa : Tema.texto2)
                    .contentTransition(.opacity)
            }
            .animation(.spring(response: 0.5, dampingFraction: 0.65), value: queda)
        }
        .onChange(of: activa) { _, si in if si { inicio = Date() } }
        .accessibilityHidden(true)
    }
}

private struct DemoAtajos: View {
    var body: some View {
        TimelineView(.periodic(from: .now, by: 1.2)) { linea in
            let paso = Int(linea.date.timeIntervalSinceReferenceDate / 1.2) % 4
            HStack(spacing: 12) {
                pieza(paso >= 0) { IconoApp(app: .instagram, tamano: 72) }
                flecha(paso >= 1)
                pieza(paso >= 1) {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(Tema.aviso.gradient)
                        .frame(width: 72, height: 72)
                        .overlay(Image(systemName: "bolt.fill").font(.system(size: 32, weight: .bold)).foregroundStyle(.black))
                }
                flecha(paso >= 2)
                pieza(paso >= 2) { Orbe(color: Tema.acento, color2: Tema.rosa, llenado: 0.9, tamano: 92) }
            }
            .animation(.spring(response: 0.4, dampingFraction: 0.7), value: paso)
        }
        .accessibilityHidden(true)
    }

    private func pieza<V: View>(_ encendida: Bool, @ViewBuilder _ vista: () -> V) -> some View {
        vista().opacity(encendida ? 1 : 0.25).scaleEffect(encendida ? 1 : 0.88)
    }

    private func flecha(_ encendida: Bool) -> some View {
        Image(systemName: "arrow.right")
            .font(.title3.weight(.bold))
            .foregroundStyle(.white.opacity(encendida ? 1 : 0.2))
    }
}

// MARK: - Parte 2: recorrido por la interfaz real

struct PasoRecorrido {
    let parte: ParteGuia
    let pestana: Pestana
    let titulo: String
    let texto: String

    static let todos: [PasoRecorrido] = [
        PasoRecorrido(parte: .resumen, pestana: .hoy, titulo: "Tu día en un vistazo",
                      texto: "El orbe cuenta tus frenos. Está verde si vas bien, amarillo si te queda poco margen y rojo si te pasaste."),
        PasoRecorrido(parte: .appsHoy, pestana: .hoy, titulo: "Tus apps y sus límites",
                      texto: "Aquí ves cuántas veces entraste a cada una y cuánto queda de tu pase."),
        PasoRecorrido(parte: .habitos, pestana: .habitos, titulo: "Tus hábitos",
                      texto: "Toca el círculo de cada uno cuando lo cumplas. La llama cuenta tu racha y las rayitas son tus últimos días. Con + creas los que quieras."),
        PasoRecorrido(parte: .enfoque, pestana: .enfoque, titulo: "Enfócate por bloques",
                      texto: "Elige una técnica y empieza. Durante el bloque tus apps frenadas no abren; al terminar te toca descanso. Abajo está la respiración 4-7-8."),
        PasoRecorrido(parte: .progreso, pestana: .progreso, titulo: "Tu progreso",
                      texto: "El tiempo que no gastaste, tu hora más débil y tu racha. Toca una barra para ver ese día."),
        PasoRecorrido(parte: .apps, pestana: .ajustes, titulo: "Conecta tus apps",
                      texto: "Aquí eliges cada app, le pones límite y sigues los pasos de Atajos. Empieza por la que más te roba tiempo."),
        PasoRecorrido(parte: .ajustes, pestana: .ajustes, titulo: "Ajústalo a ti",
                      texto: "Cambia la duración de la pausa, el horario de noche y tus ideas para hacer en vez de entrar. Aquí también están los widgets y este tutorial.")
    ]
}

struct RecorridoView: View {
    let alTerminar: () -> Void
    @State private var router = Router.shared

    private var indice: Int { min(router.pasoRecorrido ?? 0, PasoRecorrido.todos.count - 1) }
    private var paso: PasoRecorrido { PasoRecorrido.todos[indice] }
    private var ultimo: Bool { indice == PasoRecorrido.todos.count - 1 }

    var body: some View {
        GeometryReader { g in
            let marco = hueco(en: g.size)
            let abajo = marco.midY < g.size.height * 0.5
            ZStack(alignment: abajo ? .bottom : .top) {
                sombra(marco)
                tarjeta
                    .padding(.horizontal, 18)
                    .padding(.top, 64)
                    .padding(.bottom, 104)
                    .id(indice)
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
            }
            .animation(.spring(response: 0.5, dampingFraction: 0.86), value: marco)
        }
        .ignoresSafeArea()
        .onAppear { router.pestana = paso.pestana }
        .sensoryFeedback(.selection, trigger: indice)
    }

    /// Zona iluminada, recortada a lo que cabe en pantalla.
    private func hueco(en area: CGSize) -> CGRect {
        guard let marco = router.marcos[paso.parte], marco.width > 1 else { return .zero }
        let visible = CGRect(x: 5, y: 50, width: area.width - 10, height: area.height - 140)
        return marco.insetBy(dx: -10, dy: -10).intersection(visible)
    }

    private func sombra(_ marco: CGRect) -> some View {
        let forma = RoundedRectangle(cornerRadius: 24, style: .continuous)
        return Color.black.opacity(0.74)
            .overlay {
                if !marco.isNull && marco.height > 1 {
                    forma
                        .frame(width: marco.width, height: marco.height)
                        .position(x: marco.midX, y: marco.midY)
                        .blendMode(.destinationOut)
                }
            }
            .compositingGroup()
            .overlay {
                if !marco.isNull && marco.height > 1 {
                    forma
                        .strokeBorder(Tema.acento, lineWidth: 2)
                        .frame(width: marco.width, height: marco.height)
                        .position(x: marco.midX, y: marco.midY)
                }
            }
            .contentShape(Rectangle())
            .onTapGesture { avanzar() }
    }

    private var tarjeta: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(paso.titulo).font(Tema.texto(.title2, .heavy))
            Text(paso.texto)
                .font(Tema.texto(.body))
                .foregroundStyle(Color.white.opacity(0.8))
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 12) {
                Text("\(indice + 1) de \(PasoRecorrido.todos.count)")
                    .font(Tema.texto(.footnote, .semibold))
                    .foregroundStyle(Tema.texto2)
                Spacer()
                if !ultimo {
                    Button("Saltar", action: alTerminar)
                        .font(Tema.texto(.subheadline, .semibold))
                        .foregroundStyle(Tema.texto2)
                        .frame(minHeight: 44)
                }
                Button(ultimo ? "Empezar" : "Siguiente") { avanzar() }
                    .font(Tema.texto(.subheadline, .bold))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 20)
                    .frame(minHeight: 44)
                    .background(Capsule().fill(Tema.acento.gradient))
            }
        }
        .padding(20)
        .background(RoundedRectangle(cornerRadius: 28, style: .continuous).fill(Color(red: 0.13, green: 0.12, blue: 0.16)))
        .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).strokeBorder(Tema.borde, lineWidth: 1))
    }

    private func avanzar() {
        guard !ultimo else { return alTerminar() }
        let siguiente = indice + 1
        router.pestana = PasoRecorrido.todos[siguiente].pestana
        withAnimation(.spring(response: 0.5, dampingFraction: 0.86)) { router.pasoRecorrido = siguiente }
    }
}
