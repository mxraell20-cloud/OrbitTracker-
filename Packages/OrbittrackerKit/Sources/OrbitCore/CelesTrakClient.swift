import Foundation
import SatelliteKit

/// Lädt Bahndaten (OMM-JSON) von CelesTrak und speichert sie auf dem Gerät.
///
/// - Holt einzelne Satelliten (Katalognummer) oder ganze Gruppen (z. B. GPS).
/// - Speichert jede Antwort als Datei, damit die App auch offline startet.
/// - Fragt CelesTrak höchstens alle 3 Stunden, sonst kommt die gespeicherte Datei.
///
/// Neu geladen wird nur, wenn die gespeicherte Antwort älter als `refreshInterval` ist.
/// Ist CelesTrak nicht erreichbar, werden die alten Daten verwendet.
public struct CelesTrakClient: Sendable {
    /// CelesTrak erlaubt dieselbe Abfrage höchstens alle 2 Stunden. Wir bleiben mit 3 Stunden darunter.
    public static let refreshInterval: TimeInterval = 3 * 60 * 60

    /// Was beim Herunterladen schiefgehen kann.
    ///
    /// - `badStatus`: CelesTrak hat mit einem Fehlercode geantwortet, z. B. 403 bei zu vielen Abfragen.
    public enum FetchError: Error {
        case badStatus(Int)
    }

    private let cacheDirectory: URL
    private let session: URLSession

    
    public init(
        cacheDirectory: URL = .applicationSupportDirectory.appending(path: "CelesTrak"),
        session: URLSession = .shared
    ) {
        self.cacheDirectory = cacheDirectory
        self.session = session
    }

    /// Bahndaten eines einzelnen Satelliten, z. B. 25544 für die ISS.
    public func elements(catalogNumber: UInt, now: Date = Date()) async throws -> [Elements] {
        try await elements(
            query: "CATNR=\(catalogNumber)",
            cacheFile: cacheDirectory.appending(path: "catnr-\(catalogNumber).json"),
            now: now
        )
    }

    /// Bahndaten einer CelesTrak-Gruppe, z. B. `stations` oder `gps-ops`.
    /// Die Namen stehen auf https://celestrak.org/NORAD/elements/
    public func elements(group: String, now: Date = Date()) async throws -> [Elements] {
        try await elements(
            query: "GROUP=\(group)",
            cacheFile: cacheDirectory.appending(path: "group-\(group).json"),
            now: now
        )
    }

    private func elements(query: String, cacheFile: URL, now: Date) async throws -> [Elements] {
        if let saved = cacheDate(of: cacheFile), now.timeIntervalSince(saved) < Self.refreshInterval {
            return try OMMDecoder.decode(Data(contentsOf: cacheFile))
        }

        do {
            let url = URL(string: "https://celestrak.org/NORAD/elements/gp.php?\(query)&FORMAT=json")!
            let (data, response) = try await session.data(from: url)
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            guard status == 200 else { throw FetchError.badStatus(status) }

            // Erst prüfen, dann speichern, damit nie eine kaputte Antwort im Cache landet.
            let elements = try OMMDecoder.decode(data)
            try FileManager.default.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
            try data.write(to: cacheFile, options: .atomic)
            return elements
        } catch {
            // Kein Netz oder CelesTrak antwortet nicht: alte Daten sind besser als keine.
            guard let saved = try? Data(contentsOf: cacheFile) else { throw error }
            return try OMMDecoder.decode(saved)
        }
    }

    private func cacheDate(of file: URL) -> Date? {
        try? file.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate
    }
}
