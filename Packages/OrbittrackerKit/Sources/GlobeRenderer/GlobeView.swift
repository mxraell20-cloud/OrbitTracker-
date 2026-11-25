import os
import RealityKit
import SwiftUI

/// Der 3D-Globus mit den Satelliten, die von außen hereingereicht werden.
///
/// - Baut die 3D-Szene: Kamera, Sonnenlicht, Erde, Satelliten.
/// - Richtet das Sonnenlicht nach der Uhrzeit aus (Tag-Nacht-Grenze).
/// - Bewegt die Kamera beim Wischen und Zoomen.
/// - Gibt die Satelliten an `SatelliteLayer` weiter.
public struct GlobeView: View {
    private let satellites: [GlobeSatellite]
    /// Zeitpunkt, für den Satelliten und Sonnenstand gezeichnet werden.
    private let date: Date

    @State private var camera = OrbitCamera.start
    // Letzter Stand der laufenden Gesten. Die Kamera wird nur um die Änderung seitdem bewegt,
    // damit Drehen und Zoomen gleichzeitig funktionieren.
    @State private var lastDrag = CGSize.zero
    @State private var lastMagnification = 1.0
    @State private var renderState = RenderState()

    private static let cameraName = "Camera"
    private static let sunlightName = "Sunlight"
    private static let satelliteLayerName = "Satellites"
    private static let logger = Logger(subsystem: "Orbittracker", category: "Globe")

    public init(satellites: [GlobeSatellite] = [], date: Date = Date()) {
        self.satellites = satellites
        self.date = date
    }

    public var body: some View {
        RealityView { content in
            OrbitComponent.registerComponent()

            let cameraEntity = PerspectiveCamera()
            cameraEntity.name = Self.cameraName
            cameraEntity.look(at: .zero, from: camera.position, relativeTo: nil)
            content.add(cameraEntity)

            /// Lichtquelle erstellen
            let sunlight = DirectionalLight()
            sunlight.name = Self.sunlightName
            sunlight.light.intensity = 11000
            Self.pointAtEarth(sunlight, date: date)
            content.add(sunlight)

            let satelliteLayer = Entity()
            satelliteLayer.name = Self.satelliteLayerName
            content.add(satelliteLayer)

            do {
                content.add(try await EarthEntity.make())
            } catch {
                Self.logger.error("Erde nicht geladen: \(error)")
            }
        } update: { content in
            // Läuft jedes Mal, wenn sich `camera`, `date` oder `satellites` ändern.
            if let cameraEntity = content.entities.first(where: { $0.name == Self.cameraName }) {
                cameraEntity.look(at: .zero, from: camera.position, relativeTo: nil)
            }
            // Positionen und Sonne nur neu berechnen, wenn die Zeit weitergesprungen ist, nicht bei jeder Fingerbewegung.
            let recalculate = renderState.lastDate != date
            renderState.lastDate = date

            if recalculate, let sunlight = content.entities.first(where: { $0.name == Self.sunlightName }) {
                Self.pointAtEarth(sunlight, date: date)
            }
            if let satelliteLayer = content.entities.first(where: { $0.name == Self.satelliteLayerName }) {
                SatelliteLayer.update(
                    satelliteLayer,
                    satellites: satellites,
                    date: date,
                    cameraPosition: camera.position,
                    recalculate: recalculate
                )
            }
        }
        .gesture(dragGesture)
        .simultaneousGesture(zoomGesture)
        .background(.black)
    }

    /// Lichtquelle so ausrichten, dass sie von der Sonne aus auf die Erde scheint.
    private static func pointAtEarth(_ sunlight: Entity, date: Date) {
        let sunDirection = SolarPosition.directionToSun(at: date)
        sunlight.look(at: .zero, from: sunDirection * 10, relativeTo: nil)
    }

    /// erde drehen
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

    /// erde zoomen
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

/// Merkt sich Dinge zwischen zwei `update`-Aufrufen, ohne dass SwiftUI deswegen neu zeichnet.
///
/// - Speichert den Zeitpunkt der letzten Positions- und Sonnenberechnung.
private final class RenderState {
    var lastDate: Date?
}

#Preview {
    GlobeView()
}
