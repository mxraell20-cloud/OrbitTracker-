import Foundation
import OrbitCore
import simd

/// Die Kamera, die um die Erde kreist. Die Erde selbst bleibt stehen.
///
/// - Merkt sich Breite, Länge und Abstand der Kamera.
/// - Dreht beim Wischen und zoomt beim Spreizen der Finger.
/// - Dreht sich so, dass ein Satellit in der Mitte steht, und berechnet die Zwischenbilder dafür.
/// - Hält die Grenzen ein: höchstens 80° Breite, nicht zu nah, nicht zu weit.
///
/// Die Kamera ist ein `struct` ohne veränderbare Funktionen: Drehen und Zoomen geben jeweils eine
/// neue Kamera zurück. `Equatable` heißt: Zwei Kameras kann man mit `==` vergleichen (für Tests).
struct GlobeCamera: Equatable {
    /// Höchste Breite, über die die Kamera darf. Verhindert, dass die Erde über den Pol kippt.
    static let latitudeLimit = 80.0

    /// Abstand zur Erdmitte in Erdradien (1 = Erdoberfläche).
    /// Unten: ~1.900 km über dem Boden, sonst wird das 8K-Erdbild unscharf.
    /// Oben: weit genug, dass die geostationären Satelliten (6,6 Erdradien) im Hochformat ins Bild passen.
    static let distanceRange = 1.3 ... 25.0

    /// Wie stark die Erde einem Finger folgt, in Grad pro Bildschirmpunkt und Erdradius Höhe.
    static let degreesPerPoint = 0.13

    /// Abstand beim Start: Aus 4,5 Erdradien passt die ganze Erde ins Hochformat.
    static let startDistance = 4.5

    /// Mindestabstand beim Zentrieren, als Vielfaches vom Abstand des Satelliten zur Erdmitte.
    static let focusDistanceFactor = 1.6

    /// Grundstellung: Breite 0° / Länge 0°. Gilt, wenn wir das Land des Nutzers nicht kennen.
    static let start = GlobeCamera(latitude: 0, longitude: 0, distance: startDistance)

    /// Startansicht über dem Land des Nutzers, ermittelt aus Region oder Zeitzone des Geräts.
    static let home = above(StartLocationFinder.currentCoordinate())

    /// Kamera beim Startabstand senkrecht über einem Ort. Ohne Ort (`nil`) gilt die Grundstellung.
    static func above(_ coordinate: GeoCoordinate?) -> GlobeCamera {
        // `guard let` packt den Ort aus. Ist er `nil`, geht es im `else` mit der Grundstellung weiter.
        guard let coordinate else { return start }
        return GlobeCamera(latitude: coordinate.latitude, longitude: coordinate.longitude, distance: startDistance)
    }

    // `private(set)`: Von außen lesbar, aber nur hier drin änderbar.
    private(set) var latitude: Double
    private(set) var longitude: Double
    private(set) var distance: Double

    /// Erzeugt eine Kamera und schiebt zu große oder zu kleine Werte zurück in die Grenzen.
    init(latitude: Double, longitude: Double, distance: Double) {
        // `min(max(wert, unten), oben)` begrenzt einen Wert auf einen Bereich.
        self.latitude = min(max(latitude, -Self.latitudeLimit), Self.latitudeLimit)
        self.longitude = Self.wrapped(longitude)
        self.distance = min(max(distance, Self.distanceRange.lowerBound), Self.distanceRange.upperBound)
    }

    /// Position der Kamera in der Szene.
    ///
    /// `var … { … }` ohne `=` ist eine berechnete Eigenschaft: Sie wird bei jedem Lesen neu ausgerechnet.
    var position: SIMD3<Float> {
        ScenePositionConverter.position(latitude: latitude, longitude: longitude, radius: distance)
    }

    /// Dreht um eine Fingerbewegung in Bildschirmpunkten.
    /// Wischen nach rechts dreht sich nach rechts.
    func rotated(dragX: Double, dragY: Double) -> GlobeCamera {
        // Je höher die Kamera, desto mehr Grad pro Bildschirmpunkt. So folgt die Oberfläche dem Finger.
        let degrees = Self.degreesPerPoint * (distance - 1)
        return GlobeCamera(
            latitude: latitude + dragY * degrees,
            longitude: longitude - dragX * degrees,
            distance: distance
        )
    }

    /// Zoomt um einen Pinch-Faktor: 2 heißt Finger doppelt so weit auseinander.
    ///
    /// Geteilt wird die Höhe über dem Boden, nicht der Abstand zur Erdmitte.
    /// So fühlt sich der Zoom nah und fern gleich an, und man kommt nie in die Erde hinein.
    func zoomed(by magnification: Double) -> GlobeCamera {
        guard magnification > 0 else { return self }
        let height = (distance - 1) / magnification
        return GlobeCamera(latitude: latitude, longitude: longitude, distance: 1 + height)
    }

    /// Kamera senkrecht über einem Punkt der Szene, z. B. einem Satelliten. Er steht dann in der Bildmitte.
    ///
    /// Der Zoom bleibt, wie er ist. Nur wenn die Kamera näher an der Erde wäre als der Satellit oder dicht
    /// davor (GPS, geostationäre Satelliten), geht sie so weit zurück, dass man ihn sieht.
    func centered(on point: SIMD3<Float>) -> GlobeCamera {
        let radius = Double(simd_length(point))
        guard radius > 0 else { return self }
        // Umkehrung von `ScenePositionConverter.position`: aus dem Punkt wieder Breite und Länge machen.
        return GlobeCamera(
            latitude: asin(Double(point.y) / radius) * 180 / .pi,
            longitude: atan2(Double(point.x), Double(point.z)) * 180 / .pi,
            distance: max(distance, radius * Self.focusDistanceFactor)
        )
    }

    /// Zwischenbild auf dem Weg zu einer anderen Kamera. `progress` läuft von 0 (hier) bis 1 (Ziel).
    func moved(towards target: GlobeCamera, progress: Double) -> GlobeCamera {
        // `wrapped` sorgt für den kürzeren Weg: von 170° nach −170° sind es 20°, nicht 340°.
        let turn = Self.wrapped(target.longitude - longitude)
        return GlobeCamera(
            latitude: latitude + (target.latitude - latitude) * progress,
            longitude: longitude + turn * progress,
            distance: distance + (target.distance - distance) * progress
        )
    }

    /// Bringt eine Länge zurück in den Bereich −180…180, z. B. 190° wird −170°.
    private static func wrapped(_ longitude: Double) -> Double {
        // `truncatingRemainder` ist der Rest beim Teilen, wie `%` für Kommazahlen.
        let result = (longitude + 180).truncatingRemainder(dividingBy: 360)
        return (result < 0 ? result + 360 : result) - 180
    }
}
