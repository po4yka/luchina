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
        for step in 0 ... 88 {
            let person = try #require(people(.riseToSeat, Float(step) / 100).first)
            let hand = person.person.pose.right, scale = person.person.scale
            let grip = person.joints.position("wrist_R") + (hand.fingers * 0.075 + hand.palm * 0.016) * scale + hand.palm * 0.038
            #expect(simd_distance(grip, SceneDrawing.rail) < 0.05, "\(step)")
        }
        let drawing = VisualScene.riseToSeat.drawing(at: 1)
        let seat = try #require(drawing.parts.first { $0.size == [0.701, 0.112, 0.802] })
        let hips = try #require(drawing.people.first).person.pose.hips
        #expect(abs(hips.x - seat.center.x) < 0.2 && abs(hips.y - seat.center.y - 0.056 - 0.116) < 0.03)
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
