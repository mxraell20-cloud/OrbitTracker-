import OrbitCore
import RealityKit

// SwiftUI ist Apples Bibliothek für Bedienoberflächen (Knöpfe, Texte, Listen …).
import SwiftUI

/// Ein Satellit, so wie er auf dem Globus erscheinen soll: mit Farbe und Hervorhebung.
///
/// - Verbindet den Satelliten mit seiner Farbe.
/// - Sagt, ob er hervorgehoben wird.
public struct SatelliteOnGlobe: Identifiable, Sendable {
    /// Der Satellit selbst, der seine Position berechnen kann.
    public let satellite: SatelliteTracker
    /// Farbe des Punktes und des Bahnrings.
    public let color: SatelliteColor
    /// Hervorgehoben: größerer Punkt und kräftigerer Bahnring (vorerst nur die ISS).
    public let isHighlighted: Bool

    public var id: UInt {
        satellite.id
    }

    /// `isHighlighted: Bool = false` heißt: Wer nichts angibt, bekommt einen normalen Satelliten.
    public init(satellite: SatelliteTracker, color: SatelliteColor, isHighlighted: Bool = false) {
        self.satellite = satellite
        self.color = color
        self.isHighlighted = isHighlighted
    }
}

/// Die Farben für Satelliten. Dieselbe Farbe gilt auf dem Globus und im Menü.
///
/// - Liefert die Farbe für SwiftUI (Menü).
/// - Liefert das passende Material für RealityKit (Globus).
///
/// `CaseIterable` heißt: Man kann alle Fälle mit `SatelliteColor.allCases` aufzählen.
public enum SatelliteColor: Sendable, CaseIterable {
    /// Die möglichen Werte. Ein `enum` kann immer genau einen davon haben.
    case yellow, green, blue, cyan, purple, orange

    /// Für SwiftUI, z. B. im Menü.
    ///
    /// `switch self` geht alle Fälle durch und gibt für jeden die passende Farbe zurück.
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

    /// Für RealityKit. `UnlitMaterial` leuchtet selbst, damit die Punkte auch auf der Nachtseite sichtbar sind.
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
