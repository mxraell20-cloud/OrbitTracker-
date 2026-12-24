import Foundation
import SatelliteKit
import simd

/// Rechnet aus, wie weit sich die Erde gedreht hat, und dreht Positionen entsprechend mit.
///
/// - Sagt, wie weit sich die Erde zu einer Uhrzeit gedreht hat (Sternzeit).
/// - Rechnet SGP4-Positionen (TEME) in erdfeste Positionen (ECEF) um.
/// - Sagt, wie weit sich ein Bahnring in der Szene mitdrehen muss.
///
/// Warum das nötig ist: Die Bahnberechnung (SGP4) liefert Positionen in einem System, das fest
/// zu den Sternen steht. Die Erde dreht sich darunter weg. Ohne Umrechnung stünde ein Satellit
/// über dem falschen Land.
///
/// Die beiden Systeme:
/// - TEME: SGP4 rechnet hier. Die Achsen stehen fest zu den Sternen, die Erde dreht sich darunter.
/// - ECEF: Die Achsen drehen sich mit der Erde. x zeigt auf Breite 0° / Länge 0°, z zum Nordpol.
public enum EarthRotationCalculator {
    /// Wie weit sich die Erde gerade gedreht hat (Sternzeit, GMST), in Grad.
    ///
    /// Die Rechnung selbst kommt aus SatelliteKit. `julianDate` ist eine Zählung der Tage, wie
    /// Astronomen sie benutzen.
    public static func siderealDegrees(at date: Date) -> Double {
        zeroMeanSiderealTime(julianDate: date.julianDate)
    }

    /// Dreht eine TEME-Position um die Erdachse in erdfeste Koordinaten (ECEF).
    ///
    /// Das ist eine Drehung um die z-Achse (Erdachse) um den Winkel der Sternzeit.
    /// z bleibt dabei gleich, x und y werden gedreht.
    /// Polbewegung und die Abweichung von UTC zu UT1 lassen wir weg. Der Fehler bleibt unter 1 km.
    public static func temeToECEF(_ teme: SIMD3<Double>, siderealDegrees: Double) -> SIMD3<Double> {
        // Grad in Bogenmaß umrechnen.
        let angle = siderealDegrees * .pi / 180
        // Drehmatrix um die z-Achse, ausgeschrieben.
        return SIMD3(
            cos(angle) * teme.x + sin(angle) * teme.y,
            -sin(angle) * teme.x + cos(angle) * teme.y,
            teme.z
        )
    }

    /// Wie weit sich alles, was im Raum stillsteht, in der Szene von `start` bis `end` mitdreht.
    ///
    /// Die Szene dreht sich mit der Erde. Ein Bahnring steht aber fast fest zu den Sternen und wandert
    /// deshalb in der Szene langsam um die Nordachse (+Y) nach Westen, rund 15° pro Stunde.
    ///
    /// Das Ergebnis ist ein Quaternion (`simd_quatf`): so speichert RealityKit Drehungen.
    /// Man kann es sich als „Drehachse plus Winkel“ vorstellen.
    public static func sceneRotation(from start: Date, to end: Date) -> simd_quatf {
        let degrees = siderealDegrees(at: end) - siderealDegrees(at: start)
        // Minus, weil sich der Ring gegen die Erddrehung bewegt. Achse (0, 1, 0) ist die Nordachse.
        return simd_quatf(angle: Float(-degrees * .pi / 180), axis: SIMD3(0, 1, 0))
    }
}
