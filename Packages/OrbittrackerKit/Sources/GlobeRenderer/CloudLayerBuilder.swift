import Foundation
import RealityKit

/// Baut eine dezente, transparente Wolkenschicht.
@MainActor
enum CloudLayerBuilder {
    static let name = "Clouds"

    static let radius: Float = 1.004

    enum LoadError: Error {
        case textureMissing
    }

    static func make() async throws -> ModelEntity {
        guard let url = Bundle.module.url(
            forResource: "earth_clouds",
            withExtension: "png"
        ) else {
            throw LoadError.textureMissing
        }

        let cloudTexture = try await TextureResource(
            contentsOf: url,
            options: .init(semantic: .color)
        )

        var material = UnlitMaterial()
        material.color = .init(texture: .init(cloudTexture))
        material.blending = .transparent(opacity: 0.30)

        let clouds = try ModelEntity(
            mesh: EarthSphereShape.patch(),
            materials: [material]
        )

        clouds.name = name
        clouds.scale = SIMD3(repeating: radius)

        return clouds
    }
}

