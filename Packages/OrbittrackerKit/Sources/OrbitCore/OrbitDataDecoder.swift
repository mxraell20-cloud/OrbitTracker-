// `import` holt fertigen Code aus anderen Bibliotheken in diese Datei.
// Foundation ist Apples Grundbibliothek (Datum, Dateien, JSON …).
// SatelliteKit ist die Bibliothek, die Satellitenbahnen berechnet.
import Foundation
import SatelliteKit

/// Übersetzt die Bahndaten von CelesTrak (Text im JSON-Format) in Swift-Objekte.
///
/// - Wandelt die JSON-Antwort von CelesTrak in Bahnelemente für SatelliteKit um.
/// - Bricht mit einem Fehler ab, wenn ein Eintrag nicht ins Format passt.
///
/// Das Format heißt OMM. Wir nutzen es statt des älteren TLE-Formats,
/// weil TLE keine Katalognummern über 99.999 darstellen kann.
///
/// Warum `enum`? Ein `enum` ohne Fälle kann man nicht erzeugen. Es dient hier nur als
/// Behälter für eine Funktion, die man direkt über den Namen aufruft:
/// `OrbitDataDecoder.decode(daten)`.
public enum OrbitDataDecoder {
    /// Liest die Bahndaten aus `data` (den Bytes der Datei) und gibt eine Liste zurück.
    ///
    /// - `static`: Die Funktion gehört zum Typ selbst, man braucht kein Objekt davon.
    /// - `throws`: Die Funktion kann einen Fehler werfen. Wer sie aufruft, muss `try` davorschreiben.
    /// - `[Elements]`: eine Liste (Array) von Bahnelementen, ein Eintrag pro Satellit.
    public static func decode(_ data: Data) throws -> [Elements] {
        // Der JSONDecoder liest JSON-Text und füllt daraus Swift-Objekte.
        let decoder = JSONDecoder()
        // CelesTrak schreibt Datumsangaben mit Mikrosekunden, z. B. "2026-11-25T10:15:30.123456".
        // SatelliteKit bringt dafür ein passendes Datumsformat mit.
        decoder.dateDecodingStrategy = .formatted(DateFormatter.iso8601Micros)
        // `[Elements].self` sagt dem Decoder: Erwartet wird eine Liste von Bahnelementen.
        return try decoder.decode([Elements].self, from: data)
    }
}
