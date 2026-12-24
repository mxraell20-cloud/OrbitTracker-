import Foundation
import OrbitCore
import RealityKit
import simd

/// Zeichnet alle Satelliten als Punkte mit Bahnring und hält sie auf dem neuesten Stand.
///
/// - Legt pro Satellit einen Punkt und einen Bahnring an und entfernt sie, wenn er ausgeschaltet wird.
/// - Rechnet die Punkte jede Sekunde neu, die Bahnringe nur alle 30 Minuten.
/// - Dreht die Bahnringe dazwischen mit der Erde mit.
/// - Hält die Punkte beim Zoomen gleich groß auf dem Bildschirm.
/// - Macht Bahnringe dort dünner, wo sie nah an der Kamera vorbeilaufen. Sonst wären sie dort dicke Balken.
/// - Hebt den ausgewählten Satelliten hervor: größerer Punkt mit weißem Schein, kräftiger Bahnring.
///
/// Vorerst ein eigenes 3D-Objekt pro Satellit. Das reicht für einige Hundert. Für Tausende (Starlink)
/// braucht es ein gemeinsames Mesh (Aufgabe 5).
@MainActor
enum SatelliteDrawer {
    /// Punktgröße als Winkel (Radius / Abstand zur Kamera). 0,005 ≈ 8 Pixel Durchmesser auf dem iPhone,
    /// unabhängig vom Zoom.
    static let markerSize: Float = 0.005
    static let highlightedMarkerSize: Float = 0.009
    static let selectedMarkerSize: Float = 0.011
    /// Der weiße Schein um den ausgewählten Satelliten, im Verhältnis zur Punktgröße.
    static let selectionHaloFactor: Float = 2.2
    /// Dicke der Bahnlinie im Verhältnis zur Bahngröße. Ferne Bahnen sieht man nur aus größerem Abstand,
    /// deshalb sind sie dicker: ISS ≈ 10 km, GPS ≈ 40 km, geostationär ≈ 60 km.
    static let orbitThickness: Float = 0.0015
    static let highlightedOrbitThickness: Float = 0.003
    /// Höchste Dicke eines Bahnrings nah an der Kamera, als Anteil von `orbitThickness` bzw.
    /// `highlightedOrbitThickness`, gemessen als Winkel (Dicke / Abstand zur Kamera).
    ///
    /// Mit dieser Grenze bleibt ein Ring auch nah an der Kamera eine feine Linie (siehe `CameraFittedTube`).
    /// Weit weg von der Kamera ändert sich nichts.
    static let nearCameraThicknessFactor: Float = 0.8
    /// Wie sichtbar ein Bahnring ist: 0 = unsichtbar, 1 = voll sichtbar.
    static let orbitOpacity: Float = 0.3
    static let highlightedOrbitOpacity: Float = 0.6
    static let selectedOrbitOpacity: Float = 0.95
    /// So lange wird ein Bahnring nur mitgedreht statt neu berechnet. Die Bahn selbst verändert sich
    /// in der Zeit kaum (die ISS-Bahn wandert um gut 0,1°).
    static let orbitRefreshInterval: TimeInterval = 30 * 60

    /// Eine gemeinsame Kugel für alle Punkte, vergrößert wird über `scale`. Spart Speicher.
    private static let markerMesh = MeshResource.generateSphere(radius: 1)
    /// Name des weißen Scheins um den ausgewählten Satelliten. Es gibt höchstens einen.
    private static let selectionHaloName = "selection-halo"

