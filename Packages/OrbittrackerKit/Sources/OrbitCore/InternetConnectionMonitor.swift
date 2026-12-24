// Network ist Apples Bibliothek für alles rund um Netzwerkverbindungen.
import Network

/// Beobachtet, ob das Gerät gerade Internet hat.
///
/// - Meldet beim Start sofort den aktuellen Stand.
/// - Meldet danach jede Änderung (offline → online und umgekehrt).
/// - Fragt dafür nur das System, sendet selbst nichts ins Internet.
///
/// „Online“ heißt: Das System hat eine nutzbare Verbindung (WLAN oder Mobilfunk). Ob CelesTrak
/// erreichbar ist, zeigt sich erst beim Laden.
public enum InternetConnectionMonitor {
    /// Ein Strom aus `true` (online) und `false` (offline). Gleiche Werte hintereinander kommen nur einmal.
    ///
    /// Ein `AsyncStream` ist wie ein Briefkasten: Werte kommen nach und nach an, und man liest sie mit
    /// `for await wert in strom { … }`. Die Schleife wartet jeweils, bis der nächste Wert da ist.
    public static func updates() -> AsyncStream<Bool> {
        // Erster Strom: alles, was das System meldet.
        let changes = AsyncStream<Bool> { continuation in
            // NWPathMonitor ist Apples Beobachter für die Netzwerkverbindung.
            let monitor = NWPathMonitor()
            // Diese Funktion ruft das System bei jeder Änderung auf. `.satisfied` heißt: Verbindung da.
            monitor.pathUpdateHandler = { path in
                // `yield` legt einen neuen Wert in den Briefkasten.
                continuation.yield(path.status == .satisfied)
            }
            // Wenn niemand mehr zuhört, den Beobachter stoppen, sonst läuft er ewig weiter.
            continuation.onTermination = { _ in monitor.cancel() }
            // Starten. Das System meldet sich auf einer eigenen Warteschlange (Queue), nicht auf der Bedienoberfläche.
            monitor.start(queue: DispatchQueue(label: "Orbittracker.InternetConnectionMonitor"))
        }
        // Zweiter Strom: nur echte Wechsel zwischen online und offline weitergeben.
        return AsyncStream { continuation in
            // `Task` startet eine Aufgabe, die nebenher läuft.
            let task = Task {
                // Das System meldet auch Wechsel zwischen WLAN und Mobilfunk. Die zählen hier nicht.
                var last: Bool?
                // `where isOnline != last` lässt nur Werte durch, die sich vom letzten unterscheiden.
                for await isOnline in changes where isOnline != last {
                    last = isOnline
                    continuation.yield(isOnline)
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }
}
