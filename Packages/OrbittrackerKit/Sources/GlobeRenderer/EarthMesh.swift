import OrbitCore
import RealityKit

/// Baut die Erdoberfläche als Dreiecksnetz.
///
/// - Teilt die Kugel in 128 × 64 Felder nach Längen- und Breitengraden.
/// - Teilt jedes Feld in zwei Dreiecke.
/// - Gibt jedem Eckpunkt die passende Stelle im Erdbild (Texturkoordinate).
///
/// Wir bauen die Kugel selbst statt `MeshResource.generateSphere`, damit die Textur
/// genau zu `SceneCoordinates` passt. Satelliten und Erde nutzen so dieselbe Rechnung.
@MainActor
enum EarthMesh {
    /// Ein Ausschnitt der Erdoberfläche. Die Textur wird über genau diesen Ausschnitt gespannt.

    /// Für die ganze Erde: Länge −180…180, Breite −90…90.
    static func patch(
        longitudes: ClosedRange<Double> = -180...180,
        latitudes: ClosedRange<Double> = -90...90,
        columns: Int = 128,
        rows: Int = 64
    ) throws -> MeshResource {
        var positions: [SIMD3<Float>] = []
        var textureCoordinates: [SIMD2<Float>] = []

        // Gitter von Süd nach Nord und von West nach Ost. Die Randspalte wird doppelt angelegt,
        
        for row in 0...rows {
            let v = Double(row) / Double(rows)
            let latitude = latitudes.lowerBound + v * (latitudes.upperBound - latitudes.lowerBound)
            for column in 0...columns {
                let u = Double(column) / Double(columns)
                let longitude = longitudes.lowerBound + u * (longitudes.upperBound - longitudes.lowerBound)
                positions.append(SceneCoordinates.position(latitude: latitude, longitude: longitude))
                textureCoordinates.append(SIMD2(Float(u), Float(v)))
            }
        }

        // Zwei Dreiecke pro Gitterfeld, gegen den Uhrzeigersinn von außen gesehen.
        var indices: [UInt32] = []
        let stride = columns + 1
        for row in 0..<rows {
            for column in 0..<columns {
                let bottomLeft = UInt32(row * stride + column)
                let bottomRight = bottomLeft + 1
                let topLeft = bottomLeft + UInt32(stride)
                let topRight = topLeft + 1
                indices += [bottomLeft, bottomRight, topRight, bottomLeft, topRight, topLeft]
            }
        }

        var descriptor = MeshDescriptor(name: "earth")
        descriptor.positions = MeshBuffer(positions)
        // Auf einer Kugel um den Ursprung zeigt die Normale genau vom Mittelpunkt weg.
        descriptor.normals = MeshBuffer(positions.map(simd_normalize))
        descriptor.textureCoordinates = MeshBuffer(textureCoordinates)
        descriptor.primitives = .triangles(indices)
        return try MeshResource.generate(from: [descriptor])
    }
}
