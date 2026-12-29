#if DEBUG
import simd
@testable import Luchina
import Testing

@Suite struct AirwayPairStudyTests {
    private typealias Part = SceneDrawing.Part
    private let tolerance: Float = 0.0001
    private let up = V3(0, 1, 0)
    private let front = V3(0, 0, 1)

    @Test func theObserverTurnsAndBothPairsOfFeetStayOnThePlatform() throws {
        let start = VisualScene.coughExchange.drawing(at: 0).parts
        let shoes = start.filter { $0.tint == .rubber }.map(\.center)
        try #require(shoes.count == 4)
        let face = try #require(start.last { $0.size == [0.289, 0.362, 0.345] })
        let initialLook = face.rotation.act(front)
        for frame in 0 ... 48 {
            let parts = VisualScene.coughExchange.drawing(at: Float(frame) / 48).parts
            #expect(parts.filter { $0.tint == .rubber }.map(\.center) == shoes)
            let palms = parts.filter { $0.shape == .turned(.palm) }
            try #require(palms.count == 4)
            #expect(palms.prefix(2).allSatisfy { $0.center.x < -0.1 })
            #expect(palms.suffix(2).allSatisfy { $0.center.x > 0.1 })
            if frame >= 24 {
                let turned = try #require(parts.last { $0.size == face.size })
                #expect(turned.rotation.act(front).x < initialLook.x - 0.46)
            }
        }
    }

    @Test(arguments: [VisualScene.backSupport, .abdominalGrip, .chestGrip])
    func armLengthsStayFixedWhileTheHandsApproachAndMeet(_ scene: VisualScene) throws {
        for frame in 0 ... 100 {
            let parts = scene.drawing(at: Float(frame) / 100).parts
            let links = parts.filter { $0.size.x == AdultFigure.sleeve || $0.size.x == AdultFigure.forearmWidth }
            try #require(links.count == 4)
            for link in links {
                let length: Float = link.size.x == AdultFigure.sleeve ? 0.464 + 0.123 : 0.427 + 0.041
                #expect(abs(link.size.y - length) < tolerance)
            }
            let heads = parts.filter { $0.size == [0.289, 0.362, 0.345] }
            try #require(heads.count == 2)
            #expect(simd_distance(heads[0].center, heads[1].center) > 0.39)
        }
    }

    @Test func theChestHasSupportBeforeTheTiltAndThroughoutBackContact() throws {
        func gaps(_ t: Float) throws -> SIMD2<Float> {
            let parts = VisualScene.backSupport.drawing(at: t).parts
            let torso = try #require(parts.first { $0.tint == .teal && $0.size.x == AdultFigure.jacket })
            let palms = parts.filter { $0.shape == .turned(.palm) }
            try #require(palms.count == 2 && palms.allSatisfy { $0.tint == .helperSkin })
            let normal = torso.rotation.act(front)
            let chestGap = simd_dot(palms[0].center - torso.center, normal) - 0.236
            let backGap = simd_dot(torso.center - palms[1].center, normal) - 0.246
            return SIMD2(chestGap, backGap)
        }
        let start = try gaps(0), meet = try gaps(0.86), release = try gaps(1)
        #expect(start.x > 0.14 && start.y > 0.25)
        #expect(abs(meet.y) < tolerance && release.y > 0.25)
        for i in 23 ... 100 {
            let gap = try gaps(Float(i) / 100)
            #expect(abs(gap.x) < tolerance && gap.y >= -tolerance)
        }
    }

