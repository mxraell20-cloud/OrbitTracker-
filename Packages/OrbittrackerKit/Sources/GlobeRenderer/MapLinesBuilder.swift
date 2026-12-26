import Foundation
import OrbitCore
import RealityKit

/// Baut das Gitternetz und die Ländergrenzen auf der Erde.
@MainActor
enum MapLinesBuilder {
    static let gridName = "Grid"
    static let bordersName = "Borders"

    /// Abstand des Gitternetzes zur Erdmitte.
    static let radius: Double = 1.012

    /// Ländergrenzen liegen unter der Wolkenschicht.
    static let borderRadius: Double = 1.0035

    static let gridThickness: Float = 0.0015
    static let borderThickness: Float = 0.0015

    static let nearCameraThicknessFactor: Float = 1 / 2.5
    static let gridSpacing = 15.0

    private static let pointsPerDegree = 1.0

    enum LoadError: Error {
        case bordersMissing
    }

    /// Baut das Gitternetz.
    static func makeGrid() throws -> ModelEntity {
        var lines: [[SIMD3<Float>]] = []

        for latitude in stride(
            from: -90 + gridSpacing,
            through: 90 - gridSpacing,
            by: gridSpacing
        ) {
            lines.append(line(
                from: (latitude, -180),
                to: (latitude, 180),
                lineRadius: radius
            ))
        }

        for longitude in stride(
            from: -180,
            to: 180,
            by: gridSpacing
        ) {
            lines.append(line(
                from: (-82, longitude),
                to: (82, longitude),
                lineRadius: radius
            ))
        }

        let grid = try makeLines(
            lines,
            thickness: gridThickness,
            opacity: 0.25
        )

        grid.name = gridName
        return grid
    }

    /// Baut die Ländergrenzen.
    static func makeBorders() throws -> ModelEntity {
        guard let url = Bundle.module.url(
            forResource: "country_borders",
            withExtension: "json"
        ) else {
            throw LoadError.bordersMissing
        }

        let flatLines = try JSONDecoder().decode(
            [[Double]].self,
            from: Data(contentsOf: url)
        )

        let lines = flatLines.map { numbers in
            stride(from: 0, to: numbers.count - 1, by: 2).map { index in
                ScenePositionConverter.position(
                    latitude: numbers[index + 1],
                    longitude: numbers[index],
                    radius: borderRadius
                )
            }
        }

        let borders = try makeLines(
            lines,
            thickness: borderThickness,
            opacity: 0.3
        )

        borders.name = bordersName
        return borders
    }

    /// Erstellt die Linien.
    private static func makeLines(
        _ lines: [[SIMD3<Float>]],
        thickness: Float,
        opacity: Float
    ) throws -> ModelEntity {
        let tube = try AdjustableTube(
            lines: lines,
            radius: thickness,
            sides: 4
        )

        let entity = ModelEntity(
            mesh: tube.resource,
            materials: [lineMaterial(white: 1, opacity: opacity)]
        )

        entity.components.set(CameraFittedTube(
            tube: tube,
            normalRadius: thickness,
            maxAngle: thickness * nearCameraThicknessFactor,
            mode: .wholeTube
        ))

        return entity
    }

    /// Erstellt eine Linie zwischen zwei geografischen Punkten.
    private static func line(
        from start: (Double, Double),
        to end: (Double, Double),
        lineRadius: Double
    ) -> [SIMD3<Float>] {
        let degrees = max(
            abs(end.0 - start.0),
            abs(end.1 - start.1)
        )

        let steps = max(Int(degrees * pointsPerDegree), 1)

        return (0 ... steps).map { step in
            let fraction = Double(step) / Double(steps)

            return ScenePositionConverter.position(
                latitude: start.0 + fraction * (end.0 - start.0),
                longitude: start.1 + fraction * (end.1 - start.1),
                radius: lineRadius
            )
        }
    }

    /// Material für die Linien.
    private static func lineMaterial(
        white: Double,
        opacity: Float
    ) -> UnlitMaterial {
        var material = UnlitMaterial(
            color: .init(white: white, alpha: 1)
        )

        material.blending = .transparent(
            opacity: .init(floatLiteral: opacity)
        )

        return material
    }
}
