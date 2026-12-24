import Metal
import RealityKit
import simd

/// Dünne Schläuche entlang von Linien, deren Dicke man nachträglich ändern kann, ohne die Form neu zu bauen.
/// Daraus bestehen die Bahnringe, das Gitter und die Ländergrenzen.
///
/// RealityKit kann auf dem iPhone keine Linien zeichnen, nur Dreiecke. Deshalb legen wir um jeden Punkt
/// einer Linie einen kleinen Ring aus `sides` Ecken und verbinden benachbarte Ringe mit Dreiecken.
///
/// - Nimmt eine Linie (ein Bahnring) oder viele Linien auf einmal (alle Ländergrenzen) und packt sie
///   in eine Form. Das ist für die Grafikkarte viel schneller als ein eigenes 3D-Objekt pro Linie.
/// - Baut die Form einmal aus `LowLevelMesh`: einem Speicherbereich mit allen Eckpunkten, den die
///   Grafikkarte direkt liest.
/// - Ändert bei `setRadii` nur die Eckpunkte in diesem Speicher. Die Dreiecke bleiben, wie sie sind.
///
/// Wozu? Linien mit fester Dicke wirken nah an der Kamera wie dicke Balken. Bahnringe werden deshalb
/// dort dünner, wo sie nah an der Kamera vorbeilaufen, Gitter und Grenzen beim Heranzoomen (siehe
/// `CameraFittedTube`). Die Kamera bewegt sich bei jeder Wischgeste. Eine Form mit `MeshResource.generate`
/// neu zu bauen, dauert etwa 5 ms pro Ring, für 100 Ringe also eine halbe Sekunde. Eckpunkte in einem
/// vorhandenen Speicher zu verschieben, geht dagegen in Bruchteilen davon.
///
/// Eine `class` statt eines `struct`: Alle Stellen, die den Schlauch benutzen, sollen dasselbe Objekt
/// teilen und nicht jeweils eine Kopie bekommen.
@MainActor
final class AdjustableTube {
    /// Ein Eckpunkt im Speicher: Position und Normale (die Richtung, in die die Fläche zeigt).
    private struct Vertex {
        var position: SIMD3<Float>
        var normal: SIMD3<Float>
    }

    /// Die fertige Form für ein `ModelEntity`. Sie zeigt immer den aktuellen Inhalt von `lowLevelMesh`.
    let resource: MeshResource
    /// Die Linien, durch die die Schläuche laufen.
    let lines: [[SIMD3<Float>]]
    /// Alle Punkte aller Linien hintereinander. `setRadii` braucht für jeden davon eine Dicke.
    let points: [SIMD3<Float>]

    private let lowLevelMesh: LowLevelMesh
    private let sides: Int
    /// Zahl der Dreiecks-Ecken. Für jedes Linienstück 2 Dreiecke pro Seite, je 3 Ecken.
    let indexCount: Int

    /// Baut einen Schlauch durch eine einzige Linie, z. B. einen Bahnring.
    ///
    /// `convenience init` ist eine Abkürzung: Sie ruft den anderen `init` weiter unten auf.
    convenience init(points: [SIMD3<Float>], radius: Float, sides: Int = 6) throws {
        try self.init(lines: [points], radius: radius, sides: sides)
    }

