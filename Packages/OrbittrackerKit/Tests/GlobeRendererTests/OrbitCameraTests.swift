@testable import GlobeRenderer
import simd
import Testing

/// Prüft Drehrichtung, Zoom und die Grenzen der Kamera.
struct OrbitCameraTests {
    @Test func startsAboveGreenwich() {
        #expect(simd_distance(OrbitCamera.start.position, SIMD3(0, 0, 4.5)) < 1e-6)
    }

    @Test func stopsAtNorthLimit() {
        let camera = OrbitCamera.start.rotated(dragX: 0, dragY: 10000)
        #expect(camera.latitude == OrbitCamera.latitudeLimit)
    }

    @Test func stopsAtSouthLimit() {
        let camera = OrbitCamera.start.rotated(dragX: 0, dragY: -10000)
        #expect(camera.latitude == -OrbitCamera.latitudeLimit)
    }

    @Test func dragBackFromLimitRespondsImmediately() {
        let atLimit = OrbitCamera.start.rotated(dragX: 0, dragY: 10000)
        let back = atLimit.rotated(dragX: 0, dragY: -10)
        #expect(back.latitude < OrbitCamera.latitudeLimit)
    }

    @Test func dragRightShowsTheWest() {
        let camera = OrbitCamera.start.rotated(dragX: 100, dragY: 0)
        #expect(camera.longitude < 0)
    }

    @Test func longitudeWrapsAroundDateLine() {
        let camera = OrbitCamera(latitude: 0, longitude: 190, distance: 4.5)
        #expect(abs(camera.longitude - -170) < 1e-9)
    }

    @Test func zoomCannotEnterEarth() {
        let camera = OrbitCamera.start.zoomed(by: 1000)
        #expect(camera.distance == OrbitCamera.distanceRange.lowerBound)
    }

    @Test func zoomOutStopsAtMaximum() {
        let camera = OrbitCamera.start.zoomed(by: 0.001)
        #expect(camera.distance == OrbitCamera.distanceRange.upperBound)
    }

    @Test func zoomHalvesHeightAboveGround() {
        let camera = OrbitCamera(latitude: 0, longitude: 0, distance: 5).zoomed(by: 2)
        #expect(abs(camera.distance - 3) < 1e-9)
    }
}
