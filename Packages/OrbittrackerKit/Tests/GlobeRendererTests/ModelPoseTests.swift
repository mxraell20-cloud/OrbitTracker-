@testable import GlobeRenderer
import simd
import Testing

/// Prüft, wie sich das 3D-Modell in der Detailansicht drehen und vergrößern lässt.
struct ModelPoseTests {
    /// Nach rechts wischen: Die Vorderseite des Modells wandert nach rechts (+X).
    @Test func dragRightTurnsFrontToTheRight() {
        let front = ModelPose().rotated(dragX: 60, dragY: 0).orientation.act(SIMD3(0, 0, 1))
        #expect(front.x > 0.1)
    }

    /// Nach unten wischen: Die Vorderseite kippt nach unten (−Y).
    @Test func dragDownTiltsFrontDown() {
        let front = ModelPose().rotated(dragX: 0, dragY: 60).orientation.act(SIMD3(0, 0, 1))
        #expect(front.y < -0.1)
    }

    /// Sehr weit wischen stellt das Modell nicht auf den Kopf.
    @Test func tiltIsLimited() {
        #expect(ModelPose().rotated(dragX: 0, dragY: 10000).tilt == ModelPose.tiltLimit)
        #expect(ModelPose().rotated(dragX: 0, dragY: -10000).tilt == -ModelPose.tiltLimit)
    }

    /// Der Zoom bleibt in seinen Grenzen.
    @Test func zoomIsLimited() {
        #expect(ModelPose().zoomed(by: 1000).zoom == ModelPose.zoomRange.upperBound)
        #expect(ModelPose().zoomed(by: 0.001).zoom == ModelPose.zoomRange.lowerBound)
        #expect(ModelPose().zoomed(by: 0).zoom == 1)
    }
}
