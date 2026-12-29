#if DEBUG
import simd
@testable import Luchina
import Testing

@Suite struct RoutePairStudyTests {
    private typealias Part = SceneDrawing.Part
    private let head = V3(0.289, 0.362, 0.345)
    private let sole = V3(0.181, 0.398, 0.058)

    private func parts(_ scene: VisualScene, _ t: Float, alternate: Bool = false) -> [Part] {
        scene.drawing(at: t, alternate: alternate).parts
    }

    private func centers(_ parts: [Part], _ size: V3) -> [V3] {
        parts.filter { $0.visible && simd_distance($0.size, size) < 0.0001 }.map(\.center)
    }

    @Test(arguments: [VisualScene.shelteredRoute, .neighbourOffer, .watchPan, .petCarer])
    func alternativePathsKeepTheSameMeshesAndMaterials(_ scene: VisualScene) {
        let reference = parts(scene, 0)
        for i in 0 ... 20 {
            let pose = parts(scene, Float(i) / 20, alternate: true)
            #expect(pose.map(\.shape) == reference.map(\.shape))
            #expect(pose.map(\.tint) == reference.map(\.tint))
        }
    }

    @Test(arguments: [VisualScene.freshAir, .shelteredRoute, .neighbourOffer, .routePartner, .petCarer, .watchPan])
    func eachWalkerHasAGroundedFootAndFixedLegLengths(_ scene: VisualScene) throws {
        for alternate in [false, true] {
            for i in 0 ... 60 {
                let drawing = parts(scene, Float(i) / 60, alternate: alternate)
                let feet = centers(drawing, sole)
                try #require(feet.count >= 2 && feet.count.isMultiple(of: 2))
                for index in stride(from: 0, to: feet.count, by: 2) {
                    #expect(abs(min(feet[index].y, feet[index + 1].y) - 0.032) < 0.0001)
                }
                let legs = drawing.filter { $0.shape == .turned(.trousers) && $0.size.x == 0.269 }
                #expect(legs.count == feet.count)
                #expect(legs.allSatisfy { abs($0.size.y - 0.72) < 0.0001 })
            }
        }
    }

    @Test func theReportAppearsOnlyWhenBothPeopleHaveClearedTheThreshold() throws {
        let receiver = V3(0.146, 0.109, 0.103)
        let view = SceneViewpoint.overview(.freshAir)
        let right = simd_normalize(simd_cross([0, 1, 0], view.direction))
        #expect(centers(parts(.freshAir, 0.67), receiver).isEmpty)
        #expect(centers(parts(.freshAir, 1), receiver).count == 2)
        for i in 0 ... 48 {
            let pose = parts(.freshAir, Float(i) / 48)
            let feet = centers(pose, sole)
            try #require(feet.count == 4)
            let cue = centers(pose, receiver)
            if !cue.isEmpty {
                #expect(feet.allSatisfy { $0.x > 0.95 && $0.y < 0.033 })
                let people = centers(pose, head)
                try #require(people.count == 2)
                for point in cue {
                    #expect(people.allSatisfy { simd_dot(point - $0, right) > 0.48 })
                }
            }
        }
    }

    @Test func theBarrierAndTheRoomAreExclusiveDestinations() {
        let room = parts(.shelteredRoute, 1)
        let barrier = parts(.shelteredRoute, 1, alternate: true)
        #expect(centers(room, [0.141, 2.28, 0.19]).isEmpty)
        #expect(centers(barrier, [0.141, 2.28, 0.19]).count == 10)
        #expect(centers(room, [0.134, 0.95, 0.2]).count == 9)
        #expect(centers(barrier, [0.134, 0.95, 0.2]).isEmpty)
        #expect(centers(barrier, head).allSatisfy { $0.x > 1 && $0.z > -1 })
    }

    @Test func bothOccupantsLeanTowardsEachOtherOnTheSameBench() throws {
        let rest = parts(.sharedSeat, 0)
        let heads = centers(rest, head)
        try #require(heads.count == 2)
        let hip = V3(0.51, 0.27, 0.377)
        try #require(centers(rest, hip).count == 2)
        var gap = simd_distance(heads[0], heads[1])
        for i in 0 ... 48 {
            let pose = parts(.sharedSeat, Float(i) / 48)
            let skulls = centers(pose, head)
            let current = simd_distance(skulls[0], skulls[1])
            #expect(current <= gap + 0.0001)
            #expect(centers(rest, hip) == centers(pose, hip))
            #expect(centers(rest, sole) == centers(pose, sole))
            let lower = pose.filter { $0.shape == .turned(.forearm) }
            #expect(lower.count == 4 && lower.allSatisfy { abs($0.size.y - 0.417) < 0.0001 })
            gap = current
        }
        #expect(gap < 0.75 && gap > 0.49)
    }

