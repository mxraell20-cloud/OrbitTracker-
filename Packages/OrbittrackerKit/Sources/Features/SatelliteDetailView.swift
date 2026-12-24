import GlobeRenderer
import OrbitCore
import SwiftUI

/// Die Detailansicht eines angetippten Satelliten: oben bzw. links das 3D-Modell, daneben die Werte.
///
/// - Zeigt das 3D-Modell, das man drehen und zoomen kann (`SatelliteModelView`).
/// - Zeigt Position, Höhe, Geschwindigkeit, Bahn und Herkunft der Daten.
/// - Aktualisiert die Werte jede Sekunde, weil `MainScreen` jede Sekunde ein neues `date` schickt.
/// - Ordnet sich nach Platz an: schmal (iPhone) Modell über den Werten, breit (iPad) nebeneinander.
///
/// Zahlen stehen im Format der Region (Komma oder Punkt), Einheiten sind km, km/s und km/h.
struct SatelliteDetailView: View {
    let satellite: SatelliteTracker
    /// Name der Gruppe, z. B. „Wetter“.
    let groupTitle: String
    /// Farbe der Gruppe, wie auf dem Globus.
    let color: SatelliteColor
    /// Zeitpunkt, für den die Werte berechnet werden.
    let date: Date
    /// Wird aufgerufen, wenn der Nutzer auf „Schließen“ tippt.
    let onClose: () -> Void

    /// Ab dieser Breite stehen Modell und Werte nebeneinander.
    private static let sideBySideWidth: CGFloat = 600

    var body: some View {
        // `NavigationStack` liefert die Titelleiste mit dem Schließen-Knopf.
        NavigationStack {
            // `GeometryReader` sagt, wie viel Platz da ist.
            GeometryReader { geometry in
                if geometry.size.width >= Self.sideBySideWidth {
                    HStack(spacing: 0) {
                        modelArea
                            .frame(width: geometry.size.width * 0.45)
                        valueList
                    }
                } else {
                    VStack(spacing: 0) {
                        modelArea
                            .frame(height: min(260, geometry.size.height * 0.4))
                        valueList
                    }
                }
            }
            .navigationTitle(satellite.name)
            // `#if os(iOS)`: Diese Zeile gibt es nur auf dem iPhone/iPad, nicht beim Testen auf dem Mac.
            #if os(iOS)
                .navigationBarTitleDisplayMode(.inline)
            #endif
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Schließen", systemImage: "xmark", action: onClose)
                    }
                }
        }
    }

    // MARK: - 3D-Modell

    private var model: SatelliteModel {
        SatelliteModelCatalog.model(noradID: satellite.noradID, name: satellite.name)
    }

    /// Das drehbare Modell, darunter ein kleiner Hinweis, woher es stammt.
    private var modelArea: some View {
        VStack(spacing: 0) {
            SatelliteModelView(model: model)
                // Anderes Modell: Ansicht neu aufbauen, damit das neue geladen wird.
                .id(model.fileName)
            Text(model.caption)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .padding(6)
        }
        .frame(maxWidth: .infinity)
        .background(Color.black)
    }

    // MARK: - Werte

    /// Alle Werte als Liste mit Abschnitten. Kann der Satellit nicht berechnet werden, steht dort ein Hinweis.
    @ViewBuilder
    private var valueList: some View {
        if let details = try? satellite.details(at: date) {
            List {
                Section {
                    row("Gruppe") {
                        HStack(spacing: 6) {
                            Circle().fill(color.color).frame(width: 10, height: 10)
                            Text(groupTitle)
                        }
                    }
                    row("NORAD-Nummer", value: String(satellite.noradID))
                    if !details.internationalDesignator.isEmpty {
                        row("Internationale Kennung", value: details.internationalDesignator)
                    }
                    if let year = details.launchYear {
                        row("Startjahr", value: String(year))
                    }
                }

                Section("Position jetzt") {
                    row("Breite", value: Self.latitudeText(details.latitude))
                    row("Länge", value: Self.longitudeText(details.longitude))
                    row("Höhe", value: Self.kilometers(details.altitudeKm))
                    row("Geschwindigkeit", value: Self.speedText(details.speedKmPerSecond))
                }

                Section("Bahn") {
                    row("Bahnart", value: details.orbitClass.name)
                    row("Umlaufzeit", value: Self.durationText(minutes: details.periodMinutes))
                    row("Bahnneigung", value: details.inclinationDegrees.formatted(.number.precision(.fractionLength(1))) + "°")
                    row("Niedrigster Punkt", value: Self.kilometers(details.perigeeKm))
                    row("Höchster Punkt", value: Self.kilometers(details.apogeeKm))
                }

                if !satellite.dockedNames.isEmpty {
                    Section("Angedockt") {
                        // `\.self` als ID: Jeder Name ist sein eigener Schlüssel.
                        ForEach(satellite.dockedNames, id: \.self) { name in
                            Text(name)
                        }
                    }
                }

                Section {
                    row("Stand der Bahndaten", value: details.epoch.formatted(.relative(presentation: .named)))
                    row("Quelle", value: "CelesTrak")
                } footer: {
                    Text("Position berechnet mit SGP4. Je älter die Bahndaten, desto ungenauer.")
                }
            }
        } else {
            ContentUnavailableView(
                "Keine Position",
                systemImage: "exclamationmark.triangle",
                description: Text("Für diesen Satelliten lässt sich gerade keine Position berechnen.")
            )
        }
    }

    /// Eine Zeile „Name … Wert“. `LabeledContent` liest VoiceOver als „Höhe, 420 km“ vor.
    private func row(_ title: String, value: String) -> some View {
        LabeledContent(title, value: value)
            .monospacedDigit()
    }

    /// Eine Zeile mit beliebigem Inhalt rechts, z. B. Farbpunkt und Gruppenname.
    private func row(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        LabeledContent(title) { content() }
    }

    // MARK: - Formatieren

    /// z. B. „52,52° N“. Norden positiv, Süden negativ.
    static func latitudeText(_ degrees: Double) -> String {
        abs(degrees).formatted(.number.precision(.fractionLength(2))) + "° " + (degrees >= 0 ? "N" : "S")
    }

    /// z. B. „13,40° O“. Osten positiv, Westen negativ.
    static func longitudeText(_ degrees: Double) -> String {
        abs(degrees).formatted(.number.precision(.fractionLength(2))) + "° " + (degrees >= 0 ? "O" : "W")
    }

    /// z. B. „420 km“ oder „35.786 km“.
    static func kilometers(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0))) + " km"
    }

    /// z. B. „7,66 km/s (27.590 km/h)“. Eine Stunde hat 3.600 Sekunden.
    static func speedText(_ kmPerSecond: Double) -> String {
        kmPerSecond.formatted(.number.precision(.fractionLength(2))) + " km/s ("
            + (kmPerSecond * 3600).formatted(.number.precision(.fractionLength(0))) + " km/h)"
    }

    /// z. B. „92,9 min“, ab zwei Stunden „11 h 58 min“.
    static func durationText(minutes: Double) -> String {
        if minutes < 120 {
            return minutes.formatted(.number.precision(.fractionLength(1))) + " min"
        }
        let rounded = Int(minutes.rounded())
        return "\(rounded / 60) h \(rounded % 60) min"
    }
}
