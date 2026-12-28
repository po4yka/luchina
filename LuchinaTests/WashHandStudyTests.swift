#if DEBUG
import simd
@testable import Luchina
import Testing

@Suite struct WashHandStudyTests {
    private typealias Part = SceneDrawing.Part

    private func view(_ scene: VisualScene, _ t: Float, other: Bool = false) -> [Part] {
        scene.drawing(at: t, alternate: other).parts.filter(\.visible)
    }

    private func running(_ parts: [Part]) -> Bool {
        parts.contains { $0.tint == .water && $0.shape == .cylinder && $0.size.y > 0.5 && $0.center.y > 1 }
    }

    @Test func theWristsTurnOverInSequenceAndTheThumbsClearTheBasin() {
        let up = V3(0, 1, 0)
        for side: Float in [-1, 1] {
            let start = WashHandPose(0, side: side)
            let back = WashHandPose(side < 0 ? 0.19 : 0.37, side: side)
            #expect(simd_dot(start.rotation.act(up), back.rotation.act(up)) < -0.999)
            for index in 0 ... 128 {
                let hand = WashHandPose(Float(index) / 128, side: side)
                let thumb = hand.point(hand.shape.joints[4][3])
                #expect(thumb.y - 0.067 > 0.13 && thumb.y + 0.067 < 1.567)
                for (i, joint) in hand.shape.joints.enumerated() {
                    for j in 0 ..< 3 {
                        let length = simd_distance(hand.point(joint[j]), hand.point(joint[j + 1]))
                        #expect(abs(length - WorkingHand.lengths[i][j]) < 0.0001)
                    }
                }
            }
        }
    }

    @Test func theFingerRowsAlternateBeforeThePadsMeetTheOppositePalm() {
        var tips = [(side: Float, z: Float)]()
        for side: Float in [-1, 1] {
            let pose = WashHandPose(0.55, side: side)
            for finger in 0 ..< 4 {
                tips.append((side, pose.point(pose.shape.joints[finger][3]).z))
            }
            let t: Float = side > 0 ? 0.702 : 0.819
            let touch = WashHandPose(t, side: side)
            let support = WashHandPose(t, side: -side)
            let middle = touch.point(touch.shape.joints[1][3])
            #expect(abs(middle.x - support.palm.x) < 0.12)
            #expect(abs(middle.z - support.palm.z) < 0.16)
            let radius = (WorkingHand.widths[1] - 0.012) / 2
            #expect(abs((middle.y - support.palm.y) * side - radius) < 0.0001)
            let parts = view(.soapBetweenFingers, t)
            #expect(parts.filter { $0.shape == .cylinder && $0.tint == .amber }.count == 4)
            #expect(!running(parts))
        }
        tips.sort { $0.z < $1.z }
        for i in 1 ..< tips.count {
            #expect(tips[i - 1].side != tips[i].side)
        }
        #expect(running(view(.soapBetweenFingers, 0.96)))
    }

    @Test func theDecisionPrecedesWaterAndABanKeepsTheTapClosed() throws {
        func lever(_ parts: [Part]) throws -> V3 {
            try #require(parts.first { $0.tint == .blue && $0.shape == .ball }).center
        }
        let closed = try lever(view(.tapDecision, 0))
        for i in 0 ... 40 {
            let t = Float(i) / 40
            let banned = view(.tapDecision, t, other: true)
            #expect(!running(banned))
            #expect(try lever(banned) == closed)
            let palms = banned.filter { $0.shape == .turned(.palm) }
            #expect(palms.count == 2 && palms.allSatisfy { abs($0.center.x) > 0.8 })
            if t <= 0.78 {
                let waiting = view(.tapDecision, t)
                #expect(!running(waiting))
                #expect(try lever(waiting) == closed)
            }
        }
        let approved = view(.tapDecision, 0.97)
        #expect(running(approved))
        #expect(try lever(approved).y > closed.y)
    }

