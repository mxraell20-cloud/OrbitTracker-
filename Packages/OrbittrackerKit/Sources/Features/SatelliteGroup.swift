
import GlobeRenderer

/// Die Satellitengruppen, die im Menü angezeigt werden.
enum SatelliteGroup: String, CaseIterable, Identifiable {
    case stations
    case gps
    case science
    case starlink

    var id: String {
        rawValue
    }

    /// Name, wie er im Menü steht.
    var title: String {
        switch self {
        case .stations: "Raumstationen"
        case .gps: "GPS"
        case .science: "Wissenschaft"
        case .starlink: "Starlink"
        }
    }

    /// Name der Gruppe bei CelesTrak.
    var celesTrakGroup: String {
        switch self {
        case .stations: "stations"
        case .gps: "gps-ops"
        case .science: "science"
        case .starlink: "starlink"
        }
    }

    /// Farbe von Punkt, Bahnring und Menüeintrag.
    var color: SatelliteColor {
        switch self {
        case .stations: .yellow
        case .gps: .blue
        case .science: .green
        case .starlink: .orange
        }
    }

    /// Starlink ist vorerst noch nicht verfügbar.
    var isAvailable: Bool {
        self != .starlink
    }
}

