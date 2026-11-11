import Foundation
import RealityKit

/// Die Erde als 3D-Objekt mit Tagestextur und vorbereiteten Nachtlichtern.
@MainActor
enum EarthEntity {

    enum LoadError: Error {
        case textureMissing
    }

    static func make() async throws -> ModelEntity {


        guard let dayURL = Bundle.module.url(
            forResource: "earth_day_8k",
            withExtension: "jpg"
        ) else {
            throw LoadError.textureMissing
        }

        let dayTexture = try await TextureResource(
            contentsOf: dayURL,
            options: .init(semantic: .color)
        )

        var dayMaterial = SimpleMaterial()
        dayMaterial.color = .init(texture: .init(dayTexture))

        let earth = ModelEntity(
            mesh: try EarthMesh.patch(),
            materials: [dayMaterial]
        )

        earth.name = "Earth"


        let nightImage = try NightLightsTexture.makeTransparent()

        let nightTexture = try await TextureResource(
            image: nightImage,
            withName: "earth_night_lights",
            options: .init(semantic: .color)
        )

        var nightMaterial = UnlitMaterial()
        nightMaterial.color = .init(texture: .init(nightTexture))
        nightMaterial.blending = .transparent(opacity: 1.0)


        let nightLights = ModelEntity(
            mesh: try EarthMesh.patch(),
            materials: [nightMaterial]
        )

        nightLights.name = "NightLights"
        nightLights.scale = SIMD3<Float>(repeating: 1.001)

        earth.addChild(nightLights)

        return earth
    }
}

