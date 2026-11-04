import RealityKit
import SwiftUI

/// Platzhalter für den Globus. Texturen, Satelliten und Kamera folgen in Phase 1.
public struct GlobeView: View {
    public init() {}

    public var body: some View {
        RealityView { content in
            let earth = ModelEntity(
                mesh: .generateSphere(radius: 0.1),
                materials: [SimpleMaterial(color: .blue, isMetallic: false)]
            )
            content.add(earth)
        }
    }
}

#Preview {
    GlobeView()
}
