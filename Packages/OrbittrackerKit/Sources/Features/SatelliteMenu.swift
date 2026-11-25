import SwiftUI

/// Seitenmenü am rechten Rand: Satellitengruppen ein- und ausschalten.
///
/// - Zeigt pro Gruppe Farbe, Namen, Schalter und Ladestand.
/// - Dunkelt den Globus dahinter ab. Tippen daneben schließt das Menü.
struct SatelliteMenu: View {
    @Binding var isOpen: Bool
    let catalog: SatelliteCatalog
    let isEnabled: (SatelliteCategory) -> Binding<Bool>

    var body: some View {
        ZStack(alignment: .trailing) {
            // Abgedunkelter Hintergrund. Tippen daneben schließt das Menü.
            Color.black.opacity(0.35)
                .ignoresSafeArea()
                .onTapGesture { close() }

            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("Satelliten")
                        .font(.title2.bold())
                    Spacer()
                    Button(action: close) {
                        Image(systemName: "xmark")
                            .font(.body.weight(.semibold))
                            .padding(8)
                    }
                    .accessibilityLabel("Menü schließen")
                }
                .padding()

                ScrollView {
                    VStack(spacing: 4) {
                        ForEach(SatelliteCategory.allCases) { category in
                            row(for: category)
                        }
                    }
                    .padding(.horizontal)
                }

                Text("Starlink folgt, sobald Tausende Satelliten flüssig laufen.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding()
            }
            .frame(maxWidth: 320, maxHeight: .infinity)
            .background(.regularMaterial)
            .transition(.move(edge: .trailing))
        }
    }

    private func row(for category: SatelliteCategory) -> some View {
        Toggle(isOn: isEnabled(category)) {
            HStack(spacing: 12) {
                Circle()
                    .fill(category.color.color)
                    .frame(width: 12, height: 12)
                VStack(alignment: .leading, spacing: 2) {
                    Text(category.title)
                    Text(status(of: category))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .disabled(!category.isAvailable)
        .padding(.vertical, 8)
    }

    private func status(of category: SatelliteCategory) -> String {
        guard category.isAvailable else { return "bald verfügbar" }
        switch catalog.states[category] {
        case .loading: return "lädt …"
        case let .loaded(satellites):
            let docked = satellites.reduce(0) { $0 + $1.dockedNames.count }
            return docked > 0 ? "\(satellites.count) Objekte · \(docked) angedockt" : "\(satellites.count) Objekte"
        case .failed: return "nicht geladen"
        case nil: return "aus"
        }
    }

    private func close() {
        withAnimation(.snappy) { isOpen = false }
    }
}
