#if DEBUG
@testable import Luchina
import simd
import Testing

@Suite struct SupportPairStudyTests {
    private typealias Part = SceneDrawing.Part

    private func pick(_ scene: VisualScene, _ t: Float, _ tint: SceneTint, _ size: V3) throws -> Part {
        try #require(scene.drawing(at: t).parts.first { $0.tint == tint && $0.size == size })
    }

    @Test(arguments: [VisualScene.coolPack, .clearHazards, .freeSpace, .wakingCheck, .coverAtRest])
    func bothAdultsKeepTheirSupportsAndArmLengths(_ scene: VisualScene) throws {
        for i in 0 ... 80 {
            let parts = scene.drawing(at: Float(i) / 80).parts
            let trunk = try #require(parts.first { $0.tint == .teal && $0.size == [AdultFigure.jacket, 0.773, 0.419] })
            #expect(trunk.center == [-0.364, 0.21, 0])
            let knees = parts.filter { $0.size == V3(repeating: 0.208) && $0.center.z == -0.9 }
            #expect(knees.count == 2 && knees.allSatisfy { $0.center.y == 0.126 })
            for knee in knees {
                let pad = try #require(parts.first {
                    $0.tint == .rubber && $0.center.x == knee.center.x && $0.center.z == knee.center.z
                })
                #expect(abs(pad.center.y - pad.size.y / 2) < 0.0001)
                #expect(abs(pad.size.y - (knee.center.y - knee.size.y / 2)) < 0.0001)
            }
            let heels = parts.filter { $0.shape == .turned(.outsole) }
            let shoes = parts.filter { $0.shape == .turned(.shoe) && $0.center.z < -1 }
            #expect(heels.count == 2 && heels.allSatisfy { abs($0.center.y - $0.size.y / 2) < 0.0001 })
            #expect(shoes.count == 2 && shoes.allSatisfy { abs($0.center.y - $0.size.z / 2) < 0.0001 })
            for (width, length): (Float, Float) in [(AdultFigure.sleeve, AdultFigure.upperArm + 0.123), (AdultFigure.forearmWidth, AdultFigure.forearm + 0.041), (0.269, 0.721), (0.207, 0.634)] {
                let links = parts.filter { $0.size.x == width && $0.size.z == width }
                #expect(links.count == 4 && links.allSatisfy { abs($0.size.y - length) < 0.0001 })
            }
        }
    }

    @Test func theFingersFollowTheHemAndLeaveTheHeadClear() throws {
        // From the instant the hand takes the pad until it has left the pad.
        for frame in 0 ... 120 {
            let t: Float = 0.465 + 0.535 * Float(frame) / 120
            let parts = VisualScene.clearHazards.drawing(at: t).parts
            let pad = try #require(parts.first { $0.size == [0.467, 0.086, 0.434] })
            let hair = try #require(parts.first { $0.shape == .turned(.hair) })
            let palms = parts.filter { $0.shape == .turned(.palm) }
            let bones = parts.filter { $0.tint == .skin && $0.shape == .turned(.knuckle) }
            try #require(palms.count == 4 && bones.count == 56)
            let palm = palms[2]
            let gap = pad.center.z - pad.size.z / 2 - palm.center.z - palm.size.z / 2
            if t <= 0.721 {
                #expect(abs(gap) < 0.0001)
                #expect(palm.rotation.act([0, 1, 0]).x < -0.999)
            }
            if frame == 120 { #expect(gap > 0.28) }
            for bone in bones[28 ..< 42] {
                let axis = bone.rotation.act([0, 1, 0])
                let nearest = bone.center.z + abs(axis.z) * bone.size.y / 2 + bone.size.x / 2
                #expect(nearest < hair.center.z - hair.size.x / 2)
            }
        }
    }

    @Test func clothStaysBetweenThePackAndTheForehead() throws {
        var gaps = [Float]()
        for t: Float in [0, 0.5, 1] {
            let cold = try pick(.coolPack, t, .water, [0.104, 0.038, 0.19])
            let cloth = try pick(.coolPack, t, .porcelain, [0.116, 0.043, 0.207])
            let head = try pick(.coolPack, t, .skin, [0.289, 0.362, 0.345])
            #expect(cold.center.y > cloth.center.y)
            let surface = head.center + head.rotation.act([0, 0.058, 0.166])
            gaps.append(simd_distance(surface, cloth.center - V3(0, 0.0215, 0)))
        }
        #expect(gaps[0] > 0.2 && gaps[1] < 0.002 && gaps[2] > 0.2)
    }

    @Test func theObjectMovesBeforeThePadAndTheCollar() throws {
        func x(_ t: Float) throws -> V3 {
            let block = try pick(.clearHazards, t, .wood, [0.211, 0.272, 0.206])
            let cushion = try pick(.clearHazards, t, .sky, [0.467, 0.086, 0.434])
            let tab = try pick(.clearHazards, t, .amber, [0.069, 0.022, 0.045])
            return [block.center.z, cushion.center.z, tab.center.x]
        }
        let a = try x(0), b = try x(0.33), c = try x(0.728), d = try x(1)
        #expect(a.x > b.x && a.y == b.y && b.z == a.z)
        #expect(c.x == b.x && c.y == 0 && c.z == b.z)
        #expect(d.x == c.x && d.y == c.y && d.z > c.z)
    }

    @Test func theHelpersHandsStayOutsideTheMovingArms() throws {
        for frame in 0 ... 80 {
            let parts = VisualScene.freeSpace.drawing(at: Float(frame) / 80).parts
            let palms = parts.filter { $0.size == [0.133, 0.131, 0.068] }
            try #require(palms.count == 4)
            for helper in palms.suffix(2) {
                for other in palms.prefix(2) {
                    #expect(simd_distance(helper.center, other.center) > 0.32)
                }
                #expect(helper.center.z < -0.69)
            }
        }
    }

    @Test func speechDoesNotMoveTheTray() throws {
        let a = try pick(.wakingCheck, 0, .wood, [0.788, 0.064, 0.515])
        let b = try pick(.wakingCheck, 1, .wood, a.size)
        #expect(a.center == b.center)
        func bars(_ t: Float) -> Int {
            VisualScene.wakingCheck.drawing(at: t).parts.filter {
                $0.visible && $0.tint == .amber && $0.size.x == 0.036
            }.count
        }
        #expect(bars(0) == 0 && bars(0.5) == 3 && bars(1) == 0)
    }

    @Test func bothPalmsFollowTheFoldBeforeRelease() throws {
        for i in 0 ... 40 {
            let t = Float(i) / 40
            let parts = VisualScene.coverAtRest.drawing(at: t).parts
            let fold = try #require(parts.first { $0.size == [1.641, 0.038, 0.302] })
            let palms = parts.filter { $0.size == [0.133, 0.131, 0.068] }
            try #require(palms.count == 4)
            for palm in palms.suffix(2) {
                let normal = fold.rotation.act([0, 1, 0])
                let gap = simd_dot(palm.center - fold.center, normal) - 0.053
                if t <= 0.76 { #expect(abs(gap) < 0.0001) }
                if i == 40 { #expect(gap > 0.2) }
            }
        }
    }

    @Test func theBlanketCutawayKeepsTheInnerCoverAndShowsFourRegions() throws {
        let a = VisualScene.sharedWarmth.drawing(at: 0).parts
        let b = VisualScene.sharedWarmth.drawing(at: 1).parts
        let fixed = V3(0.638, 0.838, 0.054)
        let inner = a.filter { $0.size == fixed }.map(\.center)
        #expect(inner.count == 2 && inner == b.filter { $0.size == fixed }.map(\.center))
        #expect(b.filter { $0.tint == .amber && $0.size.x > 0.104 }.count == 4)
    }

    @Test(arguments: [VisualScene.infantWarmth, .feedingPause])
    func theHeadAndTrunkMoveWithTheForearms(_ scene: VisualScene) throws {
        let start = try pick(scene, 0, .skin, [0.274, 0.32, 0.309])
        let end = try pick(scene, 1, .skin, start.size)
        if scene == .infantWarmth { #expect(start.center.z - end.center.z > 0.14) }
        for frame in 0 ... 64 {
            let parts = scene.drawing(at: Float(frame) / 64).parts
            let head = try #require(parts.first { $0.size == start.size && $0.tint == .skin })
            let trunk = try #require(parts.first { $0.tint == .teal && $0.size.x == 0.309 })
            let arms = parts.filter { $0.tint == .skin && $0.size.x == 0.17 && $0.size.z == 0.17 }
            try #require(arms.count == 2)
            #expect(head.center.y > trunk.center.y)
            #expect(arms.allSatisfy { abs($0.size.y - 0.4493) < 0.001 })
            let axis = arms[0].rotation.act([0, 1, 0])
            let offset = head.center - arms[0].center
            let along = simd_dot(offset, axis)
            #expect(abs(along) < 0.18)
            #expect(abs(simd_length(offset - axis * along) - 0.204) < 0.006)
        }
    }
}
#endif
