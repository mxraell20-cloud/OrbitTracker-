import os

// SceneKit ist Apples ältere Bibliothek für 3D-Szenen. Warum wir sie hier brauchen, steht unten.
import SceneKit
import SwiftUI

/// Zeigt das 3D-Modell eines Satelliten, das man mit dem Finger drehen und zoomen kann.
///
/// - Lädt die USDZ-Datei aus dem App-Paket.
/// - Rückt das Modell in die Mitte und bringt es auf eine einheitliche Größe. Die NASA-Modelle sind
///   unterschiedlich groß und haben ihren Mittelpunkt nicht immer in der Mitte.
/// - Beleuchtet es mit einem Licht von schräg vorn.
/// - Zeigt eine Ladeanzeige, solange das Modell lädt.
/// - Zeigt einen Hinweis, wenn das Modell fehlt oder sich nicht laden lässt.
///
/// **Warum SceneKit und nicht RealityKit wie beim Globus?** Zwei `RealityView` gleichzeitig behindern sich:
/// Solange hinter der Karte der Globus läuft, blieb das Modell schwarz oder fror ein (getestet im Simulator).
/// SceneKit zeichnet unabhängig davon.
///
/// Wer diese Ansicht benutzt, sollte ihr `.id(model.fileName)` geben. Dann fängt sie bei einem anderen
/// Modell ganz von vorn an, statt das alte weiter zu zeigen.
public struct SatelliteModelView: View {
    /// Wie weit das Laden ist. Ist es fertig, steckt die Szene direkt mit im Fall.
    private enum LoadState {
        case loading
        case ready(SCNScene)
        case failed
    }

    private let model: SatelliteModel
    @State private var loadState = LoadState.loading
    /// Wie weit das Modell gerade gedreht und vergrößert ist.
    @State private var pose = ModelPose()
    // Letzter Stand der laufenden Gesten, wie in `GlobeView`.
    @State private var lastDrag = CGSize.zero
    @State private var lastMagnification = 1.0

    private static let logger = Logger(subsystem: "Orbittracker", category: "SatelliteModel")

    public init(model: SatelliteModel) {
        self.model = model
    }

    public var body: some View {
        ZStack {
            Color.black
            switch loadState {
            case .loading:
                ProgressView("Modell lädt …")
            case let .ready(scene):
                SceneView(scene: scene)
            case .failed:
                Label("3D-Modell nicht verfügbar", systemImage: "exclamationmark.triangle")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
        }
        // Die ganze Fläche soll auf Finger reagieren, nicht nur das Modell selbst.
        .contentShape(Rectangle())
        // `highPriorityGesture`: Das Wischen dreht das Modell und verschiebt nicht die Karte darunter.
        .highPriorityGesture(dragGesture)
        .simultaneousGesture(zoomGesture)
        .task { await load() }
        // Bei jeder Fingerbewegung das Modell in der Szene nachführen.
        .onChange(of: pose) {
            if case let .ready(scene) = loadState {
                SatelliteModelScene.apply(pose, to: scene)
            }
        }
        .accessibilityElement()
        .accessibilityLabel("3D-Modell des Satelliten")
    }

    /// Lädt das Modell im Hintergrund, damit die App solange bedienbar bleibt.
    private func load() async {
        guard let url = model.url else {
            // Passiert, wenn Xcode nach neuen Dateien eine alte Kopie des Ressourcen-Pakets in der App lässt.
            // Abhilfe: in Xcode Product › Clean Build Folder.
            Self.logger.error("Modell fehlt im App-Paket: \(model.fileName)")
            loadState = .failed
            return
        }
        do {
            loadState = try await .ready(SatelliteModelScene.load(from: url))
        } catch {
            Self.logger.error("Modell nicht geladen: \(error)")
            loadState = .failed
        }
    }

    /// Ein Finger dreht das Modell.
    private var dragGesture: some Gesture {
        DragGesture(minimumDistance: 2)
            .onChanged { value in
                pose = pose.rotated(
                    dragX: value.translation.width - lastDrag.width,
                    dragY: value.translation.height - lastDrag.height
                )
                lastDrag = value.translation
            }
            .onEnded { _ in lastDrag = .zero }
    }

    /// Zwei Finger vergrößern oder verkleinern das Modell.
    private var zoomGesture: some Gesture {
        MagnifyGesture()
            .onChanged { value in
                pose = pose.zoomed(by: value.magnification / lastMagnification)
                lastMagnification = value.magnification
            }
            .onEnded { _ in lastMagnification = 1 }
    }
}
