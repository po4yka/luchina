#if DEBUG
import simd
@testable import Luchina
import Testing

@Suite struct CareBodyStudyTests {
    private typealias Part = SceneDrawing.Part

    private func feet(_ parts: [Part]) -> [V3] {
        parts.filter { $0.shape == .turned(.outsole) }.map(\.center)
    }

    @Test(arguments: [VisualScene.evacuationWear, .winterLayers, .underArms, .feetAtRest, .coolCloth])
    func theSolesStayOnTheGroundAndTheForearmsKeepTheirLength(_ scene: VisualScene) throws {
        let start = scene.drawing(at: 0).parts
        let initial = feet(start)
        try #require(initial.count == 2)
        #expect(initial.allSatisfy { abs($0.y - 0.119) < 0.0001 })
        for i in 0 ... 64 {
            let parts = scene.drawing(at: Float(i) / 64).parts
            #expect(feet(parts) == initial)
            let arms = parts.filter { $0.shape == .turned(.forearm) && $0.tint == .skin }
            #expect(arms.count == 2 && arms.allSatisfy { abs($0.size.y - AdultFigure.forearm - 0.041) < 0.0001 })
        }
    }

    @Test func theHandsCrossAndTheSeatKeepsThePelvisLevel() throws {
        for i in 0 ... 48 {
            let parts = VisualScene.underArms.drawing(at: Float(i) / 48).parts
            let hands = parts.filter { $0.shape == .turned(.palm) }
            try #require(hands.count == 2)
            let hip = try #require(parts.first { $0.size == [0.515, 0.302, 0.368] })
            let seat = try #require(parts.first { $0.size == [0.832, 0.098, 0.727] })
            #expect(abs(hip.center.y - hip.size.y / 2 - seat.center.y - seat.size.y / 2) < 0.0001)
            if i == 0 { #expect(hands[0].center.x < 0 && hands[1].center.x > 0) }
            if i == 48 {
                #expect(hands[0].center.x > 0.16 && hands[1].center.x < -0.16)
                #expect(hands[0].center.z > hands[1].center.z + 0.07)
            }
        }
    }

    @Test func theScarfRisesToTheMouthButLeavesTheEyesClear() throws {
        for t: Float in [0, 1] {
            let parts = VisualScene.winterLayers.drawing(at: t).parts
            let scarf = try #require(parts.first { $0.size == [0.396, 0.114, 0.395] })
            let mouth = try #require(parts.first { $0.size == [0.059, 0.01, 0.011] })
            let eye = try #require(parts.first { $0.visible && $0.size == [0.028, 0.031, 0.016] })
            let top = scarf.center.y + scarf.size.y / 2
            #expect(top < eye.center.y - eye.size.y / 2)
            #expect((top > mouth.center.y) == (t == 1))
        }
    }

    @Test func theWalkerHasSupportBeforeAndAfterTheDoorway() throws {
        for i in 0 ... 100 {
            let parts = VisualScene.coldDoorway.drawing(at: Float(i) / 100).parts
            let soles = feet(parts)
            try #require(soles.count == 2)
            #expect(abs(min(soles[0].y, soles[1].y) - 0.032) < 0.0001)
            if i == 0 { #expect(soles.allSatisfy { $0.x < -1 }) }
            if i == 100 { #expect(soles.allSatisfy { $0.x > 1 }) }
        }
        func shoulders(_ t: Float) -> [V3] {
            VisualScene.coldDoorway.drawing(at: t).parts.filter { $0.size == [0.249, 0.219, 0.223] }.map(\.center)
        }
        #expect(shoulders(0.91) != shoulders(1))
    }

    @Test func theGlassesStayOnTheTrayWhileThePalmsTurn() throws {
        let start = VisualScene.eyewearAside.drawing(at: 0).parts
        let lenses = start.filter { $0.tint == .brass && $0.shape == .cylinder && $0.size.x > 0.14 }.map(\.center)
        try #require(lenses.count == 2)
        let normal = try #require(start.first { $0.shape == .turned(.palm) }).rotation.act([0, 0, 1])
        var turned = false
        for i in 0 ... 32 {
            let parts = VisualScene.eyewearAside.drawing(at: Float(i) / 32).parts
            #expect(parts.filter { $0.tint == .brass && $0.shape == .cylinder && $0.size.x > 0.14 }.map(\.center) == lenses)
            let palms = parts.filter { $0.shape == .turned(.palm) }
            try #require(palms.count == 2)
            #expect(palms.allSatisfy { $0.center.x > 0 })
            let moving = palms[0].rotation.act([0, 0, 1])
            if simd_dot(moving, normal) < 0.61 { turned = true }
        }
        #expect(turned)
    }

    @Test(arguments: [VisualScene.coolPatch, .looseCuff])
    func theWaterStaysAboveTheMarkWhileOnlyLooseFabricMoves(_ scene: VisualScene) throws {
        let start = scene.drawing(at: 0).parts
        let mark = try #require(start.first { $0.tint == .amber })
        let first = try #require(start.first { $0.tint == .fabric })
        for i in 0 ... 36 {
            let parts = scene.drawing(at: Float(i) / 36).parts
            let current = try #require(parts.first { $0.tint == .amber })
            let water = try #require(parts.first { $0.tint == .water })
            let end = water.center + water.rotation.act([0, water.size.y / 2, 0])
            #expect(simd_distance(end, current.center) < 0.011)
            if scene == .coolPatch {
                let elbow = try #require(parts.first { $0.size == V3(repeating: 0.152) })
                #expect(abs(simd_distance(elbow.center, current.center) - simd_distance(elbow.center, mark.center)) < 0.0001)
                if i == 36 { #expect(current.center.z < mark.center.z - 0.03) }
            }
            if scene == .looseCuff {
                #expect(mark.center == current.center)
                let patch = try #require(parts.first { $0.size == [0.031, 0.013, 0.036] })
                let edge = try #require(parts.first { $0.tint == .fabric })
                #expect(simd_distance(patch.center, mark.center) < 0.043)
                if i == 36 { #expect(edge.center.x < first.center.x - 0.112) }
            }
        }
    }

    @Test func theTowelReleasesBeforeDressingAndElevation() throws {
        var lastHeight: Float = 0
        for i in 0 ... 60 {
            let parts = VisualScene.dressedHand.drawing(at: Float(i) / 60).parts
            let hand = try #require(parts.first { $0.shape == .turned(.palm) })
            let dressing = try #require(parts.first { $0.tint == .porcelain })
            let towel = try #require(parts.first { $0.tint == .sky })
            #expect(hand.center.y >= lastHeight - 0.0001)
            lastHeight = hand.center.y
            if i == 12 { #expect(abs(towel.center.y - hand.center.y - 0.057) < 0.0001) }
            if i >= 41 {
                #expect(towel.center.z > 0.25)
                #expect(abs(simd_distance(hand.center, dressing.center) - 0.045607) < 0.0001)
            }
        }
        #expect(lastHeight > 0.49)
    }

    @Test(arguments: [VisualScene.eyeFlow, .openEye, .dustRinse])
    func theStreamRunsAtEveryPositionAndTheDustHandKeepsClear(_ scene: VisualScene) throws {
        for i in 0 ... 40 {
            let parts = scene.drawing(at: Float(i) / 40).parts
            let iris = try #require(parts.first { $0.size == [0.024, 0.028, 0.008] })
            let flow = try #require(parts.first { $0.tint == .water })
            let end = flow.center + flow.rotation.act([0, flow.size.y / 2, 0])
            #expect(simd_distance(end, iris.center) < 0.005)
            if scene == .eyeFlow {
                let tile = try #require(parts.first { $0.size == [0.149, 0.181, 0.025] })
                #expect(tile.visible == (i >= 13))
            } else if scene == .dustRinse {
                let fingers = parts.filter { $0.shape == .turned(.knuckle) && $0.tint == .skin }
                #expect(fingers.count >= 14 && fingers.allSatisfy { simd_distance($0.center, end) > 0.12 })
            } else {
                let tips = parts.filter { $0.size == V3(repeating: 0.025) }
                #expect(tips.count == 2 && tips.allSatisfy { simd_distance($0.center, end) > 0.02 })
            }
        }
    }

    @Test func theChildAndInfantHaveSeparateWashingConditions() throws {
        for i in 0 ... 36 {
            let t = Float(i) / 36
            let child = VisualScene.feverLayers.drawing(at: t).parts
            let shelf = try #require(child.first { $0.tint == .gold })
            #expect(shelf.center.z < -0.82)
            let chest = try #require(child.first { $0.tint == .teal && $0.size.x == 0.47 })
            #expect(abs(chest.center.y - chest.size.z / 2 - ChildPose.support) < 0.0001)
            let infant = VisualScene.spongeWash.drawing(at: t).parts
            let sponge = try #require(infant.first { $0.tint == .gold })
            let mouth = try #require(infant.first { $0.size == [0.043, 0.012, 0.011] })
            let fist = try #require(infant.first { $0.size == [0.063, 0.083, 0.066] && $0.center.z > 0 })
            #expect(sponge.center.z - sponge.size.z / 2 > mouth.center.z + 0.154)
            let gap = sponge.center.y - sponge.size.y / 2 - fist.center.y - 0.033
            if i == 20 { #expect(abs(gap) < 0.0001) }
            if i == 0 || i == 36 { #expect(gap > 0.14) }
        }
    }
}
#endif
