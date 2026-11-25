import Foundation
import OrbitCore
import RealityKit
import simd

/// Hält die 3D-Objekte aller Satelliten auf dem Stand der Liste.
///
/// - Legt pro Satellit einen Punkt und einen Bahnring an und entfernt sie, wenn er ausgeschaltet wird.
/// - Rechnet die Punkte jede Sekunde neu, die Bahnringe nur alle 30 Minuten.
/// - Dreht die Bahnringe dazwischen mit der Erde mit.
/// - Hält die Punkte beim Zoomen gleich groß auf dem Bildschirm.
///
/// Vorerst ein eigenes Objekt pro Satellit. Das reicht für einige Hundert. Für Tausende (Starlink)
/// braucht es ein gemeinsames Mesh (Aufgabe 5).
@MainActor
enum SatelliteLayer {
    /// Punktgröße als Winkel (Radius / Abstand zur Kamera). 0,005 ≈ 8 Pixel Durchmesser auf dem iPhone,
    /// unabhängig vom Zoom.
    static let markerSize: Float = 0.005
    static let highlightedMarkerSize: Float = 0.009
    /// Dicke der Bahnlinie im Verhältnis zur Bahngröße. Ferne Bahnen sieht man nur aus größerem Abstand,
    /// deshalb sind sie dicker: ISS ≈ 10 km, GPS ≈ 40 km, geostationär ≈ 60 km.
    static let orbitThickness: Float = 0.0015
    static let highlightedOrbitThickness: Float = 0.003
    static let orbitOpacity: Float = 0.3
    static let highlightedOrbitOpacity: Float = 0.6
    /// So lange wird ein Bahnring nur mitgedreht statt neu berechnet. Die Bahn selbst verändert sich
    /// in der Zeit kaum (die ISS-Bahn wandert um gut 0,1°).
    static let orbitRefreshInterval: TimeInterval = 30 * 60

    /// Eine gemeinsame Kugel für alle Punkte, vergrößert wird über `scale`.
    private static let markerMesh = MeshResource.generateSphere(radius: 1)

    /// Bringt die Objekte in `layer` auf den Stand von `satellites`.
    ///
    /// - Parameter recalculate: Positionen neu berechnen. Ohne das werden nur die Punktgrößen an die
    ///   Kamera angepasst, z. B. während einer Geste.
    static func update(
        _ layer: Entity,
        satellites: [GlobeSatellite],
        date: Date,
        cameraPosition: SIMD3<Float>,
        recalculate: Bool
    ) {
        var existing: [String: Entity] = [:]
        for child in layer.children {
            existing[child.name] = child
        }
        var wanted = Set<String>()

        for item in satellites {
            let markerName = "marker-\(item.id)"
            let orbitName = "orbit-\(item.id)"
            wanted.insert(markerName)
            wanted.insert(orbitName)

            let isNew = existing[markerName] == nil
            let marker = existing[markerName] ?? makeMarker(named: markerName, color: item.color, in: layer)

            if recalculate || isNew {
                do {
                    marker.position = try item.satellite.scenePosition(at: date)
                    marker.isEnabled = true
                    try updateOrbit(existing[orbitName], named: orbitName, for: item, date: date, in: layer)
                } catch {
                    // SGP4 scheitert z. B. bei verglühten Objekten. Dann ausblenden statt falsch anzeigen.
                    marker.isEnabled = false
                    existing[orbitName]?.isEnabled = false
                }
            }

            let size = item.isHighlighted ? highlightedMarkerSize : markerSize
            marker.scale = SIMD3(repeating: size * simd_distance(cameraPosition, marker.position))
        }

        for child in Array(layer.children) where !wanted.contains(child.name) {
            child.removeFromParent()
        }
    }

    /// Dreht einen vorhandenen Bahnring mit der Erde mit oder berechnet ihn neu, wenn er zu alt ist.
    private static func updateOrbit(_ orbit: Entity?, named name: String, for item: GlobeSatellite, date: Date, in layer: Entity) throws {
        if let orbit, let computedAt = orbit.components[OrbitComponent.self]?.computedAt,
           abs(date.timeIntervalSince(computedAt)) < orbitRefreshInterval {
            orbit.orientation = EarthRotation.sceneRotation(from: computedAt, to: date)
            orbit.isEnabled = true
            return
        }

        let path = try item.satellite.orbitPath(at: date)
        let averageRadius = path.reduce(0) { $0 + simd_length($1) } / Float(path.count)
        let thickness = item.isHighlighted ? highlightedOrbitThickness : orbitThickness
        let mesh = try OrbitLineMesh.tube(through: path, radius: thickness * averageRadius)

        let entity = orbit ?? makeOrbit(named: name, for: item, in: layer)
        entity.components[ModelComponent.self]?.mesh = mesh
        entity.components.set(OrbitComponent(computedAt: date))
        entity.orientation = simd_quatf(ix: 0, iy: 0, iz: 0, r: 1)
        entity.isEnabled = true
    }

    private static func makeMarker(named name: String, color: MarkerColor, in layer: Entity) -> Entity {
        let marker = ModelEntity(mesh: markerMesh, materials: [color.material])
        marker.name = name
        layer.addChild(marker)
        return marker
    }

    private static func makeOrbit(named name: String, for item: GlobeSatellite, in layer: Entity) -> Entity {
        var material = item.color.material
        material.blending = .transparent(opacity: .init(scale: item.isHighlighted ? highlightedOrbitOpacity : orbitOpacity))
        // Das Mesh setzt `updateOrbit` gleich danach.
        let orbit = ModelEntity(mesh: markerMesh, materials: [material])
        orbit.name = name
        layer.addChild(orbit)
        return orbit
    }
}

/// Merkt sich an einem Bahnring, für welchen Zeitpunkt er berechnet wurde.
///
/// - Daraus ergibt sich, wie weit er seitdem mit der Erde mitgedreht werden muss.
/// - Und wann er neu berechnet werden muss.
struct OrbitComponent: Component {
    var computedAt: Date
}
