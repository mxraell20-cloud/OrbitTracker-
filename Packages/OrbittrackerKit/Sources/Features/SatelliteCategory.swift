import GlobeRenderer

/// Die Gruppen, die man im Menü ein- und ausschalten kann.
///
/// - Gibt jeder Gruppe einen Namen fürs Menü.
/// - Kennt den passenden Gruppennamen bei CelesTrak.
/// - Gibt jeder Gruppe ihre Farbe.
enum SatelliteCategory: String, CaseIterable, Identifiable {
    case stations
    case gps
    case galileo
    case weather
    case science
    case starlink

    var id: String { rawValue }

    var title: String {
        switch self {
        case .stations: "Raumstationen"
        case .gps: "GPS"
        case .galileo: "Galileo"
        case .weather: "Wetter"
        case .science: "Wissenschaft"
        case .starlink: "Starlink"
        }
    }

    /// Name der Gruppe bei CelesTrak.
    var celesTrakGroup: String {
        switch self {
        case .stations: "stations"
        case .gps: "gps-ops"
        case .galileo: "galileo"
        case .weather: "weather"
        case .science: "science"
        case .starlink: "starlink"
        }
    }

    var color: MarkerColor {
        switch self {
        case .stations: .yellow
        case .gps: .green
        case .galileo: .blue
        case .weather: .cyan
        case .science: .purple
        case .starlink: .orange
        }
    }

    /// Starlink hat Tausende Satelliten. Das geht erst mit einem gemeinsamen Mesh (Aufgabe 5).
    var isAvailable: Bool {
        self != .starlink
    }
}
