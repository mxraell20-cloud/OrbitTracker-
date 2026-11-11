import Foundation
import OrbitCore
import simd

/// Berechnet die Position der Sonne relativ zur Erde.
enum SolarPosition {

    /// Gibt die Richtung vom Erdmittelpunkt zur Sonne zurück.
    static func directionToSun(at date: Date) -> SIMD3<Float> {

        /// Wir verwenden UTC, damit Zeitzonen und Sommerzeit
        /// die astronomische Berechnung nicht verfälschen.
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!

        let components = calendar.dateComponents(
            [.hour, .minute, .second],
            from: date
        )

        let dayOfYear = calendar.ordinality(
            of: .day,
            in: .year,
            for: date
        ) ?? 1

        let daysInYear = calendar.range(
            of: .day,
            in: .year,
            for: date
        )?.count ?? 365

        let hour = Double(components.hour ?? 0)
        let minute = Double(components.minute ?? 0)
        let second = Double(components.second ?? 0)

        /// Bruchteil des Jahres.
        let gamma = 2 * Double.pi / Double(daysInYear)
            * (Double(dayOfYear - 1) + (hour - 12) / 24)

        /// Gleichung der Zeit in Minuten.
        let equationOfTime = 229.18 * (
            0.000075
            + 0.001868 * cos(gamma)
            - 0.032077 * sin(gamma)
            - 0.014615 * cos(2 * gamma)
            - 0.040849 * sin(2 * gamma)
        )

        /// Sonnendeklination in Radiant.
        let declination =
            0.006918
            - 0.399912 * cos(gamma)
            + 0.070257 * sin(gamma)
            - 0.006758 * cos(2 * gamma)
            + 0.000907 * sin(2 * gamma)
            - 0.002697 * cos(3 * gamma)
            + 0.00148 * sin(3 * gamma)

        /// Aktuelle Uhrzeit in UTC-Minuten.
        let utcMinutes = hour * 60 + minute + second / 60

        /// Längengrad des Punktes, an dem die Sonne senkrecht steht.
        var longitude = (720 - utcMinutes - equationOfTime) / 4

        /// Längengrad auf -180 bis +180 Grad begrenzen.
        longitude = (longitude + 180)
            .truncatingRemainder(dividingBy: 360)

        if longitude < 0 {
            longitude += 360
        }

        longitude -= 180

        /// Umrechnung in geografische Grad.
        let latitudeDegrees = declination * 180 / Double.pi

        /// Umrechnung in unser vorhandenes 3D-Koordinatensystem.
        return SceneCoordinates.position(
            latitude: latitudeDegrees,
            longitude: longitude
        )
    }
}

