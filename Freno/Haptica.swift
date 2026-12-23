import CoreHaptics
import Foundation

/// Vibración que sube al inhalar y baja al exhalar, para respirar sin mirar la pantalla.
@MainActor
final class Haptica {
    private var motor: CHHapticEngine?
    private var reproductor: CHHapticAdvancedPatternPlayer?

    func respirar(desde t: Double, _ ritmo: any Ritmo) {
        parar()
        guard Ajustes.vibrar, CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        let queda = ritmo.total - t
        guard queda > 0.5 else { return }
        do {
            let motor = try CHHapticEngine()
            motor.isAutoShutdownEnabled = true
            try motor.start()
            let jugador = try motor.makeAdvancedPlayer(with: patron(desde: t, ritmo))
            try jugador.start(atTime: CHHapticTimeImmediate)
            self.motor = motor
            reproductor = jugador
        } catch {
            parar()
        }
    }

    func parar() {
        try? reproductor?.stop(atTime: CHHapticTimeImmediate)
        reproductor = nil
        motor?.stop(completionHandler: nil)
        motor = nil
    }

    private func patron(desde t: Double, _ r: any Ritmo) throws -> CHHapticPattern {
        var eventos: [CHHapticEvent] = []
        var curvas: [CHHapticParameterCurve] = []
        // Tramos de 2 s: una curva admite pocos puntos y así queda fina.
        let tramo = 2.0
        var inicio = 0.0
        let queda = r.total - t
        while inicio < queda {
            let largo = min(tramo, queda - inicio)
            eventos.append(CHHapticEvent(
                eventType: .hapticContinuous,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: 1),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.12)
                ],
                relativeTime: inicio, duration: largo
            ))
            let puntos = (0...6).map { i -> CHHapticParameterCurve.ControlPoint in
                let dt = largo * Double(i) / 6
                let fuerza = 0.42 * r.fuerza(t + inicio + dt)
                return CHHapticParameterCurve.ControlPoint(relativeTime: dt, value: Float(fuerza))
            }
            curvas.append(CHHapticParameterCurve(
                parameterID: .hapticIntensityControl, controlPoints: puntos, relativeTime: inicio
            ))
            inicio += tramo
        }
        return try CHHapticPattern(events: eventos, parameterCurves: curvas)
    }
}
