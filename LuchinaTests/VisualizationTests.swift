@testable import Luchina
import simd
import Testing

@Suite struct VisualizationTests {
    private typealias Part = SceneDrawing.Part
    private let tolerance: Float = 0.0001

    private func samePose(_ a: [Part], _ b: [Part]) -> Bool {
        a.elementsEqual(b) { lhs, rhs in
            lhs.center == rhs.center && lhs.size == rhs.size && lhs.rotation.vector == rhs.rotation.vector
                && lhs.shape == rhs.shape && lhs.tint == rhs.tint
        }
    }

    private func valid(_ part: Part) -> Bool {
        for i in 0 ..< 3 {
            guard part.center[i].isFinite, part.size[i].isFinite, part.size[i] > 0 else { return false }
        }
        if case let .box(radius) = part.shape, !(0 ... part.size.min() / 2).contains(radius) { return false }
        return abs(simd_length(part.rotation.vector) - 1) < tolerance
    }

    @Test(arguments: VisualScene.allCases)
    func everyFrameReusesTheSameMeshSlotsAndCanBeReplayed(_ scene: VisualScene) {
        let start = scene.drawing(at: 0).parts
        let end = scene.drawing(at: 1).parts
        #expect(!start.isEmpty)
        #expect(!samePose(start, end))
        for i in 0 ... 20 {
            let t = Float(i) / 20
            let parts = scene.drawing(at: t).parts
            #expect(parts.map(\.shape) == start.map(\.shape), "Frame \(i)")
            #expect(parts.allSatisfy(valid), "Frame \(i)")
        }
        #expect(samePose(start, scene.drawing(at: 0).parts))
        #expect(samePose(start, scene.drawing(at: -1).parts))
        #expect(samePose(start, scene.drawing(at: .nan).parts))
        #expect(samePose(start, scene.drawing(at: .infinity).parts))
        #expect(samePose(end, scene.drawing(at: 2).parts))
    }

    @Test(arguments: VisualScene.allCases)
    func theHighlightDistinguishesMotionFromTheReference(_ scene: VisualScene) {
        let start = scene.drawing(at: 0).parts
        let layout = SceneLayout(scene)
        #expect(!layout.moving.isEmpty)
        #expect(layout.moving.count < start.count)
        for t: Float in [0.25, 0.5, 0.75, 1] {
            let parts = scene.drawing(at: t).parts
            for index in start.indices where !layout.moving.contains(index) {
                #expect(start[index].center == parts[index].center)
                #expect(start[index].size == parts[index].size)
                #expect(start[index].rotation.vector == parts[index].rotation.vector)
            }
        }
    }

