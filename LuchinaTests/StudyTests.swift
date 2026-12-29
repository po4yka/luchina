#if DEBUG
import simd
@testable import Luchina
import Testing

@Suite struct StudyTests {
    private func centers(_ scene: VisualScene, _ time: Float, _ color: SceneTint, _ size: V3) -> [V3] {
        scene.drawing(at: time).parts.filter {
            $0.visible && $0.tint == color && simd_distance($0.size, size) < 0.0001
        }.map(\.center)
    }

    @Test func theButtonTravelsWithTheFingerThenSpringsBack() throws {
        func cap(_ t: Float) throws -> V3 {
            try #require(centers(.alarmPress, t, .amber, [0.624, 0.17, 0.624]).first)
        }
        let start = try cap(0), down = try cap(0.5), end = try cap(1)
        #expect(start == end && abs(start.x - down.x - 0.092) < 0.0001)
        let tip = down + V3(0.154, 0.05, 0)
        let pads = centers(.alarmPress, 0.5, .skin, V3(repeating: 0.12))
        #expect(pads.contains { simd_distance($0, tip) < 0.0001 })
        #expect(centers(.alarmPress, 1, .skin, V3(repeating: 0.12)).allSatisfy { $0.x > end.x + 0.154 })
    }

    @Test func signalFollowsKnuckleContactOnTheTube() throws {
        let bands: V3 = [0.668, 0.064, 0.668]
        let pipe = try #require(centers(.pipeTap, 0.5, .aluminum, [0.614, 3.268, 0.614]).first)
        let contact = pipe + V3(0, 0.307 + 0.069, 0)
        #expect(centers(.pipeTap, 0.5, .skin, V3(repeating: 0.138)).contains { simd_distance($0, contact) < 0.0001 })
        #expect(centers(.pipeTap, 0.5, .amber, bands).isEmpty)
        let signal = centers(.pipeTap, 1, .amber, bands)
        try #require(signal.count == 2)
        #expect(signal[0].x < -1 && signal[1].x > 1)
    }

    @Test func crankKeepsItsRadiusAndGripUntilReleased() throws {
        let knob: V3 = [0.1, 0.16, 0.1]
        for frame in 0 ... 40 {
            let time = Float(frame) / 40
            let axis = try #require(centers(.canOpener, time, .silver, [0.142, 0.117, 0.142]).first)
            let grip = try #require(centers(.canOpener, time, .amber, knob).first)
            let pivot = V3(axis.x, grip.y, axis.z)
            #expect(abs(simd_distance(grip, pivot) - 0.276) < 0.0001)
            if (0.3 ... 0.6).contains(time) {
                for width: Float in [0.116, 0.134] {
                    let pads = centers(.canOpener, time, .skin, V3(repeating: width))
                    #expect(pads.contains { abs(simd_distance($0, grip) - (0.05 + width / 2)) < 0.0001 })
                }
            }
        }
        let start = try #require(centers(.canOpener, 0, .amber, knob).first)
        let end = try #require(centers(.canOpener, 1, .amber, knob).first)
        #expect(start.z - end.z > 1.2)
    }

    @Test func sliderWaitsForBothItemsAndClosesTheWholePouch() throws {
        let parts = VisualScene.sealPouch.drawing(at: 0.58).parts
        let items = parts.filter { ($0.tint == .silver && $0.size.x == 1.39) || ($0.tint == .sage && $0.size.x == 0.821) }
        #expect(items.count == 2 && items.allSatisfy { $0.center.y + $0.size.y / 2 < 1.159 })
        let slider: V3 = [0.1, 0.273, 0.1]
        #expect(centers(.sealPouch, 0.58, .amber, slider).first?.x == -1)
        #expect(centers(.sealPouch, 1, .amber, slider).first?.x == 1)
        let teeth = centers(.sealPouch, 1, .teal, [0.103, 0.094, 0.049])
        #expect(teeth.count == 40 && teeth.allSatisfy { abs($0.z) < 0.027 })
    }

    @Test(arguments: [VisualScene.seatedCover, .pillowCover, .cabinBreath, .floorReach])
    func armsKeepTheirLengthsAndWristsDoNotFoldBack(_ scene: VisualScene) throws {
        for frame in 0 ... 100 {
            let parts = scene.drawing(at: Float(frame) / 100).parts
            let upper = parts.filter { ($0.tint == .blue || $0.tint == .teal) && $0.size.x == AdultFigure.sleeve }
            let lower = parts.filter { $0.tint == .skin && $0.size.x == AdultFigure.forearmWidth }
            #expect(upper.count == 2 && upper.allSatisfy { abs($0.size.y - AdultFigure.upperArm - 0.136) < 0.0001 })
            #expect(lower.count == 2 && lower.allSatisfy { abs($0.size.y - AdultFigure.forearm - 0.041) < 0.0001 })
            let palms = parts.filter { $0.tint == .skin && $0.size == [0.133, 0.131, 0.068] }
            try #require(palms.count == 2)
            for (forearm, palm) in zip(lower, palms) {
                let axis = V3(0, 1, 0)
                // In these four poses each hand points within 60 degrees of the forearm.
                #expect(simd_dot(forearm.rotation.act(axis), palm.rotation.act(axis)) > 0.5)
            }
        }
    }

