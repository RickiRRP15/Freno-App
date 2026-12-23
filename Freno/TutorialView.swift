import SwiftUI

struct PaginaTutorial {
    let icono: String
    let color: Color
    let titulo: String
    let texto: String
    let puntos: [String]
}

extension PaginaTutorial {
    static let todas: [PaginaTutorial] = [
        PaginaTutorial(
            icono: "hand.raised.fill",
            color: Tema.acento,
            titulo: "Bienvenido a Freno",
            texto: "Freno pone una pausa entre tú y las apps que te roban tiempo. No te prohíbe nada: te hace decidir.",
            puntos: [
                "Respiras unos segundos antes de entrar.",
                "Decides para qué entras y por cuánto tiempo.",
                "Cada vez que dices «mejor no» sumas un freno."
            ]
        ),
        PaginaTutorial(
            icono: "timer",
            color: Tema.rosa,
            titulo: "Así funciona la pausa",
            texto: "Cuando abres una app frenada, Freno aparece primero.",
            puntos: [
                "Ves una cuenta regresiva mientras respiras.",
                "Al terminar eliges: abrir con un pase de unos minutos o «Mejor no».",
                "Mientras el pase esté activo, la app abre directo.",
                "Cuando se acaba el tiempo te llega un aviso."
            ]
        ),
        PaginaTutorial(
            icono: "bolt.circle.fill",
            color: Tema.aviso,
            titulo: "Conecta tus apps con Atajos",
            texto: "Freno se entera de que abriste una app gracias a una automatización de Atajos. Se hace una vez por app.",
            puntos: [
                "Atajos → Automatización → + → App.",
                "Elige la app, marca «Se abre» y «Ejecutar inmediatamente».",
                "Añade la acción «Frenar app» de Freno y elige la misma app.",
                "En la pestaña Apps tienes la guía completa, paso a paso."
            ]
        ),
        PaginaTutorial(
            icono: "moon.stars.fill",
            color: Tema.aviso,
            titulo: "Límites y modo noche",
            texto: "Freno se pone más estricto cuando más lo necesitas.",
            puntos: [
                "Cada app tiene un límite de aperturas al día (cámbialo en Apps).",
                "Si lo pasas, la pausa es más larga y los pases más cortos.",
                "De noche (22:00 a 6:00) también se alarga la pausa. Lo cambias en Ajustes."
            ]
        ),
        PaginaTutorial(
            icono: "lock.fill",
            color: Tema.acento,
            titulo: "Modo enfoque",
            texto: "Para cuando necesitas cero distracciones.",
            puntos: [
                "Desde Hoy inicias una sesión de 25, 50 o 90 minutos.",
                "Mientras dure, tus apps frenadas no se abren.",
                "También puedes iniciarlo desde Atajos o el botón de Acción de tu iPhone."
            ]
        ),
        PaginaTutorial(
            icono: "chart.bar.fill",
            color: Tema.exito,
            titulo: "Mira tu progreso",
            texto: "Todo se guarda solo en tu iPhone.",
            puntos: [
                "Hoy: tus frenos, aperturas y el tiempo que te diste.",
                "Progreso: tus últimos 7 y 30 días, y para qué entrabas.",
                "Racha: días seguidos sin pasarte de tus límites.",
                "Puedes repetir este tutorial cuando quieras en Ajustes."
            ]
        )
    ]
}

struct TutorialView: View {
    let alTerminar: () -> Void

    @State private var pagina = 0
    private let paginas = PaginaTutorial.todas

    private var esUltima: Bool { pagina == paginas.count - 1 }

    var body: some View {
        ZStack {
            Tema.fondo.ignoresSafeArea()
            RadialGradient(
                colors: [paginas[pagina].color.opacity(0.28), .clear],
                center: .top,
                startRadius: 10,
                endRadius: 520
            )
            .ignoresSafeArea()
            .animation(.easeInOut(duration: 0.5), value: pagina)

            VStack(spacing: 0) {
                HStack {
                    Text("Freno")
                        .font(.system(.headline, design: .rounded).weight(.heavy))
                        .foregroundStyle(Tema.gradiente)
                    Spacer()
                    if !esUltima {
                        Button("Saltar") { alTerminar() }
                            .font(.system(.subheadline, design: .rounded).weight(.semibold))
                            .foregroundStyle(Tema.texto2)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 12)

                TabView(selection: $pagina) {
                    ForEach(paginas.indices, id: \.self) { indice in
                        PaginaTutorialView(pagina: paginas[indice], numero: indice + 1, total: paginas.count)
                            .tag(indice)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))

                indicador
                    .padding(.bottom, 18)

                HStack(spacing: 12) {
                    if pagina > 0 {
                        Button("Atrás") {
                            withAnimation { pagina -= 1 }
                        }
                        .buttonStyle(EstiloBotonBorde(color: Tema.texto2))
                        .frame(width: 120)
                    }
                    Button(esUltima ? "Empezar" : "Siguiente") {
                        if esUltima {
                            alTerminar()
                        } else {
                            withAnimation { pagina += 1 }
                        }
                    }
                    .buttonStyle(EstiloBotonLleno(color: esUltima ? Tema.exito : Tema.acento))
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 12)
            }
        }
        .preferredColorScheme(.dark)
        .sensoryFeedback(.selection, trigger: pagina)
    }

    private var indicador: some View {
        HStack(spacing: 7) {
            ForEach(paginas.indices, id: \.self) { indice in
                Capsule()
                    .fill(indice == pagina ? paginas[pagina].color : Color.white.opacity(0.2))
                    .frame(width: indice == pagina ? 22 : 7, height: 7)
                    .animation(.spring(response: 0.35, dampingFraction: 0.8), value: pagina)
            }
        }
    }
}

struct PaginaTutorialView: View {
    let pagina: PaginaTutorial
    let numero: Int
    let total: Int

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                ZStack {
                    Circle()
                        .fill(pagina.color.opacity(0.16))
                        .frame(width: 120, height: 120)
                    Image(systemName: pagina.icono)
                        .font(.system(size: 52, weight: .bold))
                        .foregroundStyle(pagina.color)
                        .symbolEffect(.bounce, value: numero)
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 28)

                VStack(alignment: .leading, spacing: 10) {
                    Text("Paso \(numero) de \(total)")
                        .font(.system(.footnote, design: .rounded).weight(.semibold))
                        .foregroundStyle(pagina.color)
                    Text(pagina.titulo)
                        .font(.system(size: 32, weight: .heavy, design: .rounded))
                        .fixedSize(horizontal: false, vertical: true)
                    Text(pagina.texto)
                        .font(.system(.body, design: .rounded))
                        .foregroundStyle(Tema.texto2)
                        .fixedSize(horizontal: false, vertical: true)
                }

                VStack(alignment: .leading, spacing: 14) {
                    ForEach(pagina.puntos, id: \.self) { punto in
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(pagina.color)
                                .font(.body.weight(.semibold))
                            Text(punto)
                                .font(.system(.body, design: .rounded))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Tema.tarjeta))
                .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(Tema.borde, lineWidth: 1))
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 20)
        }
        .scrollIndicators(.hidden)
    }
}
