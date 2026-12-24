import CoreLocation
import OrbitCore

/// Liest den Standort des Geräts, solange der Schalter „Mein Standort“ an ist.
///
/// - Fragt beim ersten Einschalten um Erlaubnis („Beim Verwenden der App“).
/// - Liefert danach jede neue Position als `coordinate`.
/// - Merkt sich, wenn der Nutzer die Erlaubnis verweigert hat, damit das Menü einen Hinweis zeigen kann.
///
/// Der Standort wird nur in der App benutzt, um den blauen Punkt zu zeichnen. Er wird nirgends gespeichert
/// und nicht ins Internet geschickt.
///
/// `@Observable`: Ändert sich `coordinate`, zeichnet SwiftUI die Ansichten neu, die ihn benutzen.
/// `@MainActor`: Alles hier läuft auf dem Haupt-Thread, zusammen mit der Bedienoberfläche.
@Observable
@MainActor
final class UserLocationTracker {
    /// Letzte bekannte Position, oder `nil`, solange es noch keine gibt.
    private(set) var coordinate: GeoCoordinate?
    /// `true`, wenn der Nutzer die Standortfreigabe abgelehnt hat.
    private(set) var isDenied = false

    /// Apples Standortdienst. Wir brauchen ihn nur, um nach der Erlaubnis zu fragen.
    /// `@ObservationIgnored`: Änderungen daran sollen SwiftUI nicht zum Neuzeichnen bringen.
    @ObservationIgnored private let manager = CLLocationManager()

    /// Liest Positionen, bis die Aufgabe beendet wird (z. B. weil der Schalter ausgeschaltet wurde).
    ///
    /// Aufgerufen aus `.task` in `MainScreen`. Wird die Aufgabe abgebrochen, endet die Schleife von selbst.
    func track() async {
        // Zeigt beim ersten Mal den System-Dialog „Darf Orbittracker deinen Standort verwenden?“.
        // Später passiert hier nichts mehr, iOS merkt sich die Antwort.
        manager.requestWhenInUseAuthorization()

        do {
            // `liveUpdates()` liefert immer dann eine Meldung, wenn sich etwas tut: eine neue Position
            // oder eine Änderung der Erlaubnis. `for try await` wartet auf jede Meldung.
            for try await update in CLLocationUpdate.liveUpdates() {
                if update.authorizationDenied || update.authorizationDeniedGlobally {
                    isDenied = true
                    coordinate = nil
                } else if let location = update.location {
                    isDenied = false
                    coordinate = GeoCoordinate(
                        latitude: location.coordinate.latitude,
                        longitude: location.coordinate.longitude
                    )
                }
            }
        } catch {
            // Fehler beim Lesen: Punkt ausblenden statt eine falsche Position zu zeigen.
            coordinate = nil
        }
    }

    /// Vergisst die Position, z. B. wenn der Schalter ausgeschaltet wird.
    func stop() {
        coordinate = nil
    }
}
