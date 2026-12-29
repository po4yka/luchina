#if DEBUG
import simd
@testable import Luchina
import Testing

@Suite struct ObservationBodyStudyTests {
    private typealias Part = SceneDrawing.Part

    private func centers(_ scene: VisualScene, at t: Float, size: V3) -> [V3] {
        scene.drawing(at: t).parts.filter { $0.size == size }.map(\.center)
    }

    @Test(arguments: [VisualScene.earLandmarks, .irritationSites, .neckReference, .wakefulness,
                      .mouthCorner, .lipContour, .heatSkin, .droopingLids, .chestPaths, .chestToBack])
    func noSignRequiresTurningTheHead(_ scene: VisualScene) throws {
        let initial = scene.drawing(at: 0).parts.filter { $0.shape == .turned(.face) }
        try #require(initial.count == (scene == .heatSkin ? 2 : 1))
        for i in 1 ... 32 {
            let heads = scene.drawing(at: Float(i) / 32).parts.filter { $0.shape == .turned(.face) }
            #expect(heads.map(\.center) == initial.map(\.center))
            #expect(heads.map(\.rotation.vector) == initial.map(\.rotation.vector))
        }
    }

    @Test func onlyOneMouthCornerMovesAndBothEyesStayLevel() throws {
        for i in 0 ... 40 {
            let t = Float(i) / 40
            let face = VisualScene.mouthCorner.drawing(at: t).parts
            let ends = face.filter { $0.tint == .amber && $0.shape == .ball }
            let eyes = face.filter { $0.tint == .ink && $0.size.x == 0.025 }
            try #require(ends.count == 2 && eyes.count == 2)
            #expect(eyes[0].center.y == eyes[1].center.y)
            #expect(ends[0].center.y == -0.077)
            #expect(ends[1].center.y <= ends[0].center.y)
            if i == 40 { #expect(ends[1].center.y < -0.1) }
        }
    }

    @Test func theEyesReopenBrieflyThenClose() throws {
        func opening(_ t: Float) throws -> Float {
            let face = VisualScene.wakefulness.drawing(at: t).parts
            return try #require(face.first { $0.tint == .ink && $0.size.x == 0.025 }).size.y
        }
        let rest = try opening(0)
        let closed = try opening(0.38)
        let reopened = try opening(0.55)
        #expect(closed < reopened && reopened < rest)
        #expect(try opening(1) == closed)
    }

    @Test func theChildsBackAndHeadStayOnTheMat() throws {
        for i in 0 ... 90 {
            let parts = VisualScene.childBreathing.drawing(at: Float(i) / 90).parts
            let torso = try #require(parts.first { $0.size.x == 0.47 && $0.size.y == 0.76 })
            let skull = try #require(parts.first { $0.size == ChildPose.occiput })
            #expect(abs(torso.center.y - torso.size.z / 2 - ChildPose.support) < 0.0001)
            #expect(abs(skull.center.y - skull.size.z / 2 - ChildPose.support) < 0.0001)
            if i.isMultiple(of: 20) { #expect(torso.size.z < 0.32) }
            if i % 20 == 10 { #expect(torso.size.z > 0.37) }
        }
    }

    @Test func infantForearmsOpenWithoutChangingLengthAndTheHandsSettleOnTheMat() throws {
        let head = V3(0.274, 0.32, 0.309)
        let skull = centers(.infantTone, at: 0, size: head)
        try #require(skull.count == 1)
        func arms(_ t: Float) -> [Float] {
            VisualScene.infantTone.drawing(at: t).parts.filter {
                $0.shape == .turned(.forearm) || $0.shape == .turned(.sleeve)
            }.map(\.size.y)
        }
        let length = arms(0)
        try #require(length.count == 4)
        var previous: Float = 1
        for i in 0 ... 80 {
            let t = Float(i) / 80
            #expect(centers(.infantTone, at: t, size: head) == skull)
            #expect(zip(arms(t), length).allSatisfy { abs($0 - $1) < 0.0001 })
            let fists = centers(.infantTone, at: t, size: [0.063, 0.083, 0.066])
            try #require(fists.count == 2)
            let gap = fists[0].y - 0.033 - 0.052
            #expect(abs(fists[0].y - fists[1].y) < 0.0001)
            #expect(gap <= previous + 0.0001 && gap > -0.001)
            previous = gap
        }
        #expect(abs(previous) < 0.001)
    }

    @Test(arguments: [VisualScene.armDrift, .oneBodySide, .seatedShiver])
    func theSeatAndFeetStayFixedWhileTheArmsAndShouldersMove(_ scene: VisualScene) throws {
        let sole = V3(0.181, 0.398, 0.058)
        let pelvis = V3(0.515, 0.302, 0.368)
        let feet = centers(scene, at: 0, size: sole)
        let hips = centers(scene, at: 0, size: pelvis)
        try #require(feet.count == 2 && hips.count == 1)
        for i in 0 ... 40 {
            let t = Float(i) / 40
            #expect(centers(scene, at: t, size: sole) == feet)
            #expect(centers(scene, at: t, size: pelvis) == hips)
            let parts = scene.drawing(at: t).parts
            let arms = parts.filter { $0.shape == .turned(.sleeve) && $0.size.x == AdultFigure.sleeve }
            let forearms = parts.filter { $0.shape == .turned(.forearm) && $0.size.x == AdultFigure.forearmWidth }
            try #require(arms.count == 2 && forearms.count == 2)
            #expect(arms.allSatisfy { abs($0.size.y - AdultFigure.upperArm - 0.123) < 0.0001 })
            #expect(forearms.allSatisfy { abs($0.size.y - AdultFigure.forearm - 0.041) < 0.0001 })
        }
    }

    @Test func oneWristDropsAfterBothReachTheSameHeight() throws {
        let wrist = V3(repeating: 0.085)
        let raised = centers(.armDrift, at: 0.5, size: wrist)
        let end = centers(.armDrift, at: 1, size: wrist)
        try #require(raised.count == 2 && end.count == 2)
        let hands = VisualScene.armDrift.drawing(at: 0).parts.filter { $0.shape == .turned(.palm) }
        try #require(hands.count == 2)
        #expect(hands.allSatisfy { abs($0.center.x) - $0.size.x / 2 > 0.416 })
        #expect(raised[0].y == raised[1].y)
        #expect(raised[0] == end[0])
        #expect(end[1].y + 0.36 < end[0].y)
    }
}
#endif
