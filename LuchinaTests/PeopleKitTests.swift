import CoreGraphics
import RealityKit
import simd
@testable import Luchina
import Testing

@Suite struct PeopleKitTests {
    private static let pilots: [(VisualScene, Bool)] = [
        (.riseToSeat, false), (.exitRehearsal, false), (.iceLip, false), (.iceLip, true),
        (.warmConversation, false), (.trailReply, false), (.trailReply, true)
    ]

    private func people(_ scene: VisualScene, _ t: Float, alternate: Bool = false) -> [SceneDrawing.Figure] {
        scene.drawing(at: t, alternate: alternate).people
    }

    private func bend(_ joints: BodyJoints, _ names: [String], _ side: BodyPose.Side) -> Float {
        let points = names.map { joints.position($0 + side.suffix) }
        return acos(min(1, simd_dot(simd_normalize(points[1] - points[0]), simd_normalize(points[2] - points[1]))))
    }

    @Test func noPersonAppearsLeavesOrChangesDuringAScene() {
        for scene in VisualScene.allCases {
            for alternate in scene.comparison == nil ? [false] : [false, true] {
                let first = people(scene, 0, alternate: alternate).map(\.person)
                for step in 1 ... 8 {
                    let now = people(scene, Float(step) / 8, alternate: alternate).map(\.person)
                    #expect(now.map(\.look) == first.map(\.look), "\(scene)")
                    #expect(now.map(\.scale) == first.map(\.scale), "\(scene)")
                    #expect(now.map(\.gear) == first.map(\.gear), "\(scene)")
                }
            }
        }
    }

    @Test(arguments: pilots) func kneesAndElbowsStayInTheirLimits(_ scene: VisualScene, _ alternate: Bool) {
        for step in 0 ... 50 {
            for figure in people(scene, Float(step) / 50, alternate: alternate) {
                for side in BodyPose.Side.allCases {
                    #expect(bend(figure.joints, ["upperleg01", "lowerleg01", "foot"], side) < 2.6, "\(scene) \(step)")
                    #expect(bend(figure.joints, ["upperarm01", "lowerarm01", "wrist"], side) < 2.6, "\(scene) \(step)")
                }
            }
        }
    }

    @Test func aWalkerAlwaysHasAFootInPlace() {
        let steps = 240
        var last = people(.exitRehearsal, 0)
        #expect(last.count == 3)
        for step in 1 ... steps {
            let now = people(.exitRehearsal, Float(step) / Float(steps))
            for (a, b) in zip(last, now) {
                let moves = BodyPose.Side.allCases.map { side -> Float in
                    let toe = "toe2-1" + side.suffix, heel = BodyPose.heel * a.person.scale
                    func back(_ figure: SceneDrawing.Figure) -> V3 {
                        figure.joints.position("foot" + side.suffix) + figure.person.pose[foot: side].turn.act(heel)
                    }
                    return min(simd_distance(a.joints.position(toe), b.joints.position(toe)), simd_distance(back(a), back(b)))
                }
                #expect(moves.min() ?? 1 < 0.004, "\(step)")
            }
            last = now
        }
    }

    @Test func theHandHoldsTheRailUntilThePersonSits() throws {
        for step in 0 ... 92 {
            let person = try #require(people(.riseToSeat, Float(step) / 100).first)
            let hand = person.person.pose.right, scale = person.person.scale
            let grip = person.joints.position("wrist_R") + (hand.fingers * 0.075 + hand.palm * 0.016) * scale + hand.palm * 0.038
            #expect(simd_distance(grip, SceneDrawing.rail) < 0.05, "\(step)")
        }
        for step in 92 ... 100 {
            let joints = try #require(people(.riseToSeat, Float(step) / 100).first).joints
            let elbow = joints.position("lowerarm01_R"), wrist = joints.position("wrist_R")
            for part in stride(from: Float(0), through: step < 95 ? 0.7 : 1, by: 0.1) {
                let point = simd_mix(elbow, wrist, V3(repeating: part)), rail = SceneDrawing.rail
                #expect(point.x > -0.303 || simd_length(V3(0, point.y - rail.y, point.z - rail.z)) > 0.08, "\(step) \(part) \(point)")
            }
        }
        let drawing = VisualScene.riseToSeat.drawing(at: 1)
        let seat = try #require(drawing.parts.first { $0.size == [0.701, 0.112, 0.802] })
        let hips = try #require(drawing.people.first).person.pose.hips
        let held = try #require(people(.riseToSeat, 0.92).first).person.pose.hips
        #expect(simd_distance(held, hips) < 0.001)
        #expect(abs(hips.x - seat.center.x) < 0.2 && abs(hips.y - seat.center.y - 0.056 - 0.116) < 0.03)
    }

