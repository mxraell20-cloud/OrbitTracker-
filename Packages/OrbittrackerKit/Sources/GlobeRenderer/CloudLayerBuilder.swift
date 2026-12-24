import Foundation
import RealityKit

/// Baut die Wolkenschicht: eine zweite, etwas größere Kugel mit durchsichtigem Wolkenbild.
///
/// - Lädt das Wolkenbild `clouds_4k.jpg`. Darin sagt die Helligkeit, wie dicht die Wolke ist:
///   weiß = deckend, schwarz = klarer Himmel.
/// - Legt es als weißes, beleuchtetes Material auf eine Kugel knapp über der Erde. Die Wolken werden so
///   auf der Nachtseite dunkel, genau wie die Erde darunter.
///
/// Das Bild ist ein festes Foto: NASA Blue Marble Clouds, aufgenommen 2001 vom Satelliten Terra (MODIS).
/// Erzeugt von `Scripts/prepare-map-data.py`. Später sollen echte, aktuelle Wolken kommen (z. B. NASA GIBS).
@MainActor
enum CloudLayerBuilder {
    /// Name, unter dem man die Wolken in der Szene wiederfindet.
    static let name = "Clouds"

    /// Abstand zur Erdmitte. 1,008 Erdradien ≈ 50 km über dem Boden. Echte Wolken sind tiefer,
    /// aber mit weniger Abstand flackern Wolken und Stadtlichter (die bei 1,001 liegen) ineinander.
    static let radius: Float = 1.008

    /// Was beim Laden der Wolken schiefgehen kann.
    ///
    /// - `textureMissing`: Das Wolkenbild fehlt im App-Paket.
    enum LoadError: Error {
        case textureMissing
    }

    /// Baut die Wolkenkugel. `async`, weil das Laden des großen Bildes etwas dauert.
    static func make() async throws -> ModelEntity {
        guard let url = Bundle.module.url(forResource: "clouds_4k", withExtension: "jpg") else {
            throw LoadError.textureMissing
        }
        // `.raw` sagt: Das Bild enthält keine Farben, sondern Zahlen (hier: wie deckend die Wolke ist).
        let opacityTexture = try await TextureResource(contentsOf: url, options: .init(semantic: .raw))

        // `PhysicallyBasedMaterial` reagiert auf Licht wie echte Oberflächen.
        var material = PhysicallyBasedMaterial()
        material.baseColor = .init(tint: .white)
        // Wolken glänzen nicht: ganz rau, kein Metall.
        material.roughness = .init(floatLiteral: 1)
        material.metallic = .init(floatLiteral: 0)
        // Die Durchsichtigkeit kommt aus dem Wolkenbild: dunkle Stellen lassen die Erde durchscheinen.
        material.blending = .transparent(opacity: .init(scale: 1, texture: .init(opacityTexture)))

        // Dieselbe Kugelform wie die Erde. So passt das Wolkenbild genau auf die Länder darunter.
        let clouds = try ModelEntity(mesh: EarthSphereShape.patch(), materials: [material])
        clouds.name = name
        clouds.scale = SIMD3(repeating: radius)
        return clouds
    }
}
