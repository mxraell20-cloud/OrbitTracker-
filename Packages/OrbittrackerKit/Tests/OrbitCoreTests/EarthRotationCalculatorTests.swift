import Foundation
import OrbitCore
import simd
import Testing

/// Prüft die Umrechnung TEME → ECEF → Szene und die Drehung der Bahnringe.
///
/// So funktionieren Tests: `@Test` markiert eine Testfunktion, `#expect(…)` prüft, ob eine Aussage stimmt.
/// Stimmt sie nicht, schlägt der Test fehl. Starten mit `swift test` im Terminal oder ⌘U in Xcode.
struct EarthRotationCalculatorTests {
    /// Dreht sich die Erde um 90°, liegt ein fester Punkt im Raum danach über 90° West.
    @Test func inertialPointMovesWestAsEarthTurns() {
        let ecef = EarthRotationCalculator.temeToECEF(SIMD3(1, 0, 0), siderealDegrees: 90)
        #expect(simd_distance(ecef, SIMD3(0, -1, 0)) < 1e-12)
    }

    /// Beispiel aus Vallado et al. (2006), „Revisiting Spacetrack Report #3", Abschnitt TEME.
    /// Der Sollwert enthält Polbewegung und UT1, die wir weglassen. Deshalb 1 km Toleranz.
    @Test func matchesValladoExample() throws {
        var components = DateComponents(year: 2004, month: 4, day: 6, hour: 7, minute: 51, second: 28)
        components.nanosecond = 386_009_000
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "UTC"))
        let date = try #require(calendar.date(from: components))

        let teme = SIMD3(5094.18016210, 6127.64465950, 6380.34453270)
        let expected = SIMD3(-1033.4793830, 7901.2952754, 6380.3565958)

        let ecef = EarthRotationCalculator.temeToECEF(teme, siderealDegrees: EarthRotationCalculator.siderealDegrees(at: date))
        #expect(simd_distance(ecef, expected) < 1)
    }

    /// Ein fester Punkt im Raum, eine Stunde später umgerechnet, liegt dort, wo die Szenendrehung ihn hinbringt.
    @Test func sceneRotationFollowsEarthRotation() {
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let end = start.addingTimeInterval(3600)
        let teme = SIMD3(5094.0, 6127.0, 6380.0)

        let siderealStart = EarthRotationCalculator.siderealDegrees(at: start)
        let siderealEnd = EarthRotationCalculator.siderealDegrees(at: end)
        let before = ScenePositionConverter.position(ecefKm: EarthRotationCalculator.temeToECEF(teme, siderealDegrees: siderealStart))
        let after = ScenePositionConverter.position(ecefKm: EarthRotationCalculator.temeToECEF(teme, siderealDegrees: siderealEnd))

        let rotated = EarthRotationCalculator.sceneRotation(from: start, to: end).act(before)
        #expect(simd_distance(rotated, after) < 1e-5)
        // Zur Kontrolle, dass sich überhaupt etwas bewegt hat: 15° bei 1,6 Erdradien.
        #expect(simd_distance(before, after) > 0.3)
    }

    /// Die drei ECEF-Achsen landen auf den richtigen Achsen der Szene.
    @Test func mapsECEFAxesIntoScene() {
        let radius = ScenePositionConverter.earthRadiusKm
        #expect(ScenePositionConverter.position(ecefKm: SIMD3(radius, 0, 0)) == SIMD3(0, 0, 1))
        #expect(ScenePositionConverter.position(ecefKm: SIMD3(0, radius, 0)) == SIMD3(1, 0, 0))
        #expect(ScenePositionConverter.position(ecefKm: SIMD3(0, 0, radius)) == SIMD3(0, 1, 0))
    }
}
