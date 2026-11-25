import Foundation
import simd

/// Umrechnung von Erdkoordinaten in die 3D-Szene.
///
/// - Macht aus Breite und Länge einen Punkt auf oder über der Erdkugel.
/// - Macht aus erdfesten Kilometern (ECEF) einen Punkt in der Szene.
///
/// - Maßstab: Erdradius = 1 Szeneneinheit (= `earthRadiusKm`).
/// - Achsen: +Y zeigt zum Nordpol, +Z auf Breite 0° / Länge 0° (Greenwich),
///   +X auf Breite 0° / Länge 90° Ost.
public enum SceneCoordinates {
    /// Mittlerer Erdradius in km.
    public static let earthRadiusKm = 6371.0

    /// - Parameters:
    ///   - latitude: Breite in Grad, −90 (Südpol) bis 90 (Nordpol)
    ///   - longitude: Länge in Grad, −180 (West) bis 180 (Ost)
    ///   - radius: Abstand zur Erdmitte in Szeneneinheiten, 1 = Erdoberfläche
    public static func position(latitude: Double, longitude: Double, radius: Double = 1) -> SIMD3<Float> {
        let lat = latitude * .pi / 180
        let lon = longitude * .pi / 180
        return SIMD3(
            Float(radius * cos(lat) * sin(lon)),
            Float(radius * sin(lat)),
            Float(radius * cos(lat) * cos(lon))
        )
    }

    /// Position in der Szene aus erdfesten Koordinaten (ECEF) in km.
    ///
    /// ECEF x (Greenwich) wird Szene +Z, ECEF y (90° Ost) wird +X, ECEF z (Nordpol) wird +Y.
    public static func position(ecefKm: SIMD3<Double>) -> SIMD3<Float> {
        let scaled = ecefKm / earthRadiusKm
        return SIMD3(Float(scaled.y), Float(scaled.z), Float(scaled.x))
    }
}
