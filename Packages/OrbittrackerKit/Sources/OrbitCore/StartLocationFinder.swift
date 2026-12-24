import Foundation

/// Ein Ort auf der Erde, angegeben mit Breite und Länge in Grad.
///
/// - Breite: −90 (Südpol) bis 90 (Nordpol).
/// - Länge: −180 (West) bis 180 (Ost), 0 ist Greenwich.
///
/// `Equatable` heißt: Zwei Orte kann man mit `==` vergleichen. `Sendable` heißt: Der Wert darf
/// gefahrlos zwischen Threads weitergegeben werden.
public struct GeoCoordinate: Equatable, Sendable {
    public let latitude: Double
    public let longitude: Double

    public init(latitude: Double, longitude: Double) {
        self.latitude = latitude
        self.longitude = longitude
    }
}

/// Findet heraus, über welchem Ort die Kamera beim Start stehen soll, ohne nach dem Standort zu fragen.
///
/// - Nimmt zuerst die Region aus den Geräteeinstellungen (z. B. „DE“) und schlägt die Mitte des Landes nach.
/// - Gibt es keine passende Region, nimmt es die Zeitzone (z. B. „Europe/Berlin“) und schlägt die Stadt nach.
/// - Passt beides nicht, gibt es `nil` zurück. Dann bleibt die Kamera über Breite 0° / Länge 0°.
///
/// Die Tabellen liegen als JSON im App-Paket. Erzeugt werden sie von `Scripts/prepare-map-data.py`:
/// Ländermittelpunkte aus Natural Earth, Zeitzonen aus der Datei `zone.tab` der Zeitzonen-Datenbank.
/// Beides ist gemeinfrei.
public enum StartLocationFinder {
    /// Startort für die Einstellungen dieses Geräts.
    public static func currentCoordinate() -> GeoCoordinate? {
        coordinate(
            regionCode: Locale.current.region?.identifier,
            timeZoneID: TimeZone.current.identifier
        )
    }

    /// Startort für eine Region und eine Zeitzone. Getrennt von `currentCoordinate`, damit Tests
    /// beliebige Einstellungen ausprobieren können.
    ///
    /// - Parameters:
    ///   - regionCode: Ländercode wie „DE“, oder `nil`, wenn keine Region eingestellt ist.
    ///     Regionen wie „001“ (Welt) oder „150“ (Europa) stehen nicht in der Tabelle und werden übersprungen.
    ///   - timeZoneID: Name der Zeitzone wie „Europe/Berlin“.
    public static func coordinate(regionCode: String?, timeZoneID: String) -> GeoCoordinate? {
        // `if let` packt den Wert nur aus, wenn er nicht `nil` ist. Mehrere Bedingungen mit Komma
        // müssen alle stimmen.
        if let regionCode, let center = countryCenters[regionCode.uppercased()] {
            return center
        }
        return timeZonePositions[timeZoneID]
    }

    /// Ländercode → Mitte des Landes. `static let` wird erst beim ersten Zugriff geladen, dann nie wieder.
    static let countryCenters = loadTable(named: "country_centers")

    /// Zeitzone → Stadt, nach der die Zeitzone benannt ist.
    static let timeZonePositions = loadTable(named: "time_zone_positions")

    /// Lädt eine Tabelle der Form `{"DE": [50.96, 9.68], …}` aus dem App-Paket.
    ///
    /// Fehlt die Datei oder ist sie kaputt, gibt es eine leere Tabelle. Die App startet dann einfach
    /// über Breite 0° / Länge 0° statt abzustürzen.
    private static func loadTable(named name: String) -> [String: GeoCoordinate] {
        // `try?` macht aus einem Fehler einfach `nil`. `guard … else` bricht dann ab.
        guard let url = Bundle.module.url(forResource: name, withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let table = try? JSONDecoder().decode([String: [Double]].self, from: data)
        else { return [:] }

        // `compactMapValues` wandelt jeden Eintrag um und lässt die weg, bei denen `nil` herauskommt.
        return table.compactMapValues { pair in
            pair.count == 2 ? GeoCoordinate(latitude: pair[0], longitude: pair[1]) : nil
        }
    }
}
