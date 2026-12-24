import Foundation
import RealityKit

/// Baut die Erde als fertiges 3D-Objekt: Kugelform mit Erdbild und Stadtlichtern.
///
/// - Lädt das 8K-Erdbild aus dem App-Paket und legt es als beleuchtetes Material auf die Kugel.
///   So entsteht mit dem Sonnenlicht aus `GlobeView` die Tag-Nacht-Grenze.
/// - Legt knapp darüber eine zweite Kugel mit den Stadtlichtern (`CityLightsImageMaker`).
@MainActor
enum EarthModelBuilder {
    /// Was beim Laden der Erde schiefgehen kann.
    ///
    /// - `textureMissing`: Das Erdbild fehlt im App-Paket.
    enum LoadError: Error {
        case textureMissing
    }

    /// Baut die Erde. `async`, weil das Laden des großen Bildes etwas dauert.
    static func make() async throws -> ModelEntity {
        // --- Tagseite ---

        // Den Pfad zum Erdbild im App-Paket suchen. `Bundle.module` ist der Ordner mit unseren Bildern.
        guard let dayURL = Bundle.module.url(
            forResource: "earth_day_8k",
            withExtension: "jpg"
        ) else {
            throw LoadError.textureMissing
        }

        // Das Bild als Textur laden (eine Textur ist ein Bild, das auf eine 3D-Form geklebt wird).
        // `.color` sagt: Das Bild enthält Farben, keine anderen Daten.
        let dayTexture = try await TextureResource(
            contentsOf: dayURL,
            options: .init(semantic: .color)
        )

        // `SimpleMaterial` reagiert auf Licht. Wo die Sonne nicht hinscheint, wird die Erde dunkel.
        var dayMaterial = SimpleMaterial()
        dayMaterial.color = .init(texture: .init(dayTexture))

        // Ein `ModelEntity` ist ein sichtbares 3D-Objekt: Form plus Material.
        let earth = try ModelEntity(
            mesh: EarthSphereShape.patch(),
            materials: [dayMaterial]
        )

        earth.name = "Earth"

        // --- Stadtlichter auf der Nachtseite ---

        // Nachtbild laden, dunkle Stellen durchsichtig machen.
        let nightImage = try CityLightsImageMaker.makeTransparent()

        let nightTexture = try await TextureResource(
            image: nightImage,
            withName: "earth_night_lights",
            options: .init(semantic: .color)
        )

        // `UnlitMaterial` leuchtet selbst und ignoriert das Sonnenlicht. `.transparent` lässt
        // die durchsichtigen Stellen durch, damit man darunter die Erde sieht.
        var nightMaterial = UnlitMaterial()
        nightMaterial.color = .init(texture: .init(nightTexture))
        nightMaterial.blending = .transparent(opacity: 1.0)

        let nightLights = try ModelEntity(
            mesh: EarthSphereShape.patch(),
            materials: [nightMaterial]
        )

        nightLights.name = "NightLights"
        // 0,1 % größer als die Erde, damit die Lichter knapp über der Oberfläche liegen und nicht flackern.
        nightLights.scale = SIMD3<Float>(repeating: 1.001)

        // Als Kind der Erde anhängen: Die Lichter bewegen sich so immer mit der Erde mit.
        earth.addChild(nightLights)

        return earth
    }
}