    /// Baut Schläuche durch viele Linien, überall gleich dick.
    ///
    /// - Parameters:
    ///   - lines: die Linien. Linien mit weniger als zwei Punkten werden weggelassen.
    ///   - radius: Dicke der Schläuche in Szeneneinheiten.
    ///   - sides: Ecken pro Ring um die Linie.
    init(lines: [[SIMD3<Float>]], radius: Float, sides: Int = 6) throws {
        let usableLines = lines.filter { $0.count >= 2 }
        self.lines = usableLines
        // `flatMap` hängt alle Listen zu einer langen Liste zusammen.
        points = usableLines.flatMap(\.self)
        self.sides = sides

        let vertexCount = points.count * sides
        let segmentCount = usableLines.reduce(0) { $0 + $1.count - 1 }
        indexCount = segmentCount * sides * 6

        // Beschreibung des Speichers: Jeder Eckpunkt hat eine Position und eine Normale, je drei Zahlen.
        // `MemoryLayout` sagt, wie viele Bytes ein Eckpunkt belegt und wo darin die Normale beginnt.
        var descriptor = LowLevelMesh.Descriptor()
        descriptor.vertexAttributes = [
            .init(semantic: .position, format: .float3, offset: MemoryLayout<Vertex>.offset(of: \.position)!),
            .init(semantic: .normal, format: .float3, offset: MemoryLayout<Vertex>.offset(of: \.normal)!),
        ]
        descriptor.vertexLayouts = [.init(bufferIndex: 0, bufferStride: MemoryLayout<Vertex>.stride)]
        descriptor.vertexCapacity = vertexCount
        descriptor.indexCapacity = indexCount
        descriptor.indexType = .uint32
        lowLevelMesh = try LowLevelMesh(descriptor: descriptor)

        // Die Dreiecke einmal festlegen: Zwischen zwei benachbarten Ringen bilden je zwei Dreiecke eine Seite
        // des Schlauchs. Ein Dreieck wird über die Nummern seiner drei Eckpunkte beschrieben.
        lowLevelMesh.withUnsafeMutableIndices { rawIndices in
            // `bindMemory` sagt: Diese Bytes sind Zahlen vom Typ UInt32.
            let indices = rawIndices.bindMemory(to: UInt32.self)
            var next = 0
            // Nummer des ersten Punkts der aktuellen Linie in `points`.
            var firstPoint = 0
            for line in usableLines {
                for ring in firstPoint ..< (firstPoint + line.count - 1) {
                    for side in 0 ..< sides {
                        let current = UInt32(ring * sides + side)
                        let neighbor = UInt32(ring * sides + (side + 1) % sides)
                        let ahead = current + UInt32(sides)
                        let neighborAhead = neighbor + UInt32(sides)
                        for index in [current, neighbor, ahead, neighbor, neighborAhead, ahead] {
                            indices[next] = index
                            next += 1
                        }
                    }
                }
                firstPoint += line.count
            }
        }

        resource = try MeshResource(from: lowLevelMesh)
        setRadii(Array(repeating: radius, count: points.count))
    }

    /// Setzt die Dicke an jedem Punkt neu. `radii` braucht genau so viele Werte wie `points`.
    func setRadii(_ radii: [Float]) {
        var lowest = SIMD3<Float>(repeating: .greatestFiniteMagnitude)
        var highest = SIMD3<Float>(repeating: -.greatestFiniteMagnitude)

        lowLevelMesh.withUnsafeMutableBytes(bufferIndex: 0) { rawVertices in
            let vertices = rawVertices.bindMemory(to: Vertex.self)
            // Nummer des Punkts in `points`, über alle Linien hinweg.
            var index = 0
            for line in lines {
                for (indexInLine, point) in line.enumerated() {
                    // Laufrichtung an diesem Punkt, aus dem vorherigen und dem nächsten Punkt. Nachbarn nur
                    // innerhalb derselben Linie suchen, sonst knickt der Schlauch am Linienende.
                    let previous = line[max(indexInLine - 1, 0)]
                    let next = line[min(indexInLine + 1, line.count - 1)]
                    // `simd_normalize` macht einen Pfeil auf Länge 1, ohne seine Richtung zu ändern.
                    let direction = simd_normalize(next - previous)
                    // Zwei Richtungen quer zur Linie: weg von der Erdmitte und zur Seite.
                    // `simd_cross` liefert einen Pfeil, der auf beiden Eingaben senkrecht steht.
                    let outward = simd_normalize(point)
                    let sideways = simd_normalize(simd_cross(direction, outward))

                    // Die Ecken des Rings liegen gleichmäßig auf einem Kreis aus diesen beiden Richtungen.
                    for side in 0 ..< sides {
                        let angle = Float(side) / Float(sides) * 2 * .pi
                        let normal = cos(angle) * outward + sin(angle) * sideways
                        let position = point + radii[index] * normal
                        vertices[index * sides + side] = Vertex(position: position, normal: normal)
                        // Kleinste und größte Werte mitzählen, für den Rahmen um die Form (siehe unten).
                        lowest = simd_min(lowest, position)
                        highest = simd_max(highest, position)
                    }
                    index += 1
                }
            }
        }

        // RealityKit braucht einen Rahmen (`BoundingBox`) um die Form, um zu entscheiden, ob sie im Bild ist.
        lowLevelMesh.parts.replaceAll([
            LowLevelMesh.Part(
                indexCount: indexCount,
                topology: .triangle,
                bounds: BoundingBox(min: lowest, max: highest)
            ),
        ])
    }
}

