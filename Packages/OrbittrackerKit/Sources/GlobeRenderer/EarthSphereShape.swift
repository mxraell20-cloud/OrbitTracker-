import OrbitCore

// RealityKit ist Apples Bibliothek für 3D-Grafik.
import RealityKit

/// Baut die Form der Erdkugel aus vielen kleinen Dreiecken.
///
/// - Teilt die Kugel in 128 × 64 Felder nach Längen- und Breitengraden.
/// - Teilt jedes Feld in zwei Dreiecke.
/// - Gibt jedem Eckpunkt die passende Stelle im Erdbild (Texturkoordinate).
///
/// Grafikkarten zeichnen alles aus Dreiecken. Eine solche Form heißt „Mesh“ (Netz).
/// Wir bauen die Kugel selbst statt mit `MeshResource.generateSphere`, damit das Erdbild
/// genau zu `ScenePositionConverter` passt. Satelliten und Erde nutzen so dieselbe Rechnung.
///
/// `@MainActor` heißt: Dieser Code läuft auf dem Haupt-Thread, auf dem auch die Bedienoberfläche
/// läuft. RealityKit verlangt das.
@MainActor
enum EarthSphereShape {
    /// Baut einen Ausschnitt der Erdoberfläche. Das Erdbild wird über genau diesen Ausschnitt gespannt.
    ///
    /// Ohne Angaben entsteht die ganze Erde: Länge −180…180, Breite −90…90.
    /// - Parameters:
    ///   - columns: Felder rund um den Äquator. Mehr Felder = rundere Kugel, aber mehr Arbeit.
    ///   - rows: Felder vom Süd- zum Nordpol.
    static func patch(
        longitudes: ClosedRange<Double> = -180 ... 180,
        latitudes: ClosedRange<Double> = -90 ... 90,
        columns: Int = 128,
        rows: Int = 64
    ) throws -> MeshResource {
        // Eckpunkte der Dreiecke (3D-Position) und ihre Stelle im Erdbild (2D, von 0 bis 1).
        var positions: [SIMD3<Float>] = []
        var textureCoordinates: [SIMD2<Float>] = []

        // Gitter von Süd nach Nord und von West nach Ost. Die Randspalte wird doppelt angelegt,
        // einmal mit Bildrand links (u = 0) und einmal rechts (u = 1). Sonst gäbe es eine Naht.
        for row in 0 ... rows {
            // v läuft von 0 (Süden) bis 1 (Norden).
            let v = Double(row) / Double(rows)
            let latitude = latitudes.lowerBound + v * (latitudes.upperBound - latitudes.lowerBound)
            for column in 0 ... columns {
                // u läuft von 0 (Westen) bis 1 (Osten).
                let u = Double(column) / Double(columns)
                let longitude = longitudes.lowerBound + u * (longitudes.upperBound - longitudes.lowerBound)
                positions.append(ScenePositionConverter.position(latitude: latitude, longitude: longitude))
                textureCoordinates.append(SIMD2(Float(u), Float(v)))
            }
        }

        // Zwei Dreiecke pro Gitterfeld, gegen den Uhrzeigersinn von außen gesehen.
        // Die Reihenfolge ist wichtig: Die Grafikkarte zeichnet nur die Seite, auf der die Ecken
        // gegen den Uhrzeigersinn liegen. Sonst wäre die Kugel von außen unsichtbar.
        // `indices` sind Nummern der Eckpunkte aus `positions`, immer drei pro Dreieck.
        var indices: [UInt32] = []
        let stride = columns + 1
        for row in 0 ..< rows {
            for column in 0 ..< columns {
                let bottomLeft = UInt32(row * stride + column)
                let bottomRight = bottomLeft + 1
                let topLeft = bottomLeft + UInt32(stride)
                let topRight = topLeft + 1
                indices += [bottomLeft, bottomRight, topRight, bottomLeft, topRight, topLeft]
            }
        }

        // Alles in eine Beschreibung packen, aus der RealityKit die Form baut.
        var descriptor = MeshDescriptor(name: "earth")
        descriptor.positions = MeshBuffer(positions)
        // Normalen sagen, wohin eine Fläche zeigt. Das braucht das Licht.
        // Auf einer Kugel um den Ursprung zeigt die Normale genau vom Mittelpunkt weg.
        descriptor.normals = MeshBuffer(positions.map(simd_normalize))
        descriptor.textureCoordinates = MeshBuffer(textureCoordinates)
        descriptor.primitives = .triangles(indices)
        return try MeshResource.generate(from: [descriptor])
    }
}
