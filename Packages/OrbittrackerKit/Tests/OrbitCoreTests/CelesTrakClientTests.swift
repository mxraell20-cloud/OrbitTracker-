import Foundation
import OrbitCore
import Testing

/// Prüft Laden, Zwischenspeichern und Offline-Verhalten, ohne echtes Internet.
///
/// Läuft nacheinander, weil sich alle Tests den gefälschten Server (`StubURLProtocol`) teilen.
@Suite(.serialized)
struct CelesTrakClientTests {
    private let cacheDirectory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    // Echte Uhrzeit, weil das System neuen Dateien ebenfalls die echte Uhrzeit gibt.
    private let now = Date()

    @Test func usesFreshCacheWithoutAskingCelesTrak() async throws {
        try saveCache(age: 60 * 60)
        StubURLProtocol.respond { _ in Issue.record("CelesTrak darf nicht gefragt werden"); throw URLError(.badURL) }

        let elements = try await client().elements(catalogNumber: 25544, now: now)

        #expect(elements.first?.noradIndex == 25544)
        #expect(StubURLProtocol.requestCount == 0)
    }

    @Test func downloadsAndSavesWhenCacheIsOld() async throws {
        try saveCache(age: 4 * 60 * 60)
        let issJSON = try fixture("iss-omm")
        StubURLProtocol.respond { request in
            #expect(request.url?.query()?.contains("CATNR=25544") == true)
            return (200, issJSON)
        }

        _ = try await client().elements(catalogNumber: 25544, now: now)

        #expect(StubURLProtocol.requestCount == 1)
        let saved = try cacheFile().resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate
        #expect(try #require(saved) > now.addingTimeInterval(-60))
    }

    @Test func loadsGroupsWithTheirOwnCacheFile() async throws {
        let issJSON = try fixture("iss-omm")
        StubURLProtocol.respond { request in
            #expect(request.url?.query()?.contains("GROUP=stations") == true)
            return (200, issJSON)
        }

        _ = try await client().elements(group: "stations", now: now)

        #expect(FileManager.default.fileExists(atPath: cacheDirectory.appending(path: "group-stations.json").path()))
    }

    @Test func fallsBackToOldCacheWhenOffline() async throws {
        try saveCache(age: 24 * 60 * 60)
        StubURLProtocol.respond { _ in throw URLError(.notConnectedToInternet) }

        let elements = try await client().elements(catalogNumber: 25544, now: now)

        #expect(elements.first?.noradIndex == 25544)
    }

    @Test func neverCachesAnErrorPage() async throws {
        StubURLProtocol.respond { _ in (403, Data("Zu viele Anfragen".utf8)) }

        await #expect(throws: (any Error).self) {
            try await client().elements(catalogNumber: 25544, now: now)
        }
        #expect(!FileManager.default.fileExists(atPath: try cacheFile().path()))
    }

    // MARK: - Hilfen

    private func client() -> CelesTrakClient {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        return CelesTrakClient(cacheDirectory: cacheDirectory, session: URLSession(configuration: configuration))
    }

    private func cacheFile() throws -> URL {
        cacheDirectory.appending(path: "catnr-25544.json")
    }

    /// Legt die ISS-Testdaten als Cache ab, als wären sie vor `age` Sekunden geladen worden.
    private func saveCache(age: TimeInterval) throws {
        try FileManager.default.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
        try fixture("iss-omm").write(to: cacheFile())
        try FileManager.default.setAttributes([.modificationDate: now.addingTimeInterval(-age)], ofItemAtPath: cacheFile().path())
    }
}

/// Fängt alle Anfragen der Test-Session ab und antwortet mit festen Daten statt mit dem Internet.
final class StubURLProtocol: URLProtocol, @unchecked Sendable {
    private nonisolated(unsafe) static var handler: ((URLRequest) throws -> (Int, Data))?
    nonisolated(unsafe) static var requestCount = 0

    static func respond(with handler: @escaping (URLRequest) throws -> (Int, Data)) {
        self.handler = handler
        requestCount = 0
    }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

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
