import Foundation
import SatelliteKit

/// Lädt Bahndaten von CelesTrak aus dem Internet und speichert sie auf dem Gerät.
///
/// - Holt einzelne Satelliten (Katalognummer) oder ganze Gruppen (z. B. GPS).
/// - Speichert jede Antwort als Datei, damit die App auch offline startet.
/// - Fragt CelesTrak höchstens alle 3 Stunden, sonst kommt die gespeicherte Datei.
/// - Sagt, wann eine Gruppe zuletzt geladen wurde und ob sie neu geladen werden muss.
/// - Lädt offline gar nicht erst herunter, sondern gibt die gespeicherten Daten zurück, auch alte.
///
/// Neu geladen wird nur, wenn die gespeicherte Antwort älter als `refreshInterval` ist.
/// Ist CelesTrak nicht erreichbar, werden die alten Daten verwendet.
///
/// `struct` ist ein Datentyp, der beim Weitergeben kopiert wird. `Sendable` heißt: Er darf
/// gefahrlos zwischen gleichzeitig laufenden Aufgaben (Threads) weitergereicht werden.
public struct OrbitDataDownloader: Sendable {
    /// So lange gelten gespeicherte Daten als frisch: 3 Stunden, in Sekunden gerechnet.
    /// CelesTrak erlaubt dieselbe Abfrage höchstens alle 2 Stunden. Wir bleiben mit 3 Stunden darunter.
    public static let refreshInterval: TimeInterval = 3 * 60 * 60

    /// Was beim Herunterladen schiefgehen kann.
    ///
    /// - `badStatus`: CelesTrak hat mit einem Fehlercode geantwortet, z. B. 403 bei zu vielen Abfragen.
    /// - `noCachedData`: Offline und noch nie geladen, es gibt also gar keine Daten.
    public enum FetchError: Error {
        case badStatus(Int)
        case noCachedData
    }

    /// Ordner auf dem Gerät, in dem die heruntergeladenen Dateien liegen („Cache“).
    private let cacheDirectory: URL
    /// Apples Werkzeug für Internetabfragen. In Tests wird hier ein gefälschter Server eingesetzt.
    private let session: URLSession

    /// Erzeugt einen Downloader. Beide Werte haben Standardwerte, darum reicht meist `OrbitDataDownloader()`.
    ///
    /// - Parameter cacheDirectory: Speicherort, standardmäßig „Application Support/CelesTrak“.
    ///   Nicht „Caches“, denn den Caches-Ordner darf iOS jederzeit leeren.
    public init(
        cacheDirectory: URL = .applicationSupportDirectory.appending(path: "CelesTrak"),
        session: URLSession = .shared
    ) {
        // `self.` meint die Eigenschaft des Objekts, ohne `self.` den gleichnamigen Parameter.
        self.cacheDirectory = cacheDirectory
        self.session = session
    }

    /// Bahndaten eines einzelnen Satelliten, z. B. 25544 für die ISS.
    ///
    /// - `async`: Die Funktion wartet auf das Internet. Wer sie aufruft, schreibt `await` davor.
    ///   Die App bleibt währenddessen bedienbar.
    /// - Parameter now: die aktuelle Uhrzeit. Tests können hier eine andere Zeit einsetzen.
    /// - Parameter allowDownload: `false`, wenn das Gerät offline ist. Dann kommen nur gespeicherte Daten,
    ///   egal wie alt.
    public func elements(catalogNumber: UInt, now: Date = Date(), allowDownload: Bool = true) async throws -> [Elements] {
        try await elements(
            query: "CATNR=\(catalogNumber)",
            cacheFile: cacheFile(catalogNumber: catalogNumber),
            now: now,
            allowDownload: allowDownload
        )
    }

    /// Bahndaten einer CelesTrak-Gruppe, z. B. `stations` oder `gps-ops`.
    /// Die Namen stehen auf https://celestrak.org/NORAD/elements/
    ///
    /// - Parameter allowDownload: `false`, wenn das Gerät offline ist. Dann kommen nur gespeicherte Daten,
    ///   egal wie alt.
    public func elements(group: String, now: Date = Date(), allowDownload: Bool = true) async throws -> [Elements] {
        // `\(group)` setzt den Wert der Variablen in den Text ein, z. B. "GROUP=stations".
        try await elements(
            query: "GROUP=\(group)",
            cacheFile: cacheFile(group: group),
            now: now,
            allowDownload: allowDownload
        )
    }

