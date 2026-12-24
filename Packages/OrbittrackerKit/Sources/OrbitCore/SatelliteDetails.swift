import Foundation
import SatelliteKit

/// Alle Werte, die die Detailansicht über einen Satelliten zeigt, zu einem bestimmten Zeitpunkt.
///
/// - Wo er gerade ist: Breite, Länge, Höhe über dem Boden.
/// - Wie schnell er fliegt.
/// - Wie seine Bahn aussieht: Umlaufzeit, Neigung, niedrigster und höchster Punkt, Bahnart.
/// - Woher die Daten stammen: Startjahr, internationale Kennung, Alter der Bahndaten.
///
/// Erzeugt wird es mit `SatelliteTracker.details(at:)`.
public struct SatelliteDetails: Sendable, Equatable {
    /// Geografische Breite in Grad, −90 (Südpol) bis 90 (Nordpol).
    public let latitude: Double
    /// Geografische Länge in Grad, −180 (West) bis 180 (Ost).
    public let longitude: Double
    /// Höhe über dem Boden in km (über dem Erdellipsoid WGS84, nicht über dem Meeresspiegel).
    public let altitudeKm: Double
    /// Geschwindigkeit in km/s, gemessen gegenüber den Sternen (so wird sie üblicherweise angegeben).
    public let speedKmPerSecond: Double
    /// Dauer eines Umlaufs in Minuten.
    public let periodMinutes: Double
    /// Neigung der Bahn gegen den Äquator in Grad. 0° = über dem Äquator, 90° = über die Pole.
    public let inclinationDegrees: Double
    /// Niedrigster Punkt der Bahn über dem Boden in km (Perigäum).
    public let perigeeKm: Double
    /// Höchster Punkt der Bahn über dem Boden in km (Apogäum).
    public let apogeeKm: Double
    /// Welche Art Bahn das ist, z. B. niedrige Umlaufbahn oder geostationär.
    public let orbitClass: OrbitClass
    /// Internationale Kennung (COSPAR-ID), z. B. „1998-067A“: Startjahr, Startnummer im Jahr, Teil.
    public let internationalDesignator: String
    /// Startjahr, aus der internationalen Kennung gelesen. `nil`, wenn sie fehlt oder nicht stimmt
    /// (siehe `SatelliteTracker.launchYear(from:)`).
    public let launchYear: Int?
    /// Zeitpunkt, zu dem die Bahndaten gemessen wurden (Epoch). Je älter, desto ungenauer die Position.
    public let epoch: Date

    /// Wie alt die Bahndaten zum Zeitpunkt `date` sind, in Sekunden.
    public func dataAge(at date: Date) -> TimeInterval {
        date.timeIntervalSince(epoch)
    }
}

/// Die Art einer Umlaufbahn, grob nach Höhe und Form.
///
/// - `low`: niedrige Umlaufbahn (LEO), bis 2.000 km. Raumstationen, Wetter- und Erdbeobachtung.
/// - `medium`: mittlere Umlaufbahn (MEO), z. B. GPS und Galileo in rund 20.000 km.
/// - `geostationary`: rund 35.786 km über dem Äquator. Steht scheinbar still über einem Ort.
/// - `high`: noch höher, z. B. Forschungssatelliten weit draußen.
/// - `elliptical`: stark gestreckte Ellipse, mal nah, mal fern (z. B. Molnija-Bahn).
public enum OrbitClass: String, Sendable, CaseIterable {
    case low
    case medium
    case geostationary
    case high
    case elliptical

    /// Ab dieser Exzentrizität (0 = Kreis, 1 = Parabel) gilt eine Bahn als stark elliptisch.
    static let ellipticalFrom = 0.25

    /// Ordnet eine Bahn ein.
    ///
    /// - Parameters:
    ///   - meanAltitudeKm: mittlere Höhe über dem Boden (große Halbachse minus Erdradius).
    ///   - eccentricity: wie gestreckt die Bahn ist, 0 = Kreis.
    public init(meanAltitudeKm: Double, eccentricity: Double) {
        if eccentricity >= Self.ellipticalFrom {
            self = .elliptical
        } else if meanAltitudeKm < 2000 {
            self = .low
        } else if meanAltitudeKm < 35000 {
            self = .medium
        } else if meanAltitudeKm < 36600 {
            self = .geostationary
        } else {
            self = .high
        }
    }

