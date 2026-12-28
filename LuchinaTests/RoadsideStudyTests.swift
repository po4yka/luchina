#if DEBUG
@testable import Luchina
import simd
import Testing

@Suite struct RoadsideStudyTests {
    private typealias Part = SceneDrawing.Part

    private func parts(_ scene: VisualScene, _ t: Float, _ other: Bool = false) -> [Part] {
        scene.drawing(at: t, alternate: other).parts.filter(\.visible)
    }

    private func marker(_ scene: VisualScene, _ t: Float, _ alternate: Bool) throws -> Float {
        try #require(parts(scene, t, alternate).first { $0.tint == .blue && $0.size == V3(repeating: 0.18) }).center.x
    }

    @Test func aHazardFreezesTheApproachAndAnUncertainPathFreezesTheRetreat() throws {
        for scene in [VisualScene.crashPerimeter, .fieldRetreat] {
            let initial = try marker(scene, 0, false)
            let direction: Float = scene == .fieldRetreat ? -1 : 1
            var previous: Float = 0
            for i in 0 ... 40 {
                let t = Float(i) / 40
                let moved = try (marker(scene, t, false) - initial) * direction
                let blocked = try marker(scene, t, true)
                #expect(blocked == initial)
                #expect(moved >= previous)
                previous = moved
            }
            #expect(previous > 1.5)
        }
    }

    @Test func bothShaftsStopBeforeTheLidMovesAndTheGlovesRise() throws {
        func blades(_ t: Float) -> [V3] { parts(.crashIgnition, t).filter { $0.tint == .gold }.map(\.center) }
        let final = blades(1)
        try #require(final.count == 2)
        #expect(blades(0.4)[0] == final[0])
        #expect(blades(0.4)[1] != final[1])
        #expect(blades(0.566) == final)
        func lid(_ t: Float) throws -> Part {
            try #require(parts(.crashIgnition, t).first { $0.size == [1.191, 0.065, 0.675] })
        }
        let closed = try lid(0)
        let before = try lid(0.566)
        let open = try lid(0.81)
        #expect(before.center == closed.center && open.center.y > before.center.y + 0.27)
        let axis = V3(0, 0.027, 0.332)
        #expect(simd_distance(closed.center - axis, open.center - open.rotation.act(axis)) < 0.0001)
        #expect(parts(.crashIgnition, 1, true).allSatisfy { $0.tint != .sky && $0.tint != .teal })
        #expect(parts(.crashIgnition, 1).contains { $0.tint == .sky && $0.center.y > 0.5 })
    }

    @Test func theReportCountsCarsAndTheHelmetIsIndependentOfTheFire() {
        for other in [false, true] {
            let report = parts(.crashReport, 1, other)
            let cars = report.filter { $0.size == [1.169, 0.255, 0.601] }
            let marks = report.filter { $0.tint == .sky && $0.center.y > 0.2 }
            #expect(cars.count == (other ? 3 : 2) && cars.count == marks.count)
            let arrows = report.filter { $0.tint == .blue && $0.size.y < 0.3 }
            #expect(arrows.count == 4)
            #expect(arrows.allSatisfy { ($0.rotation.act([0, 1, 0]).x > 0) == other })
            let rider = parts(.crashCabin, 0).filter { $0.center.x > 0.65 }
            #expect(rider.contains { $0.tint == .amber })
            for frame in 0 ... 20 {
                let cabin = parts(.crashCabin, Float(frame) / 20, other)
                #expect(rider.allSatisfy { r in cabin.contains { $0.size == r.size && $0.center == r.center } })
            }
        }
    }

    @Test func supportStaysFixedWhenTheHelperListensOrReleasesTheCover() {
        for scene in [VisualScene.crashResponse, .crashCover] {
            for i in 0 ... 40 {
                let frame = parts(scene, Float(i) / 40)
                let pads = frame.filter { $0.tint == .rubber && $0.size.y == 0.022 }
                #expect(pads.count == 2)
                for pad in pads {
                    #expect(frame.contains { $0.size == V3(repeating: 0.208) && $0.center.x == pad.center.x
                        && $0.center.z == pad.center.z && abs($0.center.y - 0.104 - pad.size.y) < 0.0001 })
                }
                for (diameter, length): (Float, Float) in [(0.202, 0.538), (0.145, 0.411)] {
                    let links = frame.filter { $0.size.x == diameter && $0.size.z == diameter }
                    #expect(links.count == 4 && links.allSatisfy { abs($0.size.y - length) < 0.0001 })
                }
            }
        }
        let cloth = parts(.crashCover, 0.59).filter { $0.tint == .sage }
        #expect(cloth.count == 5)
        #expect(parts(.crashCover, 1).filter { $0.tint == .sage }.map(\.center) == cloth.map(\.center))
        let reply = parts(.crashResponse, 1, true)
        let listen = parts(.crashResponse, 1)
        #expect(reply.contains { $0.center.x == -0.789 && $0.center.y > 0.65 })
        #expect(listen.contains { abs($0.center.x + 0.757) < 0.0001 && abs($0.center.y - 0.305) < 0.0001 })
    }

    @Test func sidePadsNeverCrossTheObjectAndDirectPressureRequiresItsAbsence() throws {
        let size = V3(0.099, 0.441, 0.148)
        for i in 0 ... 40 {
            let t = Float(i) / 40
            let frame = parts(.crashDressing, t)
            let pads = frame.filter { $0.size == [0.27, 0.07, 0.396] }
            #expect(pads.count == 8 && pads.allSatisfy { abs($0.center.x) - 0.135 > 0.07 })
            #expect(frame.contains { $0.size == size && $0.center.x == 0 })
            #expect(!parts(.crashDressing, t, true).contains { $0.size == size })
        }
        func middle(_ t: Float) throws -> Part {
            try #require(parts(.crashDressing, t, true).first { $0.size.x == 0.578 && $0.center.z == 0 })
        }
        let contact = try middle(0.65)
        let pressed = try middle(1)
        #expect(pressed.size.y < contact.size.y)
        #expect(abs((contact.center.y - pressed.center.y) - (contact.size.y - pressed.size.y) / 2) < 0.0001)
    }

    @Test(arguments: [VisualScene.fieldVoice, .fieldStop, .fieldSurvey, .fieldHelp, .fieldBoundaries])
    func theObserverNeverWalksToTheHazard(_ scene: VisualScene) {
        let start = parts(scene, 0)
        let feet = start.filter { $0.size == [0.096, 0.058, 0.128] || $0.shape == .turned(.outsole) }
        #expect(feet.count >= 2)
        for i in 1 ... 20 {
            let frame = parts(scene, Float(i) / 20)
            #expect(feet.allSatisfy { foot in frame.contains { $0.size == foot.size && $0.center == foot.center } })
        }
    }

    @Test func aWarningStopsTheCarBeforeTheSignWithoutUsingTheVerge() {
        for i in 0 ... 40 {
            let wheels = parts(.fieldVerge, Float(i) / 40, true).filter { $0.tint == .rubber }
            #expect(wheels.count == 4)
            #expect(wheels.allSatisfy { $0.center.x + 0.13 < 0.305 && abs($0.center.z - 0.215) < 0.4 })
        }
    }
}
#endif
