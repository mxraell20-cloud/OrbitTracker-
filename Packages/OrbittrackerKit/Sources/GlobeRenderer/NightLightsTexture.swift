import Foundation
import CoreGraphics
import ImageIO

/// Bereitet die Nachttextur für die Darstellung der Stadtlichter vor.
enum NightLightsTexture {

    enum LoadError: Error {
        case textureMissing
        case imageCouldNotBeLoaded
        case contextCreationFailed
        case imageCreationFailed
    }

    static func makeTransparent() throws -> CGImage {

        // Nachttextur aus den Package-Ressourcen laden.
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
        let bytesPerRow = width * 4

        // Einheitliches RGBA-Bild erzeugen.
        let bitmapInfo =
            CGImageAlphaInfo.premultipliedLast.rawValue |
            CGBitmapInfo.byteOrder32Big.rawValue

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

        let pixels = pixelData.bindMemory(
            to: UInt8.self,
            capacity: height * bytesPerRow
        )

        // Helligkeit jedes Pixels auswerten.
        for y in 0..<height {
            for x in 0..<width {

                let offset = y * bytesPerRow + x * 4

                let red = Double(pixels[offset])
                let green = Double(pixels[offset + 1])
                let blue = Double(pixels[offset + 2])

                let brightness =
                    0.2126 * red +
                    0.7152 * green +
                    0.0722 * blue

                // Dunkle Bereiche werden transparent.
                let alpha = min(
                    1.0,
                    max(0.0, (brightness - 12.0) / 60.0)
                )

                // RGB-Werte an die Transparenz anpassen.
                pixels[offset] = UInt8(red * alpha)
                pixels[offset + 1] = UInt8(green * alpha)
                pixels[offset + 2] = UInt8(blue * alpha)
                pixels[offset + 3] = UInt8(alpha * 255)
            }
        }

        guard let result = context.makeImage() else {
            throw LoadError.imageCreationFailed
        }

        return result
    }
}

