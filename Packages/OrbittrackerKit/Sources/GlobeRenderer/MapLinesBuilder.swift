import Foundation
import OrbitCore
import RealityKit

/// Baut die Linien, die auf die Erde gezeichnet werden: das Gitter aus Längen- und Breitengraden
/// und die Ländergrenzen.
///
/// - Gitter: alle 15° ein Breitengrad und ein Längengrad, Äquator und Nullmeridian etwas kräftiger.
/// - Grenzen: die Landgrenzen aus Natural Earth (`country_borders.json`, erzeugt von
///   `Scripts/prepare-map-data.py`). Küsten fehlen absichtlich, die sieht man schon im Erdbild.
/// - Beide liegen knapp über den Wolken, damit Wolken sie nicht verdecken.
/// - Beide werden beim Heranzoomen dünner (`CameraFittedTube`), sonst wären sie aus der Nähe breite Streifen.
///
/// `GlobeView` blendet beide über `isEnabled` ein und aus.
@MainActor
enum MapLinesBuilder {
    /// Namen, unter denen `GlobeView` die Linien wiederfindet.
    static let gridName = "Grid"
    static let bordersName = "Borders"

    /// Abstand der Linien zur Erdmitte. Über den Wolken (`CloudLayerBuilder.radius`).
    static let radius = 1.012

    /// Dicke der Linien in Erdradien (0,0025 ≈ 16 km). Dünner flimmern sie auf dem Handy.
    static let gridThickness: Float = 0.0025
    static let borderThickness: Float = 0.0025

    /// Höchste Dicke beim Heranzoomen, als Winkel (Dicke / Höhe der Kamera über den Linien).
    /// So wirken die Linien aus der Nähe so dick wie aus 2,5 Erdradien Höhe.
    static let nearCameraThicknessFactor: Float = 1 / 2.5

    /// Abstand der Gitterlinien in Grad.
    static let gridSpacing = 15.0

    /// Punkte pro Grad entlang einer Gitterlinie. Genug, damit der Kreis rund aussieht.
    private static let pointsPerDegree = 1.0

    /// Was beim Laden der Grenzen schiefgehen kann.
    ///
    /// - `bordersMissing`: Die Datei mit den Grenzen fehlt im App-Paket.
    enum LoadError: Error {
        case bordersMissing
    }

    /// Baut das Gitter: Breitengrade als Kreise um die Erdachse, Längengrade von Pol zu Pol.
    static func makeGrid() throws -> ModelEntity {
        var lines: [[SIMD3<Float>]] = []

        // `stride(from:through:by:)` zählt in Schritten, hier −75, −60, … 75.
        // Die Pole (±90) lassen wir weg, dort wäre der „Kreis“ nur ein Punkt.
        for latitude in stride(from: -90 + gridSpacing, through: 90 - gridSpacing, by: gridSpacing) {
            lines.append(line(from: (latitude, -180), to: (latitude, 180)))
        }
        // Längengrade nur bis 82°: Ganz am Pol laufen alle zusammen und würden einen Klecks bilden.
        for longitude in stride(from: -180, to: 180, by: gridSpacing) {
            lines.append(line(from: (-82, longitude), to: (82, longitude)))
        }

        let grid = try makeLines(lines, thickness: gridThickness, opacity: 0.25)
        grid.name = gridName
        return grid
    }

    /// Baut die Ländergrenzen aus `country_borders.json`.
    ///
    /// Die Datei enthält eine Liste von Linien. Jede Linie ist eine flache Zahlenliste
    /// `[Länge, Breite, Länge, Breite, …]`. Flach spart Platz, deshalb nehmen wir sie hier paarweise.
    static func makeBorders() throws -> ModelEntity {
        guard let url = Bundle.module.url(forResource: "country_borders", withExtension: "json") else {
            throw LoadError.bordersMissing
        }
        let flatLines = try JSONDecoder().decode([[Double]].self, from: Data(contentsOf: url))

        let lines = flatLines.map { numbers in
            // `stride(from:to:by: 2)` springt immer zwei Zahlen weiter: zur nächsten Länge.
            stride(from: 0, to: numbers.count - 1, by: 2).map { index in
                ScenePositionConverter.position(
                    latitude: numbers[index + 1],
                    longitude: numbers[index],
                    radius: radius
                )
            }
        }

        let borders = try makeLines(lines, thickness: borderThickness, opacity: 0.6)
        borders.name = bordersName
        return borders
    }

    /// Packt alle Linien in einen anpassbaren Schlauch, dessen Dicke sich beim Zoomen ändert.
    private static func makeLines(_ lines: [[SIMD3<Float>]], thickness: Float, opacity: Float) throws -> ModelEntity {
        let tube = try AdjustableTube(lines: lines, radius: thickness, sides: 4)
        let entity = ModelEntity(mesh: tube.resource, materials: [lineMaterial(white: 1, opacity: opacity)])
        entity.components.set(CameraFittedTube(
            tube: tube,
            normalRadius: thickness,
            maxAngle: thickness * nearCameraThicknessFactor,
            mode: .wholeTube
        ))
        return entity
    }

    /// Eine gerade Linie auf der Kugel zwischen zwei Orten, die auf demselben Breiten- oder Längengrad liegen.
    ///
    /// Die Orte werden als `(Breite, Länge)` angegeben. Dazwischen setzen wir etwa einen Punkt pro Grad.
    private static func line(from start: (Double, Double), to end: (Double, Double)) -> [SIMD3<Float>] {
        let degrees = max(abs(end.0 - start.0), abs(end.1 - start.1))
        let steps = max(Int(degrees * pointsPerDegree), 1)
        // `0...steps` zählt von 0 bis einschließlich `steps`. `map` macht aus jeder Zahl einen Punkt.
        return (0 ... steps).map { step in
            let fraction = Double(step) / Double(steps)
            return ScenePositionConverter.position(
                latitude: start.0 + fraction * (end.0 - start.0),
                longitude: start.1 + fraction * (end.1 - start.1),
                radius: radius
            )
        }
    }

    /// Material für die Linien: selbstleuchtend, damit man sie auch auf der Nachtseite sieht,
    /// und halb durchsichtig, damit sie die Erde nicht zudecken.
    private static func lineMaterial(white: Double, opacity: Float) -> UnlitMaterial {
        var material = UnlitMaterial(color: .init(white: white, alpha: 1))
        material.blending = .transparent(opacity: .init(floatLiteral: opacity))
        return material
    }
}
