import os
import RealityKit
import SwiftUI

/// Der 3D-Globus. Satelliten folgen in Aufgabe 5.
public struct GlobeView: View {

    @State private var camera = OrbitCamera.start

    // Letzter Stand der laufenden Gesten. Die Kamera wird nur um die Änderung seitdem bewegt,
    // damit Drehen und Zoomen gleichzeitig funktionieren.
    @State private var lastDrag = CGSize.zero
    @State private var lastMagnification = 1.0

    private static let cameraName = "Camera"
    private static let sunlightName = "Sunlight"

    public init() {}

    public var body: some View {

        TimelineView(.periodic(from: .now, by: 60)) { timeline in /// automatische Aktualisierung → alle 60 Sekunden
            RealityView { content in
                let cameraEntity = PerspectiveCamera()
                cameraEntity.name = Self.cameraName
                cameraEntity.look(
                    at: .zero,
                    from: camera.position,
                    relativeTo: nil
                )
                content.add(cameraEntity)

                /// Lichtquelle erstellen
                let sunlight = DirectionalLight()
                sunlight.name = Self.sunlightName
                sunlight.light.intensity = 11000

                /// Sonnenposition berechnen
                let sunDirection = SolarPosition.directionToSun(
                    at: timeline.date
                )

                /// Lichtquelle auf die Erde ausrichten
                sunlight.look(
                    at: .zero,
                    from: sunDirection * 10,
                    relativeTo: nil
                )

                content.add(sunlight)


                do {
                    content.add(try await EarthEntity.make())
                } catch {
                    Logger(
                        subsystem: "Orbittracker",
                        category: "Globe"
                    ).error("Erde nicht geladen: \(error)")
                }

            } update: { content in
                // Läuft jedes Mal, wenn sich `camera`ändert.
                if let cameraEntity = content.entities.first(
                    where: { $0.name == Self.cameraName }
                ) {
                    cameraEntity.look(
                        at: .zero,
                        from: camera.position,
                        relativeTo: nil
                    )
                }

                /// Sonnenposition wird neu berechnet
                let sunDirection = SolarPosition.directionToSun(
                    at: timeline.date
                )

                /// Lichtquelle wird neu ausgerichtet
                if let sunlight = content.entities.first(
                    where: { $0.name == Self.sunlightName }
                ) {
                    sunlight.look(
                        at: .zero,
                        from: sunDirection * 10,
                        relativeTo: nil
                    )
                }
            }
        }
        .gesture(dragGesture)
        .simultaneousGesture(zoomGesture)
        .background(.black)
    }

    private var dragGesture: some Gesture {
        DragGesture()
            .onChanged { value in
                camera = camera.rotated(
                    dragX: value.translation.width - lastDrag.width,
                    dragY: value.translation.height - lastDrag.height
                )
                lastDrag = value.translation
            }
            .onEnded { _ in lastDrag = .zero }
    }

    private var zoomGesture: some Gesture {
        MagnifyGesture()
            .onChanged { value in
                camera = camera.zoomed(
                    by: value.magnification / lastMagnification
                )
                lastMagnification = value.magnification
            }
            .onEnded { _ in lastMagnification = 1 }
    }
}

#Preview {
    GlobeView()
}

