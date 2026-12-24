import Foundation
import OrbitCore
import Testing

/// Prüft Laden, Zwischenspeichern und Offline-Verhalten, ohne echtes Internet.
///
/// Läuft nacheinander, weil sich alle Tests den gefälschten Server (`StubURLProtocol`) teilen.
///
/// So funktionieren Tests: `@Test` markiert eine Testfunktion, `#expect(…)` prüft, ob eine Aussage stimmt.
/// Stimmt sie nicht, schlägt der Test fehl. Starten mit `swift test` im Terminal oder ⌘U in Xcode.
@Suite(.serialized)
struct OrbitDataDownloaderTests {
    private let cacheDirectory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    /// Echte Uhrzeit, weil das System neuen Dateien ebenfalls die echte Uhrzeit gibt.
    private let now = Date()

    /// Gespeicherte Daten sind 1 Stunde alt: CelesTrak wird nicht gefragt.
    @Test func usesFreshCacheWithoutAskingCelesTrak() async throws {
        try saveCache(age: 60 * 60)
        StubURLProtocol.respond { _ in Issue.record("CelesTrak darf nicht gefragt werden"); throw URLError(.badURL) }

        let elements = try await downloader().elements(catalogNumber: 25544, now: now)

        #expect(elements.first?.noradIndex == 25544)
        #expect(StubURLProtocol.requestCount == 0)
    }

    /// Gespeicherte Daten sind 4 Stunden alt: Es wird neu geladen und gespeichert.
    @Test func downloadsAndSavesWhenCacheIsOld() async throws {
        try saveCache(age: 4 * 60 * 60)
        let issJSON = try fixture("iss-omm")
        StubURLProtocol.respond { request in
            #expect(request.url?.query()?.contains("CATNR=25544") == true)
            return (200, issJSON)
        }

        _ = try await downloader().elements(catalogNumber: 25544, now: now)

        #expect(StubURLProtocol.requestCount == 1)
        let saved = try cacheFile().resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate
        #expect(try #require(saved) > now.addingTimeInterval(-60))
    }

    /// Jede Gruppe bekommt eine eigene Datei, z. B. „group-stations.json“.
    @Test func loadsGroupsWithTheirOwnCacheFile() async throws {
        let issJSON = try fixture("iss-omm")
        StubURLProtocol.respond { request in
            #expect(request.url?.query()?.contains("GROUP=stations") == true)
            return (200, issJSON)
        }

        _ = try await downloader().elements(group: "stations", now: now)

        #expect(FileManager.default.fileExists(atPath: cacheDirectory.appending(path: "group-stations.json").path()))
    }

    /// CelesTrak ist nicht erreichbar: Die alten Daten werden genommen.
    @Test func fallsBackToOldCacheWhenOffline() async throws {
        try saveCache(age: 24 * 60 * 60)
        StubURLProtocol.respond { _ in throw URLError(.notConnectedToInternet) }

        let elements = try await downloader().elements(catalogNumber: 25544, now: now)

        #expect(elements.first?.noradIndex == 25544)
    }

    /// CelesTrak antwortet mit Fehler 403: Es wird nichts gespeichert.
    @Test func neverCachesAnErrorPage() async throws {
        StubURLProtocol.respond { _ in (403, Data("Zu viele Anfragen".utf8)) }

        await #expect(throws: (any Error).self) {
            try await downloader().elements(catalogNumber: 25544, now: now)
        }
        #expect(try !FileManager.default.fileExists(atPath: cacheFile().path()))
    }

    /// Offline: alte Daten nehmen, ohne CelesTrak überhaupt zu fragen.
    @Test func offlineUsesOldCacheWithoutAskingCelesTrak() async throws {
        try saveCache(age: 24 * 60 * 60)
        StubURLProtocol.respond { _ in Issue.record("Offline darf nichts geladen werden"); throw URLError(.badURL) }

        let elements = try await downloader().elements(catalogNumber: 25544, now: now, allowDownload: false)

        #expect(elements.first?.noradIndex == 25544)
        #expect(StubURLProtocol.requestCount == 0)
    }

    /// Offline und noch nie geladen: Es kommt der Fehler `noCachedData`.
    @Test func offlineWithoutCacheReportsMissingData() async throws {
        StubURLProtocol.respond { _ in Issue.record("Offline darf nichts geladen werden"); throw URLError(.badURL) }

        await #expect(throws: OrbitDataDownloader.FetchError.self) {
            try await downloader().elements(group: "stations", now: now, allowDownload: false)
        }
        #expect(StubURLProtocol.requestCount == 0)
    }

    /// Neu laden, wenn noch nie geladen oder älter als 3 Stunden.
    @Test func needsUpdateAfterThreeHours() throws {
        let downloader = downloader()
        #expect(downloader.needsUpdate(group: "stations", now: now))

        try saveCache(age: 2 * 60 * 60, file: groupCacheFile())
        #expect(!downloader.needsUpdate(group: "stations", now: now))
        #expect(try #require(downloader.lastUpdate(group: "stations")) < now)

        try saveCache(age: 3 * 60 * 60 + 1, file: groupCacheFile())
        #expect(downloader.needsUpdate(group: "stations", now: now))
    }

    // MARK: - Hilfen

    /// Ein Downloader, der den gefälschten Server statt des Internets benutzt.
    private func downloader() -> OrbitDataDownloader {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        return OrbitDataDownloader(cacheDirectory: cacheDirectory, session: URLSession(configuration: configuration))
    }

    /// Speicherort der ISS-Testdatei.
    private func cacheFile() throws -> URL {
        cacheDirectory.appending(path: "catnr-25544.json")
    }

    /// Speicherort der Datei für die Gruppe „stations“.
    private func groupCacheFile() -> URL {
        cacheDirectory.appending(path: "group-stations.json")
    }

    /// Legt die ISS-Testdaten als Cache ab, als wären sie vor `age` Sekunden geladen worden.
    private func saveCache(age: TimeInterval, file: URL? = nil) throws {
        let file = try file ?? cacheFile()
        try FileManager.default.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
        try fixture("iss-omm").write(to: file)
        try FileManager.default.setAttributes([.modificationDate: now.addingTimeInterval(-age)], ofItemAtPath: file.path())
    }
}

/// Fängt alle Anfragen der Test-Session ab und antwortet mit festen Daten statt mit dem Internet.
///
/// `URLProtocol` ist Apples Andockstelle, um Internetanfragen selbst zu beantworten.
/// Der Test legt mit `respond` fest, was der „Server“ antworten soll.
final class StubURLProtocol: URLProtocol, @unchecked Sendable {
    /// Die Antwort, die der Test festgelegt hat: Statuscode und Daten.
    private nonisolated(unsafe) static var handler: ((URLRequest) throws -> (Int, Data))?
    /// Wie oft „im Internet“ gefragt wurde. Tests prüfen damit, ob CelesTrak gefragt worden wäre.
    nonisolated(unsafe) static var requestCount = 0

    /// Legt fest, was der gefälschte Server antwortet, und setzt den Zähler zurück.
    static func respond(with handler: @escaping (URLRequest) throws -> (Int, Data)) {
        self.handler = handler
        requestCount = 0
    }

    /// Alle Anfragen abfangen.
    override class func canInit(with request: URLRequest) -> Bool {
        true
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    /// Wird bei jeder Anfrage aufgerufen: Antwort bauen und an die Session zurückgeben.
    override func startLoading() {
        Self.requestCount += 1
        do {
            let (status, data) = try Self.handler?(request) ?? { throw URLError(.notConnectedToInternet) }()
            let response = HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: nil)!
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}