/// Hängt an einem 3D-Objekt mit `AdjustableTube` und sorgt dafür, dass die Linien nah an der Kamera
/// nicht dicker wirken als weiter weg.
///
/// - Kennt die normale Dicke und die Höchstdicke, gemessen als Winkel (Dicke / Abstand zur Kamera).
/// - `fit` rechnet die Dicke für die aktuelle Kameraposition aus und setzt sie, wenn nötig.
/// - Merkt sich die letzte Kameraposition, damit kleine Bewegungen nichts kosten.
///
/// Ein Schlauch mit fester Dicke wirkt umso dicker, je näher er an der Kamera ist. Steht die Kamera z. B.
/// über Europa in 4,5 Erdradien Abstand, liegt sie mitten zwischen den GPS-Bahnen (4,2 Erdradien) und
/// sieht sie ohne diese Grenze als breite grüne Balken.
struct CameraFittedTube: Component {
    /// Wie die Dicke angepasst wird.
    ///
    /// - `eachPoint`: an jedem Punkt einzeln, nach seinem Abstand zur Kamera. Für Bahnringe, die nur
    ///   an einer Stelle nah an der Kamera vorbeilaufen.
    /// - `wholeTube`: überall gleich, nach dem Abstand der Kamera zur Erdoberfläche. Für Gitter und Grenzen
    ///   mit Zehntausenden Punkten, da wäre jeder Punkt einzeln zu langsam.
    enum Mode {
        case eachPoint
        case wholeTube
    }

    let tube: AdjustableTube
    /// Dicke weit weg von der Kamera, in Szeneneinheiten.
    let normalRadius: Float
    /// Höchste Dicke nah an der Kamera, als Winkel (Dicke / Abstand).
    let maxAngle: Float
    let mode: Mode
    /// Kameraposition beim letzten Anpassen, in den Koordinaten des Objekts. `nil` = noch nie angepasst.
    var lastCamera: SIMD3<Float>?
    /// Ob der Schlauch beim letzten Anpassen dünner gemacht wurde.
    var wasThinned = false

    /// Passt die Dicke des Schlauchs an `entity` an die Kamera an. Objekte ohne `CameraFittedTube`
    /// (z. B. Satellitenpunkte) werden übersprungen.
    @MainActor
    static func fit(_ entity: Entity, cameraPosition: SIMD3<Float>) {
        // `guard var`: auspacken und gleich änderbar machen. Kein angepasster Schlauch? Dann nichts zu tun.
        guard var fitted = entity.components[CameraFittedTube.self] else { return }

        // Die Kamera in die Koordinaten des Objekts umrechnen. Bahnringe werden seit dem Bauen mit der Erde
        // mitgedreht, ihre Punkte stehen aber noch so im Speicher wie beim Bauen.
        let camera = entity.convert(position: cameraPosition, from: nil)

        // Kaum bewegt (weniger als 0,5 % des Abstands)? Dann sieht der Schlauch gleich aus, nichts tun.
        if let last = fitted.lastCamera, simd_distance(last, camera) < 0.005 * simd_length(camera) {
            return
        }
        fitted.lastCamera = camera

        var isThinned = false
        var radii: [Float] = []
        switch fitted.mode {
        case .eachPoint:
            // An jedem Punkt: Dicke höchstens `maxAngle × Abstand zur Kamera`.
            radii = fitted.tube.points.map { point in
                let limit = fitted.maxAngle * simd_distance(point, camera)
                if limit < fitted.normalRadius {
                    isThinned = true
                    return limit
                }
                return fitted.normalRadius
            }
        case .wholeTube:
            // Der nächste Punkt des Schlauchs liegt ungefähr unter der Kamera, auf der Höhe der Linien.
            let lineHeight = fitted.tube.points.first.map { simd_length($0) } ?? 1
            let nearest = max(simd_length(camera) - lineHeight, 0.001)
            let limit = fitted.maxAngle * nearest
            isThinned = limit < fitted.normalRadius
            radii = Array(repeating: min(limit, fitted.normalRadius), count: fitted.tube.points.count)
        }

        // Nur neu setzen, wenn der Schlauch jetzt dünner sein muss oder vorher dünner war.
        // Die meisten fernen Bahnringe brauchen so gar keine Arbeit.
        if isThinned || fitted.wasThinned {
            fitted.tube.setRadii(radii)
        }
        fitted.wasThinned = isThinned
        // Ein Component ist ein `struct`, also eine Kopie. Geänderte Werte müssen zurückgeschrieben werden.
        entity.components.set(fitted)
    }
}
