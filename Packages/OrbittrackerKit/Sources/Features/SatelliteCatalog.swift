import Foundation
import Observation
import OrbitCore
import os

/// Lädt die Satelliten pro Gruppe und merkt sich, was gerade lädt oder fehlgeschlagen ist.
///
/// - Lädt eine Gruppe erst, wenn sie eingeschaltet wird.
/// - Fasst angedockte Module zu einem Objekt zusammen.
/// - Merkt sich pro Gruppe: lädt, geladen oder fehlgeschlagen.
@MainActor
@Observable
final class SatelliteCatalog {
    /// Stand einer Gruppe: lädt gerade, geladen (mit den Satelliten) oder fehlgeschlagen.
    enum LoadState {
        case loading
        case loaded([TrackedSatellite])
        case failed
    }

    private(set) var states: [SatelliteCategory: LoadState] = [:]

    private let client = CelesTrakClient()
    private let logger = Logger(subsystem: "Orbittracker", category: "Data")

    func satellites(in category: SatelliteCategory) -> [TrackedSatellite] {
        if case let .loaded(satellites) = states[category] { satellites } else { [] }
    }

    /// Lädt eine Gruppe, falls sie noch nicht geladen ist oder lädt.
    func load(_ category: SatelliteCategory) async {
        switch states[category] {
        case .loading, .loaded: return
        case .failed, nil: break
        }

        states[category] = .loading
        do {
            let elements = try await client.elements(group: category.celesTrakGroup)
            states[category] = .loaded(TrackedSatellite.mergingDocked(elements.map(TrackedSatellite.init), at: Date()))
        } catch {
            logger.error("\(category.title) nicht geladen: \(error)")
            states[category] = .failed
        }
    }
}
