import Foundation
@testable import OrbitCore
import SatelliteKit
import simd
import Testing

/// Prüft ISS-Position, Umlaufzeit, Bahnring und das Zusammenfassen angedockter Objekte.
///
/// So funktionieren Tests: `@Test` markiert eine Testfunktion, `#expect(…)` prüft, ob eine Aussage stimmt.
/// Stimmt sie nicht, schlägt der Test fehl. Starten mit `swift test` im Terminal oder ⌘U in Xcode.
struct SatelliteTrackerTests {
    /// Ein ISS-Umlauf dauert 90 bis 95 Minuten.
    @Test func issOrbitsAboutNinetyMinutes() throws {
        let iss = try loadISS()
        #expect((90 ... 95).contains(iss.periodMinutes))
    }

    /// Die ISS fliegt 350 bis 500 km über dem Boden.
    @Test func issIsAFewHundredKilometersUp() throws {
        let position = try loadISS().scenePosition(at: issEpoch())
        let heightKm = (Double(simd_length(position)) - 1) * ScenePositionConverter.earthRadiusKm
        #expect((350 ... 500).contains(heightKm))
    }

    /// Unsere Umrechnung muss dieselbe Länge ergeben wie die von SatelliteKit.
    @Test func longitudeMatchesSatelliteKit() throws {
        let elements = try #require(OrbitDataDecoder.decode(fixture("iss-omm")).first)
        let date = try issEpoch().addingTimeInterval(1234)

        let scene = try SatelliteTracker(elements: elements).scenePosition(at: date)
        // In der Szene: +Z ist Länge 0°, +X ist 90° Ost.
        let ourLongitude = atan2(Double(scene.x), Double(scene.z)) * 180 / .pi

        let teme = try Satellite(elements: elements).position(julianDays: date.julianDate)
        let theirLongitude = eci2geo(julianDays: date.julianDate, celestial: teme).lon

        let difference = abs((ourLongitude - theirLongitude + 540).truncatingRemainder(dividingBy: 360) - 180)
        #expect(difference < 0.01)
    }

    /// Der Bahnring beginnt beim Satelliten und schließt sich nach einem Umlauf.
    @Test func orbitPathStartsAtSatelliteAndCloses() throws {
        let iss = try loadISS()
        let date = try issEpoch()

        let path = try iss.orbitPath(at: date)

        #expect(try simd_distance(path[0], iss.scenePosition(at: date)) < 1e-5)
        // Nach einem Umlauf ist die ISS fast wieder am Anfang. Kleine Abweichung durch Bahnstörungen.
        #expect(simd_distance(path[0], path[path.count - 1]) < 0.02)
    }

    /// Ein angedocktes Raumschiff hat fast dieselbe Bahn wie die ISS und wird zu ihr gezählt.
    /// Ein Satellit eine Viertelbahn weiter bleibt ein eigenes Objekt.
    @Test func mergesDockedObjects() throws {
        let satellites = try [
            variant(noradID: 100_882, name: "CREW DRAGON 13"),
            variant(noradID: 25544, name: "ISS (ZARYA)"),
            variant(noradID: 99999, name: "WEIT WEG", meanAnomalyOffset: 90),
        ]

        let merged = try SatelliteTracker.mergingDocked(satellites, at: issEpoch())

        #expect(merged.map(\.noradID) == [25544, 99999])
        #expect(merged[0].dockedNames == ["CREW DRAGON 13"])
        #expect(merged[1].dockedNames.isEmpty)
    }

    /// Die ISS-Bahnelemente mit anderer Katalognummer, anderem Namen und optional weiter auf der Bahn.
    private func variant(noradID: Int, name: String, meanAnomalyOffset: Double = 0) throws -> SatelliteTracker {
        var objects = try #require(JSONSerialization.jsonObject(with: fixture("iss-omm")) as? [[String: Any]])
        objects[0]["NORAD_CAT_ID"] = noradID
        objects[0]["OBJECT_NAME"] = name
        objects[0]["MEAN_ANOMALY"] = try #require(objects[0]["MEAN_ANOMALY"] as? Double) + meanAnomalyOffset
        let data = try JSONSerialization.data(withJSONObject: [objects[0]])
        return try SatelliteTracker(elements: #require(OrbitDataDecoder.decode(data).first))
    }

    /// Lädt die ISS aus den Testdaten.
    private func loadISS() throws -> SatelliteTracker {
        try SatelliteTracker(elements: #require(OrbitDataDecoder.decode(fixture("iss-omm")).first))
    }

    /// Der Zeitpunkt, für den die ISS-Testdaten gelten („Epoch“).
    private func issEpoch() throws -> Date {
        let elements = try #require(OrbitDataDecoder.decode(fixture("iss-omm")).first)
        return Date(julianDate: elements.t₀ + JD.epoch1950)
    }
}
