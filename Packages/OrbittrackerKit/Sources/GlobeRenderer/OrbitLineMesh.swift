import RealityKit
import simd

/// Baut eine Bahnlinie als dünnen Schlauch.
///
/// - Legt um jeden Bahnpunkt einen kleinen Ring.
/// - Verbindet die Ringe mit Dreiecken zu einem Schlauch.
///
/// RealityKit kann auf dem iPhone keine Linien zeichnen, nur Dreiecke. Deshalb legen wir um jeden
/// Bahnpunkt einen kleinen Ring aus `sides` Ecken und verbinden die Ringe zu einem Schlauch.
@MainActor
enum OrbitLineMesh {
    static func tube(through points: [SIMD3<Float>], radius: Float, sides: Int = 6) throws -> MeshResource {
        var positions: [SIMD3<Float>] = []
        var normals: [SIMD3<Float>] = []

        for (index, point) in points.enumerated() {
            // Flugrichtung an diesem Punkt, aus dem vorherigen und dem nächsten Punkt.
            let previous = points[max(index - 1, 0)]
            let next = points[min(index + 1, points.count - 1)]
            let direction = simd_normalize(next - previous)
            // Zwei Richtungen quer zur Flugrichtung: nach außen (weg von der Erde) und seitlich.
            let outward = simd_normalize(point)
            let sideways = simd_normalize(simd_cross(direction, outward))

            for side in 0..<sides {
                let angle = Float(side) / Float(sides) * 2 * .pi
                let normal = cos(angle) * outward + sin(angle) * sideways
                positions.append(point + radius * normal)
                normals.append(normal)
            }
        }

        // Je zwei Dreiecke zwischen benachbarten Ringen, gegen den Uhrzeigersinn von außen gesehen.
        var indices: [UInt32] = []
        for ring in 0..<(points.count - 1) {
            for side in 0..<sides {
                let current = UInt32(ring * sides + side)
                let neighbor = UInt32(ring * sides + (side + 1) % sides)
                let ahead = current + UInt32(sides)
                let neighborAhead = neighbor + UInt32(sides)
                indices += [current, neighbor, ahead, neighbor, neighborAhead, ahead]
            }
        }

        var descriptor = MeshDescriptor(name: "orbit")
        descriptor.positions = MeshBuffer(positions)
        descriptor.normals = MeshBuffer(normals)
        descriptor.primitives = .triangles(indices)
        return try MeshResource.generate(from: [descriptor])
    }
}
