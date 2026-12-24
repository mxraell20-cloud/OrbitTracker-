import Foundation
@testable import OrbitCore
import SatelliteKit
import Testing

/// Prüft die Werte der Detailansicht mit echten ISS-Bahndaten.
///
/// Die erwarteten Bereiche sind bekannte Werte der ISS: rund 400 km hoch, 7,7 km/s schnell, 51,6° geneigt.
struct SatelliteDetailsTests {
    /// Höhe, Geschwindigkeit und Neigung passen zur ISS.
    @Test func issValuesAreRealistic() throws {
        let (iss, epoch) = try loadISS()
        let details = try iss.details(at: epoch.addingTimeInterval(600))

        #expect((350 ... 500).contains(details.altitudeKm))
        #expect((7.5 ... 7.8).contains(details.speedKmPerSecond))
        #expect(abs(details.inclinationDegrees - 51.6) < 0.2)
        #expect((-51.7 ... 51.7).contains(details.latitude))
        #expect((-180 ... 180).contains(details.longitude))
        #expect(details.orbitClass == .low)
    }

    /// Niedrigster und höchster Punkt liegen nah beieinander, weil die ISS-Bahn fast ein Kreis ist.
    @Test func issPerigeeAndApogeeAreClose() throws {
        let details = try loadISS().tracker.details(at: loadISS().epoch)
        #expect(details.perigeeKm < details.apogeeKm)
        #expect(details.apogeeKm - details.perigeeKm < 30)
        #expect((350 ... 500).contains(details.perigeeKm))
    }

    /// Kennung, Startjahr und Datenalter kommen aus den Bahnelementen.
    @Test func issIdentityAndDataAge() throws {
        let (iss, epoch) = try loadISS()
        let details = try iss.details(at: epoch)

        #expect(details.internationalDesignator == "1998-067A")
        #expect(details.launchYear == 1998)
        #expect(abs(details.dataAge(at: epoch.addingTimeInterval(3600)) - 3600) < 1)
    }

    /// Die Bahnart wird nach Höhe und Form richtig erkannt.
    @Test func orbitClassFollowsAltitudeAndShape() {
        #expect(OrbitClass(meanAltitudeKm: 420, eccentricity: 0.001) == .low)
        #expect(OrbitClass(meanAltitudeKm: 20200, eccentricity: 0.01) == .medium)
        #expect(OrbitClass(meanAltitudeKm: 35786, eccentricity: 0.0002) == .geostationary)
        #expect(OrbitClass(meanAltitudeKm: 60000, eccentricity: 0.1) == .high)
        #expect(OrbitClass(meanAltitudeKm: 26000, eccentricity: 0.7) == .elliptical)
    }

    /// Startjahr aus langer und alter, kurzer Kennung.
    @Test func launchYearFromDesignator() {
        #expect(SatelliteTracker.launchYear(from: "2022-073A") == 2022)
        #expect(SatelliteTracker.launchYear(from: "98067A") == 1998)
        #expect(SatelliteTracker.launchYear(from: "19029A") == 2019)
        #expect(SatelliteTracker.launchYear(from: "") == nil)
        // Von der ISS ausgesetzt: Kennung der ISS, aber nicht ihr Startjahr.
        #expect(SatelliteTracker.launchYear(from: "1998-067YA") == nil)
    }

    /// Lädt die ISS aus den Testdaten, zusammen mit dem Zeitpunkt, für den die Daten gelten.
    private func loadISS() throws -> (tracker: SatelliteTracker, epoch: Date) {
        let elements = try #require(OrbitDataDecoder.decode(fixture("iss-omm")).first)
        return (SatelliteTracker(elements: elements), Date(julianDate: elements.t₀ + JD.epoch1950))
    }
}
