import Foundation
import Observation
import OrbitCore
import os

/// Lädt die Satelliten jeder Gruppe und merkt sich, was gerade lädt, geladen ist oder fehlgeschlagen ist.
///
/// - Lädt eine Gruppe erst, wenn sie eingeschaltet wird.
/// - Holt neue Bahndaten nur, wenn das Gerät online ist und die gespeicherten älter als 3 Stunden sind.
/// - Nimmt offline die zuletzt gespeicherten Bahndaten, egal wie alt.
/// - Fasst angedockte Module zu einem Objekt zusammen.
/// - Merkt sich pro Gruppe: lädt, geladen oder fehlgeschlagen.
///
/// `@Observable` heißt: Ändert sich hier etwas, zeichnet SwiftUI alle Views neu, die es anzeigen.
/// Es ist eine `class`, damit alle Views dasselbe Objekt sehen und nicht jeder eine eigene Kopie.
@MainActor
@Observable
final class SatelliteGroupLoader {
    /// Stand einer Gruppe: lädt gerade, geladen (mit den Satelliten) oder fehlgeschlagen.
    ///
    /// `case loaded([SatelliteTracker])` trägt die geladenen Satelliten direkt im Fall mit.
    enum LoadState {
        case loading
        case loaded([SatelliteTracker])
        case failed
    }

    /// Stand pro Gruppe. Gruppen, die noch nie eingeschaltet waren, fehlen hier ganz.
    private(set) var states: [SatelliteGroup: LoadState] = [:]
    /// Ob das Gerät gerade Internet hat. `MainScreen` setzt das aus `InternetConnectionMonitor`.
    var isOnline = false

    private let downloader = OrbitDataDownloader()
    private let logger = Logger(subsystem: "Orbittracker", category: "Data")
    /// Gruppen, die gerade geladen werden. Verhindert doppelte Abrufe, wenn z. B. App-Start und
    /// Netzwechsel gleichzeitig ein Update auslösen.
    private var updating = Set<SatelliteGroup>()

    /// Die geladenen Satelliten einer Gruppe, oder eine leere Liste, wenn (noch) nichts da ist.
    func satellites(in group: SatelliteGroup) -> [SatelliteTracker] {
        // `if case let .loaded(satellites)` prüft, ob der Stand „geladen“ ist, und holt die Liste heraus.
        if case let .loaded(satellites) = states[group] {
            satellites
        } else {
            []
        }
    }

    /// Bringt mehrere Gruppen auf den neuesten Stand, nacheinander.
    func update(_ groups: some Sequence<SatelliteGroup>) async {
        for group in groups {
            await update(group)
        }
    }

    /// Bringt eine Gruppe auf den neuesten Stand.
    ///
    /// - Noch nichts da: gespeicherte Daten laden, online und älter als 3 Stunden vorher neu holen.
    /// - Schon geladen: nur etwas tun, wenn das Gerät online ist und die Daten älter als 3 Stunden sind.
    /// - Scheitert das Laden, bleiben die bisherigen Satelliten stehen.
    func update(_ group: SatelliteGroup) async {
        // Starlink überspringen, und Gruppen, die gerade schon laden.
        guard group.isAvailable, !updating.contains(group) else { return }
        let hasData = if case .loaded = states[group] {
            true
        } else {
            false
        }
        let shouldDownload = isOnline && downloader.needsUpdate(group: group.celesTrakGroup)
        // Daten da und nichts Neues nötig: fertig.
        if hasData, !shouldDownload {
            return
        }

        updating.insert(group)
        // `defer` läuft am Ende der Funktion, egal wie sie verlassen wird. So wird die Gruppe immer wieder freigegeben.
        defer { updating.remove(group) }
        // „lädt …“ nur zeigen, wenn noch gar nichts da ist. Sonst bleiben die alten Satelliten sichtbar.
        if !hasData {
            states[group] = .loading
        }

        do {
            let elements = try await downloader.elements(group: group.celesTrakGroup, allowDownload: isOnline)
            // Aus jedem Bahnelement einen Satelliten machen und angedockte Objekte zusammenfassen.
            states[group] = .loaded(SatelliteTracker.mergingDocked(elements.map(SatelliteTracker.init), at: Date()))
        } catch {
            logger.error("\(group.title) nicht geladen: \(error)")
            if !hasData {
                states[group] = .failed
            }
        }
    }
}
