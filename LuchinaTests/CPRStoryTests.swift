import Foundation
import RealityKit
import simd
@testable import Luchina
import Testing

/// The adult CPR steps on the skinned body. Lengths are in metres.
@Suite struct CPRStoryTests {
    static let scenes = VisualScene.allCases.filter { $0.story != nil }
    private static let sides = BodyPose.Side.allCases

    private func people(_ scene: VisualScene, _ t: Float) -> [SceneDrawing.Figure] { scene.drawing(at: t).people }

    /// The middle of the heel of a hand on the skin of the palm.
    private func heel(_ figure: SceneDrawing.Figure, _ side: BodyPose.Side) -> V3 {
        let palm = BodyRig.adult.palm(side), turn = figure.joints.turn("wrist" + side.suffix)
        let fingers = turn.act(palm.fingers), normal = turn.act(palm.normal)
        return figure.joints.position("wrist" + side.suffix) + fingers * 0.03 + normal * 0.027
    }

    @Test func everyStepOfTheGuideHasAStory() {
        #expect(Self.scenes.count == 12)
        #expect(BodyRig.adult.names.count == 104)
    }

    @Test(arguments: scenes)
    func handsAndFeetReachTheirPlacesWithoutPassingTheFloor(_ scene: VisualScene) {
        for frame in 0 ... 100 {
            for figure in people(scene, Float(frame) / 100) {
                let pose = figure.person.pose
                for side in Self.sides {
                    let foot = side == .left ? pose.leftFoot : pose.rightFoot
                    // A hand on its way can be a little out of reach. The next test holds the key poses to a few millimetres.
                    #expect(simd_distance(figure.joints.position("wrist" + side.suffix), pose[side].wrist) < 0.02, "\(scene) \(frame) \(side)")
                    #expect(simd_distance(figure.joints.position("foot" + side.suffix), foot.ankle) < 0.005, "\(scene) \(frame) \(side)")
                }
                #expect(figure.joints.positions.allSatisfy { $0.y > -0.04 }, "\(scene) \(frame)")
            }
        }
    }

    @Test(arguments: scenes)
    func keyPosesHoldTheirContactsAndCaptionsLastLongEnough(_ scene: VisualScene) throws {
        let poses = try #require(scene.keyPoses())
        for pose in poses {
            for figure in people(scene, pose.position) {
                for side in Self.sides {
                    #expect(simd_distance(figure.joints.position("wrist" + side.suffix), figure.person.pose[side].wrist) < 0.005, "\(scene) \(pose.position)")
                }
            }
            // The scene opens at rest in the first pose, so its caption has no time limit.
            for language in AppLanguage.allCases where pose.position > 0 && pose.position < 1 {
                let caption = AppLocale(language: language, region: "GE").text(pose.caption, table: "Visualizations")
                #expect(Float(caption.count) / 20 <= pose.travel + pose.hold + 0.001, "\(scene) \(language) \(caption)")
            }
        }
    }

    @Test func theHeelOfTheLowerHandStaysOnTheBreastboneAndTheArmsStayStraight() throws {
        let scene = VisualScene.adultRecoil, poses = try #require(scene.keyPoses())
        var depth: Float = 0
        for frame in 0 ... 200 {
            let figures = people(scene, Float(frame) / 200)
            let patient = figures[0], helper = figures[1]
            let breastbone = patient.joints.point("spine02", CPRPoses.breastbone) - [0, CPRPoses.depth * patient.person.press, 0]
            // The story shows the mirror image, so the right hand is the lower one.
            #expect(simd_distance(heel(helper, .right), breastbone) < 0.012, "\(frame)")
            for side in Self.sides {
                let shoulder = helper.joints.position("upperarm01" + side.suffix), wrist = helper.joints.position("wrist" + side.suffix)
                let elbow = helper.joints.position("lowerarm01" + side.suffix)
                #expect(simd_dot(simd_normalize(elbow - shoulder), simd_normalize(wrist - elbow)) > 0.95, "\(frame) \(side)")
            }
            depth = max(depth, patient.person.press)
        }
        #expect(depth > 0.99)
        #expect(people(scene, 1)[0].person.press == 0 && poses.count > 3)
    }