    @Test func bothPeopleStandOnThePlatformWhileThePersonLeans() throws {
        func feet(_ t: Float) -> [Part] { VisualScene.backSupport.drawing(at: t).parts.filter { $0.tint == .rubber } }
        let start = feet(0)
        let platform = try #require(VisualScene.backSupport.drawing(at: 0).parts.first { $0.tint == .silver })
        try #require(start.count == 4)
        for foot in start {
            #expect(abs(foot.center.y - foot.size.z / 2 - platform.center.y - platform.size.y / 2) < 0.002)
            let reach = abs(foot.center - platform.center) + 0.2
            #expect(reach.x < platform.size.x / 2 && reach.z < platform.size.z / 2)
        }
        for i in 1 ... 50 { #expect(feet(Float(i) / 50).map(\.center) == start.map(\.center)) }
        // The feet of the two people do not overlap.
        for person in start.prefix(2) {
            for helper in start.suffix(2) {
                let gap = abs(person.center - helper.center)
                #expect(gap.x > 0.2895 || gap.z > 0.2895)
            }
        }
    }

    @Test(arguments: [VisualScene.abdominalGrip, .chestGrip])
    func onlyTheAbdominalGripMovesUpAndTheHandsStayTogether(_ scene: VisualScene) throws {
        func hands(_ t: Float) throws -> (V3, V3) {
            let parts = scene.drawing(at: t).parts
            let fist = try #require(parts.first { $0.size == [0.174, 0.139, 0.122] })
            let outer = try #require(parts.first { $0.shape == .turned(.palm) })
            return (fist.center, outer.center - fist.center)
        }
        let start = try hands(0), close = try hands(0.7), end = try hands(1)
        #expect(start.1.x > close.1.x + 0.4)
        #expect(end.0.z < close.0.z - 0.04)
        if scene == .abdominalGrip {
            #expect(end.0.y - close.0.y > 0.03)
        } else {
            #expect(abs(end.0.y - close.0.y) < tolerance)
        }
        for i in 70 ... 100 {
            let hold = try hands(Float(i) / 100)
            #expect(simd_distance(hold.1, close.1) < tolerance)
        }
    }

    @Test func theSealPrecedesChestMotionAndTheTwoHeadsRemainSupported() throws {
        func profile(_ t: Float) throws -> (V3, V3, Float, Float, [V3]) {
            let parts = VisualScene.breathingSeal.drawing(at: t).parts
            let child = try #require(parts.first { $0.tint == .blue && $0.size.x == 0.463 })
            let baby = try #require(parts.first { $0.tint == .teal && $0.size.x == 0.309 })
            let rings = parts.filter { $0.tint == .amber }
            let heads = parts.filter { $0.size == [0.29, 0.406, 0.342] || $0.size == [0.274, 0.32, 0.309] }
            try #require(rings.count == 40 && heads.count == 2)
            let rear = try #require(parts.first { $0.size == [0.303, 0.371, 0.301] })
            let radius = simd_length(rear.rotation.inverse.act(up) * rear.size / 2)
            #expect(abs(rear.center.y - radius - 0.796) < tolerance)
            #expect(abs(heads[1].center.y - heads[1].size.z / 2 - 0.048) < 0.001)
            return (rings[0].center, rings[20].center, child.size.z, baby.size.z, heads.map(\.center))
        }
        let open = try profile(0), sealed = try profile(0.435), rise = try profile(0.69), release = try profile(1)
        #expect(open.0.y > sealed.0.y + 0.14 && open.1.y > sealed.1.y + 0.14)
        #expect(open.2 == sealed.2 && open.3 == sealed.3)
        #expect(rise.2 > sealed.2 && rise.3 > sealed.3)
        #expect(release.2 == open.2 && release.3 == open.3)
        #expect(open.4 == sealed.4 && sealed.4 == rise.4 && rise.4 == release.4)
    }

    @Test func bothHeadSupportsFollowTheSameAxisAsTheBack() throws {
        for frame in 0 ... 100 {
            let parts = VisualScene.alignedRoll.drawing(at: Float(frame) / 100).parts
            let torso = try #require(parts.first { $0.tint == .teal && $0.size.x == AdultFigure.jacket })
            let skull = try #require(parts.first { $0.size == [0.289, 0.362, 0.345] })
            let palms = parts.filter { $0.shape == .turned(.palm) }
            try #require(palms.count == 4)
            #expect(skull.rotation.vector == torso.rotation.vector)
            #expect(simd_distance(skull.center, torso.center + torso.rotation.act(up) * 0.583) < tolerance)
            #expect(simd_distance((palms[0].center + palms[1].center) / 2, skull.center) < tolerance)
            #expect(abs(simd_distance(palms[0].center, palms[1].center) - 0.386) < tolerance)
            let height = simd_length(torso.rotation.inverse.act(up) * torso.size / 2)
            #expect(abs(torso.center.y - height - 0.001) < tolerance)
            if frame == 100 { #expect(skull.rotation.act(front).z < -0.999) }
        }
    }
}
#endif
