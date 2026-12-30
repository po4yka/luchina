@testable import Luchina
import simd
import Testing

@Suite struct VisualizationTests {
    private typealias Part = SceneDrawing.Part
    private let tolerance: Float = 0.0001

    private func samePose(_ a: [Part], _ b: [Part]) -> Bool {
        a.elementsEqual(b) { lhs, rhs in
            lhs.center == rhs.center && lhs.size == rhs.size && lhs.rotation.vector == rhs.rotation.vector
                && lhs.shape == rhs.shape && lhs.tint == rhs.tint && lhs.visible == rhs.visible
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
    func stepMarksFollowTheStillPoses(_ scene: VisualScene) {
        var playback = ScenePlayback(scene.keyPoses())
        let count = (scene.keyPoses() ?? SceneKeyPose.uniform).count
        let marks = playback.marks(count)
        #expect(marks == marks.sorted() && Set(marks).count == count)
        for step in 0 ..< count {
            playback.seek(marks[step])
            #expect(playback.step == step)
        }
    }

    @Test(arguments: VisualScene.allCases)
    func everyFrameReusesTheSameMeshSlotsAndCanBeReplayed(_ scene: VisualScene) {
        let start = scene.drawing(at: 0).parts
        let end = scene.drawing(at: 1).parts
        #expect(!start.isEmpty)
        #expect(!samePose(start, end) || !SceneLayout(scene).movingPeople.isEmpty)
        for i in 0 ... 20 {
            let t = Float(i) / 20
            let parts = scene.drawing(at: t).parts
            #expect(parts.map(\.shape) == start.map(\.shape), "Frame \(i)")
            #expect(parts.allSatisfy(valid), "Frame \(i)")
            if scene.comparison != nil {
                let other = scene.drawing(at: t, alternate: true).parts
                #expect(other.map(\.shape) == start.map(\.shape))
                #expect(other.map(\.tint) == start.map(\.tint))
                #expect(other.allSatisfy(valid))
            }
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
        #expect(!layout.moving.isEmpty || !layout.movingPeople.isEmpty)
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
            let dial = try #require(marks.first { $0.size.x == 0.126 })
            let index = dial.center - edge.center
            #expect(simd_distance(SIMD2(index.x, index.y), 0.82 * SIMD2(axis.x, axis.y)) < tolerance)
            #expect(simd_distance(edge.center, [-1.39, 1.05, 0]) < tolerance)
            #expect(simd_distance(axis, toTarget) < tolerance)
            if t == 0 { #expect(abs(target.center.y - 0.15) < tolerance) }
            if t == 1 { #expect(abs(target.center.y - 2.4) < tolerance) }
        }
    }

    @Test func theLensAndCellLeaveOppositeEndsOfTheFlashlight() throws {
        let start = VisualScene.flashlight.drawing(at: 0).parts
        let end = VisualScene.flashlight.drawing(at: 1).parts
        let lens = try #require(start.firstIndex { $0.tint == .glass })
        let cell = try #require(start.firstIndex { $0.tint == .blue })
        try #require(start.count == end.count)
        #expect(end[lens].center.x < start[lens].center.x - 0.8)
        #expect(end[cell].center.x > start[cell].center.x + 0.9)
        let gasket = try #require(end.first { $0.tint == .rubber && $0.size.x == 0.924 })
        #expect(gasket.center.x > end[lens].center.x)
        #expect(gasket.center.y == end[lens].center.y && gasket.center.z == end[lens].center.z)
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

    @Test func waterRisesOnlyAfterTheFirstDropReachesTheBowl() throws {
        var lastDepth: Float = 0
        var lastCount = 5
        var sawRipple = false
        for frame in 0 ... 64 {
            let parts = VisualScene.filter.drawing(at: Float(frame) / 64).parts.filter(\.visible)
            let pool = try #require(parts.first { $0.shape == .cylinder && $0.tint == .blue })
            let surface = pool.center.y + pool.size.y / 2
            let drops = parts.filter { $0.tint == .blue && $0.shape == .ball }
            #expect(drops.count <= lastCount && pool.size.y >= lastDepth)
            #expect(drops.allSatisfy { $0.center.y - $0.size.y / 2 >= surface - tolerance })
            if frame <= 32 { #expect(pool.size.y == 0.077 && drops.count == 5) }
            for ring in parts where ring.tint == .sky && ring.center.y < 0 {
                #expect(abs(ring.center.y - surface) < 0.005)
                sawRipple = true
            }
            lastDepth = pool.size.y
            lastCount = drops.count
        }
        #expect(sawRipple && lastCount == 0 && lastDepth > 0.11)
    }

    @Test func theBagFrontAndDoorStayOnTheirHinges() throws {
        let doorPivot = V3(-0.342, 0.728, 0.18)
        let seam = V3(0, 0.26, 0.478)
        for frame in 0 ... 32 {
            let t = Float(frame) / 32
            let bag = VisualScene.backpack.drawing(at: t).parts
            let front = try #require(bag.first { $0.tint == .teal && $0.size.x == 1.72 })
            let expected = seam + front.rotation.act(V3(0, 0.712, 0.37) - seam)
            #expect(simd_distance(front.center, expected) < tolerance)
            if frame == 16 { #expect(front.rotation.angle > 0.78) }
            if frame == 0 || frame == 32 { #expect(front.rotation.angle < tolerance) }
            let room = VisualScene.apartment.drawing(at: t).parts
            let door = try #require(room.first { $0.tint == .wood && $0.size.y == 1.018 })
            #expect(simd_distance(door.center - door.rotation.act([0, 0, 0.28]), doorPivot) < tolerance)
            if frame <= 16 { #expect(door.rotation.angle < tolerance) }
            if frame == 32 { #expect(door.rotation.angle > 1.45) }
        }
    }

    @Test(arguments: [VisualScene.hand, .body, .pair])
    func jointViewsKeepTheSameFrameAndStableMeshSlots(_ scene: VisualScene) {
        #expect(VisualScene.allCases.filter(\.hasJointView) == [.hand, .body, .pair])
        let layout = SceneLayout(scene)
        let start = scene.drawing(at: 0, showsJoints: true).parts
        #expect(!layout.movingJoints.isEmpty && layout.movingJoints.isSubset(of: start.indices))
        for i in (0 ... 32).reversed() {
            let t = Float(i) / 32
            let diagram = scene.drawing(at: t, showsJoints: true)
            #expect(diagram.contacts == scene.drawing(at: t).contacts)
            let parts = diagram.parts
            #expect(parts.map(\.shape) == start.map(\.shape))
            #expect(parts.allSatisfy(valid))
            #expect(parts.enumerated().allSatisfy { index, part in
                let initial = start[index]
                return layout.movingJoints.contains(index) || (initial.center == part.center && initial.size == part.size
                    && initial.rotation.vector == part.rotation.vector && initial.visible == part.visible)
            })
            if i == 0 { #expect(samePose(start, parts)) }
        }
    }

    @Test func theHandDiagramFollowsTheSameFifteenMovingSegments() throws {
        for frame in 0 ... 32 {
            let t = Float(frame) / 32
            let surface = VisualScene.hand.drawing(at: t).parts.filter {
                guard case .turned = $0.shape else { return false }
                return $0.tint == .skin && $0.size.x < 0.31
            }
            let diagram = VisualScene.hand.drawing(at: t, showsJoints: true).parts
            let bones = diagram.filter { $0.tint == .bone && $0.shape != .ball }
            try #require(bones.count == 19 && surface.count == 15)
            #expect(diagram.filter { $0.tint == .bone && $0.shape == .ball }.count == 8)
            #expect(diagram.filter { $0.tint == .teal }.count == 5)
            #expect(diagram.filter { $0.tint == .amber }.count == 14)
            // Exclude the four metacarpals covered by the palm. The thumb has its own mobile base.
            let moving = bones.indices.filter { $0 >= 16 || $0 % 4 != 0 }.map { bones[$0] }
            #expect(zip(surface, moving).allSatisfy { skin, link in
                skin.center == link.center && skin.rotation.vector == link.rotation.vector && skin.size.y == link.size.y
            })
        }
    }

    @Test(arguments: [VisualScene.body, .pair])
    func jointCentersFollowTheClothedLimbsAndPlantedFeet(_ scene: VisualScene) throws {
        let sides = scene == .body ? 2 : 4
        func soles(_ parts: [Part]) -> [Part] { parts.filter { $0.tint == .rubber && $0.center.y < 0.2 } }
        let fixed = soles(scene.drawing(at: 0).parts)
        try #require(fixed.count == sides)
        for frame in 0 ... 32 {
            let t = Float(frame) / 32
            let diagram = scene.drawing(at: t, showsJoints: true).parts
            let surface = scene.drawing(at: t).parts
            #expect(samePose(fixed, soles(diagram)))
            func centers(_ width: Float) -> [V3] {
                diagram.filter { $0.shape == .ball && $0.size == V3(repeating: width) }.map(\.center)
            }
            func check(_ a: Float, _ b: Float, width: Float, length: Float) throws {
                let from = centers(a), to = centers(b)
                let limbs = surface.filter { $0.size.x == width && $0.size.z == width }
                try #require(from.count == sides && to.count == sides && limbs.count == sides)
                for i in 0 ..< sides {
                    #expect(abs(simd_distance(from[i], to[i]) - length) < tolerance)
                    #expect((from[i] + to[i]) / 2 == limbs[i].center)
                }
            }
            try check(0.129, 0.122, width: 0.269, length: simd_length(V3(0.57, 0.044, 0)))
            try check(0.122, 0.098, width: 0.207, length: 0.553)
            try check(0.128, 0.095, width: AdultFigure.sleeve, length: AdultFigure.upperArm)
            try check(0.095, 0.072, width: AdultFigure.forearmWidth, length: AdultFigure.forearm)
        }
    }

    @Test func theFingersCurlWithoutChangingBoneLengths() throws {
        func bones(_ t: Float) -> [Part] {
            VisualScene.hand.drawing(at: t).parts.filter { part in
                guard case .turned = part.shape else { return false }
                return part.tint == .skin && part.size.x < 0.31
            }
        }
        let extended = bones(0)
        try #require(extended.count == 15)
        for t: Float in [0.25, 0.5, 0.75, 1] {
            let pose = bones(t)
            try #require(pose.count == extended.count)
            for (i, bone) in pose.enumerated() {
                #expect(abs(extended[i].size.y - bone.size.y) < tolerance)
                if t == 1 { #expect(simd_distance(extended[i].center, bone.center) > 0.05) }
                if i % 3 != 0 {
                    let parent = pose[i - 1]
                    let tip = parent.center + parent.rotation.act([0, parent.size.y / 2, 0])
                    let base = bone.center - bone.rotation.act([0, bone.size.y / 2, 0])
                    #expect(simd_distance(base, tip) < tolerance)
                }
            }
        }
        let moving = bones(0.15)
        try #require(moving.count == extended.count)
        #expect(moving[0].center == extended[0].center)
        #expect(moving[9].center != extended[9].center)
        func base(_ bone: Part) -> V3 { bone.center - bone.rotation.act([0, bone.size.y / 2, 0]) }
        let closed = bones(1)
        #expect(simd_distance(base(closed[0]), base(extended[0])) < tolerance)
        #expect(base(closed[9]).z > base(extended[9]).z + 0.06)
    }

    @Test func theFeetStayOnThePlatformAsTheBodyLowers() throws {
        let start = VisualScene.body.drawing(at: 0).parts
        let soles = start.filter { $0.tint == .rubber && $0.center.y < 0.2 }
        let head = try #require(start.firstIndex { $0.center.y > 2.2 && $0.tint == .skin && $0.size.y > 0.33 })
        let hands = start.filter { $0.tint == .skin && $0.size.x == 0.133 }
        #expect(soles.count == 2)
        #expect(hands.count == 2)
        for t: Float in [0.5, 1] {
            let pose = VisualScene.body.drawing(at: t).parts
            try #require(pose.indices.contains(head))
            #expect(samePose(soles, pose.filter { $0.tint == .rubber && $0.center.y < 0.2 }))
            #expect(pose[head].center.y < start[head].center.y - 0.05)
            let raised = pose.filter { $0.tint == .skin && $0.size.x == 0.133 }
            #expect(raised.count == hands.count)
            #expect(zip(hands, raised).allSatisfy { $0.1.center.z > $0.0.center.z + 0.25 })
        }
    }

    @Test func openThumbsExtendAlongTheFingersAsTheArmsRise() throws {
        for frame in 0 ... 24 {
            let parts = VisualScene.body.drawing(at: Float(frame) / 24).parts
            let palms = parts.filter { $0.tint == .skin && $0.size.x == 0.133 }
            let thumbs = parts.filter { $0.tint == .skin && $0.size.x == 0.039 }
            try #require(palms.count == 2 && thumbs.count == 2)
            for (palm, thumb) in zip(palms, thumbs) {
                let along = palm.rotation.act([0, 1, 0])
                let axis = thumb.rotation.act([0, 1, 0])
                #expect(simd_dot(along, axis) > 0.7)
            }
        }
    }

    @Test func theElbowsBendWithoutStretchingTheArms() throws {
        func armLengths(_ t: Float) -> [Float] {
            VisualScene.pair.drawing(at: t).parts.filter {
                ($0.tint == .skin && $0.size.x == AdultFigure.forearmWidth)
                    || (($0.tint == .teal || $0.tint == .blue) && $0.size.x == AdultFigure.sleeve)
            }.map(\.size.y)
        }
        let lengths = armLengths(0)
        try #require(lengths.count == 8)
        for frame in 1 ... 40 {
            let pose = armLengths(Float(frame) / 40)
            #expect(pose.count == lengths.count)
            #expect(zip(lengths, pose).allSatisfy { abs($0.0 - $0.1) < tolerance })
        }
    }

    @Test func eachSideSupportsTheCaseUntilTheOtherPersonHasIt() throws {
        var sharedHeights: [Float] = []
        for frame in 0 ... 100 {
            let t = Float(frame) / 100
            let parts = VisualScene.pair.drawing(at: t).parts
            let cargo = try #require(parts.first { $0.tint == .amber && $0.size.z > 0.6 })
            let shared = (47 ... 53).contains(frame)
            if shared { sharedHeights.append(cargo.center.y) }
            let rails = parts.filter { $0.shape == .cylinder && $0.tint == .rubber && $0.size.y > 0.7 }
            let fingers = parts.filter { $0.tint == .skin && $0.size.x == 0.03 }
            let thumbs = parts.filter { $0.tint == .skin && $0.size.x == 0.034 }
            #expect(rails.count == 2 && fingers.count == 48 && thumbs.count == 4)
            let diagram = VisualScene.pair.drawing(at: t, showsJoints: true).parts
            let links = diagram.filter {
                guard case .turned = $0.shape else { return false }
                return $0.tint == .bone && $0.size.x == 0.03
            }
            #expect(links.count == fingers.count)
            #expect(zip(fingers, links).allSatisfy { a, b in
                a.center == b.center && a.size == b.size && a.rotation.vector == b.rotation.vector
            })
            #expect(samePose(rails, diagram.filter { $0.shape == .cylinder && $0.tint == .rubber && $0.size.y > 0.7 }))
            for rail in rails {
                let offset = rail.center.x - cargo.center.x
                #expect(abs(abs(offset) - 0.34) < tolerance)
                #expect(abs(rail.center.y - cargo.center.y) < tolerance)
                let holding = (t - 0.5) * offset >= 0
                for side: Float in [-1, 1] {
                    let touching = fingers.filter { bone in
                        let d = bone.center - rail.center
                        guard d.z * side > 0, abs(d.z) < rail.size.y / 2 else { return false }
                        let radial = V3(d.x, d.y, 0)
                        let radius = (rail.size.x + bone.size.x) / 2
                        let tangent = simd_dot(radial, bone.rotation.act([0, 1, 0]))
                        return abs(simd_length(radial) - radius) < tolerance && abs(tangent) < tolerance
                    }
                    // Four fingers with three contact surfaces per hand throughout the load transfer.
                    if holding || shared {
                        #expect(touching.count == 12)
                        // The thumb closes on top of the rail, opposite the palm.
                        let opposed = thumbs.filter { thumb in
                            let delta = thumb.center - rail.center
                            return delta.z * side > 0 && abs(delta.z) < rail.size.y / 2
                                && abs(delta.x) < 0.059 / 2
                                && abs(delta.y - (rail.size.x + thumb.size.x) / 2) < 0.001
                        }
                        #expect(opposed.count == 1)
                    }
                    if !holding && (frame % 25 == 0) { #expect(touching.isEmpty) }
                }
            }
        }
        #expect(zip(sharedHeights, sharedHeights.dropFirst()).allSatisfy { $0 > $1 })
    }
}