    @Test(arguments: [(VisualScene.adultBreaths, [3, 4, 6]), (.adultBlocked, [1, 2])])
    func theMouthsMeetAndTwoFingersCloseTheNose(_ scene: VisualScene, _ steps: [Int]) throws {
        let poses = try #require(scene.keyPoses())
        for step in steps {
            let figures = people(scene, poses[step].position), patient = figures[0].joints, helper = figures[1].joints
            // The lips of the helper go around the mouth, so its middle is about 10 mm lower.
            #expect(simd_distance(patient.point("head", CPRPoses.mouth), helper.point("head", CPRPoses.mouth)) < 0.012, "\(step)")
            let nose = patient.point("head", CPRPoses.nose)
            // The story shows the mirror image, so the left hand is on the forehead.
            let thumb = CPRPoses.tip(helper, "finger1", .left) - nose, index = CPRPoses.tip(helper, "finger2", .left) - nose
            #expect(simd_length(thumb) < 0.03 && simd_length(index) < 0.03 && thumb.z * index.z < 0, "\(step) \(thumb) \(index)")
        }
    }

    @Test func theEarOfTheHelperIsOverTheMouthDuringTheBreathingCheck() {
        let figures = people(.adultCall, 1)
        let ear = figures[1].joints.point("head", [0.078, 1.563, -0.034]), mouth = figures[0].joints.point("head", CPRPoses.mouth)
        #expect(simd_distance(ear, mouth) < 0.05 && ear.y > mouth.y)
    }

    @Test(arguments: scenes)
    func objectsMoveWithoutJumps(_ scene: VisualScene) throws {
        let story = try #require(scene.story)
        func places(_ frame: Int) -> [(center: V3, turn: simd_quatf)] {
            let stage = story.stage(at: Float(frame) / 1000), joints = stage.people.map { BodyJoints($0.pose, rig: .adult) }
            return stage.props.map { $0.transform(joints) }
        }
        var last = places(0)
        for frame in 1 ... 1000 {
            let now = places(frame)
            for (a, b) in zip(last, now) {
                #expect(simd_distance(a.center, b.center) < 0.03, "\(frame)")
                #expect(abs(simd_dot(a.turn.vector, b.turn.vector)) > cos(0.1), "\(frame)")
            }
            last = now
        }
    }

