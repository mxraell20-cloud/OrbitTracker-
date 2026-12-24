import OrbitCore

// `os` bringt den Logger mit, der Meldungen in die Xcode-Konsole schreibt.
import os
import RealityKit
import SwiftUI

/// Der Bildschirmbereich mit dem 3D-Globus und den Satelliten.
///
/// - Baut die 3D-Szene: Kamera, Sonnenlicht, Erde, Wolken, Atmosphäre, Gitter, Grenzen, Satelliten.
/// - Startet mit der Kamera über dem Land des Nutzers (`GlobeCamera.home`).
/// - Richtet das Sonnenlicht nach der Uhrzeit aus (Tag-Nacht-Grenze).
/// - Bewegt die Kamera beim Wischen und Zoomen und dreht den Atmosphären-Rand mit.
/// - Blendet Gitter, Ländergrenzen und den eigenen Standort ein und aus.
/// - Gibt die Satelliten an `SatelliteDrawer` weiter.
/// - Wählt beim Antippen den nächsten sichtbaren Satelliten aus (`SatelliteTapFinder`). Tippen ins Leere
///   hebt die Auswahl auf.
/// - Dreht die Erde auf Wunsch zu einem Satelliten, bis er in der Bildmitte steht (`focus`).
///
/// Ein SwiftUI-`View` beschreibt, was auf dem Bildschirm zu sehen ist. Ändern sich seine Daten,
/// baut SwiftUI die Anzeige automatisch neu.
public struct GlobeView: View {
    /// Die Satelliten, die gezeichnet werden sollen. Kommen von außen (`MainScreen`).
    private let satellites: [SatelliteOnGlobe]
    /// Zeitpunkt, für den Satelliten und Sonnenstand gezeichnet werden.
    private let date: Date
    /// Gitter aus Längen- und Breitengraden zeigen.
    private let showsGrid: Bool
    /// Ländergrenzen zeigen.
    private let showsBorders: Bool
    /// Eigener Standort für den blauen Punkt, oder `nil`, wenn er nicht gezeigt werden soll.
    private let userLocation: GeoCoordinate?
    /// Katalognummer des ausgewählten Satelliten. `@Binding` heißt: Der Wert gehört `MainScreen`,
    /// dieser View darf ihn lesen und ändern.
    @Binding private var selection: UInt?
    /// Katalognummer des Satelliten, zu dem sich die Kamera drehen soll. Ist sie dort angekommen oder
    /// greift der Nutzer ein, setzt dieser View den Wert wieder auf `nil`.
    @Binding private var focus: UInt?
    /// Ob der Nutzer in den iOS-Einstellungen „Bewegung reduzieren“ gewählt hat. Dann springt die Kamera.
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// `@State` sind Werte, die sich der View selbst merkt. Ändern sie sich, zeichnet SwiftUI neu.
    /// Startet über dem Land des Nutzers (`GlobeCamera.home`).
    @State private var camera = GlobeCamera.home
    // Letzter Stand der laufenden Gesten. Die Kamera wird nur um die Änderung seitdem bewegt,
    // damit Drehen und Zoomen gleichzeitig funktionieren.
    @State private var lastDrag = CGSize.zero
    @State private var lastMagnification = 1.0
    @State private var renderMemory = RenderMemory()
    /// Größe des Views in Punkten. Braucht die Rechnung, welcher Satellit angetippt wurde.
    @State private var viewSize = CGSize.zero

    // Namen, über die wir die 3D-Objekte in der Szene wiederfinden.
    private static let cameraName = "Camera"
    private static let sunlightName = "Sunlight"
    private static let satelliteLayerName = "Satellites"
    /// Dauer der Kamerafahrt zu einem Satelliten in Sekunden.
    private static let focusDuration = 1.0
    private static let logger = Logger(subsystem: "Orbittracker", category: "Globe")

    /// Alle Angaben haben einen Standardwert (`= …`). Man kann sie beim Aufruf also weglassen.
    public init(
        satellites: [SatelliteOnGlobe] = [],
        date: Date = Date(),
        showsGrid: Bool = false,
        showsBorders: Bool = false,
        userLocation: GeoCoordinate? = nil,
        selection: Binding<UInt?> = .constant(nil),
        focus: Binding<UInt?> = .constant(nil)
    ) {
        self.satellites = satellites
        self.date = date
        self.showsGrid = showsGrid
        self.showsBorders = showsBorders
        self.userLocation = userLocation
        // `_selection` ist das Binding selbst, `selection` wäre nur sein Wert.
        _selection = selection
        _focus = focus
    }

