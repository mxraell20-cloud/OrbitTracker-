import GlobeRenderer
import OrbitCore
import SwiftUI

/// Der Hauptbildschirm der App: Globus, Uhrzeit und Menü.
///
/// - Stellt Globus, Uhrzeit, Menü-Knopf und Quellenhinweis übereinander.
/// - Merkt sich die Schalter für Gitter, Ländergrenzen und eigenen Standort.
/// - Liest den Standort nur, solange „Mein Standort“ eingeschaltet ist.
/// - Lässt die Uhr jede Sekunde weiterlaufen und die Satelliten mitziehen.
/// - Merkt sich, welche Gruppen eingeschaltet sind.
/// - Prüft beim Start, beim Zurückkehren in den Vordergrund und wenn wieder Internet da ist,
///   ob neue Bahndaten fällig sind.
/// - Sammelt die Satelliten der eingeschalteten Gruppen für den Globus.
/// - Öffnet die Detailansicht, wenn ein Satellit angetippt wurde: auf dem iPhone von unten, sodass der
///   Globus darüber sichtbar und bedienbar bleibt, auf dem iPad als Fenster in der Mitte.
/// - Dreht den Globus zu einem Satelliten, der im Menü gewählt wurde, und zeigt unten seinen Namen.
///   Die Detailansicht bleibt dabei zu, sonst würde sie die Bildmitte verdecken.
public struct MainScreen: View {
    @State private var groupLoader = SatelliteGroupLoader()
    @State private var isMenuOpen = false
    @State private var locationTracker = UserLocationTracker()
    /// Uhrzeit, für die die Satelliten gezeichnet und die oben angezeigt wird. Springt jede Sekunde weiter.
    @State private var now = Date()
    /// Katalognummer des angetippten Satelliten, oder `nil`, wenn keiner ausgewählt ist.
    @State private var selectedSatelliteID: UInt?
    /// Ob zum ausgewählten Satelliten die Detailansicht offen ist.
    @State private var showsDetail = false
    /// Satellit, zu dem sich der Globus gerade drehen soll. `GlobeView` setzt ihn danach auf `nil`.
    @State private var focusedSatelliteID: UInt?
    /// Gruppen, die im Menü aufgeklappt sind.
    @State private var expandedGroups: Set<SatelliteGroup> = []
    /// Eingeschaltete Gruppen, durch Kommas getrennt, z. B. "gps,stations".
    ///
    /// `@AppStorage` speichert den Wert dauerhaft auf dem Gerät. Er bleibt nach einem Neustart erhalten.
    /// Der Speichername "enabledCategories" bleibt bewusst alt, sonst wäre die Auswahl nach dem Update weg.
    @AppStorage("enabledCategories") private var enabledGroupsStorage = SatelliteGroup.stations.rawValue
    // Schalter aus dem Menü. Bleiben nach einem Neustart erhalten.
    @AppStorage("showsGrid") private var showsGrid = false
    @AppStorage("showsBorders") private var showsBorders = true
    @AppStorage("showsUserLocation") private var showsUserLocation = false
    /// Ob die App gerade im Vordergrund (`.active`) oder im Hintergrund ist. Kommt vom System.
    @Environment(\.scenePhase) private var scenePhase

    /// NORAD-Katalognummer der ISS. Sie bekommt einen größeren Punkt und einen kräftigeren Bahnring.
    private static let issCatalogNumber: UInt = 25544

    /// `public init() {}`: Damit die App (ein anderes Modul) diesen Bildschirm erzeugen darf.
    public init() {}

