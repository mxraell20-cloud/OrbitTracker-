import Foundation
import RealityKit

/// Die Erde als 3D-Objekt: Dreiecksnetz aus `EarthMesh` mit der NASA-Textur.
///
/// - Lädt das 8K-Erdbild aus dem App-Paket.
/// - Legt es als Material ohne Licht auf das Dreiecksnetz.
@MainActor
enum EarthEntity {
    /// Was beim Laden der Erde schiefgehen kann.
    ///
    /// - `textureMissing`: Das Erdbild fehlt im App-Paket.
    enum LoadError: Error {
        case textureMissing
    }

    static func make() async throws -> ModelEntity {
        // Erzeugt mit Scripts/prepare-earth-texture.sh (Erde, 8192 × 4096).
        guard let url = Bundle.module.url(forResource: "earth_day_8k", withExtension: "jpg") else {
            throw LoadError.textureMissing
        }
        let texture = try await TextureResource(contentsOf: url, options: .init(semantic: .color))

       // nutzt unlitmaterial für base color
        var material = UnlitMaterial()
        material.color = .init(texture: .init(texture))

        let entity = ModelEntity(mesh: try EarthMesh.patch(), materials: [material])
        entity.name = "Earth"
        return entity
    }
}