    /// Deutscher Name für die Anzeige.
    public var name: String {
        switch self {
        case .low: "Niedrige Umlaufbahn (LEO)"
        case .medium: "Mittlere Umlaufbahn (MEO)"
        case .geostationary: "Geostationär (GEO)"
        case .high: "Hohe Umlaufbahn"
        case .elliptical: "Stark elliptische Bahn"
        }
    }
}

public extension SatelliteTracker {
    /// Erdradius am Äquator in km, so wie SGP4 ihn benutzt (WGS72). Für Perigäum und Apogäum.
    static let sgp4EarthRadiusKm = 6378.135

    /// Rechnet alle Werte für die Detailansicht zum Zeitpunkt `date` aus.
    ///
    /// Breite, Länge und Höhe kommen aus SatelliteKit (`eci2geo`), das die abgeplattete Erde (WGS84)
    /// berücksichtigt. Die Bahnform (Neigung, Exzentrizität, Halbachse) steht in den Bahnelementen.
    func details(at date: Date) throws -> SatelliteDetails {
        let elements = satellite.tle
        let julian = date.julianDate
        let geo = try satellite.geoPosition(julianDays: julian)
        let velocity = try satellite.velocity(julianDays: julian)

        // Große Halbachse (halber Durchmesser der Ellipse) in km. In den Elementen steht sie in Erdradien.
        let semiMajorAxisKm = elements.a₀ * Self.sgp4EarthRadiusKm
        let eccentricity = elements.e₀

        return SatelliteDetails(
            latitude: geo.lat,
            // SatelliteKit liefert 0 bis 360°, üblich ist −180 bis 180° (West negativ).
            longitude: geo.lon > 180 ? geo.lon - 360 : geo.lon,
            altitudeKm: geo.alt,
            // Länge des Geschwindigkeitspfeils: √(x² + y² + z²).
            speedKmPerSecond: (velocity.x * velocity.x + velocity.y * velocity.y + velocity.z * velocity.z).squareRoot(),
            periodMinutes: periodMinutes,
            inclinationDegrees: elements.i₀ * 180 / .pi,
            // Nächster Punkt: Halbachse × (1 − e), fernster: Halbachse × (1 + e). Jeweils minus Erdradius.
            perigeeKm: semiMajorAxisKm * (1 - eccentricity) - Self.sgp4EarthRadiusKm,
            apogeeKm: semiMajorAxisKm * (1 + eccentricity) - Self.sgp4EarthRadiusKm,
            orbitClass: OrbitClass(meanAltitudeKm: semiMajorAxisKm - Self.sgp4EarthRadiusKm, eccentricity: eccentricity),
            internationalDesignator: elements.launchName,
            launchYear: Self.launchYear(from: elements.launchName),
            epoch: Date(ds1950: elements.t₀)
        )
    }

    /// Liest das Startjahr aus einer internationalen Kennung wie „1998-067A“.
    ///
    /// Manche Datensätze haben die alte, kurze Form „98067A“. Dann gilt: 57–99 → 1957–1999, sonst 2000er.
    ///
    /// Hat der letzte Teil (das Stück) mehr als einen Buchstaben, z. B. „1998-067YA“, gibt es kein Jahr:
    /// So werden kleine Satelliten gekennzeichnet, die später von der ISS ausgesetzt wurden. Sie tragen
    /// die Kennung der ISS von 1998, sind aber viel später gestartet.
    static func launchYear(from designator: String) -> Int? {
        let trimmed = designator.trimmingCharacters(in: .whitespaces)
        // Die Buchstaben am Ende sind das Stück. `reversed().prefix(while:)` zählt sie von hinten.
        guard trimmed.reversed().prefix(while: \.isLetter).count <= 1 else { return nil }
        // Lange Form: vier Ziffern, dann ein Bindestrich.
        if trimmed.dropFirst(4).first == "-", let year = Int(trimmed.prefix(4)) {
            return year
        }
        if trimmed.count >= 2, let short = Int(trimmed.prefix(2)) {
            return short >= 57 ? 1900 + short : 2000 + short
        }
        return nil
    }
}
