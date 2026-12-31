import simd
@testable import Luchina
import Testing

/// The turn onto the side. The poses are in the axes of the story before the mirror, so the near side of the patient is the left one.
@Suite struct RecoveryStudyTests {
    private typealias Patient = RecoveryPoses.Patient
    private let up = V3(0, 1, 0)

    /// The story in its own axes, before the mirror.
    private func unmirrored(_ scene: VisualScene) throws -> SceneStory {
        var story = try #require(scene.story)
        story.mirror = false
        return story
    }
    private func joints(_ scene: VisualScene, _ position: Float, _ person: Int = 0) throws -> BodyJoints {
        try unmirrored(scene).stage(at: position).people[person].joints
    }

    /// The angle in degrees at the middle joint.
    private func angle(_ joints: BodyJoints, _ a: String, _ b: String, _ c: String) -> Float {
        let one = simd_normalize(joints.position(a) - joints.position(b)), two = simd_normalize(joints.position(c) - joints.position(b))
        return acos(simd_dot(one, two)) * 180 / .pi
    }

    /// The direction from the chest to the front, and the direction of the face.
    private func front(_ joints: BodyJoints, _ part: String) -> V3 { joints.turn(part).act([0, 0, 1]) }

    @Test func eachExampleStartsInThePreviousPoseOfThePatient() throws {
        for (previous, next) in [(VisualScene.recoveryArm, VisualScene.recoveryCheek), (.recoveryCheek, .recoveryRoll)] {
            let end = try joints(previous, 1).positions, start = try joints(next, 0).positions
            #expect(zip(end, start).allSatisfy { simd_distance($0, $1) < 0.001 }, "\(previous)")
        }
    }

    @Test func theNearArmLiesAtARightAngleWithThePalmUp() throws {
        let patient = try joints(.recoveryArm, 1)
        let arm = patient.position("lowerarm01_L") - patient.position("upperarm01_L"), body = patient.position("root") - patient.position("neck01")
        #expect(abs(simd_dot(simd_normalize(arm), simd_normalize(body))) < 0.17)
        #expect((80 ... 105).contains(angle(patient, "upperarm01_L", "lowerarm01_L", "wrist_L")))
        #expect(simd_dot(patient.turn("wrist_L").act(BodyRig.adult.palm(.left).normal), up) > 0.95)
        #expect(patient.position("wrist_L").y < 0.08 && patient.position("lowerarm01_L").y < 0.08)
    }

    @Test func theFarFootIsFlatOnTheFloorBeforeTheTurn() throws {
        let patient = try joints(.recoveryCheek, 1), knee = patient.position("lowerleg01_R")
        #expect(knee.y > 0.35 && abs(patient.position("foot_R").y - 0.094) < 0.005)
        // The sole is level when the foot has the same turn to the vertical as in the rest pose.
        #expect(simd_dot(patient.turn("foot_R").act(up), up) > 0.99)
    }

    /// The hand goes to the cheek with its back to the skin and stays there until the end of the turn.
    @Test func theBackOfTheFarHandStaysAtTheNearCheek() throws {
        let story = try unmirrored(.recoveryCheek), next = try unmirrored(.recoveryRoll), poses = try #require(VisualScene.recoveryCheek.keyPoses())
        // In the third key pose, the hand is at the cheek.
        let there = poses[2].position
        var places: [BodyJoints] = (0 ... 50).map { story.stage(at: there + (1 - there) * Float($0) / 50).people[0].joints }
        places += (0 ... 100).map { next.stage(at: Float($0) / 100).people[0].joints }
        for patient in places {
            let palm = BodyRig.adult.palm(.right), turn = patient.turn("wrist_R")
            let back = patient.position("wrist_R") + turn.act(palm.fingers) * RecoveryPoses.knuckles - turn.act(palm.normal) * 0.020
            #expect(simd_distance(back, patient.point("head", RecoveryPoses.cheek)) < 0.02)
            // The palm looks away from the face.
            #expect(simd_dot(turn.act(palm.normal), patient.turn("head").act([1, 0, 0])) > 0.9)
        }
    }

    /// The helper is on the side of the near arm, so the turn goes towards the helper.
    @Test func thePersonTurnsTowardsTheHelperOntoTheSide() throws {
        let start = try joints(.recoveryRoll, 0), end = try joints(.recoveryRoll, 1), helper = try joints(.recoveryRoll, 1, 1)
        #expect(front(start, "spine02").y > 0.95)
        #expect(front(end, "spine02").z < -0.95 && helper.position("root").z < end.position("root").z - 0.4)
        // The hip and the knee of the top leg are at a right angle. The lower leg stays straight.
        #expect((75 ... 105).contains(angle(end, "lowerleg01_R", "upperleg01_R", "upperarm01_R")), "\(angle(end, "lowerleg01_R", "upperleg01_R", "upperarm01_R"))")
        #expect((75 ... 105).contains(angle(end, "upperleg01_R", "lowerleg01_R", "foot_R")), "\(angle(end, "upperleg01_R", "lowerleg01_R", "foot_R"))")
        #expect(angle(end, "upperleg01_L", "lowerleg01_L", "foot_L") > 150)
        // The knee of the top leg is on the floor in front of the body.
        #expect(end.position("lowerleg01_R").y < 0.14 && end.position("lowerleg01_R").z < end.position("root").z - 0.25)
        // Fluid can run out: the mouth looks to the side and not up.
        #expect(front(end, "head").y < 0.15)
    }

