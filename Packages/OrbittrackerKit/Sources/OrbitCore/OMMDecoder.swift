import Foundation
import SatelliteKit

/// Liest Bahnelemente im OMM-Format (JSON), z. B. von CelesTrak mit `FORMAT=json`.
///
/// - Wandelt die JSON-Antwort von CelesTrak in Bahnelemente für SatelliteKit um.
/// - Bricht mit einem Fehler ab, wenn ein Eintrag nicht ins Format passt.
///
/// OMM ist unser Standardformat. TLE kann keine Katalognummern über 99.999 darstellen.
public enum OMMDecoder {
    public static func decode(_ data: Data) throws -> [Elements] {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .formatted(DateFormatter.iso8601Micros)
        return try decoder.decode([Elements].self, from: data)
    }
}