    @Test func sightLineExtendsThePhoneEdgeWithoutMovingTheObserver() throws {
        for t: Float in [0, 0.25, 0.5, 0.75, 1] {
            let marks = VisualScene.height.drawing(at: t).parts.filter { $0.tint == .amber }
            let edge = try #require(marks.first { $0.shape == .cylinder && abs($0.size.y - 1.02) < tolerance })
            let target = try #require(marks.first { $0.shape == .ball })
            let axis = edge.rotation.act([0, 1, 0])
            let toTarget = simd_normalize(target.center - edge.center)
            #expect(simd_distance(edge.center, [-1.39, 1.05, 0]) < tolerance)
            #expect(simd_distance(axis, toTarget) < tolerance)
            if t == 0 { #expect(abs(target.center.y - 0.15) < tolerance) }
            if t == 1 { #expect(abs(target.center.y - 2.4) < tolerance) }
        }
    }

    @Test func theLensAndCellLeaveOppositeEndsOfTheFlashlight() throws {
        let start = VisualScene.flashlight.drawing(at: 0).parts
        let end = VisualScene.flashlight.drawing(at: 1).parts
        let lens = try #require(start.firstIndex { $0.tint == .water })
        let cell = try #require(start.firstIndex { $0.tint == .blue })
        try #require(start.count == end.count)
        #expect(end[lens].center.x < start[lens].center.x - 0.8)
        #expect(end[cell].center.x > start[cell].center.x + 0.9)
        for i in [lens, cell] {
            let delta = end[i].center - start[i].center
            #expect(delta.y == 0 && delta.z == 0)
        }
    }

    @Test func northAndTheNeedleStayFixedAsTheHousingTurns() throws {
        let start = VisualScene.compass.drawing(at: 0).parts
        let fixed = start.filter { $0.shape == .cylinder }
        let tab = try #require(start.firstIndex { $0.tint == .amber && $0.center.z > 1 })
        for t: Float in [0.25, 0.5, 1] {
            let parts = VisualScene.compass.drawing(at: t).parts
            try #require(parts.indices.contains(tab))
            #expect(samePose(fixed, parts.filter { $0.shape == .cylinder }))
            #expect(simd_distance(start[tab].center, parts[tab].center) > 0.2)
        }
    }

    @Test func theTwoMeetingMarkersRemainAtSeparateLandmarks() {
        func raisedPins(_ t: Float) -> [Float] {
            VisualScene.meeting.drawing(at: t).parts.filter { $0.tint == .amber && $0.size.y > 0.3 }.map(\.center.x)
        }
        let first = raisedPins(0)
        let last = raisedPins(1)
        #expect(first.count == 1 && first.allSatisfy { $0 < 0 })
        #expect(last.count == 1 && last.allSatisfy { $0 > 0 })
        #expect(raisedPins(0.5) == first + last)
    }

    @Test func theBottleSlidesOverTheBagBeforeItGoesInside() throws {
        func base(_ t: Float) throws -> V3 {
            let parts = VisualScene.backpack.drawing(at: t).parts
            let bottle = try #require(parts.first { $0.tint == .water && $0.shape == .cylinder })
            return bottle.center - V3(0, bottle.size.y / 2, 0)
        }
        let outside = try base(0)
        let above = try base(0.26)
        let packed = try base(1)
        #expect(outside.x < -1 && above.y > 1.5)
        #expect(abs(above.x - packed.x) < tolerance)
        #expect(abs(packed.y - 0.6) < tolerance)
    }

    @Test func theApartmentOpensWithoutMovingItsFurniture() throws {
        let closed = VisualScene.apartment.drawing(at: 0).parts
        let open = VisualScene.apartment.drawing(at: 1).parts
        let roof = try #require(closed.firstIndex { $0.tint == .blue && $0.size.x > 3 })
        try #require(open.indices.contains(roof))
        #expect(open[roof].center.y > closed[roof].center.y)
        #expect(open[roof].rotation.vector != closed[roof].rotation.vector)
        let seats = closed.filter { $0.tint == .clay }
        #expect(!seats.isEmpty && samePose(seats, open.filter { $0.tint == .clay }))
    }

    @Test func waterDropsDescendWithoutChangingTheirColor() {
        func drops(_ t: Float) -> [Float] {
            VisualScene.filter.drawing(at: t).parts.filter { $0.tint == .blue && $0.shape == .ball }.map(\.center.y)
        }
        let start = drops(0)
        let middle = drops(0.5)
        let end = drops(1)
        #expect(start.count == 5 && middle.count == start.count && end.count == start.count)
        #expect(zip(start, middle).allSatisfy { $0.0 > $0.1 })
        #expect(zip(middle, end).allSatisfy { $0.0 > $0.1 })
    }

    @Test func theFingersCurlWithoutChangingBoneLengths() {
        func bones(_ t: Float) -> [Part] {
            VisualScene.hand.drawing(at: t).parts.filter { $0.shape == .cylinder && $0.tint == .porcelain }
        }
        let extended = bones(0)
        #expect(extended.count == 15)
        for t: Float in [0.25, 0.5, 0.75, 1] {
            let pose = bones(t)
            #expect(pose.count == extended.count)
            for (before, after) in zip(extended, pose) {
                #expect(abs(before.size.y - after.size.y) < tolerance)
                if t == 1 { #expect(simd_distance(before.center, after.center) > 0.05) }
            }
        }
    }

    @Test func theFeetStayOnThePlatformAsTheBodyLowers() throws {
        let start = VisualScene.body.drawing(at: 0).parts
        let foot = start.filter { $0.tint == .ink && $0.center.y < 0.2 }
        let head = try #require(start.firstIndex { $0.center.y > 2.2 && $0.tint == .porcelain })
        #expect(foot.count == 2)
        for t: Float in [0.5, 1] {
            let pose = VisualScene.body.drawing(at: t).parts
            try #require(pose.indices.contains(head))
            #expect(samePose(foot, pose.filter { $0.tint == .ink && $0.center.y < 0.2 }))
            #expect(pose[head].center.y < start[head].center.y - 0.05)
        }
    }

    @Test func eachSideSupportsTheCaseUntilTheOtherPersonHasIt() throws {
        for t: Float in [0, 0.25, 0.5, 0.75, 1] {
            let parts = VisualScene.pair.drawing(at: t).parts
            let cargo = try #require(parts.first { $0.tint == .amber && $0.size.z > 0.6 })
            let palms = parts.filter { $0.size == [0.137, 0.212, 0.137] }
            #expect(palms.count == 4)
            for side: Float in [-1, 1] {
                let rail = cargo.center + V3(side * 0.34, 0, 0)
                let holding = (t - 0.5) * side >= 0
                for z: Float in [-0.293, 0.293] {
                    let grip = rail + V3(0, 0, z)
                    let touching = palms.contains { simd_distance($0.center, grip) < tolerance }
                    #expect(touching == holding)
                }
            }
        }
    }
}
