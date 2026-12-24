import OrbitCore
import RealityKit
import simd

/// Zeichnet den eigenen Standort als blauen Punkt auf die Erde.
///
/// - Baut einmal einen blauen Punkt mit weißem Rand.
/// - Setzt ihn auf den Ort, den das Gerät meldet, und blendet ihn aus, wenn es keinen gibt.
/// - Hält den Punkt beim Zoomen gleich groß auf dem Bildschirm, wie die Satellitenpunkte.
@MainActor
enum UserLocationMarker {
    /// Name, unter dem `GlobeView` den Punkt wiederfindet.
    static let name = "UserLocation"

    /// Größe als Winkel (Radius / Abstand zur Kamera), wie bei `SatelliteDrawer.markerSize`.
    /// Etwas größer als ein Satellitenpunkt, damit man ihn leicht findet.
    static let size: Float = 0.008

    /// Abstand zur Erdmitte: über Wolken und Gitterlinien, damit nichts den Punkt verdeckt.
    static let radius = 1.015

    /// Baut den Punkt: eine blaue Kugel in einer etwas größeren weißen Kugel (der Rand).
    static func make() -> Entity {
        let marker = Entity()
        marker.name = name
        // Am Anfang unsichtbar, bis ein Standort da ist.
        marker.isEnabled = false

        let sphere = MeshResource.generateSphere(radius: 1)
        // `UnlitMaterial` leuchtet selbst: Der Punkt ist auch auf der Nachtseite gut zu sehen.
        let border = ModelEntity(mesh: sphere, materials: [UnlitMaterial(color: .white)])
        let center = ModelEntity(mesh: sphere, materials: [UnlitMaterial(color: .systemBlue)])
        // Die blaue Kugel ist kleiner und liegt ein Stück näher an der Kamera, siehe `update`.
        center.scale = SIMD3(repeating: 0.75)
        center.name = "Center"
        marker.addChild(border)
        marker.addChild(center)
        return marker
    }

    /// Setzt den Punkt auf `coordinate` und passt seine Größe an. Ohne Standort wird er ausgeblendet.
    static func update(_ marker: Entity, coordinate: GeoCoordinate?, cameraPosition: SIMD3<Float>) {
        guard let coordinate else {
            marker.isEnabled = false
            return
        }
        marker.isEnabled = true
        marker.position = ScenePositionConverter.position(
            latitude: coordinate.latitude,
            longitude: coordinate.longitude,
            radius: radius
        )
        // Größe mit dem Abstand zur Kamera wachsen lassen, damit der Punkt auf dem Bildschirm gleich groß bleibt.
        marker.scale = SIMD3(repeating: size * simd_distance(cameraPosition, marker.position))

        // Die blaue Kugel ein Stück zur Kamera schieben, sonst verschwindet sie in der weißen.
        if let center = marker.children.first(where: { $0.name == "Center" }) {
            let towardCamera = simd_normalize(cameraPosition - marker.position)
            // `relativeTo: marker`: gemessen im Punkt selbst (Radius 1), nicht in der ganzen Szene.
            center.setPosition(towardCamera * 0.3, relativeTo: marker)
        }
    }
}
