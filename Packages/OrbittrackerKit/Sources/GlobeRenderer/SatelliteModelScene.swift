import SceneKit

/// Baut die kleine 3D-Szene für die Detailansicht: Modell, Kamera und Licht.
///
/// - Lädt die USDZ-Datei und hängt das Modell an einen Drehpunkt in der Mitte der Szene.
/// - Legt jedes Modell quer und bringt es auf dieselbe Größe.
/// - Stellt Kamera und Lichter auf.
/// - Dreht und vergrößert das Modell nach einer `ModelPose`.
enum SatelliteModelScene {
    /// Name des Objekts, an dem das Modell hängt und das gedreht wird.
    static let pivotName = "ModelPivot"
    /// Länge der Raumdiagonale des Modells in der Szene, egal wie groß die Datei es speichert.
    /// Mit der Diagonale passt das Modell aus jeder Blickrichtung ganz ins Bild.
    static let displaySize: Float = 1

    /// Lädt ein Modell und baut die fertige Szene. `@concurrent` heißt: läuft im Hintergrund.
    @concurrent
    static func load(from url: URL) async throws -> SCNScene {
        let modelScene = try SCNScene(url: url)

        // Alle Teile des Modells in ein Objekt umhängen und quer legen, dann in ein Halte-Objekt stecken.
        let body = SCNNode()
        for child in modelScene.rootNode.childNodes {
            body.addChildNode(child)
        }
        body.simdOrientation = layingFlat(size: SIMD3<Float>(body.boundingBox.max) - SIMD3<Float>(body.boundingBox.min))
        let holder = SCNNode()
        holder.addChildNode(body)

        // Der kleinste Kasten, in den das ganze Modell passt: zwei gegenüberliegende Ecken.
        let (low, high) = holder.boundingBox
        let lowCorner = SIMD3<Float>(low)
        let highCorner = SIMD3<Float>(high)
        let diagonal = simd_length(highCorner - lowCorner)
        let scale = diagonal > 0 ? displaySize / diagonal : 1
        holder.simdScale = SIMD3(repeating: scale)
        // So verschieben, dass die Mitte des Kastens im Drehpunkt liegt.
        holder.simdPosition = -(lowCorner + highCorner) / 2 * scale

        let pivot = SCNNode()
        pivot.name = pivotName
        pivot.addChildNode(holder)

        let scene = SCNScene()
        scene.background.contents = CGColor(gray: 0, alpha: 1)
        scene.rootNode.addChildNode(pivot)
        addCamera(to: scene)
        addLights(to: scene)
        return scene
    }

    /// Drehung, die die längste Seite des Modells waagerecht legt. Die Fläche für das Modell ist breiter als hoch.
    ///
    /// Die NASA-Dateien speichern Z als „oben“, in SceneKit zeigt Y nach oben. Deshalb kippen wir sie zuerst
    /// um 90° nach hinten. Liegt die längste Seite danach nicht auf der X-Achse, drehen wir sie dorthin.
    static func layingFlat(size: SIMD3<Float>) -> simd_quatf {
        let quarterTurn = Float.pi / 2
        let upright = simd_quatf(angle: -quarterTurn, axis: SIMD3(1, 0, 0))
        if size.x >= size.y, size.x >= size.z {
            return upright
        }
        // Y der Datei zeigt nach dem Kippen nach hinten: um die Hochachse drehen.
        if size.y >= size.z {
            return simd_quatf(angle: quarterTurn, axis: SIMD3(0, 1, 0)) * upright
        }
        // Z der Datei zeigt nach dem Kippen nach oben: zur Seite kippen.
        return simd_quatf(angle: quarterTurn, axis: SIMD3(0, 0, 1)) * upright
    }

    /// Dreht und vergrößert das Modell.
    static func apply(_ pose: ModelPose, to scene: SCNScene) {
        guard let pivot = scene.rootNode.childNode(withName: pivotName, recursively: false) else { return }
        pivot.simdOrientation = pose.orientation
        pivot.simdScale = SIMD3(repeating: Float(pose.zoom))
    }

    /// Kamera schräg oben vor dem Modell, 1 Einheit entfernt. Bei 60° Öffnungswinkel passt eine Kugel mit
    /// Durchmesser `displaySize` von oben bis unten genau ins Bild.
    private static func addCamera(to scene: SCNScene) {
        let node = SCNNode()
        node.camera = SCNCamera()
        node.camera?.fieldOfView = 60
        // Was näher ist als `zNear`, wird abgeschnitten. Klein, damit man weit hineinzoomen kann.
        node.camera?.zNear = 0.01
        node.simdPosition = simd_normalize(SIMD3(0.45, 0.35, 0.82))
        node.simdLook(at: .zero)
        scene.rootNode.addChildNode(node)
    }

    /// Hauptlicht von schräg oben vorn wie Sonnenlicht, ein schwächeres von hinten und etwas Umgebungslicht,
    /// damit die Schattenseite nicht ganz schwarz ist.
    private static func addLights(to scene: SCNScene) {
        for (position, intensity) in [(SIMD3<Float>(1, 2, 2), 1000.0), (SIMD3<Float>(-2, -1, -1), 400.0)] {
            let node = SCNNode()
            node.light = SCNLight()
            node.light?.type = .directional
            node.light?.intensity = intensity
            node.simdPosition = position
            node.simdLook(at: .zero)
            scene.rootNode.addChildNode(node)
        }
        // Metallische Teile spiegeln ihre Umgebung. Ohne Umgebung wären sie schwarz.
        scene.lightingEnvironment.contents = CGColor(gray: 0.7, alpha: 1)
    }
}
