#if DEBUG
import simd
@testable import Luchina
import Testing

@Suite struct FireStudyTests {
    private typealias Part = SceneDrawing.Part
    private let person = V3(0.212, 0.255, 0.212)

    private func part(_ scene: VisualScene, _ time: Float, _ size: V3) throws -> Part {
        try #require(scene.drawing(at: time).parts.first { $0.visible && simd_distance($0.size, size) < 0.0001 })
    }

    @Test func onlyThePersonMovesThroughTheExit() throws {
        let hazards: [(VisualScene, V3)] = [
            (.panExit, [0.778, 0.194, 0.778]),
            (.ovenClosed, [1.115, 0.852, 0.037]),
            (.packExit, [0.833, 0.232, 0.521]),
        ]
        for (scene, size) in hazards {
            let initial = try part(scene, 0, size)
            var x: Float = 0
            for i in 0 ... 40 {
                let t = Float(i) / 40
                let fixed = try part(scene, t, size)
                let marker = try part(scene, t, person)
                #expect(fixed.center == initial.center && fixed.rotation.vector == initial.rotation.vector)
                #expect(marker.center.x >= x && marker.center.z == 0.26)
                x = marker.center.x
                if scene == .panExit {
                    let water = scene.drawing(at: t).parts.filter { $0.visible && $0.tint == .water }
                    #expect(water.count == 1 && water.first?.center == [-0.471, 1.111, -0.385])
                }
            }
            #expect(x > 1.7)
        }
    }

    @Test func bothOccupantsMoveAwayFromTraffic() throws {
        var z: Float = -0.1
        for i in 0 ... 40 {
            let parts = VisualScene.vehicleExit.drawing(at: Float(i) / 40).parts
            let people = parts.filter { $0.visible && $0.size == person }
            try #require(people.count == 2)
            #expect(people.allSatisfy { $0.center.z >= z })
            z = people[0].center.z
        }
        #expect(z > 1.4)
    }

    @Test func theTowelMeetsTheClosedDoorAndTheLightStaysBehindGlass() throws {
        let fabric = V3(1.919, 0.168, 0.302)
        let door = V3(1.868, 2.169, 0.109)
        let shut = try part(.sealDoor, 1, door)
        let towel = try part(.sealDoor, 1, fabric)
        let gap = towel.center.z - towel.size.z / 2 - shut.center.z - shut.size.z / 2
        #expect(abs(gap) < 0.001)
        #expect(towel.center.y + towel.size.y / 2 > shut.center.y - shut.size.y / 2)
        for i in 0 ... 40 {
            let t = Float(i) / 40
            let panel = try part(.sealDoor, t, door)
            let strip = try part(.sealDoor, t, fabric)
            if strip.center.z < 0.91 { #expect(panel.center == shut.center) }
            let outerCorner = panel.center + panel.rotation.act(panel.size * [0.5, 0, 0.5])
            #expect(outerCorner.z < strip.center.z - strip.size.z / 2)
            let light = try part(.windowSignal, t, [0.306, 0.023, 0.306])
            let glass = try part(.windowSignal, t, [2.713, 1.733, 0.025])
            #expect(light.center.z + light.size.y / 2 < glass.center.z - glass.size.z / 2)
        }
    }

    @Test func indoorCirculationStartsOnlyAfterTheOutsideIntakeCloses() throws {
        for i in 0 ... 40 {
            let t = Float(i) / 40
            let damper = try part(.recirculation, t, [0.88, 0.806, 0.064])
            #expect(damper.center == [-0.663, 0.406, 0])
            let flow = VisualScene.recirculation.drawing(at: t).parts.filter { $0.visible && $0.tint == .sky }
            if t <= 0.5 { #expect(flow.isEmpty) }
            if t > 0.55 {
                #expect(flow.count == 8 && flow.allSatisfy { $0.center.x > 0 })
                #expect(abs(damper.rotation.act([1, 0, 0]).z) > 0.999)
            }
        }
        let blades = V3(0.085, 0.028, 0.204)
        let first = try part(.smokeRoom, 0, blades)
        let last = try part(.smokeRoom, 1, blades)
        #expect(first.center != last.center)
    }

    @Test func theFlamesGoOutDuringTheRoll() throws {
        let hip = V3(0.515, 0.302, 0.368)
        let standing = try part(.stopDropRoll, 0.15, hip)
        let down = try part(.stopDropRoll, 0.495, hip)
        let left = try part(.stopDropRoll, 0.62, hip)
        let right = try part(.stopDropRoll, 0.87, hip)
        #expect(standing.center.y > 1 && down.center.y < 0.25)
        #expect(left.center.x < -0.3 && right.center.x > 0.3)
        for t: Float in [0, 0.15, 0.495, 0.62, 1] {
            let flame = VisualScene.stopDropRoll.drawing(at: t).parts.contains { $0.visible && $0.tint == .gold }
            #expect(flame == (t < 1))
        }
    }
}
#endif
