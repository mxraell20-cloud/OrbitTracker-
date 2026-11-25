import OrbitCore
import RealityKit
import SwiftUI

/// Ein Satellit, wie er auf dem Globus erscheinen soll.
///
/// - Verbindet den Satelliten mit seiner Farbe.
/// - Sagt, ob er hervorgehoben wird.
public struct GlobeSatellite: Identifiable, Sendable {
    public let satellite: TrackedSatellite
    public let color: MarkerColor
    /// Hervorgehoben: größerer Punkt und kräftigerer Bahnring (vorerst nur die ISS).
    public let isHighlighted: Bool

    public var id: UInt { satellite.id }

    public init(satellite: TrackedSatellite, color: MarkerColor, isHighlighted: Bool = false) {
        self.satellite = satellite
        self.color = color
        self.isHighlighted = isHighlighted
    }
}

/// Farben für Satellitenpunkte. Dieselbe Farbe gilt auf dem Globus und im Menü.
///
/// - Liefert die Farbe für SwiftUI (Menü).
/// - Liefert das passende Material für RealityKit (Globus).
public enum MarkerColor: Sendable, CaseIterable {
    case yellow, green, blue, cyan, purple, orange

    /// Für SwiftUI, z. B. im Menü.
    public var color: Color {
        switch self {
        case .yellow: .yellow
        case .green: .green
        case .blue: .blue
        case .cyan: .cyan
        case .purple: .purple
        case .orange: .orange
        }
    }

    /// Für RealityKit-Materialien.
    @MainActor var material: UnlitMaterial {
        switch self {
        case .yellow: UnlitMaterial(color: .systemYellow)
        case .green: UnlitMaterial(color: .systemGreen)
        case .blue: UnlitMaterial(color: .systemBlue)
        case .cyan: UnlitMaterial(color: .systemCyan)
        case .purple: UnlitMaterial(color: .systemPurple)
        case .orange: UnlitMaterial(color: .systemOrange)
        }
    }
}
