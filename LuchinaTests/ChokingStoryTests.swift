import simd
@testable import Luchina
import Testing

/// The contacts in the guide for an adult or a child who is choking. Lengths are in metres.
@Suite struct ChokingStoryTests {
    private static let blows = [VisualScene.backSupport, .childBlows], thrusts = [VisualScene.abdominalGrip, .childThrusts, .chestGrip]

    private func body(_ scene: VisualScene) -> ChokingPoses.Body { scene == .childBlows || scene == .childThrusts ? .child : .adult }
    private func stages(_ scene: VisualScene, _ count: Int = 800) throws -> [SceneStage] {
        let story = try #require(scene.story)
        return (0 ... count).map { story.stage(at: Float($0) / Float(count)) }
    }
    /// How many times a condition starts.
    private func starts(_ values: [Bool]) -> Int { zip(values, values.dropFirst()).count { !$0 && $1 } }

    /// The distance from the heel of the right hand to the middle between the shoulder blades.
    private func gap(_ stage: SceneStage, _ body: ChokingPoses.Body) -> Float {
        simd_distance(CPRStoryTests.heel(stage.people[1].joints, .right), stage.people[0].joints.point("spine01", body.back))
    }
    /// The place of the fist in the axes of the trunk. The Z axis goes out of the body.
    private func fist(_ stage: SceneStage, _ body: ChokingPoses.Body, chest: Bool) -> V3 {
        let person = stage.people[0].joints, helper = stage.people[1].joints, bone = chest ? "spine02" : "spine03"
        let middle = (helper.position("finger2-1_R") + helper.position("finger5-1_R")) / 2
        return person.turn(bone).inverse.act(middle - person.point(bone, body.thrust(chest: chest)))
    }

    @Test(arguments: blows) func theHeelStrikesFiveTimesBetweenTheShoulderBlades(_ scene: VisualScene) throws {
        let body = body(scene), all = try stages(scene)
        #expect(starts(all.map { gap($0, body) < 0.02 }) == 5)
        for stage in all where gap(stage, body) < 0.02 {
            let person = stage.people[0].joints, helper = stage.people[1].joints
            // The person leans far forward, and the other hand supports the chest.
            #expect(person.turn("spine01").act([0, 1, 0]).y < cos(Float.pi / 4))
            let palm = helper.position("finger3-1_L"), chest = person.turn("spine02").inverse.act(palm - person.point("spine02", body.breastbone))
            #expect(simd_length(chest) < 0.14 && chest.z > -0.01, "\(chest)")
        }
    }

    @Test(arguments: thrusts) func bothHandsGiveFiveThrustsInTheCorrectDirection(_ scene: VisualScene) throws {
        let body = body(scene), chest = scene == .chestGrip, poses = try #require(scene.keyPoses()), story = try #require(scene.story)
        // The story has one thrust, and then four.
        let grasp = poses[poses.count - 5].position, end = poses[poses.count - 3].position
        let all = (0 ... 800).map { story.stage(at: grasp + (end - grasp) * Float($0) / 800) }, places = all.map { fist($0, body, chest: chest) }
        let rest = places[0], deep = places.min { $0.z < $1.z }!
        #expect(abs(rest.x) < 0.03 && abs(rest.y) < 0.03, "\(rest)")
        #expect(rest.z - deep.z > 0.014 && starts(places.map { $0.z < (rest.z + deep.z) / 2 }) == 5, "\(rest) \(deep)")
        #expect(chest ? abs(deep.y - rest.y) < 0.005 : deep.y - rest.y > 0.02, "\(rest) \(deep)")
        for stage in all {
            let helper = stage.people[1].joints
            #expect(simd_distance(helper.position("finger3-1_L"), helper.position("finger3-1_R")) < 0.09)
        }
    }

    /// The fist is between the navel and the lower end of the breastbone, or on the middle of the breastbone.
    @Test func theFistIsOnTheCorrectPartOfTheTrunk() throws {
        for (body, chest, range) in [(ChokingPoses.Body.adult, false, Float(0.48) ... 0.66), (.child, false, 0.48 ... 0.66), (.adult, true, 0.10 ... 0.18)] {
            let joints = Dictionary(uniqueKeysWithValues: zip(body.rig.names, body.rig.rest.map(\.position.y)))
            let top = try #require(joints["clavicle_L"]), low = try #require(joints["root"]), share = (top - body.thrust(chest: chest).y) / (top - low)
            #expect(range.contains(share), "\(share)")
        }
    }