    @Test func onlyTheTwoRescueBreathsRaiseTheChestAndTheEyesOpenAtTheEnd() throws {
        func patient(_ scene: VisualScene) -> [ScenePerson] { (0 ... 400).map { people(scene, Float($0) / 400)[0].person } }
        let rises = patient(.adultBreaths).map { $0.breath > 0.9 }
        #expect(zip(rises, rises.dropFirst()).count { !$0 && $1 } == 2)
        for scene in [VisualScene.adultCall, .adultBlocked, .adultClear] { #expect(patient(scene).allSatisfy { $0.breath == 0 }, "\(scene)") }
        for scene in Self.scenes where scene != .adultUntil { #expect(patient(scene).allSatisfy { $0.eyesClosed == 1 }, "\(scene)") }
        #expect(patient(.adultUntil).last?.eyesClosed == 0)
    }

    /// The face of a helper fits the step. The patient stays relaxed until the eyes open.
    @Test func theFacesFitTheSteps() throws {
        for scene in Self.scenes {
            var breath: Float = 0
            for step in 0 ... 200 {
                let all = people(scene, Float(step) / 200).map(\.person)
                for (index, person) in all.enumerated() {
                    let face = person.expression, own = person.look == .patient ? face["Relaxed"] : 1 - face["Relaxed"]!
                    #expect(own! == (person.look == .patient ? person.eyesClosed : 1), "\(scene) \(step)")
                    #expect(face.weights.min() >= 0 && face.weights.sum() <= 1.001, "\(scene) \(step) \(index)")
                    if index == 0 { #expect(face["Speech"] == 0 && face["RescueBreath"] == 0 && face["Effort"] == 0 && face["Attention"] == 0) }
                }
                // Nobody is calm in the middle of the compressions.
                if all[0].press > 0.9 { #expect(all[1].expression["Effort"]! > 0.5, "\(scene) \(step)") }
                // Air goes in only when the lips have the shape of a seal.
                if scene == .adultBreaths, all[0].breath > breath { #expect(all[1].expression["RescueBreath"]! > 0.99, "\(step)") }
                breath = all[0].breath
            }
        }
        let clear = try #require(VisualScene.adultClear.story)
        #expect(clear.beats[1].stage.people.map(\.expression) == [.relaxed, .speech, .attention])
        #expect(clear.beats[2].stage.people.map(\.expression) == [.relaxed, .attention, .speech])
    }

    /// The renderer finds the clothes and the shapes by name, so a new model file must keep all names.
    @Test @MainActor func theModelKeepsItsSkeletonClothesAndShapesWithAndWithoutTheShirt() async throws {
        for (look, bare) in [(ScenePerson.Look.patient, false), (.patient, true), (.helper, false), (.second, false)] {
            let source = try await SceneBody.load(look), mesh = try SceneBody.mesh(source, bareChest: bare), body = try SceneBody(source, mesh: mesh)
            #expect(body.partNames.isSuperset(of: ["Skin", "SkinUnderShirt", "Eyes", "Hair", "Shirt", "Trousers", "Shoes", "Soles"]))
            #expect(body.shapeNames.isSuperset(of: ["ChestPress", "ChestRise", "EyesClosed"]))
            #expect(body.shapeNames.isSuperset(of: BodyRig.adult.shapes.keys))
            #expect(body.shapeNames.intersection(SceneExpression.shapes) == (look == .patient ? ["Relaxed"] : ["Attention", "Effort", "Speech", "RescueBreath"]))
            #expect(mesh.contents.skeletons.contains { $0.joints.count == BodyRig.adult.names.count })
        }
    }

    /// Two people in the same color hide the contact between the hands and the skin. Only in the last step the patient moves without help.
    @Test(arguments: scenes) func theHighlightKeepsTheHelperApartFromThePatient(_ scene: VisualScene) {
        let acting = SceneLayout(scene).actingPeople, looks = Set(people(scene, 0).enumerated().filter { acting.contains($0.offset) }.map(\.element.person.look))
        #expect(looks.contains(.helper))
        #expect(looks.contains(.patient) == (scene == .adultUntil))
    }

    /// The people share the skeleton, so each movement fits each of them. The models are different, so each person has another face.
    @Test @MainActor func eachPersonHasAnotherModelOnTheSameSkeleton() async throws {
        var skeletons = Set<[String]>(), sizes = Set<Int>()
        for look in [ScenePerson.Look.patient, .helper, .second] {
            let mesh = try SceneBody.mesh(try await SceneBody.load(look), bareChest: false)
            let skeleton = try #require(mesh.contents.skeletons.first { $0.joints.count == BodyRig.adult.names.count })
            skeletons.insert(skeleton.joints.map { "\($0.name) \($0.restPoseTransform.translation)" })
            sizes.insert(mesh.contents.models.flatMap(\.parts).reduce(0) { $0 + $1.positions.count })
        }
        #expect(skeletons.count == 1)
        #expect(sizes.count == 3)
    }

    @Test(arguments: [ScenePerson.Look.patient, .helper, .second]) @MainActor func theHighlightMarksTheSkinAndTheClothesAreMatte(_ model: ScenePerson.Look) async throws {
        let source = try await SceneBody.load(model), body = try SceneBody(source, mesh: SceneBody.mesh(source, bareChest: false))
        func tints(_ look: ScenePerson.Look, mark: SceneTint?) -> Set<SceneTint> {
            var used = Set<SceneTint>()
            body.paint(ScenePerson(look: look, pose: CPRPoses.patient()), mark: mark) { tint in
                used.insert(tint)
                return tint.material(dark: false, contrast: false)
            }
            return used
        }
        let looks: [ScenePerson.Look] = [.patient, .helper, .second]
        for look in looks {
            #expect(!tints(look, mark: nil).contains(.amber), "\(look)")
            let marked = tints(look, mark: .amber)
            #expect(marked.isSuperset(of: [.amber, .ink]) && marked.isDisjoint(with: [.skin, .helperSkin, .sage, .blue, .teal, .grayHair, .chestnut, .darkHair]), "\(look)")
        }
        #expect(Set(looks.map { tints($0, mark: nil).intersection([.sage, .blue, .teal]) }).count == 3)
        #expect(body.materials.allSatisfy { ($0 as? PhysicallyBasedMaterial)?.metallic.scale ?? 0 == 0 })
        // The pictures of the model have the lips, nails, brows, folds and locks. Without them, the people are plain shapes.
        let pictures = body.materials.compactMap { $0 as? PhysicallyBasedMaterial }.filter { $0.baseColor.texture != nil && $0.normal.texture != nil }
        #expect(pictures.count == 6)
    }

    /// Without the studio light, no example opens. Two loads must share one light.
    @Test @MainActor func eachExampleGetsTheSameStudioLight() async throws {
        let first = try await SceneStudio.light(), second = try await SceneStudio.light()
        #expect(first === second)
        for scene in [VisualScene.compass, .adultPads] { _ = try await SceneRenderer(scene) }
    }

    @Test func aDamagedModelFileGivesAnErrorInsteadOfACrash() {
        for json in ["", "{}", #"{"joints":[{"name":"root","parent":0,"translation":[0,0,0],"rotation":[0,0,0,1]}],"shapes":{}}"#,
                     #"{"joints":[{"name":"root","parent":-1,"translation":[0],"rotation":[0,0,0,1]}],"shapes":{}}"#] {
            #expect(throws: (any Error).self) { try BodyRig(json: Data(json.utf8)) }
        }
    }

    @Test func thePadsAreOnTheirSidesOfThePatient() throws {
        let drawing = VisualScene.adultPads.drawing(at: 1), stage = try #require(VisualScene.adultPads.story).stage(at: 1)
        let joints = drawing.people[0].joints
        let pads = stage.props.filter { $0.kind == .pad }.map { $0.transform(drawing.people.map(\.joints)).center }
        try #require(pads.count == 2)
        // Below the right collarbone: near the right shoulder and above the breastbone.
        #expect(simd_distance(pads[0], joints.position("upperarm01_R")) < simd_distance(pads[0], joints.position("upperarm01_L")))
        // On the left side below the armpit.
        #expect(simd_distance(pads[1], joints.position("upperarm01_L")) < simd_distance(pads[1], joints.position("upperarm01_R")))
        let head = joints.position("head")
        #expect(simd_distance(pads[0], head) < simd_distance(pads[1], head))
        // The left pad is below the armpit and in the middle between the front and the back of the chest.
        let armpit = joints.position("upperarm01_L")
        #expect(abs(pads[1].y - armpit.y) < 0.03 && simd_distance(pads[1], armpit) < 0.22, "\(pads[1] - armpit)")
    }

    /// A caption can only repeat a number that the guide has with its source. A translation cannot change it.
    @Test(arguments: scenes) func theNumbersInTheCaptionsComeFromTheGuide(_ scene: VisualScene) throws {
        let guide = try GuideDocument.load(#require(GuideLibrary.bundledFiles["cpr-adult"]), id: "cpr-adult")
        let sourced = Set(guide.values.values.map { Int($0.amount) })
        for caption in try #require(scene.keyPoses()).map(\.caption) {
            func numbers(_ language: AppLanguage) -> [Int] {
                AppLocale(language: language, region: "GE").text(caption, table: "Visualizations").split { !$0.isASCII || !$0.isNumber }.compactMap { Int($0) }.sorted()
            }
            #expect(sourced.isSuperset(of: numbers(.english)), "\(caption)")
            for language in AppLanguage.allCases { #expect(numbers(language) == numbers(.english), "\(language) \(caption)") }
        }
    }

    @Test func nobodyTouchesThePatientWhenTheDeviceGivesTheShock() throws {
        let scene = VisualScene.adultClear, poses = try #require(scene.keyPoses())
        // The first pose shows the last compression. In all later ones the hands are away.
        for pose in poses.dropFirst() {
            let figures = people(scene, pose.position), patient = figures[0].joints
            let body = ["head", "neck01", "spine01", "spine03", "root"].map(patient.position) + Self.sides.flatMap { side in
                ["upperarm01", "lowerarm01", "wrist", "upperleg01", "lowerleg01", "foot"].map { patient.position($0 + side.suffix) }
            }
            for figure in figures.dropFirst() {
                for side in Self.sides {
                    for name in ["wrist", "finger2-3", "finger3-3", "lowerleg01"] {
                        let point = figure.joints.position(name + side.suffix)
                        #expect(body.allSatisfy { simd_distance($0, point) > 0.10 }, "\(pose.position) \(name)")
                    }
                }
            }
        }
    }

    /// The parts of a body as lines with a radius.
    private func parts(_ joints: BodyJoints) -> [(from: V3, to: V3, radius: Float)] {
        [(joints.point("head", [0, 1.56, 0.02]), joints.point("head", [0, 1.62, 0]), 0.095),
         (joints.position("spine01"), joints.position("spine03"), 0.13), (joints.position("spine03"), joints.position("root"), 0.125)]
            + Self.sides.flatMap { side in
                [("upperarm01", "lowerarm01", Float(0.05)), ("lowerarm01", "wrist", 0.035), ("upperleg01", "lowerleg01", 0.08), ("lowerleg01", "foot", 0.055)]
                    .map { (joints.position($0.0 + side.suffix), joints.position($0.1 + side.suffix), $0.2) }
            }
    }

    @Test(arguments: scenes)
    func theCameraSeesThePlaceOfEachStep(_ scene: VisualScene) throws {
        let story = try #require(scene.story), length = story.beats.reduce(Float(0)) { $0 + $1.travel }, overview = SceneViewpoint.overview(scene)
        var start: Float = 0
        for (index, beat) in story.beats.enumerated() {
            defer { start += beat.travel }
            guard beat.caption != nil else { continue }
            for part: Float in beat.travel == 0 ? [0] : beat.cycle == nil ? [0.85, 0.92, 1] : [0.7, 0.8, 0.9, 1] {
                let stage = story.stage(at: (start + beat.travel * part) / length), point = try #require(stage.point, "\(scene) \(index)")
                let view = SceneViewpoint(yaw: overview.yaw + stage.focus.turn, elevation: overview.elevation + stage.focus.tilt).direction
                for (person, figure) in stage.people.enumerated() {
                    for body in parts(BodyJoints(figure.pose, rig: .adult)) {
                        let line = body.to - body.from
                        let near = body.from + line * min(1, max(0, simd_dot(point - body.from, line) / simd_length_squared(line)))
                        // The part of the body that has the point on its skin is not in front of it.
                        guard simd_distance(point, near) > body.radius + 0.05 else { continue }
                        for step in 0 ... 8 {
                            let way = body.from + line * Float(step) / 8 - point, along = simd_dot(way, view)
                            #expect(along < 0 || simd_length(way - view * along) > body.radius, "\(scene) \(index) \(part) person \(person)")
                        }
                    }
                }
                let right = simd_normalize(simd_cross([0, 1, 0], view)), offset = point - stage.focus.center
                #expect(max(abs(simd_dot(offset, right)), abs(simd_dot(offset, simd_cross(view, right)))) < stage.focus.half * 0.95, "\(scene) \(index)")
            }
        }
    }

    @Test(arguments: scenes)
    func aKneeThatCarriesWeightDoesNotSlide(_ scene: VisualScene) throws {
        let seconds = try #require(scene.story).beats.reduce(Float(0)) { $0 + $1.travel }, frames = Int(seconds * 30)
        var before = people(scene, 0)
        for frame in 1 ... frames {
            let now = people(scene, Float(frame) / Float(frames))
            for (old, new) in zip(before, now).dropFirst() {
                for side in Self.sides {
                    let from = old.joints.position("lowerleg01" + side.suffix), to = new.joints.position("lowerleg01" + side.suffix)
                    // The knee is on the floor in both frames.
                    guard from.y < 0.062, to.y < 0.062 else { continue }
                    #expect(simd_length(V3(to.x - from.x, 0, to.z - from.z)) * Float(frames) / seconds < 0.15, "\(scene) \(frame) \(side)")
                }
            }
            before = now
        }
    }

    @Test func theHeadStartsBeforeTheTrunkAndTheTrunkBeforeTheHand() throws {
        // The helper bends down from an upright place to put the hands on the chest.
        let story = try #require(VisualScene.adultHeel.story), length = story.beats.reduce(Float(0)) { $0 + $1.travel }, travel = story.beats[1].travel
        let first = story.stage(at: 0).people[1].pose, last = story.stage(at: travel / length).people[1].pose
        func start(_ part: (BodyPose) -> Float) -> Float {
            let whole = part(last)
            return (0 ... 200).map { Float($0) / 200 }.first { part(story.stage(at: travel * $0 / length).people[1].pose) > 0.03 * whole }! * travel
        }
        let head = start { ($0.head * first.head.inverse).angle }, chest = start { ($0.chest * first.chest.inverse).angle }
        let hand = start { simd_distance($0.right.wrist, first.right.wrist) }
        #expect(head < chest && chest < hand, "\(head) \(chest) \(hand)")
        #expect(hand - head < 0.4, "\(head) \(chest) \(hand)")
    }

    @Test(arguments: scenes)
    func onlyTheHelpersMoveInAPause(_ scene: VisualScene) throws {
        let story = try #require(scene.story)
        func joints(_ position: Float, _ clock: Float?) -> [[V3]] {
            story.stage(at: position, clock: clock).people.map { BodyJoints($0.pose, rig: .adult).positions }
        }
        for position: Float in [0, 0.4, 1] {
            let still = joints(position, nil), early = joints(position, 1.3), late = joints(position, 2.9)
            // The same input gives the same picture, also after a different time.
            #expect(joints(position, 1.3) == early)
            #expect(early[0] == still[0] && late[0] == still[0], "\(scene) \(position)")
            for person in still.indices.dropFirst() {
                #expect(early[person] != late[person], "\(scene) \(position)")
                #expect(zip(early[person], still[person]).allSatisfy { simd_distance($0, $1) < 0.03 }, "\(scene) \(position)")
            }
        }
    }

    @Test func restingHandsLieOnTheThighsInAHighAndALowKneel() {
        for back: Float in [0.05, 0.15, 0.25] {
            let joints = BodyJoints(CPRPoses.kneel(0, back: back, lean: 0.1), rig: .adult)
            for side in ["_L", "_R"] {
                let hip = joints.position("upperleg01" + side), knee = joints.position("lowerleg01" + side)
                let along = simd_normalize(knee - hip), wrist = joints.position("wrist" + side) - hip
                let away = wrist - simd_dot(wrist, along) * along
                #expect((0.10 ... 0.14).contains(simd_length(away)) && away.z > 0 && away.y > 0)
            }
        }
    }
}