    @Test func seatedCoverKeepsTheSeatSupportAndHoldsBothHandsBehindTheHead() throws {
        let hands = centers(.seatedCover, 1, .skin, [0.133, 0.131, 0.068])
        try #require(hands.count == 2)
        let feet = centers(.seatedCover, 0, .rubber, [0.181, 0.398, 0.058])
        try #require(feet.count == 2)
        for i in 0 ... 40 {
            let t = Float(i) / 40
            let parts = VisualScene.seatedCover.drawing(at: t).parts
            let seat = try #require(parts.first { $0.size == [0.892, 0.114, 0.762] })
            let pelvis = try #require(parts.first { $0.size == [0.515, 0.302, 0.368] })
            let radius = simd_length(pelvis.rotation.inverse.act([0, 1, 0]) * pelvis.size / 2)
            #expect(abs(pelvis.center.y - radius - seat.center.y - seat.size.y / 2) < 0.0001)
            #expect(parts.filter { $0.size == [0.181, 0.398, 0.058] }.map(\.center) == feet)
            if t >= 0.75 {
                let head = try #require(parts.first { $0.size == [0.289, 0.362, 0.345] })
                #expect(parts.filter { $0.size == [0.133, 0.131, 0.068] }.map(\.center) == hands)
                #expect(hands[0].x < head.center.x && hands[1].x > head.center.x)
                #expect(hands.allSatisfy { $0.y > head.center.y && $0.z < head.center.z })
            }
        }
    }

    @Test func theFeetStayPlantedAndThePillowEndsOverTheHead() throws {
        let sole: V3 = [0.181, 0.398, 0.058], head: V3 = [0.289, 0.362, 0.345]
        let start = centers(.seatedCover, 0, .rubber, sole)
        #expect(start.count == 2 && start == centers(.seatedCover, 1, .rubber, sole))
        let upright = try #require(centers(.seatedCover, 0, .skin, head).first)
        let bent = try #require(centers(.seatedCover, 1, .skin, head).first)
        #expect(upright.y > bent.y)
        let resting = try #require(centers(.pillowCover, 1, .skin, head).first)
        let pillow = try #require(centers(.pillowCover, 1, .amber, [0.704, 0.218, 0.836]).first)
        #expect(abs(resting.x - pillow.x) < 0.352 && abs(resting.z - pillow.z) < 0.418 && pillow.y > resting.y)
    }

    @Test func chestExpandsAndReturnsToRest() throws {
        func depth(_ t: Float) throws -> Float {
            let parts = VisualScene.cabinBreath.drawing(at: t).parts
            return try #require(parts.first { $0.tint == .teal && $0.size.y == 0.773 }).size.z
        }
        let rest = try depth(0), full = try depth(0.5), end = try depth(1)
        #expect(rest == end && full > rest)
    }

    @Test func palmReachesButtonFromFloorLevel() throws {
        let palm = try #require(centers(.floorReach, 1, .skin, [0.133, 0.131, 0.068]).first { $0.z > 0.6 })
        let button = try #require(centers(.floorReach, 1, .amber, [0.186, 0.036, 0.186]).first)
        #expect(simd_distance(palm, button + [0, 0.052, 0]) < 0.0001)
    }

    @Test(arguments: [VisualScene.exitRehearsal, .quietCorner, .petExit])
    func eachWalkerHasSupportThroughoutTheCrossing(_ scene: VisualScene) throws {
        let count = scene == .exitRehearsal ? 6 : (scene == .quietCorner ? 4 : 2)
        var previous: [V3] = []
        for frame in 0 ... 100 {
            let soles = centers(scene, Float(frame) / 100, .rubber, [0.181, 0.398, 0.058])
            try #require(soles.count == count)
            for index in stride(from: 0, to: soles.count, by: 2) {
                #expect(abs(min(soles[index].y, soles[index + 1].y) - 0.032) < 0.0001)
            }
            for (before, now) in zip(previous, soles) where before.y == now.y && now.y < 0.032001 {
                #expect(before == now, "A foot in contact with the ground must not slide.")
            }
            previous = soles
            if frame == 0 { #expect(soles.allSatisfy { $0.x < 0 }) }
            if frame == 100 { #expect(soles.allSatisfy { $0.x > 0 }) }
        }
    }

    @Test func theDogCarrierAndBlanketTravelWithTheGroup() {
        func crosses(_ scene: VisualScene, _ tint: SceneTint, _ size: V3) -> Bool {
            let initial = centers(scene, 0, tint, size), final = centers(scene, 1, tint, size)
            return !initial.isEmpty && initial.count == final.count &&
                initial.allSatisfy { $0.x < 0 } && final.allSatisfy { $0.x > 0 }
        }
        #expect(crosses(.petExit, .sand, [0.37, 0.376, 0.35]))
        #expect(crosses(.petExit, .porcelain, [0.85, 0.52, 0.49]))
        #expect(crosses(.quietCorner, .amber, [0.42, 0.103, 0.73]))
    }

    @Test func conversationPrecedesTheOfferAndWaterIsNotDelivered() {
        let question: V3 = [0.708, 0.42, 0.097], jug: V3 = [0.459, 0.574, 0.376]
        #expect(centers(.waterOffer, 0.25, .porcelain, question).count == 1)
        #expect(centers(.waterOffer, 0.75, .porcelain, question).isEmpty)
        let position = centers(.waterOffer, 0, .blue, jug)
        #expect(position.count == 1 && position == centers(.waterOffer, 1, .blue, jug))
    }
}
#endif