    /// The head goes back only when there is no injury. After an injury, the head and the trunk turn as one piece.
    @Test func theHeadGoesBackWithoutAnInjuryAndStaysInLineAfterAnInjury() throws {
        func tilt(_ patient: BodyJoints) -> Float { simd_dot(front(patient, "head"), simd_normalize(patient.position("neck01") - patient.position("root"))) }
        let end = try joints(.recoveryRoll, 1), turned = Patient(arm: 1, cheek: 1, knee: 1, roll: 1, angle: 1).joints
        #expect(tilt(end) > tilt(turned) + 0.25, "\(tilt(end)) \(tilt(turned))")
        let story = try unmirrored(.alignedRoll)
        let first = story.stage(at: 0).people[0].joints, between = first.turn("spine02").inverse * first.turn("head")
        for frame in 0 ... 200 {
            let patient = story.stage(at: Float(frame) / 200).people[0].joints
            let now = patient.turn("spine02").inverse * patient.turn("head")
            #expect((now * between.inverse).angle < 0.12 || 2 * .pi - (now * between.inverse).angle < 0.12, "\(frame) \((now * between.inverse).angle)")
        }
    }

    /// The hands of the first helper stay at the head from the first contact to the end.
    @Test(arguments: [VisualScene.alignedRoll, .recoveryNeck])
    func oneHelperHoldsTheHeadFromTheFirstContactToTheEnd(_ scene: VisualScene) throws {
        let story = try unmirrored(scene), poses = try #require(scene.keyPoses())
        for frame in 0 ... 100 {
            let people = story.stage(at: poses[1].position + (1 - poses[1].position) * Float(frame) / 100).people.map(\.joints)
            for side in ["_L", "_R"] {
                let hand = people[1].position("finger3-1" + side), head = people[0].point("head", [side == "_L" ? 0.075 : -0.075, 1.56, -0.04])
                #expect(simd_distance(hand, head) < 0.07, "\(frame) \(side) \(simd_distance(hand, head))")
            }
        }
    }

    /// The camera goes from the back of the patient to the face. No helper is between it and the head on the way.
    @Test func noHelperHidesTheHeadWhileTheCameraGoesToTheFace() throws {
        let story = try #require(VisualScene.alignedRoll.story), overview = SceneViewpoint.overview(.alignedRoll)
        let start = try #require(VisualScene.alignedRoll.keyPoses()?.dropLast().last).position
        for frame in 0 ... 100 {
            let stage = story.stage(at: start + (1 - start) * Float(frame) / 100), head = stage.people[0].joints.position("head")
            let view = SceneViewpoint(yaw: overview.yaw + stage.focus.turn, elevation: overview.elevation + stage.focus.tilt).direction
            for (person, joints) in stage.people.map(\.joints).enumerated().dropFirst() {
                for (from, to, radius) in [("root", "spine01", Float(0.13)), ("spine01", "neck01", 0.13), ("neck01", "head", 0.07)] {
                    for step in 0 ... 4 {
                        let way = simd_mix(joints.position(from), joints.position(to), V3(repeating: Float(step) / 4)) - head
                        #expect(simd_length(way - view * simd_dot(way, view)) > radius, "\(frame) \(person) \(from)")
                    }
                }
            }
        }
    }

    @Test func theHeadOfTheInfantIsALittleLowerThanTheBody() throws {
        let start = try joints(.infantHold, 0), end = try joints(.infantHold, 1)
        #expect(abs(start.position("head").y - start.position("root").y) < 0.03)
        #expect((0.03 ... 0.12).contains(end.position("root").y - end.position("head").y), "\(end.position("root").y - end.position("head").y)")
        // One palm is under the head and the other one is under the back.
        let adult = try joints(.infantHold, 1, 1)
        #expect(simd_distance(adult.position("finger3-1_R"), end.position("head")) < 0.12)
        #expect(simd_distance(adult.position("finger3-1_L"), end.position("spine03")) < 0.16)
    }

    @Test func theShoulderFollowsOnlyAHandBeyondTheStraightArm() {
        let drawing = SceneDrawing()
        let shoulder = V3(0.2, 1.5, 0)
        let near = shoulder + V3(0, 0, AdultFigure.reach - 0.01)
        #expect(drawing.reachingShoulder(shoulder, near) == shoulder)
        let far = shoulder + V3(0, 0, AdultFigure.reach + 0.04)
        #expect(abs(simd_distance(drawing.reachingShoulder(shoulder, far), far) - AdultFigure.reach) < 0.0001)
        let distant = shoulder + V3(0, 0, 2)
        #expect(abs(simd_distance(drawing.reachingShoulder(shoulder, distant), shoulder) - AdultFigure.girdle) < 0.0001)
    }
}
