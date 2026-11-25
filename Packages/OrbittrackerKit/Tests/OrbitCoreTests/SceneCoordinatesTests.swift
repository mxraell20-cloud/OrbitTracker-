import OrbitCore
import simd
import Testing

/// Prüft, dass Breite und Länge an der richtigen Stelle der Kugel landen.
struct SceneCoordinatesTests {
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
        let position = SceneCoordinates.position(latitude: latitude, longitude: longitude)
        #expect(simd_distance(position, expected) < 1e-6)
    }

    @Test func scalesWithRadius() {
        let position = SceneCoordinates.position(latitude: 52.5, longitude: 13.4, radius: 2)
        #expect(abs(simd_length(position) - 2) < 1e-6)
    }
}
