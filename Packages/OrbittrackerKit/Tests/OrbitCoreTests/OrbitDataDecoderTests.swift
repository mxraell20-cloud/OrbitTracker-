import Foundation
@testable import OrbitCore
import SatelliteKit
import Testing

/// Prüft, dass CelesTrak-JSON richtig gelesen wird und die ISS-Bahn plausibel ist.
///
/// So funktionieren Tests: `@Test` markiert eine Testfunktion, `#expect(…)` prüft, ob eine Aussage stimmt.
/// Stimmt sie nicht, schlägt der Test fehl. Starten mit `swift test` im Terminal oder ⌘U in Xcode.
struct OrbitDataDecoderTests {
    /// Die ISS-Testdatei wird richtig gelesen: ein Eintrag mit Nummer 25544 und Namen.
    @Test func decodesISSFromCelesTrakJSON() throws {
        let elements = try OrbitDataDecoder.decode(fixture("iss-omm"))

        #expect(elements.count == 1)
        #expect(elements[0].noradIndex == 25544)
        #expect(elements[0].commonName == "ISS (ZARYA)")
    }

    /// Grobe Plausibilitätsprüfung: Die ISS kreist etwa 400 km über der Erde.
    /// Genaue Referenzwerte (Vallado-Testset) folgen in Phase 1.
    @Test func propagatesISSToPlausibleRadius() throws {
        let iss = try Satellite(elements: #require(OrbitDataDecoder.decode(fixture("iss-omm")).first))

        let radiusKm = try iss.position(minsAfterEpoch: 0).magnitude()

        #expect((6600 ... 6900).contains(radiusKm))
    }
}