    /// Bringt die 3D-Objekte in `layer` auf den Stand von `satellites`.
    ///
    /// Jedes 3D-Objekt bekommt einen Namen wie „marker-25544“ (Punkt) oder „orbit-25544“ (Ring).
    /// Über den Namen finden wir es beim nächsten Aufruf wieder.
    ///
    /// - Parameter layer: das Sammel-Objekt, an dem alle Punkte und Ringe hängen.
    /// - Parameter recalculate: Positionen neu berechnen. Ohne das werden nur die Punktgrößen an die
    ///   Kamera angepasst, z. B. während einer Geste.
    /// - Parameter selectedID: Katalognummer des ausgewählten Satelliten, oder `nil`.
    static func update(
        _ layer: Entity,
        satellites: [SatelliteOnGlobe],
        date: Date,
        cameraPosition: SIMD3<Float>,
        recalculate: Bool,
        selectedID: UInt? = nil
    ) {
        // Ein Wörterbuch (Dictionary): Name → 3D-Objekt, für alles, was schon da ist.
        var existing: [String: Entity] = [:]
        for child in layer.children {
            existing[child.name] = child
        }
        // Namen aller Objekte, die nach diesem Aufruf da sein sollen. Eine `Set` enthält jeden Wert nur einmal.
        var wanted = Set<String>()

        for item in satellites {
            let markerName = "marker-\(item.id)"
            let orbitName = "orbit-\(item.id)"
            wanted.insert(markerName)
            wanted.insert(orbitName)

            let isNew = existing[markerName] == nil
            // `??` heißt: Nimm das Vorhandene, und wenn es keins gibt, baue einen neuen Punkt.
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

            let isSelected = item.id == selectedID
            // Größe mit dem Abstand zur Kamera wachsen lassen. So bleibt der Punkt auf dem Bildschirm gleich groß.
            let size = isSelected ? selectedMarkerSize : (item.isHighlighted ? highlightedMarkerSize : markerSize)
            marker.scale = SIMD3(repeating: size * simd_distance(cameraPosition, marker.position))

            // Bahnring des ausgewählten Satelliten kräftiger zeichnen. Neue Ringe hängen erst seit eben im Layer.
            if let orbit = existing[orbitName] ?? (isNew ? layer.findEntity(named: orbitName) : nil) {
                showSelection(on: orbit, for: item, isSelected: isSelected)
            }
            // Weißer Schein um den ausgewählten Punkt.
            if isSelected, marker.isEnabled {
                wanted.insert(selectionHaloName)
                let halo = existing[selectionHaloName] ?? makeSelectionHalo(in: layer)
                halo.position = marker.position
                halo.scale = marker.scale * selectionHaloFactor
            }
        }

        // Bahnringe nah an der Kamera dünner machen. Läuft bei jeder Kamerabewegung, ist aber schnell,
        // weil nur Ringe angefasst werden, bei denen sich etwas ändert.
        for child in layer.children {
            CameraFittedTube.fit(child, cameraPosition: cameraPosition)
        }

        // Alles entfernen, was nicht mehr gewünscht ist, z. B. weil eine Gruppe ausgeschaltet wurde.
        // `Array(…)` macht eine Kopie der Liste, weil wir sie beim Durchgehen verändern.
        for child in Array(layer.children) where !wanted.contains(child.name) {
            child.removeFromParent()
        }
    }

    /// Dreht einen vorhandenen Bahnring mit der Erde mit oder berechnet ihn neu, wenn er zu alt ist.
    private static func updateOrbit(_ orbit: Entity?, named name: String, for item: SatelliteOnGlobe, date: Date, in layer: Entity) throws {
        // Fall 1: Der Ring existiert und ist jünger als 30 Minuten. Dann nur drehen, das geht schnell.
        if let orbit, let computedAt = orbit.components[OrbitRingTimestamp.self]?.computedAt,
           abs(date.timeIntervalSince(computedAt)) < orbitRefreshInterval
        {
            orbit.orientation = EarthRotationCalculator.sceneRotation(from: computedAt, to: date)
            orbit.isEnabled = true
            return
        }

        // Fall 2: Neu berechnen. Erst die 180 Bahnpunkte, dann daraus den Schlauch.
        let path = try item.satellite.orbitPath(at: date)
        // Mittlerer Abstand der Bahn zur Erdmitte. `reduce` addiert alle Längen auf.
        let averageRadius = path.reduce(0) { $0 + simd_length($1) } / Float(path.count)
        let thickness = item.isHighlighted ? highlightedOrbitThickness : orbitThickness
        // Ein Schlauch, dessen Dicke sich später ohne Neubau ändern lässt (siehe `CameraFittedTube`).
        let tube = try AdjustableTube(points: path, radius: thickness * averageRadius)

        let entity = orbit ?? makeOrbit(named: name, for: item, in: layer)
        entity.components[ModelComponent.self]?.mesh = tube.resource
        entity.components.set(CameraFittedTube(
            tube: tube,
            normalRadius: thickness * averageRadius,
            maxAngle: thickness * nearCameraThicknessFactor,
            mode: .eachPoint
        ))
        // Zeitstempel am Ring speichern, damit wir beim nächsten Mal wissen, wie alt er ist.
        entity.components.set(OrbitRingTimestamp(computedAt: date))
        // Drehung zurücksetzen (dieses Quaternion bedeutet „keine Drehung“).
        entity.orientation = simd_quatf(ix: 0, iy: 0, iz: 0, r: 1)
        entity.isEnabled = true
    }

