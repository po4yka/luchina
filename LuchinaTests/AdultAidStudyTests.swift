import simd
@testable import Luchina
import Testing

@Suite struct AdultAidStudyTests {
    private func centers(_ scene: VisualScene, _ t: Float, _ tint: SceneTint, _ size: V3) -> [V3] {
        scene.drawing(at: t).parts.filter {
            $0.visible && $0.tint == tint && simd_distance($0.size, size) < 0.0001
        }.map(\.center)
    }

    @Test(arguments: [VisualScene.bleedContact, .clothContact])
    func noGapAtContactAndTheInjuredArmDoesNotMove(_ scene: VisualScene) throws {
        let wrist = V3(0.124, 0.123, 0.128)
        let still = centers(scene, 0, .skin, wrist)
        let target = try #require(centers(scene, 1, .amber, [0.072, 0.009, 0.072]).first)
        let palm = try #require(centers(scene, 1, .skin, [0.133, 0.131, 0.068]).first)
        if scene == .clothContact {
            let cloth = try #require(centers(scene, 0.5, .porcelain, [0.181, 0.035, 0.189]).first)
            #expect(abs(cloth.y - 0.0175 - target.y - 0.0045) < 0.0001)
            #expect(palm.x - 0.133 / 2 >= cloth.x + 0.181 / 2, "The palm presses on the wound")
        } else {
            #expect(simd_distance(palm, target + [0, 0.0385, 0]) < 0.0001)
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
