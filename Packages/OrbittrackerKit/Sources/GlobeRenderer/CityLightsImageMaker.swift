// CoreGraphics und ImageIO sind Apples Bibliotheken zum Lesen und Bearbeiten von Bildern.
import CoreGraphics
import Foundation
import ImageIO

/// Bereitet das Nachtbild der Erde so vor, dass nur die Stadtlichter sichtbar bleiben.
///
/// - Lädt das Nachtbild aus dem App-Paket.
/// - Macht dunkle Pixel durchsichtig und lässt helle (die Städte) stehen.
///
/// Ohne diesen Schritt würde das schwarze Nachtbild die ganze Erde verdecken.
enum CityLightsImageMaker {
    /// Was beim Vorbereiten des Bildes schiefgehen kann.
    enum LoadError: Error {
        case textureMissing
        case imageCouldNotBeLoaded
        case contextCreationFailed
        case imageCreationFailed
    }

    /// Gibt das Nachtbild mit durchsichtigen dunklen Stellen zurück.
    static func makeTransparent() throws -> CGImage {
        // Nachtbild aus den Package-Ressourcen laden.
        guard let url = Bundle.module.url(
            forResource: "earth_night_lights",
            withExtension: "jpg"
        ) else {
            throw LoadError.textureMissing
        }

        // Bilddatei einlesen.
        guard let source = CGImageSourceCreateWithURL(
                  url as CFURL,
                  nil
              ),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil)
        else {
            throw LoadError.imageCouldNotBeLoaded
        }

        let width = image.width
        let height = image.height
        // Jedes Pixel hat 4 Bytes: Rot, Grün, Blau und Alpha (Durchsichtigkeit).
        let bytesPerRow = width * 4

        // Einheitliches RGBA-Bild erzeugen, damit wir jedes Pixel direkt bearbeiten können.
        let bitmapInfo =
            CGImageAlphaInfo.premultipliedLast.rawValue |
            CGBitmapInfo.byteOrder32Big.rawValue

        // Ein „Context“ ist eine Zeichenfläche im Speicher.
        guard let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: bytesPerRow,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: bitmapInfo
        ) else {
            throw LoadError.contextCreationFailed
        }

        // Das Nachtbild auf die Zeichenfläche malen.
        context.draw(
            image,
            in: CGRect(
                x: 0,
                y: 0,
                width: width,
                height: height
            )
        )

        guard let pixelData = context.data else {
            throw LoadError.imageCreationFailed
        }

        // Den Speicher der Zeichenfläche als lange Liste von Bytes (0 bis 255) ansprechen.
        let pixels = pixelData.bindMemory(
            to: UInt8.self,
            capacity: height * bytesPerRow
        )

        // Jedes Pixel einzeln durchgehen: Zeile für Zeile, Spalte für Spalte.
        for y in 0 ..< height {
            for x in 0 ..< width {
                // Stelle des Pixels in der Byte-Liste.
                let offset = y * bytesPerRow + x * 4

                let red = Double(pixels[offset])
                let green = Double(pixels[offset + 1])
                let blue = Double(pixels[offset + 2])

                // Helligkeit, wie das Auge sie wahrnimmt: Grün zählt am meisten, Blau am wenigsten.
                let brightness =
                    0.2126 * red +
                    0.7152 * green +
                    0.0722 * blue

                // Dunkle Bereiche werden durchsichtig. Unter 12 ganz durchsichtig, ab 72 ganz sichtbar,
                // dazwischen ein weicher Übergang.
                let alpha = min(
                    1.0,
                    max(0.0, (brightness - 12.0) / 60.0)
                )

                // RGB-Werte an die Transparenz anpassen (so erwartet es das Format „premultiplied“).
                pixels[offset] = UInt8(red * alpha)
                pixels[offset + 1] = UInt8(green * alpha)
                pixels[offset + 2] = UInt8(blue * alpha)
                pixels[offset + 3] = UInt8(alpha * 255)
            }
        }

        // Aus der bearbeiteten Zeichenfläche ein neues Bild machen.
        guard let result = context.makeImage() else {
            throw LoadError.imageCreationFailed
        }

        return result
    }
}
