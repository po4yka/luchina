#if DEBUG
import simd
@testable import Luchina
import Testing

@Suite struct GroundBodyStudyTests {
    private typealias Part = SceneDrawing.Part
    private let sole = V3(0.181, 0.398, 0.058)
    private let palm = V3(0.133, 0.131, 0.068)
    private let knee = V3(repeating: 0.208)
    private let hip = V3(0.515, 0.302, 0.368)
    private let head = V3(0.289, 0.362, 0.345)
    private let tolerance: Float = 0.0001

    private func centers(_ parts: [Part], _ size: V3) -> [V3] {
        parts.filter { $0.size == size }.map(\.center)
    }

    @Test(arguments: [VisualScene.aftershockHold, .faceCoverDrop, .coveredRoll, .quakeDrop, .tableGrip,
                      .smokeCrawl, .soleShuffle, .sillJump, .landingShuffle, .restAfterFall, .rollToSupport,
                      .riseToSeat, .householdDrill])
    func theUpperAndLowerLinksKeepTheirLengths(_ scene: VisualScene) throws {
        for i in 0 ... 64 {
            let parts = scene.drawing(at: Float(i) / 64).parts
            for (width, length): (Float, Float) in [(AdultFigure.sleeve, AdultFigure.upperArm + 0.123), (AdultFigure.forearmWidth, AdultFigure.forearm + 0.041), (0.269, 0.721), (0.207, 0.634)] {
                let links = parts.filter { $0.size.x == width && $0.size.z == width }
                try #require(links.count == (scene == .householdDrill ? 4 : 2))
                #expect(links.allSatisfy { abs($0.size.y - length) < tolerance })
            }
        }
    }

    @Test func theDropEndsOnBothPalmsAndKnees() throws {
        let parts = VisualScene.quakeDrop.drawing(at: 1).parts
        for (size, height): (V3, Float) in [(palm, 0.043), (knee, 0.104)] {
            let pair = centers(parts, size)
            try #require(pair.count == 2)
            #expect(pair.allSatisfy { abs($0.y - height) < tolerance })
        }
    }

    @Test(arguments: [VisualScene.tableGrip, .aftershockHold, .householdDrill])
    func theHandMovesWithThePostWhileTheKneesStayDown(_ scene: VisualScene) throws {
        let first = scene == .tableGrip ? 33 : scene == .householdDrill ? 96 : 52
        let planted = centers(scene.drawing(at: 1).parts, knee)
        for i in first ... 100 {
            let parts = scene.drawing(at: Float(i) / 100).parts
            let posts = centers(parts, [0.132, 0.168, 0.132])
            try #require(posts.count == (scene == .householdDrill ? 2 : 1))
            for post in posts {
                let grip = post + V3(-0.093, 0, -0.054)
                #expect(centers(parts, palm).contains { simd_distance($0, grip) < tolerance })
            }
            #expect(centers(parts, knee) == planted)
        }
    }

    @Test func theHeadClearsTheEdgeBeforeTheGrip() throws {
        for i in 0 ... 64 {
            let parts = VisualScene.aftershockHold.drawing(at: Float(i) / 128).parts
            let top = try #require(parts.first { $0.size == [1.539, 0.107, 0.728] })
            let skull = try #require(centers(parts, head).first)
            let gap = simd_max(abs(skull - top.center) - top.size / 2, .zero)
            #expect(simd_length(gap) > 0.208)
        }
    }

    @Test func afterStoppingBothFeetStayPlanted() {
        let rest = centers(VisualScene.strideStop.drawing(at: 1).parts, sole)
        #expect(rest.count == 4 && rest.allSatisfy { abs($0.y - sole.z / 2) < tolerance })
        for i in 41 ... 100 {
            #expect(centers(VisualScene.strideStop.drawing(at: Float(i) / 100).parts, sole) == rest)
        }
    }

    @Test func bothHandsKeepTheirPositionRelativeToTheFace() throws {
        let end = VisualScene.faceCoverDrop.drawing(at: 1).parts
        func localHands(_ parts: [Part]) throws -> [V3] {
            let skull = try #require(parts.first { $0.size == head })
            return centers(parts, palm).map { skull.rotation.inverse.act($0 - skull.center) }
        }
        let reference = try localHands(end)
        try #require(reference.count == 2)
        for i in 0 ... 60 {
            let parts = VisualScene.coveredRoll.drawing(at: Float(i) / 60).parts
            let hands = try localHands(parts)
            #expect(zip(reference, hands).allSatisfy { simd_distance($0, $1) < tolerance })
        }
    }

