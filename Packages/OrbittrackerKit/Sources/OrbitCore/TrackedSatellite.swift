import Foundation
import SatelliteKit
import simd

/// Ein Satellit, dessen Position wir zu jedem Zeitpunkt berechnen können.
///
/// - Hält Name, Katalognummer und Bahnelemente eines Satelliten.
/// - Rechnet mit SGP4 aus, wo er zu einer Uhrzeit ist.
/// - Liefert einen vollen Umlauf als Punkte für den Bahnring.
/// - Fasst angedockte Module und Raumschiffe zu einem Objekt zusammen.
public struct TrackedSatellite: Sendable, Identifiable {
    public let name: String
    public let noradID: UInt
    /// Namen der Objekte, die an diesem angedockt sind, z. B. Sojus und Dragon an der ISS.
    public private(set) var dockedNames: [String] = []
    private let satellite: Satellite

    public var id: UInt { noradID }

    public init(elements: Elements) {
        name = elements.commonName
        noradID = elements.noradIndex
        // Einmal erzeugen und behalten: Das Erzeugen ist teurer als das Rechnen.
        satellite = Satellite(elements: elements)
    }

    /// Dauer eines Umlaufs in Minuten (ISS: gut 90 Minuten).
    public var periodMinutes: Double {
        2 * .pi / satellite.tle.n₀
    }

    /// Wo der Satellit zum Zeitpunkt `date` in der Szene ist.
    public func scenePosition(at date: Date) throws -> SIMD3<Float> {
        let ecef = EarthRotation.temeToECEF(try temePosition(at: date), siderealDegrees: EarthRotation.siderealDegrees(at: date))
        return SceneCoordinates.position(ecefKm: ecef)
    }

    /// Ein voller Umlauf ab `date` als Punkte in der Szene. Der erste Punkt ist die aktuelle Position.
    ///
    /// Alle Punkte werden mit der Erddrehung zum Zeitpunkt `date` umgerechnet. So entsteht die Bahn
    /// im Raum als geschlossener Ring. Würde jeder Punkt mit seiner eigenen Zeit umgerechnet, entstünde
    /// stattdessen die Spur über dem Boden, die sich nicht schließt, weil sich die Erde darunter weiterdreht.
    public func orbitPath(at date: Date, samples: Int = 180) throws -> [SIMD3<Float>] {
        let sidereal = EarthRotation.siderealDegrees(at: date)
        return try (0...samples).map { index in
            let offset = periodMinutes * 60 * Double(index) / Double(samples)
            let teme = try temePosition(at: date.addingTimeInterval(offset))
            return SceneCoordinates.position(ecefKm: EarthRotation.temeToECEF(teme, siderealDegrees: sidereal))
        }
    }

    /// Fasst Objekte zusammen, die zum Zeitpunkt `date` höchstens `toleranceKm` voneinander entfernt sind.
    ///
    /// CelesTrak führt angedockte Module und Raumschiffe als eigene Objekte mit fast derselben Bahn.
    /// Auf dem Globus lägen ihre Punkte genau übereinander. Es bleibt das Objekt mit der kleinsten
    /// Katalognummer (ISS: Sarja), die anderen landen in `dockedNames`.
    public static func mergingDocked(_ satellites: [TrackedSatellite], at date: Date, toleranceKm: Double = 10) -> [TrackedSatellite] {
        var result: [(satellite: TrackedSatellite, position: SIMD3<Double>?)] = []
        for satellite in satellites.sorted(by: { $0.noradID < $1.noradID }) {
            let position = try? satellite.temePosition(at: date)
            if let position, let index = result.firstIndex(where: { other in
                other.position.map { simd_distance($0, position) <= toleranceKm } ?? false
            }) {
                result[index].satellite.dockedNames.append(satellite.name)
            } else {
                result.append((satellite, position))
            }
        }
        return result.map(\.satellite)
    }

    /// SGP4-Position in km im TEME-System.
    private func temePosition(at date: Date) throws -> SIMD3<Double> {
        let position = try satellite.position(julianDays: date.julianDate)
        return SIMD3(position.x, position.y, position.z)
    }
}
