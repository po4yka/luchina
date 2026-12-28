#if DEBUG
import simd
@testable import Luchina
import Testing

@Suite struct InfantStudyTests {
    private typealias Part = SceneDrawing.Part

    private func parts(_ scene: VisualScene, _ t: Float, _ tint: SceneTint, _ size: V3) -> [Part] {
        scene.drawing(at: t).parts.filter { $0.visible && $0.tint == tint && simd_distance($0.size, size) < 0.0001 }
    }

    private func head(_ scene: VisualScene, _ t: Float) throws -> Part {
        try #require(parts(scene, t, .skin, [0.274, 0.32, 0.309]).first)
    }

    @Test func theForearmSettlesOnTheThighWithTheHeadBelowTheChest() throws {
        func gap(_ t: Float) throws -> Float {
            let thigh = try #require(parts(.infantSupport, t, .slate, [0.36, 1.353, 0.366]).first)
            let normal = thigh.rotation.act([-1, 0, 0])
            let arms = parts(.infantSupport, t, .skin, [0.153, 0.563, 0.153])
            let arm = try #require(arms.min { $0.center.y < $1.center.y })
            return simd_dot(arm.center - thigh.center, normal) - (arm.size.x + thigh.size.x) / 2
        }
        let high = try gap(0), low = try gap(1)
        #expect(high > 0.16 && abs(low) < 0.006)
        for frame in 0 ... 32 {
            let t = Float(frame) / 32
            let skull = try head(.infantSupport, t)
            let back = try #require(parts(.infantSupport, t, .amber, [0.072, 0.006, 0.072]).first)
            let thorax = back.center - back.rotation.act([0, 0.124, 0])
            #expect(skull.center.y < thorax.y)
            let jaw = try #require(parts(.infantSupport, t, .skin, V3(repeating: 0.048)).first {
                simd_distance($0.center, skull.center) < 0.2
            })
            let anchor = skull.center + back.rotation.act([0.066, -0.092, -0.113])
            #expect(simd_distance(anchor, jaw.center) < 0.0001)
        }
    }

    @Test func theInfantIsInTheSamePoseAtEachHandoff() throws {
        for (a, b) in [(VisualScene.infantSupport, VisualScene.infantBack), (.infantBack, .infantTurn)] {
            let end = a.drawing(at: 1).parts
            let start = b.drawing(at: 0).parts
            try #require(end.count == start.count)
            #expect(zip(end, start).allSatisfy {
                $0.visible == $1.visible && $0.tint == $1.tint && simd_distance($0.center, $1.center) < 0.0001
            })
        }
    }

    @Test func bothHandsKeepTheirSegmentLengthsAndBendContinuously() throws {
        func segments(_ scene: VisualScene, _ t: Float) -> [Part] {
            scene.drawing(at: t).parts.filter { $0.tint == .skin && $0.shape == .turned(.knuckle) }
        }
        let original = segments(.infantSupport, 0)
        try #require(original.count == 20)
        let up = V3(0, 1, 0)
        var previous = original
        for scene in [VisualScene.infantSupport, .infantBack, .infantTurn] {
            for frame in 0 ... 160 {
                let pose = segments(scene, Float(frame) / 160)
                try #require(pose.count == original.count)
                #expect(zip(original, pose).allSatisfy { abs($0.size.y - $1.size.y) < 0.0001 })
                #expect(zip(previous, pose).allSatisfy {
                    simd_dot($0.rotation.act(up), $1.rotation.act(up)) > 0.9
                })
                previous = pose
            }
        }
    }

    @Test func theHandContactsTheBackOnceWithoutMovingTheHead() throws {
        let back = try #require(parts(.infantBack, 0, .amber, [0.072, 0.006, 0.072]).first)
        let start = try head(.infantBack, 0)
        var contacts = 0
        var touching = false
        for frame in 0 ... 100 {
            let t = Float(frame) / 100
            let palms = parts(.infantBack, t, .skin, [0.166, 0.174, 0.068])
            let palm = try #require(palms.max { $0.center.y < $1.center.y })
            let gap = simd_dot(palm.center - back.center, back.rotation.act([0, 1, 0])) - 0.037
            #expect(gap > -0.0001)
            if gap < 0.0001 && !touching { contacts += 1 }
            touching = gap < 0.0001
            let skull = try head(.infantBack, t)
            #expect(skull.center == start.center)
        }
        #expect(contacts == 1 && !touching)
    }

    @Test func theTurnKeepsTheHeadWithTheTrunkAndBothThumbsReachTheChest() throws {
        for frame in 0 ... 100 {
            let t = Float(frame) / 100
            let skull = try head(.infantTurn, t)
            let trunk = try #require(parts(.infantTurn, t, .teal, [0.309, 0.472, 0.252]).first)
            let expected = trunk.center + trunk.rotation.act([0, 0.396, 0])
            #expect(simd_distance(expected, skull.center) < 0.0001)
            let legs = parts(.infantTurn, t, .fabric, [0.143, 0.342838, 0.143])
            #expect(legs.count == 2)
            let facing = skull.rotation.act([0, 0, 1])
            if frame == 0 { #expect(facing.y < -0.96) }
            if frame == 100 { #expect(facing.y > 0.96) }
        }
        let sternum = try #require(parts(.infantTurn, 1, .amber, [0.098, 0.006, 0.098]).first)
        let pads = parts(.infantTurn, 1, .skin, V3(repeating: 0.048))
        try #require(pads.count == 2)
        let middle = (pads[0].center + pads[1].center) / 2
        #expect(abs(simd_distance(pads[0].center, pads[1].center) - 0.048) < 0.0001)
        #expect(simd_distance(middle, sternum.center + sternum.rotation.act([0, -0.024, 0])) < 0.0001)
    }

    @Test func recoveryKeepsAnInfantInTheArmsAsTheAdultLooksDown() throws {
        let start = try head(.infantHold, 0)
        let toes = try #require(parts(.infantHold, 0, .porcelain, [0.103, 0.079, 0.152]).first)
        let length = simd_dot(start.center - toes.center, start.rotation.act([0, 1, 0]))
            + (start.size.y + toes.size.y) / 2
        #expect((0.25 ... 0.28).contains(start.size.y / length))
        let adult = try #require(parts(.infantHold, 0, .skin, [0.289, 0.362, 0.345]).first)
        let end = try #require(parts(.infantHold, 1, .skin, adult.size).first)
        #expect(end.rotation.act([0, 0, 1]).y < adult.rotation.act([0, 0, 1]).y)
        for frame in 0 ... 32 {
            let t = Float(frame) / 32
            let skull = try head(.infantHold, t)
            #expect(skull.center == start.center)
            let trunk = try #require(VisualScene.infantHold.drawing(at: t).parts.first {
                $0.tint == .teal && $0.size.x == 0.309
            })
            #expect(skull.center.y < trunk.center.y)
        }
    }
}
#endif
