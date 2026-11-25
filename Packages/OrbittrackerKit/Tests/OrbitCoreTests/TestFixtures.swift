import Foundation
import Testing

/// Lädt eine JSON-Datei aus `Tests/OrbitCoreTests/Fixtures`.
func fixture(_ name: String) throws -> Data {
    let url = try #require(Bundle.module.url(forResource: name, withExtension: "json", subdirectory: "Fixtures"))
    return try Data(contentsOf: url)
}
