import OrbitCore
import simd
import Testing

/// Prüft, dass Breite und Länge an der richtigen Stelle der Kugel landen.
///
/// So funktionieren Tests: `@Test` markiert eine Testfunktion, `#expect(…)` prüft, ob eine Aussage stimmt.
/// Stimmt sie nicht, schlägt der Test fehl. Starten mit `swift test` im Terminal oder ⌘U in Xcode.
struct ScenePositionConverterTests {
    /// Bekannte Orte landen an der erwarteten Stelle. `arguments` führt den Test einmal pro Zeile aus.
    @Test(arguments: [
        // Breite, Länge, erwartete Position
        (0.0, 0.0, SIMD3<Float>(0, 0, 1)), // Greenwich am Äquator
        (0.0, 90.0, SIMD3<Float>(1, 0, 0)), // 90° Ost
        (0.0, -90.0, SIMD3<Float>(-1, 0, 0)), // 90° West
        (0.0, 180.0, SIMD3<Float>(0, 0, -1)), // Datumsgrenze
        (90.0, 0.0, SIMD3<Float>(0, 1, 0)), // Nordpol
        (-90.0, 0.0, SIMD3<Float>(0, -1, 0)), // Südpol
    ])
    func mapsKnownPoints(latitude: Double, longitude: Double, expected: SIMD3<Float>) {
        let position = ScenePositionConverter.position(latitude: latitude, longitude: longitude)
        #expect(simd_distance(position, expected) < 1e-6)
    }

    /// Mit Radius 2 liegt der Punkt doppelt so weit von der Erdmitte weg.
    @Test func scalesWithRadius() {
        let position = ScenePositionConverter.position(latitude: 52.5, longitude: 13.4, radius: 2)
        #expect(abs(simd_length(position) - 2) < 1e-6)
    }
}