    @Test func theCrawlKeepsADiagonalSupportAndTheFaceBelowTheSmoke() throws {
        for i in 0 ... 96 {
            let parts = VisualScene.smokeCrawl.drawing(at: Float(i) / 96).parts
            let hands = centers(parts, palm)
            let knees = centers(parts, knee)
            let face = try #require(centers(parts, head).first)
            try #require(hands.count == 2 && knees.count == 2)
            #expect(face.y + 0.192 < 0.892)
            #expect((hands[0].y < 0.044 && knees[1].y < 0.105) || (hands[1].y < 0.044 && knees[0].y < 0.105))
        }
    }

    @Test(arguments: [VisualScene.soleShuffle, .landingShuffle])
    func neitherSoleLiftsAndOnlyOneMovesAtATime(_ scene: VisualScene) throws {
        var old = centers(scene.drawing(at: 0).parts, sole)
        var stride: Float = 0
        for i in 1 ... 120 {
            let feet = centers(scene.drawing(at: Float(i) / 120).parts, sole)
            try #require(feet.count == 2 && old.count == 2)
            #expect(feet.allSatisfy { abs($0.y - 0.029) < tolerance })
            stride = max(stride, abs(feet[0].z - feet[1].z))
            #expect(zip(old, feet).contains { simd_distance($0, $1) < 0.002 })
            #expect(zip(old, feet).allSatisfy { $0.z <= $1.z })
            old = feet
        }
        // The heel comes level with the toe of the other foot, and no further.
        #expect(abs(stride - sole.y) < 0.005)
        #expect(abs(old[0].z - old[1].z) < tolerance)
    }

    @Test func bothFeetClearTheSillBeforeEitherLands() throws {
        for i in 0 ... 100 {
            let pose = VisualScene.sillJump.drawing(at: Float(i) / 100).parts
            let pelvis = try #require(pose.first { $0.size == hip })
            let hands = centers(pose, palm)
            try #require(hands.count == 2)
            for hand in hands {
                let local = pelvis.rotation.inverse.act(hand - pelvis.center)
                #expect(abs(local.x) < 0.18 && local.y > 0.46 && local.y < 0.64)
                #expect(local.z > 0.21 && local.z < 0.30)
            }
            let feet = centers(pose, sole)
            try #require(feet.count == 2)
            #expect(feet[0].y == feet[1].y && feet[0].z == feet[1].z)
            if i == 50 { #expect(feet[0].y > 0.441) }
            if feet[0].y < 0.441 - tolerance { #expect(feet[0].z - 0.199 > -0.033) }
        }
        let landed = centers(VisualScene.sillJump.drawing(at: 1).parts, sole)
        let next = centers(VisualScene.landingShuffle.drawing(at: 0).parts, sole)
        #expect(zip(landed, next).allSatisfy { simd_distance($0, $1) < tolerance })
    }

    @Test func theCheckDoesNotMoveThePersonAndTheSeparateRiseEndsOnTheSeat() throws {
        let first = VisualScene.restAfterFall.drawing(at: 0).parts
        for i in 0 ... 30 {
            let parts = VisualScene.restAfterFall.drawing(at: Float(i) / 30).parts
            for size in [hip, head, palm, knee, sole] {
                #expect(centers(parts, size) == centers(first, size))
            }
        }
        let grip = try #require(centers(VisualScene.rollToSupport.drawing(at: 1).parts, palm).first)
        for i in 0 ... 62 {
            let hands = centers(VisualScene.riseToSeat.drawing(at: Float(i) / 100).parts, palm)
            #expect(hands.contains { simd_distance($0, grip) < tolerance })
        }
        for i in 63 ... 100 {
            let feet = centers(VisualScene.riseToSeat.drawing(at: Float(i) / 100).parts, sole)
            #expect(feet.contains { abs($0.y - 0.029) < tolerance })
        }
        let parts = VisualScene.riseToSeat.drawing(at: 1).parts
        let seat = try #require(parts.first { $0.size == [0.701, 0.112, 0.802] })
        let end = try #require(centers(parts, hip).first)
        #expect(abs(end.y - 0.151 - seat.center.y - 0.056) < 0.002)
        #expect(abs(end.x - seat.center.x) < 0.1)
    }
}
#endif
