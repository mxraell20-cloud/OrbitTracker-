import OrbitCore
import SwiftUI

/// Das Seitenmenü am rechten Rand: Satellitengruppen und Anzeige-Einstellungen.
///
/// - Zeigt pro Satellitengruppe Farbe, Namen, Schalter und Ladestand.
/// - Klappt eine Gruppe auf und listet ihre Satelliten. Antippen meldet den Satelliten an `MainScreen`.
/// - Hat Schalter für Gitter, Ländergrenzen und den eigenen Standort.
/// - Dunkelt den Globus dahinter ab. Tippen daneben schließt das Menü.
/// - Zeigt unten einen Hinweis, wenn das Gerät offline ist.
struct SideMenu: View {
    /// `@Binding` ist eine Verbindung zu einem Wert, der woanders gespeichert ist (in `MainScreen`).
    /// Setzt das Menü `isOpen = false`, schließt es sich dort.
    @Binding var isOpen: Bool
    /// Woher das Menü den Ladestand der Gruppen kennt.
    let groupLoader: SatelliteGroupLoader
    /// Eine Funktion, die zu jeder Gruppe den passenden Schalter-Wert liefert.
    let isEnabled: (SatelliteGroup) -> Binding<Bool>
    /// Welche Gruppen gerade aufgeklappt sind. Liegt in `MainScreen`, damit sie beim nächsten Öffnen
    /// des Menüs noch aufgeklappt sind.
    @Binding var expandedGroups: Set<SatelliteGroup>
    /// Wird aufgerufen, wenn ein Satellit in der Liste angetippt wurde.
    let onSelect: (SatelliteTracker, SatelliteGroup) -> Void
    /// Schalter für das Gitter aus Längen- und Breitengraden.
    @Binding var showsGrid: Bool
    /// Schalter für die Ländergrenzen.
    @Binding var showsBorders: Bool
    /// Schalter für den blauen Punkt am eigenen Standort.
    @Binding var showsUserLocation: Bool
    /// `true`, wenn der Nutzer die Standortfreigabe abgelehnt hat. Dann zeigen wir einen Hinweis.
    let isLocationDenied: Bool

