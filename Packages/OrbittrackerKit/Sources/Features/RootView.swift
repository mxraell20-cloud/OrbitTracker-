import GlobeRenderer
import SwiftUI

/// Einstiegs-Screen der App.
public struct RootView: View {
    public init() {}

    public var body: some View {
        GlobeView()
            .ignoresSafeArea()
            .overlay(alignment: .bottom) {
                Text("Daten: CelesTrak · Bild: NASA Earth Observatory")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding()
            }
    }
}

#Preview {
    RootView()
}
