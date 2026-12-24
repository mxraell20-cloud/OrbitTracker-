import CoreGraphics
@testable import GlobeRenderer
import simd
import Testing

/// Prüft, wo Satelliten auf dem Bildschirm erscheinen und welcher beim Antippen gewählt wird.
struct SatelliteTapFinderTests {
    /// Kamera 5 Erdradien vor Greenwich, Bildschirm im Hochformat wie ein iPhone.
    private let camera = SIMD3<Float>(0, 0, 5)
    private let screen = CGSize(width: 400, height: 800)

    /// Die Erdmitte erscheint genau in der Bildschirmmitte.
    @Test func earthCenterIsScreenCenter() throws {
        let point = try #require(SatelliteTapFinder.screenPoint(of: .zero, cameraPosition: camera, viewSize: screen))
        #expect(abs(point.x - 200) < 0.01)
        #expect(abs(point.y - 400) < 0.01)
    }

    /// Norden (+Y) ist oben, Osten (+X) ist rechts, so wie man auf die Erde schaut.
    @Test func northIsUpAndEastIsRight() throws {
        let north = try #require(SatelliteTapFinder.screenPoint(of: SIMD3(0, 1, 0), cameraPosition: camera, viewSize: screen))
        let east = try #require(SatelliteTapFinder.screenPoint(of: SIMD3(1, 0, 0), cameraPosition: camera, viewSize: screen))
        #expect(north.y < 400)
        #expect(east.x > 200)
    }

    /// Bei 60° Öffnungswinkel liegt ein Punkt unter 30° schräg nach oben genau am oberen Bildrand.
    @Test func fieldOfViewReachesTheEdge() throws {
        let edge = SIMD3<Float>(0, 5 * tan(Float.pi / 6), 0)
        let point = try #require(SatelliteTapFinder.screenPoint(of: edge, cameraPosition: camera, viewSize: screen))
        #expect(abs(point.y) < 0.5)
    }

    /// Ein Satellit genau hinter der Erde ist verdeckt, einer vor ihr oder daneben nicht.
    @Test func earthHidesWhatIsBehindIt() {
        #expect(SatelliteTapFinder.isHiddenBehindEarth(SIMD3(0, 0, -1.1), cameraPosition: camera))
        #expect(!SatelliteTapFinder.isHiddenBehindEarth(SIMD3(0, 0, 1.1), cameraPosition: camera))
        #expect(!SatelliteTapFinder.isHiddenBehindEarth(SIMD3(1.5, 0, -1), cameraPosition: camera))
    }

    /// Gewählt wird der nächste sichtbare Satellit im Umkreis, nicht der verdeckte und nicht einer zu weit weg.
    @Test func picksNearestVisibleSatellite() {
        let positions: [UInt: SIMD3<Float>] = [
            1: SIMD3(0, 0, -1.1), // hinter der Erde, genau unter dem Finger
            2: SIMD3(0.02, 0, 1.1), // vor der Erde, knapp neben dem Finger
            3: SIMD3(0.5, 0, 1.1), // vor der Erde, aber weit weg
        ]
        let tap = CGPoint(x: 200, y: 400)
        #expect(SatelliteTapFinder.nearestSatellite(to: tap, positions: positions, cameraPosition: camera, viewSize: screen) == 2)
    }

    /// Liegt ein bevorzugter Satellit (ISS) fast an derselben Stelle wie ein anderer, gewinnt er.
    @Test func preferredSatelliteWinsCloseCalls() {
        let positions: [UInt: SIMD3<Float>] = [
            25544: SIMD3(0.01, 0, 1.1), // ISS, ein paar Punkte neben dem Finger
            67683: SIMD3(0, 0, 1.1), // Kleinsatellit genau unter dem Finger
        ]
        let tap = CGPoint(x: 200, y: 400)
        let picked = SatelliteTapFinder.nearestSatellite(
            to: tap, positions: positions, preferredIDs: [25544], cameraPosition: camera, viewSize: screen
        )
        #expect(picked == 25544)
    }

    /// Tippen ins Leere wählt nichts.
    @Test func tapFarAwayPicksNothing() {
        let positions: [UInt: SIMD3<Float>] = [2: SIMD3(0, 0, 1.1)]
        let tap = CGPoint(x: 20, y: 20)
        #expect(SatelliteTapFinder.nearestSatellite(to: tap, positions: positions, cameraPosition: camera, viewSize: screen) == nil)
    }
}
