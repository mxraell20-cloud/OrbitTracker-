import CoreGraphics
import RealityKit
import simd

/// Baut den hellblauen Leuchtrand der Atmosphäre um die Erde und richtet ihn zur Kamera aus.
///
/// - Malt einmal ein rundes Bild: innen durchsichtig, am Erdrand hellblau, nach außen verblassend.
/// - Klebt das Bild auf eine flache Scheibe in der Erdmitte.
/// - Dreht die Scheibe bei jeder Kamerabewegung zur Kamera und passt ihre Größe an,
///   damit der Rand immer genau am Erdrand liegt.
///
/// Warum eine flache Scheibe statt einer zweiten Kugel? Für ein echtes Leuchten am Kugelrand bräuchte es
/// einen eigenen Shader (ein kleines Programm für die Grafikkarte). Die Scheibe steht hinter der
/// vorderen Erdhälfte. Die Erde verdeckt deshalb ihre Mitte, und nur der Rand bleibt sichtbar.
@MainActor
enum AtmosphereGlowBuilder {
    /// Name, unter dem `GlobeView` die Scheibe wiederfindet.
    static let name = "Atmosphere"

    /// Wie weit das Leuchten über den Erdrand hinausreicht, als Anteil des Erdradius auf dem Bildschirm.
    /// Echt wären etwa 0,016 (100 km). Etwas mehr sieht man auf dem Handy besser.
    static let glowWidth: Float = 0.07

    /// Farbe des Leuchtens: helles Himmelblau (Rot, Grün, Blau von 0 bis 1).
    static let glowColor = SIMD3<Double>(0.45, 0.7, 1.0)

    /// Größe des gemalten Bildes in Pixeln. Mehr braucht es nicht, das Leuchten ist weich.
    private static let imageSize = 512

    /// Baut die Scheibe mit dem Leuchtbild.
    static func make() throws -> ModelEntity {
        let texture = try TextureResource(
            image: glowImage(),
            withName: "atmosphere_glow",
            options: .init(semantic: .color)
        )

        // `UnlitMaterial` leuchtet selbst, das Sonnenlicht ändert nichts an ihm.
        var material = UnlitMaterial()
        material.color = .init(texture: .init(texture))
        material.blending = .transparent(opacity: 1.0)
        // Beide Seiten der Scheibe zeichnen. So ist egal, in welche Richtung sie gerade zeigt.
        material.faceCulling = .none

        // Eine flache Scheibe von 1 × 1 Einheiten. Die richtige Größe setzt `follow(camera:)`.
        let disc = ModelEntity(mesh: .generatePlane(width: 1, height: 1), materials: [material])
        disc.name = name
        return disc
    }

    /// Dreht die Scheibe zur Kamera und macht sie so groß, dass ihr Innenkreis genau den Erdrand trifft.
    ///
    /// Von der Kamera aus gesehen wirkt die Erdkugel (Radius 1) wie ein Kreis. Eine Scheibe in der Erdmitte
    /// muss etwas größer sein als 1, um genau diesen Kreis zu füllen, denn die Erdkugel ragt näher zur
    /// Kamera heraus als die Scheibe. Die Rechnung dazu: Radius = Abstand / √(Abstand² − 1).
    static func follow(_ disc: Entity, cameraPosition: SIMD3<Float>) {
        let distance = simd_length(cameraPosition)
        // Kamera in der Erde? Kann wegen der Zoomgrenzen nicht passieren, aber sicher ist sicher.
        guard distance > 1.01 else { return }
        let earthRadiusOnDisc = distance / (distance * distance - 1).squareRoot()

        // Die Scheibe von der Mitte aus zur Kamera drehen.
        disc.look(at: cameraPosition, from: .zero, relativeTo: nil)
        // Das Bild hat den Erdrand bei 1 / (1 + glowWidth) seiner halben Breite.
        disc.scale = SIMD3(repeating: 2 * earthRadiusOnDisc * (1 + glowWidth))
    }

    /// Malt das runde Leuchtbild mit CoreGraphics, Apples Bibliothek zum Zeichnen von Bildern.
    private static func glowImage() throws -> CGImage {
        let size = imageSize
        // Ein leeres Bild mit Farben und Durchsichtigkeit (RGBA, 8 Bit pro Kanal).
        guard let context = CGContext(
            data: nil,
            width: size,
            height: size,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { throw GlowError.drawingFailed }

        let center = CGPoint(x: Double(size) / 2, y: Double(size) / 2)
        let outerRadius = Double(size) / 2
        // Hier liegt der Erdrand im Bild.
        let earthEdge = outerRadius / (1 + Double(glowWidth))

        // Ein Farbverlauf von innen nach außen. `locations` sagt, wo welcher Farbton sitzt (0 = innen, 1 = außen).
        let edge = Double(earthEdge / outerRadius)
        let (red, green, blue) = (glowColor.x, glowColor.y, glowColor.z)
        let colors = [
            CGColor(srgbRed: red, green: green, blue: blue, alpha: 0),
            CGColor(srgbRed: red, green: green, blue: blue, alpha: 0.9),
            CGColor(srgbRed: red, green: green, blue: blue, alpha: 0.35),
            CGColor(srgbRed: red, green: green, blue: blue, alpha: 0),
        ]
        let locations: [CGFloat] = [edge - 0.02, edge, edge + (1 - edge) * 0.3, 1]

        guard let gradient = CGGradient(
            colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
            colors: colors as CFArray,
            locations: locations
        ) else { throw GlowError.drawingFailed }

        // Den Verlauf als Kreis um die Bildmitte malen.
        context.drawRadialGradient(
            gradient,
            startCenter: center, startRadius: 0,
            endCenter: center, endRadius: outerRadius,
            options: []
        )

        guard let image = context.makeImage() else { throw GlowError.drawingFailed }
        return image
    }

    /// Was beim Malen schiefgehen kann.
    ///
    /// - `drawingFailed`: CoreGraphics konnte das Bild nicht anlegen.
    enum GlowError: Error {
        case drawingFailed
    }
}
