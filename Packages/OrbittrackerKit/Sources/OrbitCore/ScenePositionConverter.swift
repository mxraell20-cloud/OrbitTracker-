import Foundation

// simd bringt Vektoren mit, z. B. `SIMD3<Float>` = ein Punkt mit drei Zahlen (x, y, z).
import simd

/// Rechnet Orte auf der Erde in Punkte der 3D-Szene um.
///
/// - Macht aus Breite und Länge einen Punkt auf oder über der Erdkugel.
/// - Macht aus erdfesten Kilometern (ECEF) einen Punkt in der Szene.
///
/// Alle Teile der App (Erde, Sonne, Kamera, Satelliten) nutzen diese Umrechnung.
/// So liegen sie garantiert im selben Koordinatensystem.
///
/// - Maßstab: Erdradius = 1 Szeneneinheit (= `earthRadiusKm`).
/// - Achsen: +Y zeigt zum Nordpol, +Z auf Breite 0° / Länge 0° (Greenwich),
///   +X auf Breite 0° / Länge 90° Ost.
public enum ScenePositionConverter {
    /// Mittlerer Erdradius in km. In der Szene ist das genau 1.
    public static let earthRadiusKm = 6371.0

    /// Punkt in der Szene für eine Breite und Länge.
    ///
    /// - Parameters:
    ///   - latitude: Breite in Grad, −90 (Südpol) bis 90 (Nordpol)
    ///   - longitude: Länge in Grad, −180 (West) bis 180 (Ost)
    ///   - radius: Abstand zur Erdmitte in Szeneneinheiten, 1 = Erdoberfläche
    public static func position(latitude: Double, longitude: Double, radius: Double = 1) -> SIMD3<Float> {
        // Sinus und Kosinus rechnen in Bogenmaß, nicht in Grad. 180° sind π.
        let lat = latitude * .pi / 180
        let lon = longitude * .pi / 180
        // Kugelkoordinaten: `cos(lat)` ist der Abstand von der Erdachse, `sin(lat)` die Höhe über dem Äquator.
        // `Float(…)` macht aus einer genauen Zahl (Double) eine kürzere (Float), wie RealityKit sie braucht.
        return SIMD3(
            Float(radius * cos(lat) * sin(lon)),
            Float(radius * sin(lat)),
            Float(radius * cos(lat) * cos(lon))
        )
    }

    /// Punkt in der Szene aus erdfesten Koordinaten (ECEF) in km.
    ///
    /// ECEF x (Greenwich) wird Szene +Z, ECEF y (90° Ost) wird +X, ECEF z (Nordpol) wird +Y.
    /// Die Achsen werden getauscht, weil in RealityKit Y nach oben zeigt, in ECEF aber Z.
    public static func position(ecefKm: SIMD3<Double>) -> SIMD3<Float> {
        // Kilometer in Erdradien umrechnen.
        let scaled = ecefKm / earthRadiusKm
        return SIMD3(Float(scaled.y), Float(scaled.z), Float(scaled.x))
    }
}