    @Test func aWipeTouchesBothPalmsAndLeavesBeforeTheGelArrives() throws {
        let first = view(.wipeAndGel, 0.11, other: true)
        let sheet = try #require(first.first { $0.size == [0.574, 0.055, 0.505] })
        let palms = first.filter { $0.shape == .turned(.palm) }
        #expect(palms.count == 2)
        for palm in palms {
            let separation = abs(palm.center.y - sheet.center.y)
            #expect(abs(separation - (palm.size.z + sheet.size.y) / 2) < 0.001)
        }
        let gel = view(.wipeAndGel, 0.441, other: true)
        let away = try #require(gel.first { $0.size == sheet.size })
        #expect(away.center.y < 0.15 && away.center.z > sheet.center.z + 0.5)
        #expect(gel.contains { $0.tint == .water && $0.size.z == 0.134 && $0.center.y > 0.8 })
        for i in 0 ... 20 {
            #expect(!running(view(.wipeAndGel, Float(i) / 20, other: true)))
        }
        #expect(running(view(.wipeAndGel, 0.92)))
    }

    @Test func bothHandsLoseTheWetSheenAtTheEnd() {
        func sheen(_ t: Float) -> [Part] {
            view(.gelCoverage, t).filter { $0.tint == .water && $0.size.y == 0.036 }
        }
        let wet = sheen(0.55)
        #expect(wet.count == 10)
        #expect(sheen(0).isEmpty && sheen(1).isEmpty)
        #expect(!running(view(.gelCoverage, 0.98)))
    }

    @Test func theDispenserIsUnusedForVisibleDirtAndForChemicalContact() {
        for other in [false, true] {
            let start = view(.soapInstead, 0, other: other)
            #expect(start.contains { $0.tint == .leather } == !other)
            let dispenser = start.filter { $0.tint == .teal && $0.size.x == 0.528 }.map(\.center)
            #expect(dispenser.count == 1)
            for t: Float in [0.21, 0.57, 0.84, 1] {
                let parts = view(.soapInstead, t, other: other)
                #expect(parts.filter { $0.tint == .teal && $0.size.x == 0.528 }.map(\.center) == dispenser)
            }
            #expect(running(view(.soapInstead, 0.97, other: other)))
        }
    }

    @Test func theDrinkingSupplyIsSeparateDuringBothVisits() throws {
        for other in [false, true] {
            for (t, flow): (Float, Bool) in [(0.22, true), (0.49, false), (0.976, !other)] {
                let parts = view(.careWash, t, other: other)
                #expect(running(parts) == flow)
                let cap = try #require(parts.first { $0.tint == .blue && $0.size.y == 0.077 })
                #expect(abs(cap.center.x + 1.311) < 0.0001)
            }
        }
    }

    @Test(arguments: [VisualScene.separateBedding, .workClothes])
    func theShirtMovesToTheTubAndTheCleanStackStaysSeparate(_ scene: VisualScene) throws {
        let start = view(scene, 0)
        let shirt = try #require(start.first { $0.size == [0.367, 0.481, 0.101] })
        let stack = start.filter { $0.size == [0.669, 0.114, 0.416] }.map(\.center)
        #expect(stack.count == 3)
        for t: Float in [0.316, 0.676, 0.86, 1] {
            let parts = view(scene, t)
            #expect(parts.filter { $0.size == [0.669, 0.114, 0.416] }.map(\.center) == stack)
            #expect(parts.contains { $0.size == [0.476, 0.132, 0.347] } == (scene == .separateBedding))
        }
        let final = try #require(view(scene, 1).first { $0.size == shirt.size })
        #expect(final.center.x > 0.8 && final.center.y < shirt.center.y - 0.8)
        #expect(!running(view(scene, 1)))
    }

    @Test func theWristStaysClearOfFloodwaterAndTheSeparateWarningPersists() throws {
        for i in 0 ... 32 {
            let t = Float(i) / 32
            let skin = view(.floodSkin, t).filter { $0.tint == .skin }
            #expect(!skin.isEmpty && skin.allSatisfy { $0.center.z > -1.12 })
            let tray = view(.cleanupHands, t, other: true)
            let sign = try #require(tray.first { $0.size == [0.052, 0.124, 0.03] })
            #expect(sign.center.x < -0.9)
            #expect(!view(.cleanupHands, t).contains { $0.size == sign.size })
        }
    }
}
#endif
