@testable import GlobeRenderer
import SceneKit
import Testing

/// Prüft, welches 3D-Modell ein Satellit bekommt und dass alle Modelle im Paket liegen und laden.
@MainActor
struct SatelliteModelCatalogTests {
    /// Bekannte Satelliten bekommen ihr eigenes Modell, Schwester-Satelliten ein ähnliches, alle anderen das Beispiel.
    @Test func knownSatellitesGetTheirModel() {
        expect(25544, "ISS (ZARYA)", gets: "iss", .exact)
        expect(20580, "HST", gets: "hubble", .exact)
        expect(41866, "GOES 16", gets: "goes", .exact)
        expect(36411, "EWS-G2 (GOES 15)", gets: "goes", .similar)
        expect(43013, "NOAA 20 (JPSS-1)", gets: "suomi_npp", .similar)
        expect(41884, "CYGFM05", gets: "cygnss", .exact)
        expect(48274, "CSS (TIANHE)", gets: "generic", .generic)
        expect(40105, "GPS BIIF-8  (PRN 03)", gets: "generic", .generic)
    }

    /// Jede Modelldatei liegt im Paket und lässt sich laden. Danach sitzt das Modell in der Mitte und hat
    /// die einheitliche Größe, die längste Seite liegt waagerecht.
    @Test(arguments: ["iss", "hubble", "swift", "fermi", "tess", "cygnss", "goes", "suomi_npp", "generic"])
    func modelLoads(fileName: String) async throws {
        let url = try #require(SatelliteModel(fileName: fileName, match: .exact, modelName: fileName).url)
        let scene = try await SatelliteModelScene.load(from: url)
        let pivot = try #require(scene.rootNode.childNode(withName: SatelliteModelScene.pivotName, recursively: false))
        let (low, high) = pivot.boundingBox
        let lowCorner = SIMD3<Float>(low)
        let highCorner = SIMD3<Float>(high)
        #expect(abs(simd_length(highCorner - lowCorner) - SatelliteModelScene.displaySize) < 0.01)
        #expect(simd_length(lowCorner + highCorner) < 0.01)
        // Die längste Seite liegt waagerecht (X).
        let size = highCorner - lowCorner
        #expect(size.x >= max(size.y, size.z) - 0.001)
    }

    /// Eine Drehung kommt am Modell in der Szene an.
    @Test func poseTurnsTheModel() async throws {
        let scene = try await SatelliteModelScene.load(from: #require(SatelliteModelCatalog.generic.url))
        let pose = ModelPose().rotated(dragX: 100, dragY: 20).zoomed(by: 2)
        SatelliteModelScene.apply(pose, to: scene)
        let pivot = try #require(scene.rootNode.childNode(withName: SatelliteModelScene.pivotName, recursively: false))
        #expect(abs(simd_dot(pivot.simdOrientation, pose.orientation)) > 0.9999)
        #expect(abs(pivot.simdScale.x - 2) < 1e-4)
    }

    /// Prüft Datei und Passgenauigkeit des Modells für einen Satelliten.
    private func expect(_ noradID: UInt, _ name: String, gets fileName: String, _ match: SatelliteModel.Match) {
        let model = SatelliteModelCatalog.model(noradID: noradID, name: name)
        #expect(model.fileName == fileName, "\(name)")
        #expect(model.match == match, "\(name)")
    }
}
