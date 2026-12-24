import Foundation
import OrbitCore
import simd

/// Berechnet, wo die Sonne gerade steht, damit das Licht in der Szene von dort kommt.
///
/// - Rechnet aus Datum und Uhrzeit den Punkt auf der Erde, über dem die Sonne senkrecht steht.
/// - Gibt die Richtung von der Erdmitte zu diesem Punkt zurück.
///
/// Die Formeln sind Näherungen der NOAA (US-Wetterbehörde). Sie sind auf etwa ein Grad genau,
/// das reicht für die Tag-Nacht-Grenze.
enum SunPositionCalculator {
    /// Gibt die Richtung vom Erdmittelpunkt zur Sonne zurück, als Punkt mit Länge 1.
    static func directionToSun(at date: Date) -> SIMD3<Float> {
        // Wir verwenden UTC (Weltzeit), damit Zeitzonen und Sommerzeit die Rechnung nicht verfälschen.
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!

        // Stunde, Minute und Sekunde aus dem Datum herausholen.
        let components = calendar.dateComponents(
            [.hour, .minute, .second],
            from: date
        )

        // Der wievielte Tag im Jahr ist heute (1 bis 365 oder 366)?
        let dayOfYear = calendar.ordinality(
            of: .day,
            in: .year,
            for: date
        ) ?? 1

        // Wie viele Tage hat dieses Jahr? `?? 365` ist der Ersatzwert, falls die Rechnung nichts liefert.
        let daysInYear = calendar.range(
            of: .day,
            in: .year,
            for: date
        )?.count ?? 365

        let hour = Double(components.hour ?? 0)
        let minute = Double(components.minute ?? 0)
        let second = Double(components.second ?? 0)

        // Wie weit das Jahr schon fortgeschritten ist, als Winkel (0 bis 2π).
        let gamma = 2 * Double.pi / Double(daysInYear)
            * (Double(dayOfYear - 1) + (hour - 12) / 24)

        // Zeitgleichung in Minuten: Die Sonne geht übers Jahr bis zu 16 Minuten vor oder nach,
        // weil die Erdbahn eine Ellipse ist und die Erdachse schräg steht.
        let equationOfTime = 229.18 * (
            0.000075
                + 0.001868 * cos(gamma)
                - 0.032077 * sin(gamma)
                - 0.014615 * cos(2 * gamma)
                - 0.040849 * sin(2 * gamma)
        )

        // Sonnendeklination in Bogenmaß: über welcher Breite die Sonne steht.
        // Im Juni etwa 23° Nord, im Dezember etwa 23° Süd.
        let declination =
            0.006918
                - 0.399912 * cos(gamma)
                + 0.070257 * sin(gamma)
                - 0.006758 * cos(2 * gamma)
                + 0.000907 * sin(2 * gamma)
                - 0.002697 * cos(3 * gamma)
                + 0.00148 * sin(3 * gamma)

        // Aktuelle Uhrzeit in Minuten seit Mitternacht (UTC).
        let utcMinutes = hour * 60 + minute + second / 60

        // Längengrad des Punktes, an dem die Sonne senkrecht steht.
        // Um 12:00 UTC steht sie ungefähr über Greenwich. Pro 4 Minuten wandert sie 1° nach Westen.
        var longitude = (720 - utcMinutes - equationOfTime) / 4

        // Längengrad auf −180 bis +180 Grad begrenzen.
        longitude = (longitude + 180)
            .truncatingRemainder(dividingBy: 360)

        if longitude < 0 {
            longitude += 360
        }

        longitude -= 180

        // Bogenmaß in Grad umrechnen.
        let latitudeDegrees = declination * 180 / Double.pi

        // Umrechnung in unser 3D-Koordinatensystem. Ein Punkt auf der Erdoberfläche (Länge 1)
        // ist zugleich die Richtung von der Erdmitte dorthin.
        return ScenePositionConverter.position(
            latitude: latitudeDegrees,
            longitude: longitude
        )
    }
}