    /// `body` beschreibt den Inhalt des Views.
    public var body: some View {
        // `RealityView` zeigt eine 3D-Szene. Der erste Block (`make`) läuft einmal beim Erscheinen,
        // der zweite (`update`) jedes Mal, wenn sich etwas ändert.
        RealityView { content in
            // Unseren eigenen Zeitstempel bei RealityKit anmelden, bevor wir ihn benutzen.
            OrbitRingTimestamp.registerComponent()
            SelectedOrbitMark.registerComponent()
            CameraFittedTube.registerComponent()

            // Kamera anlegen und auf die Erdmitte (`.zero`) richten.
            let cameraEntity = PerspectiveCamera()
            cameraEntity.name = Self.cameraName
            // Öffnungswinkel fest einstellen: Die Antipp-Rechnung in `SatelliteTapFinder` geht von genau diesem aus.
            cameraEntity.camera.fieldOfViewInDegrees = SatelliteTapFinder.fieldOfViewDegrees
            cameraEntity.camera.fieldOfViewOrientation = .vertical
            cameraEntity.look(at: .zero, from: camera.position, relativeTo: nil)
            content.add(cameraEntity)

            // Sonnenlicht anlegen: gerichtetes Licht, alle Strahlen laufen parallel wie bei der echten Sonne.
            let sunlight = DirectionalLight()
            sunlight.name = Self.sunlightName
            sunlight.light.intensity = 11000
            Self.pointAtEarth(sunlight, date: date)
            content.add(sunlight)

            // Leeres Sammel-Objekt, an das `SatelliteDrawer` alle Punkte und Ringe hängt.
            let satelliteLayer = Entity()
            satelliteLayer.name = Self.satelliteLayerName
            content.add(satelliteLayer)

            // Die Erde laden. Klappt das nicht, schreiben wir den Fehler in die Konsole statt abzustürzen.
            do {
                try await content.add(EarthModelBuilder.make())
            } catch {
                Self.logger.error("Erde nicht geladen: \(error)")
            }

            // Leuchtrand der Atmosphäre. Richtet sich sofort zur Kamera aus.
            do {
                let atmosphere = try AtmosphereGlowBuilder.make()
                AtmosphereGlowBuilder.follow(atmosphere, cameraPosition: camera.position)
                content.add(atmosphere)
            } catch {
                Self.logger.error("Atmosphäre nicht gebaut: \(error)")
            }

            // Wolken über der Erde. Das große Bild lädt im Hintergrund nach, damit die Erde nicht darauf
            // warten muss. Dafür hängen wir jetzt ein leeres Objekt in die Szene und die Wolken später daran.
            let cloudHolder = Entity()
            content.add(cloudHolder)
            // `Task { … }` startet eine eigene Aufgabe. Der Code danach läuft sofort weiter.
            Task {
                do {
                    try await cloudHolder.addChild(CloudLayerBuilder.make())
                } catch {
                    Self.logger.error("Wolken nicht geladen: \(error)")
                }
            }

            // Gitter und Ländergrenzen. Sichtbar nur, wenn sie eingeschaltet sind.
            do {
                let grid = try MapLinesBuilder.makeGrid()
                grid.isEnabled = showsGrid
                content.add(grid)
                let borders = try MapLinesBuilder.makeBorders()
                borders.isEnabled = showsBorders
                content.add(borders)
            } catch {
                Self.logger.error("Gitter oder Grenzen nicht gebaut: \(error)")
            }

            // Blauer Punkt für den eigenen Standort. Zuerst unsichtbar.
            content.add(UserLocationMarker.make())
        } update: { content in
            // Läuft jedes Mal, wenn sich `camera`, `date` oder `satellites` ändern.
            if let cameraEntity = entity(named: Self.cameraName, in: content) {
                cameraEntity.look(at: .zero, from: camera.position, relativeTo: nil)
            }
            if let atmosphere = entity(named: AtmosphereGlowBuilder.name, in: content) {
                AtmosphereGlowBuilder.follow(atmosphere, cameraPosition: camera.position)
            }
            // Gitter und Grenzen ein- oder ausblenden und beim Zoomen dünner machen.
            for (name, isShown) in [(MapLinesBuilder.gridName, showsGrid), (MapLinesBuilder.bordersName, showsBorders)] {
                if let lines = entity(named: name, in: content) {
                    lines.isEnabled = isShown
                    if isShown {
                        CameraFittedTube.fit(lines, cameraPosition: camera.position)
                    }
                }
            }
            if let marker = entity(named: UserLocationMarker.name, in: content) {
                UserLocationMarker.update(marker, coordinate: userLocation, cameraPosition: camera.position)
            }
            // Positionen und Sonne nur neu berechnen, wenn die Zeit weitergesprungen ist, nicht bei jeder Fingerbewegung.
            let recalculate = renderMemory.lastDate != date
            renderMemory.lastDate = date

            if recalculate, let sunlight = entity(named: Self.sunlightName, in: content) {
                Self.pointAtEarth(sunlight, date: date)
            }
            if let satelliteLayer = entity(named: Self.satelliteLayerName, in: content) {
                SatelliteDrawer.update(
                    satelliteLayer,
                    satellites: satellites,
                    date: date,
                    cameraPosition: camera.position,
                    recalculate: recalculate,
                    selectedID: selection
                )
            }
        }
        // Gesten: Wischen dreht, gleichzeitig dazu kann man mit zwei Fingern zoomen.
        .gesture(dragGesture)
        .simultaneousGesture(zoomGesture)
        // Antippen: `location` ist die Stelle des Fingers in Punkten von oben links.
        .onTapGesture { location in
            selection = tappedSatellite(at: location)
        }
        // Die Größe des Views merken, auch wenn sich das Gerät dreht.
        .onGeometryChange(for: CGSize.self) { geometry in
            geometry.size
        } action: { size in
            viewSize = size
        }
        // Startet neu, wenn sich `focus` ändert. Eine noch laufende Kamerafahrt wird dabei abgebrochen.
        .task(id: focus) {
            await moveCameraToFocus()
        }
        .background(.black)
    }

