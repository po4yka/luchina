#if DEBUG
import simd
@testable import Luchina
import Testing

@Suite struct AdultAidStudyTests {
    private func centers(_ scene: VisualScene, _ t: Float, _ tint: SceneTint, _ size: V3) -> [V3] {
        scene.drawing(at: t).parts.filter {
            $0.visible && $0.tint == tint && simd_distance($0.size, size) < 0.0001
        }.map(\.center)
    }

    @Test func helperLooksBeforeSpeakingAndTheTrainerNeverResponds() throws {
        let label = V3(0.3, 0.255, 0.068)
        #expect(centers(.adultResponse, 0.5, .porcelain, label).isEmpty)
        #expect(centers(.adultResponse, 1, .porcelain, label).count == 1)
        let size = V3(0.289, 0.362, 0.345)
        let start = centers(.adultResponse, 0, .skin, size)
        let end = centers(.adultResponse, 1, .skin, size)
        try #require(start.count == 2 && end.count == 2)
        #expect(start[0] == end[0] && start[1].y > end[1].y)
    }

    @Test func theLowerHandArrivesFirstAndBothFollowTheInsert() throws {
        func gaps(_ scene: VisualScene, _ t: Float) throws -> V3 {
            let target = try #require(centers(scene, t, .amber, [0.166, 0.008, 0.166]).first)
            let hands = centers(scene, t, .skin, [0.145, 0.078, 0.114])
            try #require(hands.count == 2)
            return [hands[0].y - 0.043 - target.y, hands[1].y - hands[0].y - 0.078, target.y]
        }
        let mid = try gaps(.adultHeel, 0.5)
        #expect(abs(mid.x) < 0.0001 && mid.y > 0.1)
        let end = try gaps(.adultHeel, 1)
        #expect(abs(end.x) < 0.0001 && abs(end.y) < 0.0001)
        let rest = try gaps(.adultRecoil, 0)
        let down = try gaps(.adultRecoil, 0.5)
        let back = try gaps(.adultRecoil, 1)
        #expect(rest == end && rest.z > down.z && back == end)
        for i in 0 ... 100 {
            let t = Float(i) / 100
            let measured = try gaps(.adultRecoil, t)
            #expect(abs(measured.x) < 0.0001 && abs(measured.y) < 0.0001)
            let pointers = centers(.adultRecoil, t, .water, V3(repeating: 0.045))
            // The trainer uses the player's smoothstep before it starts the load phase.
            let pose = t * t * (3 - 2 * t)
            #expect(pointers.count == (pose >= 0.14 ? 2 : 0))
            #expect(pointers.allSatisfy { abs($0.y - measured.z - 0.004) < 0.0001 })
            let insert = try #require(VisualScene.adultRecoil.drawing(at: t).parts.first { $0.tint == .sage })
            #expect(abs(insert.center.y - insert.size.y / 2 - 0.206) < 0.0001)
        }
    }

    @Test func fingersInterlockOnlyAfterBothHandsMeetAndStayLinkedForTheReturn() throws {
        var linked = false
        for i in 0 ... 100 {
            let t = Float(i) / 100
            let hands = centers(.adultHeel, t, .skin, [0.145, 0.078, 0.114])
            let nails = centers(.adultHeel, t, .nail, [0.015, 0.006, 0.02])
            try #require(hands.count == 2 && nails.count == 8)
            let curled = nails.suffix(4).contains { $0.y < hands[1].y + 0.0349 }
            if curled {
                #expect(abs(hands[1].y - hands[0].y - 0.078) < 0.0001)
                linked = true
            }
        }
        #expect(linked)
        let pose = VisualScene.adultHeel.drawing(at: 1).parts
        let start = VisualScene.adultRecoil.drawing(at: 0).parts
        #expect(pose.elementsEqual(start.prefix(pose.count)) { a, b in
            a.shape == b.shape && a.center == b.center && a.size == b.size && a.rotation.vector == b.rotation.vector
        })
    }

    @Test(arguments: [VisualScene.bleedContact, .clothContact])
    func noGapAtContactAndTheInjuredArmDoesNotMove(_ scene: VisualScene) throws {
        let wrist = V3(0.124, 0.123, 0.128)
        let still = centers(scene, 0, .skin, wrist)
        let target = try #require(centers(scene, 1, .amber, [0.072, 0.009, 0.072]).first)
        let palm = try #require(centers(scene, 1, .skin, [0.133, 0.131, 0.068]).first)
        let layer: Float = scene == .clothContact ? 0.035 : 0
        #expect(simd_distance(palm, target + [0, 0.0385 + layer, 0]) < 0.0001)
        if scene == .clothContact {
            let cloth = try #require(centers(scene, 0.5, .porcelain, [0.181, 0.035, 0.189]).first)
            #expect(abs(cloth.y - 0.0175 - target.y - 0.0045) < 0.0001)
        }
        #expect(still.count == 1 && still == centers(scene, 1, .skin, wrist))
    }

    @Test func theWatchClearsBeforeTheRingSlidesOff() throws {
        let ring = V3(0.046, 0.019, 0.046)
        let a = try #require(centers(.clearWrist, 0, .gold, ring).first)
        let b = try #require(centers(.clearWrist, 0.5, .gold, ring).first)
        let c = try #require(centers(.clearWrist, 1, .gold, ring).first)
        let watch = try #require(centers(.clearWrist, 0.5, .aluminum, [0.115, 0.033, 0.123]).first)
        #expect(a == b && c.x > 0.4 && c.y == a.y && c.z == a.z && watch.y > 0.4)
    }

    @Test func rollsApproachFromTheSidesWithoutLiftingTheKneeOrAnkle() throws {
        let size = V3(0.31, 1.352, 0.31)
        let rolls = centers(.legSupport, 1, .sage, size)
        try #require(rolls.count == 2)
        #expect(rolls[0].z < 0 && rolls[0].z == -rolls[1].z)
        let untouched = VisualScene.legSupport.drawing(at: 0).parts
        for i in 0 ... 50 {
            let parts = VisualScene.legSupport.drawing(at: Float(i) / 50).parts
            for (a, b) in zip(untouched, parts) where a.tint == .fabric || a.tint == .rubber {
                #expect(a.center == b.center && a.rotation.vector == b.rotation.vector)
            }
        }
    }
}
#endif
