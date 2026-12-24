import CoreGraphics
@testable import GlobeRenderer
import OrbitCore
import simd
import Testing

/// Prüft Drehrichtung, Zoom und die Grenzen der Kamera.
///
/// So funktionieren Tests: `@Test` markiert eine Testfunktion, `#expect(…)` prüft, ob eine Aussage stimmt.
/// Stimmt sie nicht, schlägt der Test fehl. Starten mit `swift test` im Terminal oder ⌘U in Xcode.
struct GlobeCameraTests {
    /// Beim Start schaut die Kamera aus 4,5 Erdradien auf Greenwich am Äquator.
    @Test func startsAboveGreenwich() {
        #expect(simd_distance(GlobeCamera.start.position, SIMD3(0, 0, 4.5)) < 1e-6)
    }

    /// Über einem Ort: Die Kamera steht senkrecht über Berlin, im Startabstand.
    @Test func startsAboveGivenPlace() {
        let camera = GlobeCamera.above(GeoCoordinate(latitude: 52.5, longitude: 13.4))
        #expect(camera.latitude == 52.5)
        // Ungefähr gleich: Beim Umrechnen in −180…180 entstehen winzige Rundungsfehler.
        #expect(abs(camera.longitude - 13.4) < 1e-9)
        #expect(camera.distance == GlobeCamera.startDistance)
    }

    /// Ohne bekannten Ort bleibt die Grundstellung über Greenwich.
    @Test func withoutPlaceStaysAboveGreenwich() {
        #expect(GlobeCamera.above(nil) == GlobeCamera.start)
    }

    /// Ein Ort jenseits der 80°-Grenze (z. B. Spitzbergen-Nordspitze bei 81°) wird auf 80° begrenzt.
    @Test func startAboveFarNorthIsLimited() {
        let camera = GlobeCamera.above(GeoCoordinate(latitude: 85, longitude: 20))
        #expect(camera.latitude == GlobeCamera.latitudeLimit)
    }

    /// Weit nach unten wischen: Die Kamera bleibt bei 80° Nord stehen.
    @Test func stopsAtNorthLimit() {
        let camera = GlobeCamera.start.rotated(dragX: 0, dragY: 10000)
        #expect(camera.latitude == GlobeCamera.latitudeLimit)
    }

    /// Weit nach oben wischen: Die Kamera bleibt bei 80° Süd stehen.
    @Test func stopsAtSouthLimit() {
        let camera = GlobeCamera.start.rotated(dragX: 0, dragY: -10000)
        #expect(camera.latitude == -GlobeCamera.latitudeLimit)
    }

    /// Steht die Kamera an der Grenze, reagiert sie beim Zurückwischen sofort.
    @Test func dragBackFromLimitRespondsImmediately() {
        let atLimit = GlobeCamera.start.rotated(dragX: 0, dragY: 10000)
        let back = atLimit.rotated(dragX: 0, dragY: -10)
        #expect(back.latitude < GlobeCamera.latitudeLimit)
    }

    /// Nach rechts wischen: Die Kamera wandert nach Westen.
    @Test func dragRightShowsTheWest() {
        let camera = GlobeCamera.start.rotated(dragX: 100, dragY: 0)
        #expect(camera.longitude < 0)
    }

    /// 190° Ost gibt es nicht. Daraus wird 170° West.
    @Test func longitudeWrapsAroundDateLine() {
        let camera = GlobeCamera(latitude: 0, longitude: 190, distance: 4.5)
        #expect(abs(camera.longitude - -170) < 1e-9)
    }

    /// Sehr weit hineinzoomen: Die Kamera bleibt bei 1,3 Erdradien stehen.
    @Test func zoomCannotEnterEarth() {
        let camera = GlobeCamera.start.zoomed(by: 1000)
        #expect(camera.distance == GlobeCamera.distanceRange.lowerBound)
    }

    /// Sehr weit herauszoomen: Die Kamera bleibt bei 25 Erdradien stehen.
    @Test func zoomOutStopsAtMaximum() {
        let camera = GlobeCamera.start.zoomed(by: 0.001)
        #expect(camera.distance == GlobeCamera.distanceRange.upperBound)
    }

    /// Zentrieren auf einen Satelliten über Berlin: Er steht danach genau in der Bildmitte, der Zoom bleibt.
    @Test func centeringPutsSatelliteInTheMiddle() throws {
        let satellite = ScenePositionConverter.position(latitude: 52.5, longitude: 13.4, radius: 1.07)
        let camera = GlobeCamera.start.centered(on: satellite)
        let screen = CGSize(width: 400, height: 800)
        let point = try #require(SatelliteTapFinder.screenPoint(
            of: satellite, cameraPosition: camera.position, viewSize: screen
        ))
        #expect(abs(point.x - 200) < 0.1)
        #expect(abs(point.y - 400) < 0.1)
        #expect(camera.distance == GlobeCamera.startDistance)
    }

    /// Geostationäre Satelliten sind weiter weg als die Startkamera. Sie muss zurück, sonst läge er hinter ihr.
    @Test func centeringOnHighSatelliteMovesCameraBack() {
        let satellite = ScenePositionConverter.position(latitude: 0, longitude: -75, radius: 6.6)
        let camera = GlobeCamera.start.centered(on: satellite)
        #expect(camera.distance > 6.6 * 1.5)
        #expect(abs(camera.longitude - -75) < 0.001)
    }

    /// Die Kamerafahrt nimmt den kürzeren Weg über die Datumsgrenze: von 170° nach −170° über 180°.
    @Test func movingTakesTheShortWay() {
        let start = GlobeCamera(latitude: 0, longitude: 170, distance: 4)
        let target = GlobeCamera(latitude: 20, longitude: -170, distance: 6)
        let middle = start.moved(towards: target, progress: 0.5)
        #expect(abs(abs(middle.longitude) - 180) < 1e-9)
        #expect(abs(middle.latitude - 10) < 1e-9)
        #expect(abs(middle.distance - 5) < 1e-9)
        let end = start.moved(towards: target, progress: 1)
        #expect(abs(end.longitude - -170) < 1e-9)
    }

    /// Finger doppelt so weit spreizen halbiert die Höhe über dem Boden: 4 Erdradien Höhe werden 2.
    @Test func zoomHalvesHeightAboveGround() {
        let camera = GlobeCamera(latitude: 0, longitude: 0, distance: 5).zoomed(by: 2)
        #expect(abs(camera.distance - 3) < 1e-9)
    }
}