    /// Dreht die Kamera weich zum Satelliten in `focus`, bis er in der Bildmitte steht.
    private func moveCameraToFocus() async {
        guard let focus else { return }
        // Kann der Satellit nicht berechnet werden, bleibt die Kamera stehen.
        if let item = satellites.first(where: { $0.id == focus }),
           let position = try? item.satellite.scenePosition(at: date)
        {
            let start = camera
            let target = camera.centered(on: position)
            if !reduceMotion {
                let startTime = Date()
                while !Task.isCancelled {
                    // Wie viel der Fahrt schon vorbei ist, 0 bis 1.
                    let elapsed = min(Date().timeIntervalSince(startTime) / Self.focusDuration, 1)
                    // Sanft anfahren und abbremsen.
                    let eased = elapsed * elapsed * (3 - 2 * elapsed)
                    camera = start.moved(towards: target, progress: eased)
                    if elapsed == 1 {
                        break
                    }
                    // Etwa 60 Bilder pro Sekunde.
                    try? await Task.sleep(for: .milliseconds(16))
                }
            }
            // Abgebrochen: Der Nutzer dreht selbst oder hat einen anderen Satelliten gewählt.
            guard !Task.isCancelled else { return }
            camera = target
        }
        self.focus = nil
    }

    /// Welcher Satellit an der Stelle `location` angetippt wurde, oder `nil`.
    private func tappedSatellite(at location: CGPoint) -> UInt? {
        // Positionen aller Satelliten zur angezeigten Uhrzeit. `try?` überspringt Satelliten, die nicht
        // berechnet werden können. Doppelte Nummern kann es nicht geben, `MainScreen` sortiert sie aus.
        var positions: [UInt: SIMD3<Float>] = [:]
        for item in satellites {
            positions[item.id] = try? item.satellite.scenePosition(at: date)
        }
        return SatelliteTapFinder.nearestSatellite(
            to: location,
            positions: positions,
            preferredIDs: Set(satellites.filter(\.isHighlighted).map(\.id)),
            cameraPosition: camera.position,
            viewSize: viewSize
        )
    }

    /// Sucht ein 3D-Objekt in der Szene über seinen Namen. Gibt `nil` zurück, wenn es (noch) nicht da ist,
    /// z. B. weil die Wolken noch laden.
    private func entity(named name: String, in content: RealityViewCameraContent) -> Entity? {
        content.entities.first { $0.name == name }
    }

    /// Lichtquelle so ausrichten, dass sie von der Sonne aus auf die Erde scheint.
    private static func pointAtEarth(_ sunlight: Entity, date: Date) {
        let sunDirection = SunPositionCalculator.directionToSun(at: date)
        // Das Licht 10 Erdradien in Sonnenrichtung stellen und auf die Erdmitte schauen lassen.
        sunlight.look(at: .zero, from: sunDirection * 10, relativeTo: nil)
    }

    /// Erde drehen: Ein Finger wischt über den Bildschirm.
    private var dragGesture: some Gesture {
        DragGesture()
            // Wird bei jeder Fingerbewegung aufgerufen. `translation` ist die Strecke seit Beginn der Geste.
            .onChanged { value in
                // Der Finger hat Vorrang vor einer laufenden Kamerafahrt.
                focus = nil
                camera = camera.rotated(
                    dragX: value.translation.width - lastDrag.width,
                    dragY: value.translation.height - lastDrag.height
                )
                lastDrag = value.translation
            }
            // Finger losgelassen: für die nächste Geste wieder bei null anfangen.
            .onEnded { _ in lastDrag = .zero }
    }

    /// Erde zoomen: Zwei Finger spreizen oder zusammenziehen.
    private var zoomGesture: some Gesture {
        MagnifyGesture()
            .onChanged { value in
                focus = nil
                camera = camera.zoomed(
                    by: value.magnification / lastMagnification
                )
                lastMagnification = value.magnification
            }
            .onEnded { _ in lastMagnification = 1 }
    }
}

/// Ein kleiner Merkzettel für `GlobeView`, der zwischen zwei `update`-Aufrufen erhalten bleibt.
///
/// - Speichert den Zeitpunkt der letzten Positions- und Sonnenberechnung.
///
/// Es ist eine `class` statt eines `struct`: Ändert man darin etwas, merkt SwiftUI das nicht
/// und zeichnet deswegen nicht neu. Genau das wollen wir hier.
private final class RenderMemory {
    var lastDate: Date?
}

// Vorschau in Xcode: zeigt den Globus ohne Satelliten im Canvas neben dem Code.
#Preview {
    GlobeView()
}
