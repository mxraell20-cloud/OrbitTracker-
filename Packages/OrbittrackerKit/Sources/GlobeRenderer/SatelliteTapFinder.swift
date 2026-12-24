import CoreGraphics
import Foundation
import OrbitCore
import simd

/// Findet heraus, welchen Satelliten der Nutzer angetippt hat.
///
/// - Rechnet aus, wo ein Punkt der Szene auf dem Bildschirm erscheint (Projektion).
/// - Prüft, ob die Erde einen Satelliten verdeckt.
/// - Wählt den sichtbaren Satelliten, der dem Finger am nächsten ist, höchstens `tapRadius` entfernt.
/// - Bevorzugt hervorgehobene Satelliten (ISS), wenn ein anderer fast an derselben Stelle liegt.
///
/// Die Punkte auf dem Globus sind nur wenige Pixel groß. Sie genau zu treffen, wäre zu schwer.
/// Deshalb zählt der nächste Punkt im Umkreis einer Fingerkuppe (44 Punkte, Apples Mindestgröße
/// für Tippziele).
///
/// Die Rechnung setzt voraus, dass die Kamera auf die Erdmitte schaut und „oben“ Richtung Norden (+Y) liegt.
/// So richtet `GlobeView` sie aus.
enum SatelliteTapFinder {
    /// Öffnungswinkel der Kamera von oben nach unten, in Grad. `GlobeView` stellt die Kamera darauf ein.
    static let fieldOfViewDegrees: Float = 60
    /// Größter Abstand zwischen Finger und Satellit auf dem Bildschirm, in Punkten.
    static let tapRadius: CGFloat = 44
    /// Vorsprung für bevorzugte Satelliten in Punkten. Kleine Satelliten, die gerade von der ISS ausgesetzt
    /// wurden, fliegen noch tagelang dicht neben ihr. Ohne Vorsprung träfe man oft sie statt der ISS.
    static let preferenceBonus: CGFloat = 12

    /// Wo `point` auf dem Bildschirm erscheint, in Punkten von oben links. `nil`, wenn er hinter der Kamera liegt.
    ///
    /// So funktioniert eine Kamera: Alles, was doppelt so weit weg ist, erscheint halb so groß. Man teilt
    /// also den seitlichen Abstand durch die Entfernung nach vorn und vergrößert auf die Bildschirmgröße.
    static func screenPoint(of point: SIMD3<Float>, cameraPosition: SIMD3<Float>, viewSize: CGSize) -> CGPoint? {
        // Drei Richtungen der Kamera: nach vorn (zur Erdmitte), nach rechts und nach oben.
        let forward = simd_normalize(-cameraPosition)
        let right = simd_normalize(simd_cross(forward, SIMD3(0, 1, 0)))
        let up = simd_cross(right, forward)

        let offset = point - cameraPosition
        // `simd_dot` misst, wie weit ein Pfeil in eine Richtung zeigt.
        let ahead = simd_dot(offset, forward)
        guard ahead > 0 else { return nil }

        // Wie viele Bildschirmpunkte einer Einheit seitlichem Abstand pro Einheit Entfernung entsprechen.
        // Die halbe Bildhöhe entspricht dem halben Öffnungswinkel.
        let halfAngle = fieldOfViewDegrees / 2 * .pi / 180
        let pointsPerUnit = Float(viewSize.height) / 2 / tan(halfAngle)

        let x = Float(viewSize.width) / 2 + simd_dot(offset, right) / ahead * pointsPerUnit
        // Auf dem Bildschirm zählt y nach unten, in der Szene nach oben. Deshalb minus.
        let y = Float(viewSize.height) / 2 - simd_dot(offset, up) / ahead * pointsPerUnit
        return CGPoint(x: CGFloat(x), y: CGFloat(y))
    }

    /// Ob die Erde (Radius 1) zwischen Kamera und `point` liegt.
    ///
    /// Rechnerisch: Trifft die Strecke von der Kamera zum Punkt die Kugel, bevor sie am Punkt ankommt?
    /// Jeder Punkt der Strecke ist `Kamera + t × (Punkt − Kamera)` mit t von 0 (Kamera) bis 1 (Punkt).
    /// Wo dieser Punkt genau 1 von der Erdmitte entfernt ist, ergibt eine quadratische Gleichung für t.
    static func isHiddenBehindEarth(_ point: SIMD3<Float>, cameraPosition: SIMD3<Float>) -> Bool {
        let direction = point - cameraPosition
        let a = simd_dot(direction, direction)
        let b = 2 * simd_dot(cameraPosition, direction)
        let c = simd_dot(cameraPosition, cameraPosition) - 1
        let discriminant = b * b - 4 * a * c
        // Keine Lösung: Die Linie geht an der Erde vorbei.
        guard discriminant > 0 else { return false }
        // Die erste Stelle, an der die Linie die Kugel trifft.
        let firstHit = (-b - discriminant.squareRoot()) / (2 * a)
        // Liegt sie zwischen Kamera und Punkt, ist die Erde im Weg.
        return firstHit > 0 && firstHit < 1
    }

    /// Der sichtbare Satellit, der `tap` am nächsten ist. `nil`, wenn keiner nah genug ist.
    ///
    /// - Parameters:
    ///   - tap: wo der Finger den Bildschirm berührt hat, in Punkten von oben links.
    ///   - positions: Szenenposition jedes Satelliten, nach Katalognummer.
    ///   - preferredIDs: Satelliten, die bei fast gleichem Abstand gewinnen sollen (z. B. die ISS).
    static func nearestSatellite(
        to tap: CGPoint,
        positions: [UInt: SIMD3<Float>],
        preferredIDs: Set<UInt> = [],
        cameraPosition: SIMD3<Float>,
        viewSize: CGSize
    ) -> UInt? {
        var best: (id: UInt, distance: CGFloat)?
        for (id, position) in positions where !isHiddenBehindEarth(position, cameraPosition: cameraPosition) {
            guard let screen = screenPoint(of: position, cameraPosition: cameraPosition, viewSize: viewSize) else {
                continue
            }
            // Abstand auf dem Bildschirm nach Pythagoras.
            let distance = hypot(screen.x - tap.x, screen.y - tap.y)
            guard distance <= tapRadius else { continue }
            // Bevorzugte Satelliten rechnen wir näher, als sie sind.
            let rating = preferredIDs.contains(id) ? distance - preferenceBonus : distance
            if rating < best?.distance ?? .infinity {
                best = (id, rating)
            }
        }
        return best?.id
    }
}
