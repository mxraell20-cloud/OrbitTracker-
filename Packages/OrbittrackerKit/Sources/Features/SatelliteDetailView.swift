import GlobeRenderer
import OrbitCore
import SwiftUI

/// Detailansicht eines ausgewählten Satelliten.
struct SatelliteDetailView: View {
    let satellite: SatelliteTracker
    let groupTitle: String
    let color: SatelliteColor
    let date: Date
    let onClose: () -> Void

    /// Wählt das passende 3D-Modell anhand von Name und NORAD-ID.
    private var model: SatelliteModel {
        SatelliteModelCatalog.model(
            noradID: satellite.noradID,
            name: satellite.name
        )
    }

    /// Berechnet die aktuellen Informationen.
    private var details: SatelliteDetails? {
        try? satellite.details(at: date)
    }

    var body: some View {
        NavigationStack {
            GeometryReader { geometry in
                if geometry.size.width >= 600 {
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

    /// Zeigt das dreh- und zoombare 3D-Modell.
    private var modelArea: some View {
        VStack(spacing: 0) {
            SatelliteModelView(model: model)
                .id(model.fileName)

            Text(model.caption)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .padding(6)
        }
        .frame(maxWidth: .infinity)
        .background(Color.black)
    }

    /// Die vereinfachten Satelliteninformationen bleiben erhalten.
    @ViewBuilder
    private var valueList: some View {
        if let details {
            List {
                Section("Satellit") {
                    row("Gruppe", groupTitle)
                    row("NORAD-ID", "\(satellite.noradID)")
                }

                Section("Aktuelle Position") {
                    row("Breitengrad", String(format: "%.2f°", details.latitude))
                    row("Längengrad", String(format: "%.2f°", details.longitude))
                    row("Höhe", String(format: "%.1f km", details.altitudeKm))
                }

                Section("Umlaufbahn") {
                    row(
                        "Geschwindigkeit",
                        String(format: "%.0f km/h", details.speedKmPerSecond * 3600)
                    )
                    row(
                        "Umlaufzeit",
                        String(format: "%.1f Minuten", details.periodMinutes)
                    )
                }
            }
        } else {
            ContentUnavailableView(
                "Keine Position",
                systemImage: "exclamationmark.triangle",
                description: Text("Satelliteninformationen konnten nicht berechnet werden.")
            )
        }
    }

    private func row(_ title: String, _ value: String) -> some View {
        LabeledContent(title, value: value)
    }
}
