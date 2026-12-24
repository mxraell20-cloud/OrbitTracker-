import Foundation
import OrbitCore

/// Ein 3D-Modell für die Detailansicht und wie gut es zum Satelliten passt.
///
/// - `fileName`: Name der USDZ-Datei in `Resources/SatelliteModels`, ohne Endung.
/// - `match`: ob es genau dieser Satellit ist, ein sehr ähnlicher oder nur ein Beispiel.
/// - `caption`: kurzer Hinweis unter dem Modell, damit niemand ein Beispielmodell für echt hält.
public struct SatelliteModel: Equatable, Sendable {
    /// Wie gut das Modell zum Satelliten passt.
    ///
    /// - `exact`: ein Modell genau dieses Satelliten.
    /// - `similar`: ein Schwester-Satellit mit fast gleichem Aufbau, z. B. Suomi NPP für NOAA 20.
    /// - `generic`: ein Beispielsatellit, weil es kein eigenes Modell gibt.
    public enum Match: Sendable {
        case exact
        case similar
        case generic
    }

    public let fileName: String
    public let match: Match
    /// Name des Modells, z. B. „Suomi NPP“. Wird bei `similar` im Hinweis genannt.
    let modelName: String

    /// Hinweis unter dem Modell.
    public var caption: String {
        switch match {
        case .exact: "3D-Modell: NASA"
        case .similar: "Ähnliches Modell (\(modelName)) · NASA"
        case .generic: "Beispielmodell, kein eigenes 3D-Modell vorhanden"
        }
    }

    /// Wo die Datei im App-Paket liegt. `nil`, wenn sie fehlt.
    public var url: URL? {
        // Je nach Build liegen die Dateien direkt im Paket oder im Unterordner.
        Bundle.module.url(forResource: fileName, withExtension: "usdz")
            ?? Bundle.module.url(forResource: fileName, withExtension: "usdz", subdirectory: "SatelliteModels")
    }
}

/// Sucht zu einem Satelliten das passende 3D-Modell.
///
/// - Erkennt Satelliten an ihrer Katalognummer oder an ihrem Namen bei CelesTrak.
/// - Gibt für alle anderen das Beispielmodell zurück.
///
/// Die Modelle stammen von NASA 3D Resources (https://github.com/nasa/NASA-3D-Resources) und sind frei nutzbar.
/// Sie werden mit `Scripts/convert-satellite-models.py` von GLB in USDZ umgewandelt, weil Apples 3D-Bibliotheken kein GLB lesen.
public enum SatelliteModelCatalog {
    /// Eine Regel: Wenn Katalognummer oder Name passen, nimm dieses Modell.
    private struct Rule {
        let fileName: String
        let modelName: String
        /// Katalognummern, für die das Modell genau passt.
        var exactIDs: Set<UInt> = []
        /// Namensteile (in Großbuchstaben), für die das Modell genau passt.
        var exactNames: [String] = []
        /// Namensteile, für die das Modell nur ähnlich ist.
        var similarNames: [String] = []
    }

    /// Alle Regeln. Die erste passende gewinnt.
    private static let rules: [Rule] = [
        // ISS: alle Module heißen „ISS (…)“. Die Katalognummer 25544 ist Sarja, das erste Modul.
        Rule(fileName: "iss", modelName: "ISS", exactIDs: [25544], exactNames: ["ISS ("]),
        Rule(fileName: "hubble", modelName: "Hubble", exactIDs: [20580], exactNames: ["HST", "HUBBLE"]),
        Rule(fileName: "swift", modelName: "Swift", exactIDs: [28485], exactNames: ["SWIFT"]),
        Rule(fileName: "fermi", modelName: "Fermi", exactIDs: [33053], exactNames: ["FERMI", "GLAST", "FGRST"]),
        Rule(fileName: "tess", modelName: "TESS", exactIDs: [43435], exactNames: ["TESS"]),
        // Die acht CYGNSS-Satelliten heißen bei CelesTrak „CYGFM01“ bis „CYGFM08“.
        Rule(fileName: "cygnss", modelName: "CYGNSS", exactNames: ["CYGFM", "CYGNSS"]),
        // GOES 16 bis 19 sind die Bauart, die das Modell zeigt. Ältere GOES sehen anders aus.
        Rule(
            fileName: "goes",
            modelName: "GOES-R",
            exactNames: ["GOES 16", "GOES 17", "GOES 18", "GOES 19"],
            similarNames: ["GOES"]
        ),
        // NOAA 20 und 21 (JPSS) sind fast baugleich mit Suomi NPP.
        Rule(fileName: "suomi_npp", modelName: "Suomi NPP", exactNames: ["SUOMI NPP"], similarNames: ["JPSS"]),
    ]

    /// Das Beispielmodell für alle Satelliten ohne eigenes Modell.
    static let generic = SatelliteModel(fileName: "generic", match: .generic, modelName: "Beispielsatellit")

    /// Das passende Modell für einen Satelliten.
    public static func model(noradID: UInt, name: String) -> SatelliteModel {
        let upperName = name.uppercased()
        for rule in rules {
            if rule.exactIDs.contains(noradID) || rule.exactNames.contains(where: upperName.contains) {
                return SatelliteModel(fileName: rule.fileName, match: .exact, modelName: rule.modelName)
            }
            if rule.similarNames.contains(where: upperName.contains) {
                return SatelliteModel(fileName: rule.fileName, match: .similar, modelName: rule.modelName)
            }
        }
        return generic
    }
}
