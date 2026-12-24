import Foundation
import simd

/// Wie ein 3D-Modell in der Detailansicht gerade gedreht und vergrößert ist.
///
/// - Dreht nach links und rechts ohne Grenze, nach oben und unten höchstens 90°.
/// - Vergrößert höchstens 5-fach und verkleinert höchstens auf die Hälfte.
///
/// Funktioniert wie `GlobeCamera`: Drehen und Zoomen geben jeweils einen neuen Wert zurück.
struct ModelPose: Equatable {
    /// Drehung in Grad pro Bildschirmpunkt. Einmal über die Breite eines iPhones wischen dreht etwa 200°.
    static let degreesPerPoint = 0.5
    /// Weiteste Neigung. Mehr würde das Modell auf den Kopf stellen.
    static let tiltLimit = 90.0
    static let zoomRange = 0.5 ... 5.0

    /// Drehung um die senkrechte Achse in Grad.
    private(set) var turn = 0.0
    /// Neigung nach vorn oder hinten in Grad.
    private(set) var tilt = 0.0
    private(set) var zoom = 1.0

    /// Drehung als Quaternion, das Format, in dem RealityKit Drehungen speichert.
    var orientation: simd_quatf {
        let turning = simd_quatf(angle: Float(turn * .pi / 180), axis: SIMD3(0, 1, 0))
        let tilting = simd_quatf(angle: Float(tilt * .pi / 180), axis: SIMD3(1, 0, 0))
        // Erst drehen, dann neigen. Gerechnet wird von rechts nach links.
        return tilting * turning
    }

    /// Dreht um eine Fingerbewegung in Bildschirmpunkten. Die Vorderseite folgt dem Finger.
    func rotated(dragX: Double, dragY: Double) -> ModelPose {
        var result = self
        result.turn = (turn + dragX * Self.degreesPerPoint).truncatingRemainder(dividingBy: 360)
        result.tilt = min(max(tilt + dragY * Self.degreesPerPoint, -Self.tiltLimit), Self.tiltLimit)
        return result
    }

    /// Vergrößert um einen Pinch-Faktor: 2 heißt Finger doppelt so weit auseinander.
    func zoomed(by magnification: Double) -> ModelPose {
        guard magnification > 0 else { return self }
        var result = self
        result.zoom = min(max(zoom * magnification, Self.zoomRange.lowerBound), Self.zoomRange.upperBound)
        return result
    }
}
