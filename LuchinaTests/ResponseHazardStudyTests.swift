#if DEBUG
@testable import Luchina
import simd
import Testing

@Suite struct ResponseHazardStudyTests {
    @Test func theTipsMeetBeforeTheVerticalLift() throws {
        let start = VisualScene.tickLift.drawing(at: 0).parts
        let initial = try #require(start.first { $0.size.x == 0.376 })
        for frame in 0 ... 40 {
            let t = Float(frame) / 40
            let parts = VisualScene.tickLift.drawing(at: t).parts
            let tips = parts.filter { $0.size == [0.024, 0.046, 0.064] }
            let body = try #require(parts.first { $0.size == initial.size })
            let lift = body.center.y - initial.center.y
            try #require(tips.count == 2)
            #expect(body.center.x == initial.center.x && body.center.z == initial.center.z)
            #expect(body.rotation.vector == initial.rotation.vector)
            let gap = tips[1].center.x - tips[0].center.x - 0.024
            #expect(abs(tips[0].center.y - 0.328 - lift) < 0.0001)
            #expect(abs(tips[0].center.x + tips[1].center.x) < 0.0001)
            if t <= 0.38 { #expect(lift == 0) }
            if t >= 0.33 { #expect(abs(gap - 0.086) < 0.0001) }
            if frame == 40 { #expect(lift > 0.62) }
        }
    }

    @Test func aForwardLeanKeepsBothFeetOnTheFloor() throws {
        let start = VisualScene.forwardSeat.drawing(at: 0).parts
        let feet = start.filter { $0.shape == .turned(.outsole) }.map(\.center)
        try #require(feet.count == 2)
        let first = try #require(start.first { $0.shape == .turned(.face) })
        for frame in 0 ... 20 {
            let parts = VisualScene.forwardSeat.drawing(at: Float(frame) / 20).parts
            #expect(parts.filter { $0.shape == .turned(.outsole) }.map(\.center) == feet)
            let head = try #require(parts.first { $0.shape == .turned(.face) })
            #expect(head.rotation.act([0, 0, 1]).y <= 0)
            if frame == 20 {
                #expect(head.center.y < first.center.y && head.center.z > first.center.z + 0.32)
                #expect(parts.contains { $0.size.x == 0.058 && $0.tint == .leather && $0.size.y > 0.038 })
            }
        }
    }

    @Test func theTwoSearchLinesMoveInOrderAndLeaveTheRoomIntact() throws {
        let start = VisualScene.roomSurvey.drawing(at: 0).parts
        let middle = VisualScene.roomSurvey.drawing(at: 0.5).parts
        let end = VisualScene.roomSurvey.drawing(at: 1).parts
        let lines = start.indices.filter { start[$0].shape == .ball && start[$0].tint == .gold }
        try #require(lines.count == 2)
        let bed = lines[0]
        let shelf = lines[1]
        #expect(middle[bed].center == end[bed].center && end[bed].center.x > start[bed].center.x + 1.2)
        #expect(middle[shelf].center == start[shelf].center && end[shelf].center.x > start[shelf].center.x + 0.6)
        for i in start.indices where ![SceneTint.gold, .amber].contains(start[i].tint) {
            #expect(start[i].center == middle[i].center && middle[i].center == end[i].center)
        }
    }

    @Test func theBoltCannotEnterTheKeeperUntilTheDoorCloses() throws {
        for frame in 0 ... 30 {
            let t = Float(frame) / 30
            let parts = VisualScene.insideLatch.drawing(at: t).parts
            let panel = try #require(parts.first { $0.size.x == 1.06 })
            let bolt = try #require(parts.first { $0.tint == .gold })
            let keeper = try #require(parts.first { $0.size.x == 0.111 })
            let position = panel.rotation.inverse.act(bolt.center - panel.center)
            if t < 0.629 { #expect(abs(position.x - 0.262) < 0.0001) }
            if t > 0.55 { #expect(abs(panel.rotation.angle) < 0.0001) }
            if frame == 30 {
                #expect(bolt.center.x + bolt.size.y / 2 > keeper.center.x + keeper.size.x / 2)
                #expect(abs(bolt.center.y - keeper.center.y) < 0.0001)
            }
        }
    }
}
#endif
