@testable import OrbitCore
import Testing

/// Prüft, über welchem Ort die Kamera beim Start steht.
///
/// So funktionieren Tests: `@Test` markiert eine Testfunktion, `#expect(…)` prüft, ob eine Aussage stimmt.
/// Stimmt sie nicht, schlägt der Test fehl. Starten mit `swift test` im Terminal oder ⌘U in Xcode.
struct StartLocationFinderTests {
    /// Region „DE“: Die Kamera steht über der Mitte Deutschlands.
    @Test func regionGermanyGivesCenterOfGermany() throws {
        let coordinate = try #require(StartLocationFinder.coordinate(regionCode: "DE", timeZoneID: "UTC"))
        #expect((50 ... 52).contains(coordinate.latitude))
        #expect((9 ... 11).contains(coordinate.longitude))
    }

    /// Die Region gewinnt gegen die Zeitzone: Wer in Berlin „US“ einstellt, sieht die USA.
    @Test func regionWinsOverTimeZone() throws {
        let coordinate = try #require(
            StartLocationFinder.coordinate(regionCode: "US", timeZoneID: "Europe/Berlin")
        )
        #expect(coordinate.longitude < -60)
    }

    /// Frankreich hat bei Natural Earth keinen offiziellen Code. Es muss trotzdem gefunden werden.
    @Test func franceIsFoundByReplacementCode() throws {
        let coordinate = try #require(StartLocationFinder.coordinate(regionCode: "FR", timeZoneID: "UTC"))
        #expect((45 ... 48).contains(coordinate.latitude))
    }

    /// Keine Region eingestellt: Die Zeitzone „Europe/Berlin“ führt nach Berlin.
    @Test func timeZoneIsUsedWithoutRegion() throws {
        let coordinate = try #require(
            StartLocationFinder.coordinate(regionCode: nil, timeZoneID: "Europe/Berlin")
        )
        #expect(abs(coordinate.latitude - 52.5) < 0.1)
        #expect(abs(coordinate.longitude - 13.37) < 0.1)
    }

    /// Region „001“ (die ganze Welt) ist kein Land. Dann zählt die Zeitzone.
    @Test func worldRegionFallsBackToTimeZone() throws {
        let coordinate = try #require(
            StartLocationFinder.coordinate(regionCode: "001", timeZoneID: "America/New_York")
        )
        #expect(abs(coordinate.longitude + 74) < 0.1)
    }

    /// Weder Region noch bekannte Zeitzone: kein Ergebnis, die Kamera bleibt über 0° / 0°.
    @Test func unknownSettingsGiveNoLocation() {
        #expect(StartLocationFinder.coordinate(regionCode: nil, timeZoneID: "UTC") == nil)
    }
}
