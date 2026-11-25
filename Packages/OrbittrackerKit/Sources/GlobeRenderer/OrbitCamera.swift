import OrbitCore

/// Die Kamera, die um die Erde kreist. Die Erde selbst bleibt stehen.
///
/// - Merkt sich Breite, Länge und Abstand der Kamera.
/// - Dreht beim Wischen und zoomt beim Spreizen der Finger.
/// - Hält die Grenzen ein: höchstens 80° Breite, nicht zu nah, nicht zu weit.
struct OrbitCamera: Equatable {
    /// Höchste Breite, über die die Kamera darf. Verhindert, dass die Erde über den Pol kippt.
    static let latitudeLimit = 80.0

    /// Abstand zur Erdmitte in Erdradien.
    /// Unten: ~1.900 km über dem Boden, sonst wird die 8K-Textur unscharf.
    /// Oben: weit genug, dass später die geostationären Satelliten (6,6 Erdradien) im Hochformat ins Bild passen.
    static let distanceRange = 1.3...25.0

    /// Wie stark die Erde einem Finger folgt, in Grad pro Bildschirmpunkt und Erdradius Höhe.
    
    static let degreesPerPoint = 0.13

    /// Startansicht: Breite 0° / Länge 0° aus 4,5 Erdradien, dann passt die ganze Erde ins Hochformat.
    static let start = OrbitCamera(latitude: 0, longitude: 0, distance: 4.5)

    private(set) var latitude: Double
    private(set) var longitude: Double
    private(set) var distance: Double

    init(latitude: Double, longitude: Double, distance: Double) {
        self.latitude = min(max(latitude, -Self.latitudeLimit), Self.latitudeLimit)
        self.longitude = Self.wrapped(longitude)
        self.distance = min(max(distance, Self.distanceRange.lowerBound), Self.distanceRange.upperBound)
    }

    /// Position der Kamera in der Szene.
    var position: SIMD3<Float> {
        SceneCoordinates.position(latitude: latitude, longitude: longitude, radius: distance)
    }

    /// Dreht um eine Fingerbewegung in Bildschirmpunkten.
    /// Wischen nach rechts dreht sich nach rechts
    func rotated(dragX: Double, dragY: Double) -> OrbitCamera {
        let degrees = Self.degreesPerPoint * (distance - 1)
        return OrbitCamera(
            latitude: latitude + dragY * degrees,
            longitude: longitude - dragX * degrees,
            distance: distance
        )
    }

    /// Zoomt um einen Pinch-Faktor: 2 heißt Finger doppelt so weit auseinander.
    ///
    /// Geteilt wird die Höhe über dem Boden, nicht der Abstand zur Erdmitte.
    /// So fühlt sich der Zoom nah und fern gleich an, und man kommt nie in die Erde hinein.
    func zoomed(by magnification: Double) -> OrbitCamera {
        guard magnification > 0 else { return self }
        let height = (distance - 1) / magnification
        return OrbitCamera(latitude: latitude, longitude: longitude, distance: 1 + height)
    }

    /// Bringt eine Länge zurück in den Bereich −180…180.
    private static func wrapped(_ longitude: Double) -> Double {
        let result = (longitude + 180).truncatingRemainder(dividingBy: 360)
        return (result < 0 ? result + 360 : result) - 180
    }
}
