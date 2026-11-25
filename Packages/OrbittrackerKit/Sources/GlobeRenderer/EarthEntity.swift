import Foundation
import RealityKit

/// Die Erde als 3D-Objekt: Dreiecksnetz aus `EarthMesh` mit Tagestextur und Stadtlichtern.
///
/// - Lädt das 8K-Erdbild aus dem App-Paket und legt es als beleuchtetes Material auf das Dreiecksnetz.
///   So entsteht mit dem Sonnenlicht aus `GlobeView` die Tag-Nacht-Grenze.
/// - Legt knapp darüber eine zweite Kugel mit den Stadtlichtern (`NightLightsTexture`).
@MainActor
enum EarthEntity {
    /// Was beim Laden der Erde schiefgehen kann.
    ///
    /// - `textureMissing`: Das Erdbild fehlt im App-Paket.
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

