import GlobeRenderer

/// Die Satellitengruppen, die man im Menü ein- und ausschalten kann.
///
/// - Gibt jeder Gruppe einen Namen fürs Menü.
/// - Kennt den passenden Gruppennamen bei CelesTrak.
/// - Gibt jeder Gruppe ihre Farbe.
///
/// `String` hinter dem Namen heißt: Jeder Fall hat einen Text als Rohwert (`rawValue`), z. B. "gps".
/// So lassen sich die eingeschalteten Gruppen als Text speichern.
enum SatelliteGroup: String, CaseIterable, Identifiable {
    case stations
    case gps
    case galileo
    case weather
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
        case .galileo: "Galileo"
        case .weather: "Wetter"
        case .science: "Wissenschaft"
        case .starlink: "Starlink"
        }
    }

    /// Name der Gruppe bei CelesTrak. Er steht in der Internetadresse, z. B. `GROUP=gps-ops`.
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

    /// Farbe von Punkt, Bahnring und Menüeintrag.
    var color: SatelliteColor {
        switch self {
        case .stations: .yellow
        case .gps: .green
        case .galileo: .blue
        case .weather: .cyan
        case .science: .purple
        case .starlink: .orange
        }
    }

    /// Ob die Gruppe schon eingeschaltet werden kann.
    /// Starlink hat Tausende Satelliten. Das geht erst mit einem gemeinsamen Mesh (Aufgabe 5).
    var isAvailable: Bool {
        self != .starlink
    }
}
