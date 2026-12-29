#if DEBUG
import simd
@testable import Luchina
import Testing

@Suite struct RecoveryStudyTests {
    private let up = V3(0, 1, 0)
    private let front = V3(0, 0, 1)
    private let tolerance: Float = 0.0001

    @Test func eachExcerptStartsInThePreviousPose() {
        for (previous, next) in [(VisualScene.recoveryArm, VisualScene.recoveryCheek), (.recoveryCheek, .recoveryRoll)] {
            let end = previous.drawing(at: 1)
            let start = next.drawing(at: 0)
            #expect(end.contacts == start.contacts)
            #expect(end.parts.elementsEqual(start.parts) { a, b in
                a.center == b.center && a.size == b.size && a.rotation.vector == b.rotation.vector
                    && a.shape == b.shape && a.tint == b.tint
            })
        }
    }

    @Test(arguments: [VisualScene.recoveryArm, .recoveryCheek, .recoveryRoll])
    func allLinksKeepTheirLengthsAndTheHelperStaysOnBothKnees(_ scene: VisualScene) throws {
        for frame in 0 ... 100 {
            let parts = scene.drawing(at: Float(frame) / 100).parts
            for (width, length): (Float, Float) in [(AdultFigure.sleeve, AdultFigure.upperArm + 0.123), (AdultFigure.forearmWidth, AdultFigure.forearm + 0.041), (0.269, 0.721), (0.207, 0.634)] {
                let links = parts.filter { $0.size.x == width && $0.size.z == width }
                try #require(links.count == 4)
                #expect(links.allSatisfy { abs($0.size.y - length) < tolerance })
            }
            let knees = parts.filter { $0.size == V3(repeating: 0.208) && $0.center.z == -0.9 }
            #expect(knees.count == 2 && knees.allSatisfy { $0.center.y == 0.126 })
        }
    }

    @Test func theShoulderFollowsOnlyAHandBeyondTheStraightArm() {
        let drawing = SceneDrawing()
        let shoulder = V3(0.2, 1.5, 0)
        let near = shoulder + V3(0, 0, AdultFigure.reach - 0.01)
        #expect(drawing.reachingShoulder(shoulder, near) == shoulder)
        let far = shoulder + V3(0, 0, AdultFigure.reach + 0.04)
        #expect(abs(simd_distance(drawing.reachingShoulder(shoulder, far), far) - AdultFigure.reach) < tolerance)
        let distant = shoulder + V3(0, 0, 2)
        #expect(abs(simd_distance(drawing.reachingShoulder(shoulder, distant), shoulder) - AdultFigure.girdle) < tolerance)
    }

    @Test func theNearPalmFacesUpBeforeTheFarHandAndFootMove() throws {
        let ready = VisualScene.recoveryArm.drawing(at: 1).parts
        let upper = try #require(ready.first { $0.size.x == AdultFigure.sleeve })
        let lower = try #require(ready.first { $0.size.x == AdultFigure.forearmWidth })
        let palm = try #require(ready.first { $0.size == [0.133, 0.131, 0.068] })
        #expect(abs(simd_dot(upper.rotation.act(up), lower.rotation.act(up))) < 0.02)
        #expect(simd_dot(palm.rotation.act(front), up) > 0.99)
        let lifted = VisualScene.recoveryCheek.drawing(at: 1).parts
        let soles = lifted.filter { $0.tint == .rubber && $0.size.y == 0.398 }
        try #require(soles.count == 2)
        #expect(abs(soles[1].center.y - soles[1].size.z / 2) < tolerance)
        #expect(abs(simd_dot(soles[1].rotation.act(front), up)) > 0.999)
    }

    @Test func theHelpersFaceClearsTheTorsoThroughoutTheRoll() throws {
        for i in 0 ... 100 {
            let parts = VisualScene.recoveryRoll.drawing(at: Float(i) / 100).parts
            let torso = try #require(parts.first { $0.tint == .teal && $0.size == [AdultFigure.jacket, 0.773, 0.419] })
            let nose = try #require(parts.last { $0.tint == .skin && $0.size == [0.048, 0.034, 0.046] })
            let normal = torso.rotation.inverse.act(up)
            let top = torso.center.y + simd_length(normal * torso.size / 2)
            #expect(nose.center.y - nose.size.max() / 2 > top)
        }
    }

    @Test func theHandStaysAtTheCheekThroughTheTurnAndHeadAdjustment() throws {
        for frame in 0 ... 100 {
            let parts = VisualScene.recoveryRoll.drawing(at: Float(frame) / 100).parts
            let head = try #require(parts.first { $0.size == [0.289, 0.362, 0.345] })
            let hands = parts.filter { $0.size == [0.133, 0.131, 0.068] }
            try #require(hands.count == 4)
            let cheek = head.center + head.rotation.act([0.112, -0.037, 0.106])
            let back = hands[1].center - hands[1].rotation.act(front) * 0.034
            #expect(simd_distance(back, cheek) < tolerance)
            if frame == 0 {
                #expect(abs(simd_distance(hands[1].center, hands[2].center) - 0.068) < tolerance)
                #expect(simd_dot(head.rotation.act(front), up) > 0.999)
            }
            if frame == 100 {
                #expect(head.rotation.act(front).z < -0.95)
                let thigh = try #require(parts.last { $0.size.x == 0.269 && $0.center.z > -0.65 })
                let shin = try #require(parts.last { $0.size.x == 0.207 && $0.center.z > -0.65 })
                #expect(abs(simd_dot(thigh.rotation.act(up), shin.rotation.act(up))) < 0.03)
            }
        }
    }
}
#endif