    public var body: some View {
        ZStack(alignment: .top) {
            // Ganz unten: der Globus über den ganzen Bildschirm.
            GlobeView(
                satellites: visibleSatellites,
                date: now,
                showsGrid: showsGrid,
                showsBorders: showsBorders,
                userLocation: showsUserLocation ? locationTracker.coordinate : nil,
                selection: tappedSatelliteID,
                focus: $focusedSatelliteID
            )
            .ignoresSafeArea()

            // Darüber: Uhrzeit und Menü-Knopf.
            topBar

            // Unten: der im Menü gewählte Satellit, darunter die Quellenangabe für Daten und Erdbild.
            VStack(spacing: 0) {
                if let (item, _) = selectedSatellite, !showsDetail {
                    selectionBar(for: item.satellite)
                }
                Text("Daten: CelesTrak, Natural Earth · Bilder: NASA")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding()
            }
            .frame(maxHeight: .infinity, alignment: .bottom)

            // Zuletzt, damit das Menü über allem anderen liegt.
            if isMenuOpen {
                SideMenu(
                    isOpen: $isMenuOpen,
                    groupLoader: groupLoader,
                    isEnabled: binding(for:),
                    expandedGroups: $expandedGroups,
                    onSelect: { satellite, group in show(satellite, in: group) },
                    showsGrid: $showsGrid,
                    showsBorders: $showsBorders,
                    showsUserLocation: $showsUserLocation,
                    isLocationDenied: locationTracker.isDenied
                )
            }
        }
        .preferredColorScheme(.dark)
        // Detailansicht, solange ein Satellit ausgewählt ist. Wischt man sie weg, wird die Auswahl aufgehoben.
        .sheet(isPresented: isDetailOpen) {
            if let (item, group) = selectedSatellite {
                SatelliteDetailView(
                    satellite: item.satellite,
                    groupTitle: group.title,
                    color: group.color,
                    date: now,
                    onClose: clearSelection
                )
                // Halbe oder volle Höhe. Bei halber Höhe bleibt der Globus oben sichtbar und antippbar.
                .presentationDetents([.medium, .large])
                .presentationBackgroundInteraction(.enabled(upThrough: .medium))
            }
        }
        // `.task` startet eine Aufgabe, sobald der Bildschirm erscheint, und beendet sie, wenn er verschwindet.
        // Diese hier lässt die Uhr laufen: jede Sekunde `now` neu setzen.
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                now = Date()
            }
        }
        .task {
            // Die erste Meldung kommt sofort beim Start, danach bei jedem Wechsel online ↔ offline.
            // Wird das Gerät wieder online, holt `update` die Bahndaten nach, die offline veraltet sind.
            for await isOnline in InternetConnectionMonitor.updates() {
                groupLoader.isOnline = isOnline
                await groupLoader.update(enabledGroups)
            }
        }
        // `task(id:)` startet neu, wenn sich `showsUserLocation` ändert. Beim Ausschalten wird die alte
        // Aufgabe abgebrochen, damit endet auch das Lesen des Standorts.
        .task(id: showsUserLocation) {
            if showsUserLocation {
                await locationTracker.track()
            } else {
                locationTracker.stop()
            }
        }
        // Läuft, wenn die App in den Vordergrund oder Hintergrund wechselt.
        .onChange(of: scenePhase) { _, phase in
            // App kommt wieder in den Vordergrund. Den Start übernimmt die erste Meldung oben.
            if phase == .active {
                Task { await groupLoader.update(enabledGroups) }
            }
        }
    }

    /// Obere Leiste: Uhrzeit in der Mitte, Menü-Knopf rechts.
    private var topBar: some View {
        ZStack {
            // Uhrzeit mit Stunden, Minuten und Sekunden. `monospacedDigit` verhindert, dass die Zahlen zappeln.
            Text(now, format: .dateTime.hour().minute().second())
                .font(.title3.monospacedDigit().weight(.medium))
                .accessibilityLabel("Uhrzeit")

            HStack {
                Spacer()
                Button {
                    withAnimation(.snappy) { isMenuOpen = true }
                } label: {
                    // Symbol mit drei Strichen aus Apples SF Symbols.
                    Image(systemName: "line.3.horizontal")
                        .font(.title3.weight(.semibold))
                        .frame(width: 44, height: 44)
                        .background(.ultraThinMaterial, in: Circle())
                }
                .accessibilityLabel("Menü öffnen")
            }
        }
        .padding(.horizontal)
    }

    /// Leiste für den im Menü gewählten Satelliten: Name, Knopf für die Detailansicht, Knopf zum Abwählen.
    private func selectionBar(for satellite: SatelliteTracker) -> some View {
        HStack(spacing: 12) {
            Text(satellite.name)
                .font(.headline)
                .lineLimit(1)
            Button("Details") { showsDetail = true }
                .buttonStyle(.borderedProminent)
            Button("Auswahl aufheben", systemImage: "xmark", action: clearSelection)
                .labelStyle(.iconOnly)
                .frame(width: 44, height: 44)
        }
        .padding(.leading, 20)
        .padding(.trailing, 4)
        .padding(.vertical, 4)
        .background(.regularMaterial, in: Capsule())
        .padding(.horizontal)
    }

    // MARK: - Auswahl

    /// Verbindet das Antippen auf dem Globus mit der Auswahl: Ein angetippter Satellit öffnet sofort die
    /// Detailansicht, Tippen ins Leere (`nil`) schließt sie.
    private var tappedSatelliteID: Binding<UInt?> {
        Binding(
            get: { selectedSatelliteID },
            set: { id in
                selectedSatelliteID = id
                showsDetail = id != nil
            }
        )
    }

    /// Ob die Detailansicht offen ist. Schließen (`false`) hebt die Auswahl auf.
    private var isDetailOpen: Binding<Bool> {
        Binding(
            get: { showsDetail && selectedSatellite != nil },
            set: { isOpen in
                // Nur aufheben, wenn der Nutzer die Karte schließt. Wurde inzwischen im Menü ein anderer
                // Satellit gewählt, ist `showsDetail` schon `false` und die neue Auswahl bleibt.
                if !isOpen, showsDetail {
                    clearSelection()
                }
            }
        )
    }

    /// Hebt die Auswahl auf und schließt die Detailansicht.
    private func clearSelection() {
        selectedSatelliteID = nil
        showsDetail = false
    }

    /// Zeigt einen Satelliten aus dem Menü: Gruppe einblenden, Menü schließen, markieren und hindrehen.
    private func show(_ satellite: SatelliteTracker, in group: SatelliteGroup) {
        // Ist die Gruppe ausgeschaltet, wäre der Satellit auf dem Globus gar nicht zu sehen.
        enabledGroups.insert(group)
        withAnimation(.snappy) { isMenuOpen = false }
        showsDetail = false
        selectedSatelliteID = satellite.id
        focusedSatelliteID = satellite.id
    }

    /// Der ausgewählte Satellit mit seiner Gruppe, oder `nil`. Auch `nil`, wenn seine Gruppe inzwischen
    /// ausgeschaltet wurde.
    private var selectedSatellite: (SatelliteOnGlobe, SatelliteGroup)? {
        guard let selectedSatelliteID else { return nil }
        for group in SatelliteGroup.allCases where enabledGroups.contains(group) {
            if let satellite = groupLoader.satellites(in: group).first(where: { $0.id == selectedSatelliteID }) {
                return (SatelliteOnGlobe(satellite: satellite, color: group.color), group)
            }
        }
        return nil
    }

    // MARK: - Gruppen

    /// Die eingeschalteten Gruppen als Menge.
    ///
    /// Lesen (`get`) macht aus dem gespeicherten Text "gps,stations" eine Menge von Gruppen.
    /// Schreiben (`set`) macht daraus wieder Text und speichert ihn.
    private var enabledGroups: Set<SatelliteGroup> {
        get { Set(enabledGroupsStorage.split(separator: ",").compactMap { SatelliteGroup(rawValue: String($0)) }) }
        nonmutating set { enabledGroupsStorage = newValue.map(\.rawValue).sorted().joined(separator: ",") }
    }

    /// Verbindet den Schalter einer Gruppe im Menü mit `enabledGroups`.
    ///
    /// Beim Einschalten wird die Gruppe außerdem geladen.
    private func binding(for group: SatelliteGroup) -> Binding<Bool> {
        Binding(
            get: { enabledGroups.contains(group) },
            set: { isOn in
                if isOn {
                    enabledGroups.insert(group)
                    Task { await groupLoader.update(group) }
                } else {
                    enabledGroups.remove(group)
                }
            }
        )
    }

    /// Alle Satelliten der eingeschalteten Gruppen. Steht ein Satellit in mehreren Gruppen, zählt die erste.
    private var visibleSatellites: [SatelliteOnGlobe] {
        // Schon gesehene Katalognummern, damit kein Satellit doppelt vorkommt.
        var seen = Set<UInt>()
        var result: [SatelliteOnGlobe] = []
        for group in SatelliteGroup.allCases where enabledGroups.contains(group) {
            // `seen.insert(…).inserted` ist `true`, wenn die Nummer neu war.
            for satellite in groupLoader.satellites(in: group) where seen.insert(satellite.id).inserted {
                result.append(SatelliteOnGlobe(
                    satellite: satellite,
                    color: group.color,
                    isHighlighted: satellite.id == Self.issCatalogNumber
                ))
            }
        }
        return result
    }
}

// Vorschau in Xcode.
#Preview {
    MainScreen()
}
