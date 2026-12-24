import Foundation
import SatelliteKit
import simd

/// Ein einzelner Satellit, dessen Position wir zu jeder Uhrzeit berechnen können.
///
/// - Hält Name, Katalognummer und Bahnelemente eines Satelliten.
/// - Rechnet mit SGP4 aus, wo er zu einer Uhrzeit ist.
/// - Liefert einen vollen Umlauf als Punkte für den Bahnring.
/// - Fasst angedockte Module und Raumschiffe zu einem Objekt zusammen.
///
/// `Identifiable` heißt: Jeder Satellit hat eine eindeutige `id`. SwiftUI braucht das für Listen.
public struct SatelliteTracker: Sendable, Identifiable {
    /// Name, z. B. „ISS (ZARYA)“.
    public let name: String
    /// NORAD-Katalognummer, eine weltweit eindeutige Nummer pro Objekt im All (ISS: 25544).
    public let noradID: UInt
    /// Namen der Objekte, die an diesem angedockt sind, z. B. Sojus und Dragon an der ISS.
    ///
    /// `public private(set)`: Von außen lesbar, ändern kann man es nur in dieser Datei.
    public private(set) var dockedNames: [String] = []
    /// Das Rechenobjekt von SatelliteKit, das die SGP4-Formeln kennt.
    let satellite: Satellite

    /// Die eindeutige Nummer für `Identifiable` ist die Katalognummer.
    public var id: UInt {
        noradID
    }

    /// Erzeugt den Satelliten aus den Bahnelementen von CelesTrak.
    public init(elements: Elements) {
        name = elements.commonName
        noradID = elements.noradIndex
        // Einmal erzeugen und behalten: Das Erzeugen ist teurer als das Rechnen.
        satellite = Satellite(elements: elements)
    }

    /// Dauer eines Umlaufs in Minuten (ISS: gut 90 Minuten).
    ///
    /// `n₀` ist die Winkelgeschwindigkeit in Bogenmaß pro Minute. Ein ganzer Kreis ist 2π.
    public var periodMinutes: Double {
        2 * .pi / satellite.tle.n₀
    }

    /// Wo der Satellit zum Zeitpunkt `date` in der Szene ist.
    ///
    /// Drei Schritte: SGP4 rechnen (TEME) → Erddrehung einrechnen (ECEF) → in die Szene setzen.
    public func scenePosition(at date: Date) throws -> SIMD3<Float> {
        let ecef = try EarthRotationCalculator.temeToECEF(
            temePosition(at: date),
            siderealDegrees: EarthRotationCalculator.siderealDegrees(at: date)
        )
        return ScenePositionConverter.position(ecefKm: ecef)
    }

    /// Ein voller Umlauf ab `date` als Punkte in der Szene. Der erste Punkt ist die aktuelle Position.
    ///
    /// Alle Punkte werden mit der Erddrehung zum Zeitpunkt `date` umgerechnet. So entsteht die Bahn
    /// im Raum als geschlossener Ring. Würde jeder Punkt mit seiner eigenen Zeit umgerechnet, entstünde
    /// stattdessen die Spur über dem Boden, die sich nicht schließt, weil sich die Erde darunter weiterdreht.
    ///
    /// - Parameter samples: in wie viele Stücke der Umlauf geteilt wird. Mehr Stücke = rundere Linie.
    public func orbitPath(at date: Date, samples: Int = 180) throws -> [SIMD3<Float>] {
        let sidereal = EarthRotationCalculator.siderealDegrees(at: date)
        // `(0...samples).map { … }` läuft von 0 bis `samples` und macht aus jeder Zahl einen Punkt.
        return try (0 ... samples).map { index in
            // Wie viele Sekunden nach `date` dieser Punkt liegt: ein Bruchteil der Umlaufzeit.
            let offset = periodMinutes * 60 * Double(index) / Double(samples)
            let teme = try temePosition(at: date.addingTimeInterval(offset))
            return ScenePositionConverter.position(ecefKm: EarthRotationCalculator.temeToECEF(teme, siderealDegrees: sidereal))
        }
    }

    /// Fasst Objekte zusammen, die zum Zeitpunkt `date` höchstens `toleranceKm` voneinander entfernt sind.
    ///
    /// CelesTrak führt angedockte Module und Raumschiffe als eigene Objekte mit fast derselben Bahn.
    /// Auf dem Globus lägen ihre Punkte genau übereinander. Es bleibt das Objekt mit der kleinsten
    /// Katalognummer (ISS: Sarja), die anderen landen in `dockedNames`.
    public static func mergingDocked(_ satellites: [SatelliteTracker], at date: Date, toleranceKm: Double = 10) -> [SatelliteTracker] {
        // Ergebnisliste. Jeder Eintrag ist ein Paar (Tupel) aus Satellit und seiner Position.
        var result: [(satellite: SatelliteTracker, position: SIMD3<Double>?)] = []
        // Nach Katalognummer sortiert durchgehen, damit die kleinste Nummer gewinnt.
        for satellite in satellites.sorted(by: { $0.noradID < $1.noradID }) {
            let position = try? satellite.temePosition(at: date)
            // Gibt es in der Ergebnisliste schon ein Objekt, das höchstens 10 km entfernt ist?
            // `firstIndex(where:)` sucht die erste Stelle, für die die Bedingung stimmt.
            if let position, let index = result.firstIndex(where: { other in
                other.position.map { simd_distance($0, position) <= toleranceKm } ?? false
            }) {
                // Ja: Dieser Satellit ist angedockt. Nur seinen Namen merken.
                result[index].satellite.dockedNames.append(satellite.name)
            } else {
                // Nein: eigenes Objekt.
                result.append((satellite, position))
            }
        }
        // Aus den Paaren nur die Satelliten zurückgeben.
        return result.map(\.satellite)
    }

    /// SGP4-Position in km im TEME-System.
    private func temePosition(at date: Date) throws -> SIMD3<Double> {
        let position = try satellite.position(julianDays: date.julianDate)
        return SIMD3(position.x, position.y, position.z)
    }
}