    /// Macht den Bahnring kräftig, wenn sein Satellit ausgewählt ist, sonst wieder normal.
    ///
    /// Das Material wird nur getauscht, wenn sich die Auswahl geändert hat. Ob ein Ring gerade kräftig ist,
    /// merkt er sich über `SelectedOrbitMark`.
    private static func showSelection(on orbit: Entity, for item: SatelliteOnGlobe, isSelected: Bool) {
        let wasSelected = orbit.components.has(SelectedOrbitMark.self)
        guard wasSelected != isSelected else { return }
        orbit.components[ModelComponent.self]?.materials = [orbitMaterial(for: item, isSelected: isSelected)]
        if isSelected {
            orbit.components.set(SelectedOrbitMark())
        } else {
            orbit.components.remove(SelectedOrbitMark.self)
        }
    }

    /// Halb durchsichtiges Material für einen Bahnring in der Gruppenfarbe.
    private static func orbitMaterial(for item: SatelliteOnGlobe, isSelected: Bool) -> UnlitMaterial {
        var material = item.color.material
        let opacity = isSelected ? selectedOrbitOpacity : (item.isHighlighted ? highlightedOrbitOpacity : orbitOpacity)
        material.blending = .transparent(opacity: .init(scale: opacity))
        return material
    }

    /// Baut den weißen, halb durchsichtigen Schein um den ausgewählten Satelliten.
    private static func makeSelectionHalo(in layer: Entity) -> Entity {
        var material = UnlitMaterial(color: .white)
        material.blending = .transparent(opacity: .init(scale: 0.35))
        let halo = ModelEntity(mesh: markerMesh, materials: [material])
        halo.name = selectionHaloName
        layer.addChild(halo)
        return halo
    }

    /// Baut einen neuen Satellitenpunkt und hängt ihn an `layer`.
    private static func makeMarker(named name: String, color: SatelliteColor, in layer: Entity) -> Entity {
        let marker = ModelEntity(mesh: markerMesh, materials: [color.material])
        marker.name = name
        layer.addChild(marker)
        return marker
    }

    /// Baut einen neuen, halb durchsichtigen Bahnring und hängt ihn an `layer`.
    private static func makeOrbit(named name: String, for item: SatelliteOnGlobe, in layer: Entity) -> Entity {
        // Vorläufig mit der Punkt-Form. Die richtige Form setzt `updateOrbit` gleich danach.
        let orbit = ModelEntity(mesh: markerMesh, materials: [orbitMaterial(for: item, isSelected: false)])
        orbit.name = name
        layer.addChild(orbit)
        return orbit
    }
}

/// Ein Zeitstempel, der an jedem Bahnring hängt: Für welchen Zeitpunkt wurde er berechnet?
///
/// - Daraus ergibt sich, wie weit er seitdem mit der Erde mitgedreht werden muss.
/// - Und wann er neu berechnet werden muss.
///
/// In RealityKit kann man eigene Daten als „Component“ an ein 3D-Objekt hängen.
struct OrbitRingTimestamp: Component {
    var computedAt: Date
}

/// Markiert einen Bahnring, der gerade kräftig gezeichnet wird, weil sein Satellit ausgewählt ist.
struct SelectedOrbitMark: Component {}
