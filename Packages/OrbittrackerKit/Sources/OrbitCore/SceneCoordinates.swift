import Foundation
import simd

/// Umrechnung von Erdkoordinaten in die 3D-Szene.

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
}
