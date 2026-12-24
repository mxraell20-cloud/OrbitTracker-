@testable import GlobeRenderer
import RealityKit
import simd
import Testing

/// Prüft Gitter, Ländergrenzen, anpassbare Bahnring-Schläuche und den Atmosphärenrand.
///
/// So funktionieren Tests: `@Test` markiert eine Testfunktion, `#expect(…)` prüft, ob eine Aussage stimmt.
/// Stimmt sie nicht, schlägt der Test fehl. Starten mit `swift test` im Terminal oder ⌘U in Xcode.
///
/// `@MainActor`: RealityKit-Objekte dürfen nur auf dem Haupt-Thread gebaut werden, auch in Tests.
@MainActor
struct MapLinesBuilderTests {
    /// Das Gitter umspannt die ganze Erde knapp über den Wolken: von Rand zu Rand gut 2 Erdradien breit.
    @Test func gridWrapsTheWholeEarth() throws {
        let grid = try MapLinesBuilder.makeGrid()
        let width = grid.visualBounds(relativeTo: nil).extents.x
        let expected = Float(2 * MapLinesBuilder.radius)
        #expect(abs(width - expected) < 0.02)
    }

    /// Die Grenzen laden aus dem App-Paket und liegen alle auf der Kugel mit `MapLinesBuilder.radius`.
    @Test func bordersLieOnTheSphere() throws {
        let borders = try MapLinesBuilder.makeBorders()
        let bounds = borders.visualBounds(relativeTo: nil)
        // Kein Punkt darf weiter von der Mitte weg sein als Radius plus Linienstärke.
        let limit = Float(MapLinesBuilder.radius) + MapLinesBuilder.borderThickness + 0.001
        #expect(simd_reduce_max(simd_abs(bounds.max)) <= limit)
        #expect(simd_reduce_max(simd_abs(bounds.min)) <= limit)
        // Und es gibt wirklich Grenzen: Sie reichen von Westen (Amerika) bis Osten (Asien).
        #expect(bounds.extents.x > 1.5)
    }

    /// Zwei getrennte Linien werden nicht miteinander verbunden: Die Form bleibt so groß wie die Linien selbst.
    @Test func separateLinesStaySeparate() throws {
        let left: [SIMD3<Float>] = [SIMD3(-1, 0, 1), SIMD3(-0.9, 0, 1)]
        let right: [SIMD3<Float>] = [SIMD3(0.9, 0, 1), SIMD3(1, 0, 1)]
        let tube = try AdjustableTube(lines: [left, right], radius: 0.01, sides: 4)
        // Wären die Linien verbunden, gäbe es Dreiecke quer durch die Mitte. Zählen lässt sich das über
        // die Zahl der Dreiecks-Ecken: 2 Linien × 1 Abschnitt × 4 Seiten × 2 Dreiecke × 3 Ecken = 48.
        #expect(tube.indexCount == 48)
        // Und die Form reicht nur von Linie zu Linie, nicht weiter.
        #expect(tube.resource.bounds.extents.x < 2.1)
    }

    /// Ein Bahnring wird dünner, wenn man ihm kleinere Dicken gibt, ohne dass er neu gebaut wird.
    @Test func adjustableTubeChangesThickness() throws {
        let line: [SIMD3<Float>] = [SIMD3(0, 0, 2), SIMD3(1, 0, 2), SIMD3(2, 0, 2)]
        let tube = try AdjustableTube(points: line, radius: 0.1)
        // Die Linie verläuft entlang x. Quer dazu (y) misst der Schlauch etwas weniger als zweimal seine Dicke,
        // weil seine 6 Ecken nicht genau oben und unten liegen.
        let thick = tube.resource.bounds.extents.y
        #expect(thick > 0.15 && thick <= 0.2)

        // Ein Zehntel der Dicke: Der Schlauch ist danach zehnmal so schmal.
        tube.setRadii([0.01, 0.01, 0.01])
        #expect(abs(tube.resource.bounds.extents.y - thick / 10) < 1e-4)
    }

    /// Aus doppeltem Erdradius Abstand muss die Scheibe 2 / √3 ≈ 1,155-mal so groß sein wie die Erde,
    /// damit ihr Innenkreis genau am Erdrand liegt.
    @Test func atmosphereDiscMatchesEarthEdge() throws {
        let disc = try AtmosphereGlowBuilder.make()
        AtmosphereGlowBuilder.follow(disc, cameraPosition: SIMD3(0, 0, 2))
        let expected = 2 * (2 / Float(3).squareRoot()) * (1 + AtmosphereGlowBuilder.glowWidth)
        #expect(abs(disc.scale.x - expected) < 1e-4)
    }
}