    @Test func theShortApproachUsesFewerStepsBeforeTheTurn() throws {
        func swings(_ alternate: Bool) throws -> Int {
            var previous = false
            var count = 0
            for i in 0 ... 160 {
                let pose = parts(.neighbourOffer, Float(i) / 160, alternate: alternate)
                let feet = centers(pose, sole)
                try #require(feet.count == 4)
                let lifted = feet.contains { $0.y > 0.056 }
                if lifted && !previous { count += 1 }
                previous = lifted
            }
            return count
        }
        #expect(try swings(false) == 4)
        #expect(try swings(true) == 9)
    }

    @Test func noQuestionWithoutTimeAndTheCaneStaysFixed() throws {
        let bubble = V3(0.708, 0.42, 0.097)
        let tip = V3(0.092, 0.058, 0.092)
        let first = parts(.neighbourOffer, 0)
        try #require(centers(first, tip).count == 1)
        #expect(centers(first, bubble).isEmpty)
        #expect(centers(parts(.neighbourOffer, 1), bubble).count == 1)
        for i in 0 ... 20 {
            let bypass = parts(.neighbourOffer, Float(i) / 20, alternate: true)
            #expect(centers(bypass, bubble).isEmpty)
            #expect(centers(bypass, tip) == centers(first, tip))
        }
    }

    @Test func eachContactGetsOnePathInTurn() {
        for i in 0 ... 3 {
            let p = parts(.contactMatch, Float(i) / 3)
            let links = p.filter { $0.tint == .amber && $0.size.x == 0.097 }
            #expect(links.count == 3 && links.filter { $0.size.z > 0.53 }.count == i)
            #expect(links.allSatisfy { abs($0.center.z - $0.size.z / 2 + 0.266) < 0.0001 })
        }
    }

    @Test func theChildStaysOutsideTheCookingAreaAndTheLidStaysNearby() throws {
        let lid = V3(0.938, 0.072, 0.938)
        let rest = parts(.watchPan, 0)
        try #require(centers(rest, lid).count == 1)
        for variant in [false, true] {
            for i in 0 ... 20 {
                let p = parts(.watchPan, Float(i) / 20, alternate: variant)
                let child = try #require(centers(p, V3(0.29, 0.406, 0.342) * 0.682).first)
                #expect(child.x < -1.5)
                #expect(centers(p, lid) == centers(rest, lid))
                let flames = p.filter { $0.visible && $0.tint == .blue && $0.size.x == 0.123 }
                #expect(flames.count == (variant && i >= 11 ? 0 : 8))
                let smoke = p.filter { $0.visible && $0.shape == .ball && $0.tint == .slate && $0.center.x > 0.8 }
                #expect(smoke.count == (variant && (6 ... 19).contains(i) ? 5 : 0))
            }
        }
    }

    @Test func eachPersonHasTheirOwnHelperAtTheSameLongitudinalPosition() throws {
        let p = parts(.routePartner, 1)
        let adults = centers(p, head)
        try #require(adults.count == 5)
        let child = try #require(centers(p, V3(0.29, 0.406, 0.342) * 0.682).first)
        #expect(adults.allSatisfy { abs($0.x - child.x) < 0.06 })
        for z: Float in [-2.04, 0, 2.04] {
            let lane = (adults + [child]).filter { abs($0.z - z) < 0.6 }
            #expect(lane.count == 2 && lane.contains { $0.z < z } && lane.contains { $0.z > z })
        }
    }

    @Test func theDogAndCarerLeaveTogetherOnlyInTheDepartureBranch() throws {
        for variant in [false, true] {
            for i in 0 ... 40 {
                let p = parts(.petCarer, Float(i) / 40, alternate: variant)
                let lead = p.filter { $0.tint == .amber && $0.shape == .cylinder }
                try #require(lead.count == 10)
                let link = try #require(lead.last)
                let end = link.center + link.rotation.act([0, link.size.y / 2, 0])
                let collar = try #require(centers(p, [0.352, 0.064, 0.352]).first)
                #expect(simd_distance(end, collar + [-0.121, 0.073, 0.089]) < 0.0001)
                if i == 40 {
                    let helper = try #require(centers(p, head).last)
                    #expect((helper.x > 1 && collar.x > 1) == variant)
                }
            }
        }
    }

    @Test func theSeatClearsTheShinsAndTheGrateSupportsThePan() throws {
        let seat = parts(.sharedSeat, 0)
        let cushion = try #require(seat.first { $0.size.x == 2.39 && $0.tint == .fabric })
        let shins = seat.filter { $0.shape == .turned(.shin) && $0.size.x == 0.207 }
        try #require(shins.count == 4)
        for shin in shins {
            let edge = cushion.center.z + cushion.size.z / 2
            let end = shin.center - shin.rotation.act([0, 0.551 / 2, 0])
            #expect(end.z - shin.size.x / 2 > edge)
        }
        let stove = parts(.watchPan, 0)
        let pan = try #require(stove.first { $0.shape == .cylinder && $0.size.y == 0.174 })
        let feet = stove.filter { $0.size == [0.041, 0.077, 0.151] }
        try #require(feet.count == 4)
        for foot in feet {
            #expect(abs(foot.center.y + foot.size.y / 2 - pan.center.y + pan.size.y / 2) < 0.0001)
        }
    }
}
#endif
