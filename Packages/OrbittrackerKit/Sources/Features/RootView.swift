import GlobeRenderer
import OrbitCore
import SwiftUI

/// Einstiegs-Screen der App: Globus, Uhrzeit, Menü.
///
/// - Stellt Globus, Uhrzeit, Menü-Knopf und Quellenhinweis übereinander.
/// - Lässt die Uhr jede Sekunde weiterlaufen und die Satelliten mitziehen.
/// - Merkt sich, welche Gruppen eingeschaltet sind.
/// - Sammelt die Satelliten der eingeschalteten Gruppen für den Globus.
public struct RootView: View {
    @State private var catalog = SatelliteCatalog()
    @State private var isMenuOpen = false
    /// Uhrzeit, für die die Satelliten gezeichnet und die oben angezeigt wird. Springt jede Sekunde weiter.
    @State private var now = Date()
    /// Eingeschaltete Gruppen, durch Kommas getrennt. Bleibt nach einem Neustart erhalten.
    @AppStorage("enabledCategories") private var enabledCategoriesStorage = SatelliteCategory.stations.rawValue

    /// NORAD-Katalognummer der ISS. Sie bekommt einen größeren Punkt und ihren Bahnring.
    private static let issCatalogNumber: UInt = 25544

    public init() {}

    public var body: some View {
        ZStack(alignment: .top) {
            GlobeView(satellites: visibleSatellites, date: now)
                .ignoresSafeArea()

            topBar

            Text("Daten: CelesTrak · Bild: NASA Earth Observatory")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .padding()
                .frame(maxHeight: .infinity, alignment: .bottom)

            // Zuletzt, damit das Menü über allem anderen liegt.
            if isMenuOpen {
                SatelliteMenu(isOpen: $isMenuOpen, catalog: catalog, isEnabled: binding(for:))
            }
        }
        .preferredColorScheme(.dark)
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                now = Date()
            }
        }
        .task {
            for category in enabledCategories {
                await catalog.load(category)
            }
        }
    }

    private var topBar: some View {
        ZStack {
            Text(now, format: .dateTime.hour().minute().second())
                .font(.title3.monospacedDigit().weight(.medium))
                .accessibilityLabel("Uhrzeit")

            HStack {
                Spacer()
                Button {
                    withAnimation(.snappy) { isMenuOpen = true }
                } label: {
                    Image(systemName: "line.3.horizontal")
                        .font(.title3.weight(.semibold))
                        .frame(width: 44, height: 44)
                        .background(.ultraThinMaterial, in: Circle())
                }
                .accessibilityLabel("Satelliten auswählen")
            }
        }
        .padding(.horizontal)
    }

    // MARK: - Gruppen

    private var enabledCategories: Set<SatelliteCategory> {
        get { Set(enabledCategoriesStorage.split(separator: ",").compactMap { SatelliteCategory(rawValue: String($0)) }) }
        nonmutating set { enabledCategoriesStorage = newValue.map(\.rawValue).sorted().joined(separator: ",") }
    }

    private func binding(for category: SatelliteCategory) -> Binding<Bool> {
        Binding(
            get: { enabledCategories.contains(category) },
            set: { isOn in
                if isOn {
                    enabledCategories.insert(category)
                    Task { await catalog.load(category) }
                } else {
                    enabledCategories.remove(category)
                }
            }
        )
    }

    /// Alle Satelliten der eingeschalteten Gruppen. Steht ein Satellit in mehreren Gruppen, zählt die erste.
    private var visibleSatellites: [GlobeSatellite] {
        var seen = Set<UInt>()
        var result: [GlobeSatellite] = []
        for category in SatelliteCategory.allCases where enabledCategories.contains(category) {
            for satellite in catalog.satellites(in: category) where seen.insert(satellite.id).inserted {
                result.append(GlobeSatellite(
                    satellite: satellite,
                    color: category.color,
                    isHighlighted: satellite.id == Self.issCatalogNumber
                ))
            }
        }
        return result
    }
}

#Preview {
    RootView()
}
