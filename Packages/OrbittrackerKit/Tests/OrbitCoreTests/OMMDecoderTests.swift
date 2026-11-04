import Foundation
@testable import OrbitCore
import SatelliteKit
import Testing

struct OMMDecoderTests {
    @Test func decodesISSFromCelesTrakJSON() throws {
        let elements = try OMMDecoder.decode(fixture("iss-omm"))

        #expect(elements.count == 1)
        #expect(elements[0].noradIndex == 25544)
        #expect(elements[0].commonName == "ISS (ZARYA)")
    }

    /// Grobe Plausibilitätsprüfung: Die ISS kreist etwa 400 km über der Erde.
    /// Genaue Referenzwerte (Vallado-Testset) folgen in Phase 1.
    @Test func propagatesISSToPlausibleRadius() throws {
        let iss = try Satellite(elements: #require(OMMDecoder.decode(fixture("iss-omm")).first))

        let radiusKm = try iss.position(minsAfterEpoch: 0).magnitude()

        #expect((6_600 ... 6_900).contains(radiusKm))
    }

    private func fixture(_ name: String) throws -> Data {
        let url = try #require(Bundle.module.url(forResource: name, withExtension: "json", subdirectory: "Fixtures"))
        return try Data(contentsOf: url)
    }
}