    /// Wann die Gruppe zuletzt von CelesTrak geladen wurde. `nil` („nichts“), wenn noch nie.
    ///
    /// Das `?` hinter `Date` heißt: Es kann ein Datum zurückkommen oder `nil`.
    public func lastUpdate(group: String) -> Date? {
        cacheDate(of: cacheFile(group: group))
    }

    /// Ob die Gruppe neu geladen werden muss: noch nie geladen oder älter als `refreshInterval`.
    public func needsUpdate(group: String, now: Date = Date()) -> Bool {
        // `guard let` prüft, ob es ein Datum gibt. Wenn nicht (nie geladen), geht es in den `else`-Zweig.
        guard let saved = lastUpdate(group: group) else { return true }
        // Sekunden seit dem letzten Laden mit 3 Stunden vergleichen.
        return now.timeIntervalSince(saved) >= Self.refreshInterval
    }

    /// Die eigentliche Arbeit für Gruppen und einzelne Satelliten. `private` heißt: nur in dieser Datei nutzbar.
    ///
    /// Reihenfolge:
    /// 1. Gespeicherte Datei jünger als 3 Stunden? Dann diese nehmen.
    /// 2. Offline? Dann die gespeicherte Datei nehmen, egal wie alt.
    /// 3. Sonst von CelesTrak laden. Scheitert das, doch die alte Datei nehmen.
    private func elements(query: String, cacheFile: URL, now: Date, allowDownload: Bool) async throws -> [Elements] {
        // Schritt 1: `if let` packt das Datum aus, falls es eins gibt. Danach wird das Alter geprüft.
        if let saved = cacheDate(of: cacheFile), now.timeIntervalSince(saved) < Self.refreshInterval {
            return try OrbitDataDecoder.decode(Data(contentsOf: cacheFile))
        }

        // Schritt 2: Offline erst gar nicht fragen, sondern gleich die alten Daten nehmen.
        guard allowDownload else {
            // `try?` macht aus einem Fehler einfach `nil`. Gibt es keine Datei, melden wir `noCachedData`.
            guard let saved = try? Data(contentsOf: cacheFile) else { throw FetchError.noCachedData }
            return try OrbitDataDecoder.decode(saved)
        }

        // Schritt 3: `do` probiert den Block. Geht darin etwas schief, springt Swift zu `catch`.
        do {
            // Die Adresse bei CelesTrak. Das `!` am Ende heißt: Wir sind sicher, dass die Adresse gültig ist.
            let url = URL(string: "https://celestrak.org/NORAD/elements/gp.php?\(query)&FORMAT=json")!
            // Hier wartet die App auf die Antwort aus dem Internet.
            let (data, response) = try await session.data(from: url)
            // 200 ist der HTTP-Code für „alles in Ordnung“. Fehlt er, nehmen wir 0.
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            guard status == 200 else { throw FetchError.badStatus(status) }

            // Erst prüfen, dann speichern, damit nie eine kaputte Antwort im Cache landet.
            let elements = try OrbitDataDecoder.decode(data)
            try FileManager.default.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
            // `.atomic` schreibt erst in eine Hilfsdatei und tauscht dann. So gibt es nie eine halbe Datei.
            try data.write(to: cacheFile, options: .atomic)
            return elements
        } catch {
            // Kein Netz oder CelesTrak antwortet nicht: alte Daten sind besser als keine.
            guard let saved = try? Data(contentsOf: cacheFile) else { throw error }
            return try OrbitDataDecoder.decode(saved)
        }
    }

    /// Dateiname für einen einzelnen Satelliten, z. B. „catnr-25544.json“.
    private func cacheFile(catalogNumber: UInt) -> URL {
        cacheDirectory.appending(path: "catnr-\(catalogNumber).json")
    }

    /// Dateiname für eine Gruppe, z. B. „group-stations.json“.
    private func cacheFile(group: String) -> URL {
        cacheDirectory.appending(path: "group-\(group).json")
    }

    /// Wann die Datei zuletzt geändert wurde, also wann wir sie heruntergeladen haben. `nil`, wenn es sie nicht gibt.
    private func cacheDate(of file: URL) -> Date? {
        try? file.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate
    }
}