    @Test(arguments: blows + thrusts) func theHelperKneelsForAChildAndStandsForAnAdult(_ scene: VisualScene) throws {
        for stage in try stages(scene, 100) {
            let helper = stage.people[1].joints, knees = ["_L", "_R"].map { helper.position("lowerleg01" + $0).y }
            // A knee goes up by 3 cm when the helper moves forward on the knees.
            #expect(body(scene).rig.scale < 0.9 ? knees.allSatisfy { $0 < 0.10 } : knees.allSatisfy { $0 > 0.3 }, "\(knees)")
        }
    }

    @Test func fiveBlowsAndThenFiveThrustsAndThenTheBlowsAgain() throws {
        let story = try #require(VisualScene.chokingCycle.story), poses = try #require(VisualScene.chokingCycle.keyPoses())
        func part(_ from: Int, _ to: Int) -> [SceneStage] { (0 ... 600).map { story.stage(at: poses[from].position + (poses[to].position - poses[from].position) * Float($0) / 600) } }
        #expect(starts(part(0, 1).map { gap($0, .adult) < 0.02 }) == 5)
        let places = part(2, 3).map { fist($0, .adult, chest: false).z }, middle = (places.min()! + places[0]) / 2
        #expect(starts(places.map { $0 < middle }) == 5)
        // The helper is behind the person for the thrusts and goes back to the side for the blows.
        let behind = story.stage(at: poses[3].position).people.map { $0.joints.position("root") }, beside = story.stage(at: poses[4].position).people.map { $0.joints.position("root") }
        #expect(behind[1].z < behind[0].z - 0.2 && abs(behind[1].x - behind[0].x) < 0.15)
        #expect(beside[1].x > beside[0].x + 0.25)
    }

    /// The angle between the eyes of the helper and the way to a point.
    private func away(_ stage: SceneStage, _ point: V3) -> Float {
        let eyes = stage.people[1].joints, ahead = eyes.turn("eye_L").act([0, 0, 1]), way = simd_normalize(point - eyes.position("eye_L"))
        return acos(min(1, simd_dot(ahead, way)))
    }

    @Test(arguments: blows + [.chokingCycle]) func theHelperLooksAtTheFaceAfterEachBlow(_ scene: VisualScene) throws {
        let body = body(scene), story = try #require(scene.story), poses = try #require(scene.keyPoses())
        func mouth(_ stage: SceneStage) -> V3 { stage.people[0].joints.point("head", body.face.mouth) }
        // The blows of the first part of the cycle, or all the blows of the other two scenes.
        let end = scene == .chokingCycle ? poses[1].position : 1
        let all = (0 ... 1200).map { story.stage(at: end * Float($0) / 1200) }, first = try #require(all.firstIndex { gap($0, body) < 0.02 })
        // A look after each of the five blows. The other two scenes also have a pause for the check and a last look.
        #expect(starts(all[first...].map { away($0, mouth($0)) < 0.06 }) == (scene == .chokingCycle ? 5 : 7))
        let stop = story.stage(at: 1)
        #expect(away(stop, mouth(stop)) < 0.06)
    }

    @Test(arguments: [VisualScene.coughExchange, .chokingCycle] + blows + thrusts) func theEyesDoNotJump(_ scene: VisualScene) throws {
        let eyes = try stages(scene, 4000).map { $0.people[1].joints }.map { $0.turn("head").inverse * $0.turn("eye_L") }
        for (index, pair) in zip(eyes, eyes.dropFirst()).enumerated() { #expect((pair.0.inverse * pair.1).angle < 0.08, "\(scene) \(index)") }
    }

    /// A strong cough gets no blows, so the helper does not touch the person. The cough gets weaker at the end.
    @Test func theHelperDoesNotTouchAPersonWhoCoughs() throws {
        let all = try stages(.coughExchange, 400)
        for stage in all {
            let person = stage.people[0].joints.positions, helper = stage.people[1].joints
            for hand in ["wrist_L", "wrist_R", "finger3-3_L", "finger3-3_R"] { #expect(person.allSatisfy { simd_distance($0, helper.position(hand)) > 0.12 }, "\(hand)") }
        }
        let bends = all.map { $0.people[0].joints.turn("spine01").act([0, 1, 0]).y }, half = all.count / 2
        #expect(starts(bends.map { $0 < 0.86 }) >= 3 && bends[half...].min()! > bends[..<half].min()!)
    }
}