    private func soles(_ figure: SceneDrawing.Figure) -> [Float] {
        BodyPose.Side.allCases.map { side in
            figure.joints.position("foot" + side.suffix).y + figure.person.pose[foot: side].lowest * figure.person.scale
        }
    }

    @Test func aFootCarriesTheWeightWhileThePersonRises() throws {
        for step in 30 ... 100 {
            let low = soles(try #require(people(.riseToSeat, Float(step) / 100).first))
            #expect(low.contains { abs($0) < 0.004 } && low.allSatisfy { $0 > -0.004 }, "\(step) \(low)")
        }
        for step in 0 ..< 30 {
            #expect(soles(try #require(people(.riseToSeat, Float(step) / 100).first)).allSatisfy { $0 > -0.012 }, "\(step)")
        }
    }

    @Test func allFeetStandOnTheFloorDuringTheConversation() {
        for step in 0 ... 20 {
            let low = people(.warmConversation, Float(step) / 20).flatMap { soles($0) }
            #expect(low.count == 4 && low.allSatisfy { abs($0 - 0.09) < 0.002 }, "\(step) \(low)")
        }
    }

    @Test func theRiseStartsWithTheGripThatEndsTheRoll() throws {
        let palms = VisualScene.rollToSupport.drawing(at: 1).parts.filter { $0.size == [0.133, 0.131, 0.068] }.map(\.center)
        let person = try #require(people(.riseToSeat, 0).first), hand = person.person.pose.right
        let palm = person.joints.position("wrist_R") + hand.fingers * 0.05 * person.person.scale
        #expect(palms.contains { simd_distance($0, palm) < 0.08 }, "\(palms) \(palm)")
    }

    @Test(arguments: [false, true]) func theShadowsOfTheHandsChangeSmoothly(_ alternate: Bool) {
        let steps = 400
        var last = VisualScene.iceLip.drawing(at: 0, alternate: alternate).contacts.map(\.strength)
        for step in 1 ... steps {
            let now = VisualScene.iceLip.drawing(at: Float(step) / Float(steps), alternate: alternate).contacts.map(\.strength)
            #expect(zip(last, now).allSatisfy { abs($0 - $1) < 0.1 }, "\(step)")
            last = now
        }
    }

    @Test(arguments: [(ScenePerson.Look.second, Float(0.44)), (.child, 0.3), (.infant, 0.14)])
    func aPoseFitsTheSizeOfThePerson(_ look: ScenePerson.Look, _ height: Float) {
        for (pose, seat) in [(BodyPose.stand(for: look), Float(0)), (.sit(height, for: look), height)] {
            let figure = SceneDrawing.Figure(ScenePerson(look, pose, scale: 1)), rig = look.rig
            for side in BodyPose.Side.allCases {
                let foot = figure.joints.position("foot" + side.suffix)
                #expect(simd_distance(foot, pose[foot: side].ankle) < 0.003 && abs(foot.y - rig.position("foot" + side.suffix).y) < 0.002)
                #expect(simd_distance(figure.joints.position("wrist" + side.suffix), pose[side].wrist) < 0.02)
                #expect(bend(figure.joints, ["upperarm01", "lowerarm01", "wrist"], side) < 2.4)
            }
            #expect(seat == 0 ? abs(pose.hips.y - rig.position("upperleg01_L").y) < 0.01 : pose.hips.y > seat)
        }
    }

    @Test func aMoveWithoutFramesAndALongStepGiveAPose() {
        #expect(BodyPose.through([], at: 0.5).hips == BodyPose.stand().hips)
        #expect(PersonWalk(distance: 9, steps: 3).pose(0.5).hips.y.isFinite)
    }

    @Test(arguments: [(VisualScene.warmConversation, Float(0)), (.trailReply, 0), (.riseToSeat, 0.8)])
    func theFeetOfARestingPersonDoNotMove(_ scene: VisualScene, _ start: Float) {
        let feet = { (t: Float) in
            people(scene, t).flatMap { figure in BodyPose.Side.allCases.map { figure.joints.position("foot" + $0.suffix) } }
        }
        let first = feet(start)
        for step in 1 ... 40 {
            #expect(zip(first, feet(start + (1 - start) * Float(step) / 40)).allSatisfy { simd_distance($0, $1) < 0.002 }, "\(step)")
        }
    }

    @Test func thePersonSlidesOutFlatAndTheBrokenEdgeDoesNotSupportThem() throws {
        let out = try #require(people(.iceLip, 1).first).joints
        #expect(out.position("spine01").x < -1.6 && out.position("spine01").y > 0.13)
        #expect(abs(out.position("spine01").y - out.position("root").y) < 0.2)
        let wet = try #require(people(.iceLip, 1, alternate: true).first).joints
        #expect(wet.position("spine01").x > -0.5 && wet.position("root").y < 0)
        for step in 68 ... 100 {
            let person = try #require(people(.iceLip, Float(step) / 100).first)
            #expect(BodyPose.Side.allCases.contains { person.joints.position("wrist" + $0.suffix).y < 0.17 }, "\(step)")
        }
    }

    @Test func thePalmCoversTheWoundAndTheInjuredArmDoesNotMove() throws {
        let start = VisualScene.bleedContact.drawing(at: 0), end = VisualScene.bleedContact.drawing(at: 1)
        try #require(start.people.count == 2 && end.people.count == 2)
        #expect(start.people[0].joints.position("wrist_L") == end.people[0].joints.position("wrist_L"))
        let wound = try #require(end.parts.first { $0.tint == .amber }).center
        let elbow = start.people[0].joints.position("lowerarm01_L"), wrist = start.people[0].joints.position("wrist_L")
        #expect(wound.y - simd_mix(elbow, wrist, V3(repeating: (wound.x - elbow.x) / (wrist.x - elbow.x))).y > 0.082)
        let helper = end.people[1], hand = helper.person.pose.right
        let palm = helper.joints.position("wrist_R") + (hand.fingers * 0.08 + hand.palm * 0.022) * helper.person.scale
        #expect(simd_distance(palm, wound) < 0.03)
        #expect(start.people[0].person.shown == ["ArmLeft"] && start.people[1].person.shown == ["ArmRight", "SleeveRight"])
    }

    @Test func theWhistleGoesToTheMouth() throws {
        let drawing = VisualScene.trailReply.drawing(at: 1), person = try #require(drawing.people.first)
        let mouth = person.joints.position("head") + person.joints.turn("head").act(V3(0, -0.035, 0.125) * person.person.scale)
        let whistle = try #require(drawing.parts.first { $0.visible && $0.tint == .gold && $0.size.z < 0.06 && simd_distance($0.center, mouth) < 0.06 })
        #expect(whistle.center.y > 0.9)
    }

    @Test func aScaledPersonHasTheSamePoseInAnotherSize() {
        let small = ScenePerson(.second, .stand(), scale: 1), large = ScenePerson(.second, .stand(), at: [1, 0, 2], scale: 1.5)
        for name in ["head", "wrist_L", "foot_R", "finger3-3_L"] {
            #expect(simd_distance(large.joints.position(name), small.joints.position(name) * 1.5 + [1, 0, 2]) < 0.001)
        }
    }

    @Test func aMoveKeepsAnEqualFootInPlaceAndTheOtherFootAboveTheFloor() {
        var kneeling = BodyPose.kneel()
        kneeling.tuck(.left)
        var half = kneeling
        half.rightFoot = BodyPose.stand().rightFoot
        half.rightFoot.ankle.z = 0.36
        let move = PersonMove([(0, ScenePerson(.second, kneeling)), (1, ScenePerson(.second, half))])
        for step in 0 ... 20 {
            let pose = move.at(Float(step) / 20).pose
            #expect(simd_distance(pose.leftFoot.ankle, move.person.pose.leftFoot.ankle) < 0.001)
            #expect(pose.rightFoot.ankle.y + pose.rightFoot.turn.act(BodyPose.heel * ScenePerson.roomScale).y > -0.01)
        }
    }

    @MainActor private func jointNames(_ entity: Entity) -> [String] {
        if let model = entity as? ModelEntity, !model.jointNames.isEmpty { return model.jointNames.compactMap { $0.split(separator: "/").last.map(String.init) } }
        return entity.children.lazy.map { self.jointNames($0) }.first { !$0.isEmpty } ?? []
    }

    @Test(arguments: ["adult", "second", "helper", "older"]) @MainActor func theGearHasTheJointsOfTheBody(_ file: String) async throws {
        let gear = jointNames(try await SceneBody.load(file: "gear")), body = jointNames(try await SceneBody.load(file: file))
        #expect(!gear.isEmpty && gear == body)
    }

    @Test @MainActor func theLifeVestKeepsItsOwnColors() async throws {
        let gear = try await SceneBody.load(file: "gear"), body = try await SceneBody.load(.second)
        let dressed = try SceneBody(body, mesh: SceneBody.mesh(body, bareChest: false), gear: (gear, SceneBody.mesh(gear, bareChest: false, only: ["LifeVest", "Jacket"])))
        func tint(_ name: String) -> CGColor? { (dressed.gearMaterials.first { $0.name == name } as? PhysicallyBasedMaterial)?.baseColor.tint.cgColor }
        let own = tint("LifeVest"), plain = tint("Jacket")
        dressed.paint(ScenePerson(.second, .stand(), gear: [.lifeVest: nil, .jacket: .teal]), mark: nil) { $0.material(dark: false, contrast: false) }
        #expect(own != nil && tint("LifeVest") == own && tint("Jacket") != plain)
    }

    @Test @MainActor func clothesHideTheHairAndTheArmsBelowThem() async throws {
        let gear = try await SceneBody.load(file: "gear"), names = Set(ScenePerson.Gear.allCases.map(\.rawValue))
        let all = try SceneBody(gear, mesh: SceneBody.mesh(gear, bareChest: false, only: names))
        #expect(all.partNames == names)
        for look in [ScenePerson.Look.patient, .second, .helper, .older] {
            let source = try await SceneBody.load(look), bare = try SceneBody.mesh(source, bareChest: false)
            func corners(_ mesh: MeshResource) -> Int {
                mesh.contents.models.flatMap { $0.parts }.reduce(0) { $0 + ($1.triangleIndices?.count ?? 0) }
            }
            for worn: ScenePerson.Gear in [.hat, .jacket] {
                let dressed = try SceneBody.mesh(source, bareChest: false, covered: SceneBody.covered(by: gear, [worn]))
                #expect(corners(dressed) < corners(bare) && corners(dressed) > corners(bare) / 2, "\(look) \(worn)")
            }
            let pack = try SceneBody.mesh(source, bareChest: false, covered: SceneBody.covered(by: gear, [.backpack]))
            #expect(corners(pack) == corners(bare))
        }
    }

    @Test(arguments: pilots.map(\.0) + [.bleedContact]) @MainActor func everyPersonHasAModel(_ scene: VisualScene) async throws {
        for person in people(scene, 0).map(\.person) {
            let source = try await SceneBody.load(person.look)
            let body = try SceneBody(source, mesh: SceneBody.mesh(source, bareChest: false, only: person.shown))
            #expect(body.partNames.isSuperset(of: person.shown ?? ["Skin", "Hair", "Shirt"]), "\(person.look)")
        }
    }
}