    var body: some View {
        // `ZStack` legt Ansichten übereinander, hier: Abdunklung unten, Menü oben rechts.
        ZStack(alignment: .trailing) {
            // Abgedunkelter Hintergrund. Tippen daneben schließt das Menü.
            Color.black.opacity(0.35)
                .ignoresSafeArea()
                .onTapGesture { close() }

            // `VStack` stapelt Ansichten untereinander.
            VStack(alignment: .leading, spacing: 0) {
                // Kopfzeile: Titel links, Schließen-Knopf rechts. `HStack` legt Ansichten nebeneinander.
                HStack {
                    Text("Satelliten")
                        .font(.title2.bold())
                    // `Spacer` füllt den freien Platz und schiebt den Knopf nach rechts.
                    Spacer()
                    Button(action: close) {
                        Image(systemName: "xmark")
                            .font(.body.weight(.semibold))
                            .padding(8)
                    }
                    // Text für VoiceOver, die Vorlesefunktion für blinde Menschen.
                    .accessibilityLabel("Menü schließen")
                }
                .padding()

                ScrollView {
                    // `LazyVStack` baut nur die Zeilen, die zu sehen sind. Wichtig bei langen Gruppen.
                    LazyVStack(alignment: .leading, spacing: 4) {
                        // Die Liste der Gruppen. `ForEach` baut für jede Gruppe eine Zeile.
                        ForEach(SatelliteGroup.allCases) { group in
                            row(for: group)
                            if expandedGroups.contains(group) {
                                ForEach(groupLoader.satellites(in: group).sortedForMenu) { satellite in
                                    satelliteRow(satellite, in: group)
                                }
                            }
                        }

                        // Zweiter Abschnitt: was außer den Satelliten auf der Erde zu sehen ist.
                        Text("Anzeige")
                            .font(.title3.bold())
                            .padding(.top, 24)
                            .padding(.bottom, 4)
                        displayToggle("Gitter", systemImage: "globe", isOn: $showsGrid)
                        displayToggle("Ländergrenzen", systemImage: "map", isOn: $showsBorders)
                        displayToggle("Mein Standort", systemImage: "location.fill", isOn: $showsUserLocation)
                        if showsUserLocation, isLocationDenied {
                            Text("Standort nicht erlaubt. Ändern in Einstellungen › Orbittracker › Standort.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.horizontal)
                }

                // Hinweise unten im Menü.
                VStack(alignment: .leading, spacing: 8) {
                    if !groupLoader.isOnline {
                        Label("Offline. Angezeigt werden die zuletzt geladenen Bahndaten.", systemImage: "wifi.slash")
                    }
                    Text("Starlink folgt, sobald Tausende Satelliten flüssig laufen.")
                }
                .font(.footnote)
                .foregroundStyle(.secondary)
                .padding()
            }
            .frame(maxWidth: 320, maxHeight: .infinity)
            // Halb durchsichtiger, verschwommener Hintergrund.
            .background(.regularMaterial)
            // Beim Öffnen und Schließen von rechts herein- und hinausgleiten.
            .transition(.move(edge: .trailing))
        }
    }

    /// Eine Zeile im Menü: Pfeil, farbiger Punkt, Name und Ladestand, rechts der Schalter.
    /// Antippen klappt die Gruppe auf oder zu, der Schalter blendet sie auf dem Globus ein oder aus.
    private func row(for group: SatelliteGroup) -> some View {
        let isExpanded = expandedGroups.contains(group)
        return HStack(spacing: 12) {
            Button {
                toggleExpansion(of: group)
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        // Aufgeklappt zeigt der Pfeil nach unten.
                        .rotationEffect(.degrees(isExpanded ? 90 : 0))
                    Circle()
                        .fill(group.color.color)
                        .frame(width: 12, height: 12)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(group.title)
                        Text(status(of: group))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 0)
                }
                // Auch die leere Fläche neben dem Text soll auf Antippen reagieren.
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint(isExpanded ? "Liste zuklappen" : "Liste aufklappen")

            Toggle("\(group.title) auf dem Globus zeigen", isOn: isEnabled(group))
                // Der Text ist nur für VoiceOver da, zu sehen ist nur der Schalter.
                .labelsHidden()
        }
        // Starlink ist ausgegraut und lässt sich nicht einschalten.
        .disabled(!group.isAvailable)
        .padding(.vertical, 8)
    }

    /// Eine Zeile in einer aufgeklappten Gruppe: Name des Satelliten, darunter die Zahl der angedockten Objekte.
    private func satelliteRow(_ satellite: SatelliteTracker, in group: SatelliteGroup) -> some View {
        Button {
            onSelect(satellite, group)
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(satellite.name)
                    if !satellite.dockedNames.isEmpty {
                        Text("\(satellite.dockedNames.count) angedockt")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer(minLength: 0)
                Image(systemName: "scope")
                    .foregroundStyle(.secondary)
            }
            // 44 Punkte ist Apples Mindesthöhe für Tippziele.
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        // Eingerückt, damit man sieht, dass die Zeile zur Gruppe darüber gehört.
        .padding(.leading, 48)
        .accessibilityHint("Dreht den Globus zu diesem Satelliten")
    }

    /// Klappt eine Gruppe auf oder zu. Beim Aufklappen werden ihre Bahndaten geladen, falls sie noch fehlen.
    private func toggleExpansion(of group: SatelliteGroup) {
        withAnimation(.snappy) {
            // `remove` gibt `nil` zurück, wenn die Gruppe nicht aufgeklappt war. Dann klappen wir sie auf.
            if expandedGroups.remove(group) == nil {
                expandedGroups.insert(group)
                Task { await groupLoader.update(group) }
            }
        }
    }

    /// Eine Zeile im Abschnitt „Anzeige“: Symbol, Name und Schalter.
    private func displayToggle(_ title: String, systemImage: String, isOn: Binding<Bool>) -> some View {
        Toggle(isOn: isOn) {
            Label(title, systemImage: systemImage)
        }
        .padding(.vertical, 8)
    }

    /// Der kleine graue Text unter dem Gruppennamen, z. B. „5 Objekte · 12 angedockt“.
    private func status(of group: SatelliteGroup) -> String {
        guard group.isAvailable else { return "bald verfügbar" }
        switch groupLoader.states[group] {
        case .loading: return "lädt …"
        case let .loaded(satellites):
            // Alle angedockten Namen zusammenzählen.
            let docked = satellites.reduce(0) { $0 + $1.dockedNames.count }
            // `bedingung ? a : b` heißt: Wenn die Bedingung stimmt, nimm a, sonst b.
            return docked > 0 ? "\(satellites.count) Objekte · \(docked) angedockt" : "\(satellites.count) Objekte"
        case .failed: return "nicht geladen"
        // `nil` heißt: Die Gruppe war noch nie eingeschaltet.
        case nil: return "aus"
        }
    }

    /// Menü mit einer kurzen Animation schließen.
    private func close() {
        withAnimation(.snappy) { isOpen = false }
    }
}

extension [SatelliteTracker] {
    /// Reihenfolge im Menü: zuerst Raumstationen, an denen etwas angedockt ist (ISS, Tiangong), dann nach Name.
    /// `localizedStandardCompare` sortiert Zahlen richtig: GOES 9 kommt vor GOES 10.
    var sortedForMenu: [SatelliteTracker] {
        sorted { first, second in
            if first.dockedNames.isEmpty != second.dockedNames.isEmpty {
                return !first.dockedNames.isEmpty
            }
            return first.name.localizedStandardCompare(second.name) == .orderedAscending
        }
    }
}
