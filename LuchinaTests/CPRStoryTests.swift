import Foundation
import RealityKit
import simd
@testable import Luchina
import Testing

@Suite struct CPRStoryTests {
    static let scenes = VisualScene.allCases.filter { $0.story != nil }
    static let child = scenes.filter { $0.childStory != nil }
    static let recovery = scenes.filter { $0.recoveryStory != nil }
    static let choking = scenes.filter { $0.chokingStory != nil }
    static let adult = scenes.filter { $0.childStory == nil && $0.recoveryStory == nil && $0.chokingStory == nil }
    private static let sides = BodyPose.Side.allCases

    private func people(_ scene: VisualScene, _ t: Float) -> [SceneDrawing.Figure] { scene.drawing(at: t).people }

    static func heel(_ joints: BodyJoints, _ side: BodyPose.Side) -> V3 {
        let palm = BodyRig.adult.palm(side), turn = joints.turn("wrist" + side.suffix)
        let fingers = turn.act(palm.fingers), normal = turn.act(palm.normal)
        return joints.position("wrist" + side.suffix) + fingers * 0.03 + normal * 0.027
    }

    @Test func everyStepOfTheGuideHasAStory() {
        #expect(Self.adult.count == 12 && Self.child.count == 18 && Self.recovery.count == 8 && Self.choking.count == 7)
        #expect(BodyRig.adult.names.count == 104 && BodyRig.child.names == BodyRig.adult.names && BodyRig.infant.names == BodyRig.adult.names)
    }

    @Test(arguments: scenes)
    func handsAndFeetReachTheirPlacesWithoutPassingTheFloor(_ scene: VisualScene) {
        for frame in 0 ... 100 {
            for figure in people(scene, Float(frame) / 100) {
                let pose = figure.person.pose
                for side in Self.sides {
                    let foot = side == .left ? pose.leftFoot : pose.rightFoot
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
        }
        for language in AppLanguage.allCases {
            let app = AppLocale(language: language, region: "GE")
            for pose in try #require(scene.keyPoses(readIn: app)) where pose.position > 0 && pose.position < 1 {
                let caption = app.text(pose.caption, table: "Visualizations")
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
            #expect(simd_distance(Self.heel(helper.joints, .right), breastbone) < 0.012, "\(frame)")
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
            #expect(simd_distance(patient.point("head", CPRPoses.mouth), helper.point("head", CPRPoses.mouth)) < 0.012, "\(step)")
            let nose = patient.point("head", CPRPoses.Face.adult.nose)
            let thumb = CPRPoses.tip(helper, "finger1", .left) - nose, index = CPRPoses.tip(helper, "finger2", .left) - nose
            #expect(simd_length(thumb) < 0.03 && simd_length(index) < 0.03 && thumb.z * index.z < 0, "\(step) \(thumb) \(index)")
        }
    }

    @Test func theLipsOfTheHelperMeetTheMouthOfTheChildAndTheMouthAndNoseOfTheInfant() throws {
        let child = ChildPoses.childFace, infant = ChildPoses.infantFace
        for (scene, step, place) in [(VisualScene.childBreaths, 2, child.mouth), (.childBreaths, 3, child.mouth), (.childObject, 5, child.mouth),
                                     (.infantBreaths, 2, (infant.mouth + infant.nose) / 2), (.infantBreaths, 3, (infant.mouth + infant.nose) / 2)] {
            let figures = people(scene, try #require(scene.keyPoses())[step].position), patient = figures[0].joints, helper = figures[1].joints
            #expect(simd_distance(patient.point("head", place), helper.point("head", CPRPoses.mouth)) < 0.012, "\(scene) \(step)")
            guard scene != .infantBreaths else { continue }
            let nose = patient.point("head", child.nose)
            let thumb = CPRPoses.tip(helper, "finger1", .left) - nose, index = CPRPoses.tip(helper, "finger2", .left) - nose
            #expect(simd_length(thumb) < 0.03 && simd_length(index) < 0.03 && thumb.z * index.z < 0, "\(scene) \(step)")
        }
    }

    @Test func theHandsAreNotTooLowOnTheChest() throws {
        for (rig, place) in [(BodyRig.adult, CPRPoses.breastbone), (.child, ChildPoses.childChest), (.infant, ChildPoses.infantChest)] {
            let joints = Dictionary(uniqueKeysWithValues: zip(rig.names, rig.rest.map(\.position.y)))
            let top = try #require(joints["clavicle_L"]), low = try #require(joints["root"])
            #expect((0.21 ... 0.28).contains((top - place.y) / (top - low)), "\(place)")
        }
    }

    @Test func theHandsPressTheBreastboneOfTheChildAndTheInfant() {
        for (scene, chest, depth) in [(VisualScene.childDepth, ChildPoses.childChest, ChildPoses.childDepth), (.infantDepth, ChildPoses.infantChest, ChildPoses.infantDepth)] {
            var deepest: Float = 0
            for frame in 0 ... 200 {
                let figures = people(scene, Float(frame) / 200), patient = figures[0], helper = figures[1]
                let breastbone = patient.joints.point("spine02", chest) - [0, depth * patient.person.press, 0]
                deepest = max(deepest, patient.person.press)
                if scene == .childDepth {
                    #expect(simd_distance(Self.heel(helper.joints, .right), breastbone) < 0.012, "\(frame)")
                    continue
                }
                let tips = Self.sides.map { CPRPoses.tip(helper.joints, "finger1", $0) }
                #expect(tips.allSatisfy { simd_distance($0, breastbone) < 0.022 }, "\(frame)")
                #expect(simd_distance(tips[0], tips[1]) < 0.03, "\(frame)")
                for side in Self.sides { #expect(CPRPoses.tip(helper.joints, "finger3", side).y < patient.joints.position("spine02").y, "\(frame)") }
            }
            #expect(deepest > 0.99, "\(scene)")
        }
    }

    @Test func theHeadOfTheInfantTiltsLessThanTheHeadOfTheChild() {
        func tilt(_ scene: VisualScene, _ position: Float) -> Float {
            let joints = people(scene, position)[0].joints, way = joints.turn("head").act([0, 0, 1])
            return asin(simd_dot(way, simd_normalize(joints.position("neck01") - joints.position("root"))))
        }
        #expect(tilt(.infantAirway, 0) < -0.2 && abs(tilt(.infantAirway, 1)) < 0.2, "\(tilt(.infantAirway, 0)) \(tilt(.infantAirway, 1))")
        #expect(tilt(.childAirway, 1) > tilt(.infantAirway, 1) + 0.15, "\(tilt(.childAirway, 1))")
    }

    @Test func theBreathingCheckIsShorterThanTenSeconds() throws {
        let beats = try #require(VisualScene.childCheck.story).beats
        #expect(beats.dropFirst().reduce(0) { $0 + $1.travel + $1.hold } < 10)
    }

    @Test func theHelperGoesBackToTheChestAtOnceAfterTheShock() throws {
        let beats = try #require(VisualScene.childClear.story).beats
        let shock = try #require(beats.firstIndex { $0.caption == "Press the shock button only when the device tells you to." })
        let back = try #require(beats.indices.first { index in
            guard index > shock else { return false }
            let people = beats[index].stage.people, chest = people[0].joints.point("spine02", ChildPoses.childChest)
            return Self.sides.contains { simd_distance(Self.heel(people[1].joints, $0), chest) < 0.012 }
        })
        #expect(beats[shock].hold + beats[(shock + 1) ..< back].reduce(0) { $0 + $1.travel + $1.hold } + beats[back].travel < 1.5)
    }

    @Test(arguments: [(VisualScene.adultCall, Float(1), CPRPoses.mouth), (.childCheck, 0.6, ChildPoses.childFace.mouth)])
    func theEarOfTheHelperIsOverTheMouthDuringTheBreathingCheck(_ scene: VisualScene, _ position: Float, _ place: V3) {
        let figures = people(scene, position)
        let ear = figures[1].joints.point("head", [0.078, 1.563, -0.034]), mouth = figures[0].joints.point("head", place)
        #expect(simd_distance(ear, mouth) < 0.05 && ear.y > mouth.y)
    }

    @Test(arguments: scenes)
    func objectsMoveWithoutJumps(_ scene: VisualScene) throws {
        let story = try #require(scene.story)
        func places(_ frame: Int) -> [(center: V3, turn: simd_quatf)] {
            let stage = story.stage(at: Float(frame) / 1000), joints = stage.people.map(\.joints)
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

    @Test func onlyTheRescueBreathsRaiseTheChestAndTheEyesOpenWithTheSignsOfLife() throws {
        func patient(_ scene: VisualScene) -> [ScenePerson] { (0 ... 400).map { people(scene, Float($0) / 400)[0].person } }
        let rises = patient(.adultBreaths).map { $0.breath > 0.9 }
        #expect(zip(rises, rises.dropFirst()).count { !$0 && $1 } == 2)
        for scene in [VisualScene.adultCall, .adultBlocked, .adultClear] { #expect(patient(scene).allSatisfy { $0.breath == 0 }, "\(scene)") }
        for scene in Self.scenes where scene != .adultUntil && scene != .childUntil {
            let closed: Float = Self.choking.contains(scene) ? 0 : 1
            #expect(patient(scene).allSatisfy { $0.eyesClosed == closed }, "\(scene)")
        }
        #expect(patient(.adultUntil).last?.eyesClosed == 0)
        let child = patient(.childUntil).map(\.eyesClosed)
        #expect(child.contains(0) && child.last == 1)
        for (scene, count) in [(VisualScene.childBreaths, 5), (.infantBreaths, 5), (.childCycle, 2), (.childObject, 1)] {
            let rises = patient(scene).map { $0.breath > 0.9 }
            #expect(zip(rises, rises.dropFirst()).count { !$0 && $1 } == count, "\(scene)")
        }
    }

    @Test func theFacesFitTheSteps() throws {
        for scene in Self.scenes {
            var breath: Float = 0
            for step in 0 ... 200 {
                let all = people(scene, Float(step) / 200).map(\.person)
                for (index, person) in all.enumerated() {
                    let face = person.expression, own = person.look.isPatient ? face["Relaxed"] : 1 - face["Relaxed"]!
                    #expect(own! == (person.look.isPatient ? person.eyesClosed : 1), "\(scene) \(step)")
                    #expect(face.weights.min() >= 0 && face.weights.sum() <= 1.001, "\(scene) \(step) \(index)")
                    if index == 0, !Self.choking.contains(scene) { #expect(face["Speech"] == 0 && face["RescueBreath"] == 0 && face["Effort"] == 0 && face["Attention"] == 0) }
                }
                if all[0].press > 0.9 { #expect(all[1].expression["Effort"]! > 0.5, "\(scene) \(step)") }
                if [.adultBreaths, .childBreaths, .infantBreaths, .childObject, .childCycle].contains(scene), all[0].breath > breath { #expect(all[1].expression["RescueBreath"]! > 0.99, "\(step)") }
                breath = all[0].breath
            }
        }
        let clear = try #require(VisualScene.adultClear.story).beats.filter { $0.caption != nil }
        #expect(clear[1].stage.people.map(\.expression) == [.relaxed, .speech, .attention])
        #expect(clear[2].stage.people.map(\.expression) == [.relaxed, .attention, .speech])
    }

    @Test @MainActor func theModelKeepsItsSkeletonClothesAndShapesWithAndWithoutTheShirt() async throws {
        for (look, bare) in [(ScenePerson.Look.patient, false), (.patient, true), (.child, false), (.infant, false), (.helper, false), (.second, false), (.choking, false)] {
            let source = try await SceneBody.load(look), mesh = try SceneBody.mesh(source, bareChest: bare), body = try SceneBody(source, mesh: mesh)
            #expect(body.partNames.isSuperset(of: ["Skin", "SkinUnderShirt", "Eyes", "Hair", "Shirt", "Trousers"]))
            #expect(body.partNames.isSuperset(of: ["Shoes", "Soles"]) == (look != .infant))
            #expect(body.shapeNames.isSuperset(of: ["ChestPress", "ChestRise", "EyesClosed"]))
            #expect(body.shapeNames.isSuperset(of: BodyRig.adult.shapes.keys))
            #expect(body.shapeNames.intersection(SceneExpression.shapes) == (look.isPatient && look != .choking ? ["Relaxed"] : ["Attention", "Effort", "Speech", "RescueBreath"]))
            #expect(mesh.contents.skeletons.contains { $0.joints.count == BodyRig.adult.names.count })
        }
    }

    /// On a virtual machine, a mesh that bends stops the app.
    @Test(arguments: [false, true]) @MainActor func aMeshThatDoesNotBendKeepsOnlyTheSurface(bare: Bool) async throws {
        let source = try await SceneBody.load(.patient), full = try SceneBody.mesh(source, bareChest: bare)
        let mesh = try SceneBody.mesh(source, bareChest: bare, bends: false), body = try SceneBody(source, mesh: mesh)
        func parts(_ mesh: MeshResource) -> [MeshResource.Part] { mesh.contents.models.flatMap { Array($0.parts) } }
        #expect(mesh.contents.skeletons.isEmpty && body.shapeNames.isEmpty)
        #expect(parts(mesh).allSatisfy { $0.jointInfluences == nil && $0.skeletonID == nil && $0.blendShapeNames.isEmpty })
        #expect(parts(mesh).map(\.materialIndex) == parts(full).map(\.materialIndex))
        #expect(parts(mesh).map(\.positions.count) == parts(full).map(\.positions.count))
        body.pose(SceneDrawing.Figure(ScenePerson(look: .patient, pose: CPRPoses.patient())))
    }

    @Test(arguments: scenes) func theHighlightKeepsTheHelperApartFromThePatient(_ scene: VisualScene) {
        let acting = SceneLayout(scene).actingPeople, looks = Set(people(scene, 0).enumerated().filter { acting.contains($0.offset) }.map(\.element.person.look))
        #expect(looks.contains(.helper))
        #expect(looks.contains(where: \.isPatient) == [.adultUntil, .childUntil, .childGasps, .coughExchange].contains(scene), "\(scene)")
    }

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

    @Test(arguments: [ScenePerson.Look.patient, .child, .infant, .helper, .second]) @MainActor func theHighlightMarksTheSkinAndTheClothesAreMatte(_ model: ScenePerson.Look) async throws {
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
        let pictures = body.materials.compactMap { $0 as? PhysicallyBasedMaterial }.filter { $0.baseColor.texture != nil && $0.normal.texture != nil }
        #expect(pictures.count == 6)
    }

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
        #expect(simd_distance(pads[0], joints.position("upperarm01_R")) < simd_distance(pads[0], joints.position("upperarm01_L")))
        #expect(simd_distance(pads[1], joints.position("upperarm01_L")) < simd_distance(pads[1], joints.position("upperarm01_R")))
        let head = joints.position("head")
        #expect(simd_distance(pads[0], head) < simd_distance(pads[1], head))
        let armpit = joints.position("upperarm01_L")
        #expect(abs(pads[1].y - armpit.y) < 0.03 && simd_distance(pads[1], armpit) < 0.22, "\(pads[1] - armpit)")
    }

    @Test(arguments: scenes) func theNumbersInTheCaptionsComeFromTheGuide(_ scene: VisualScene) throws {
        let id = scene.childStory != nil ? "cpr-child" : scene.recoveryStory != nil ? "recovery-position" : scene.chokingStory != nil ? "choking" : "cpr-adult"
        let guide = try GuideDocument.load(#require(GuideLibrary.bundledFiles[id]), id: id)
        let sourced = Set(guide.values.values.map { Int($0.amount) })
        for caption in try #require(scene.keyPoses()).map(\.caption) {
            func numbers(_ language: AppLanguage) -> [Int] {
                AppLocale(language: language, region: "GE").text(caption, table: "Visualizations").split { !$0.isASCII || !$0.isNumber }.compactMap { Int($0) }.sorted()
            }
            #expect(sourced.isSuperset(of: numbers(.english)), "\(caption)")
            for language in AppLanguage.allCases { #expect(numbers(language) == numbers(.english), "\(language) \(caption)") }
        }
    }

    @Test(arguments: [(VisualScene.adultClear, 1 ... 4), (.childClear, 2 ... 4)])
    func nobodyTouchesThePatientWhenTheDeviceGivesTheShock(_ scene: VisualScene, _ clear: ClosedRange<Int>) throws {
        let poses = try #require(scene.keyPoses())
        for pose in poses[clear] {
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

    private func parts(_ person: ScenePerson) -> [(from: V3, to: V3, radius: Float)] {
        let joints = person.joints, scale = person.look.rig.scale, nose = person.look == .child ? ChildPoses.childFace.nose : person.look == .infant ? ChildPoses.infantFace.nose : CPRPoses.Face.adult.nose
        let head = nose.z / CPRPoses.Face.adult.nose.z
        return [(joints.point("head", nose + V3(0, 0.007, -0.058) * head), joints.point("head", nose + V3(0, 0.067, -0.078) * head), 0.095 * head),
         (joints.position("spine01"), joints.position("spine03"), 0.13 * scale), (joints.position("spine03"), joints.position("root"), 0.125 * scale)]
            + Self.sides.flatMap { side in
                [("upperarm01", "lowerarm01", Float(0.05)), ("lowerarm01", "wrist", 0.035), ("upperleg01", "lowerleg01", 0.08), ("lowerleg01", "foot", 0.055)]
                    .map { (joints.position($0.0 + side.suffix), joints.position($0.1 + side.suffix), $0.2 * scale) }
            }
    }

    private func frames(_ scene: VisualScene) throws -> (stages: [SceneStage], rate: Float) {
        let story = try #require(scene.story), seconds = story.beats.reduce(Float(0)) { $0 + $1.travel }, count = Int(seconds * 30)
        return ((0 ... count).map { story.stage(at: Float($0) / Float(count)) }, Float(count) / seconds)
    }

    @Test(arguments: adult + child + recovery)
    func handsMoveAroundPeopleAndNotThroughThem(_ scene: VisualScene) throws {
        for (frame, stage) in try frames(scene).stages.enumerated() {
            for (index, person) in stage.people.enumerated() where person.look == .infant || !person.look.isPatient {
                let names = ["wrist", "finger3-1", "finger2-3", "finger3-3", "finger4-3", "finger5-3"] + (person.look == .infant ? ["foot"] : [])
                let points = names.flatMap { name in Self.sides.map { (name + $0.suffix, person.joints.position(name + $0.suffix)) } }
                for (other, figure) in stage.people.enumerated() where other != index {
                    for (part, body) in parts(figure).enumerated() {
                        let line = body.to - body.from, limit: Float = part == 0 ? 0.033 : part < 3 ? 0.01 : 0.025
                        for (name, point) in points {
                            let near = body.from + line * min(1, max(0, simd_dot(point - body.from, line) / simd_length_squared(line)))
                            #expect(body.radius - simd_distance(point, near) < limit, "\(scene) \(frame) \(index) \(name) \(other) \(part)")
                        }
                    }
                }
            }
        }
    }

    @Test(arguments: scenes)
    func elbowsDoNotFlipBetweenTwoSteps(_ scene: VisualScene) throws {
        let (stages, rate) = try frames(scene), joints = stages.map { $0.people.map(\.joints) }
        for (frame, (old, new)) in zip(joints, joints.dropFirst()).enumerated() {
            for person in old.indices {
                for name in Self.sides.map({ "lowerarm01" + $0.suffix }) {
                    #expect(simd_distance(old[person].position(name), new[person].position(name)) * rate < 4, "\(scene) \(frame) \(person) \(name)")
                }
            }
        }
    }

    @Test(arguments: [(VisualScene.recoveryCheek, 4, 1), (.recoveryRoll, 0, 1), (.alignedRoll, 2, 2)])
    func theHandRestsOnTheRaisedKnee(_ scene: VisualScene, _ step: Int, _ helper: Int) throws {
        let figures = try people(scene, #require(scene.keyPoses())[step].position), knee = figures[0].joints.position("lowerleg01_L")
        #expect(simd_distance(figures[helper].joints.position("finger3-1_R"), knee) < 0.10, "\(scene) \(simd_distance(figures[helper].joints.position("finger3-1_R"), knee))")
    }

    @Test(arguments: adult + child + [.recoveryBreathing])
    func theHeadTiltsOnlyWhenAHandIsOnTheForehead(_ scene: VisualScene) throws {
        func tilt(_ joints: BodyJoints) -> Float { simd_dot(joints.turn("head").act([0, 0, 1]), simd_normalize(joints.position("neck01") - joints.position("root"))) }
        let beats = try #require(scene.story).beats, (stages, rate) = try frames(scene)
        var last = Float.infinity, hips = V3.zero, ends: [Float] = []
        for beat in beats { ends.append((ends.last ?? 0) + beat.travel) }
        for (frame, stage) in stages.enumerated() {
            let patient = stage.people[0], joints = patient.joints, now = tilt(joints)
            defer { (last, hips) = (now, stage.people[1].joints.position("root")) }
            let beat = ends.firstIndex { $0 >= Float(frame) / rate } ?? beats.count - 1
            guard now > last + 0.001, beats[beat].cycle == nil else { continue }
            let face = patient.look == .child ? ChildPoses.childFace : patient.look == .infant ? ChildPoses.infantFace : CPRPoses.Face.adult
            let helper = stage.people[1].joints, forehead = joints.point("head", face.forehead)
            let gap = Self.sides.map { simd_distance(helper.position("finger3-1" + $0.suffix), forehead) }.min() ?? 1
            #expect(gap < 0.06, "\(scene) \(frame) \(gap)")
            #expect(simd_distance(helper.position("root"), hips) * rate < 0.3, "\(scene) \(frame)")
        }
    }

    @Test func theArmWithTheSecondPadIsNotFolded() throws {
        let second = try people(.adultPads, #require(VisualScene.adultPads.keyPoses())[3].position)[2].joints
        for side in Self.sides {
            let elbow = second.position("lowerarm01" + side.suffix), upper = second.position("upperarm01" + side.suffix) - elbow, lower = second.position("wrist" + side.suffix) - elbow
            #expect(simd_dot(simd_normalize(upper), simd_normalize(lower)) < 0.5, "\(side)")
        }
    }

    @Test(arguments: [(VisualScene.adultCall, 4), (.childCheck, 1), (.recoveryBreathing, 3)])
    func theHelperLooksAtTheChestDuringTheBreathingCheck(_ scene: VisualScene, _ step: Int) throws {
        let figures = try people(scene, #require(scene.keyPoses())[step].position), helper = figures[1].joints
        let way = figures[0].joints.position("spine02") + [0, 0.10, 0] - helper.position("eye_L"), sight = helper.turn("eye_L").act([0, 0, 1])
        #expect(simd_dot(simd_normalize(way), sight) > 0.9, "\(scene) \(sight)")
    }

    @Test(arguments: [VisualScene.adultResponse, .childResponse])
    func theHelperLooksAwayFromThePatientToShoutForHelp(_ scene: VisualScene) throws {
        let figures = try people(scene, #require(scene.keyPoses())[2].position), helper = figures[1].joints
        let way = figures[0].joints.position("head") - helper.position("eye_L"), sight = helper.turn("eye_L").act([0, 0, 1])
        #expect(simd_dot(simd_normalize(way), sight) < 0.5 && sight.y > -0.5, "\(scene) \(sight)")
    }

    @Test(arguments: adult + child)
    func theHeelsOfThePatientLieOnTheFloor(_ scene: VisualScene) throws {
        let patient = try #require(scene.story).stage(at: 0).people[0]
        guard patient.look != .infant else { return }
        for foot in [patient.pose.leftFoot, patient.pose.rightFoot] {
            let heel = foot.ankle + foot.turn.act(V3(0, -0.094, -0.05) * patient.look.rig.scale)
            #expect((0.01 ... 0.03).contains(heel.y), "\(scene) \(heel.y)")
        }
    }

    @Test func theHelperWithTheDeviceStaysClearOfTheHelperAtTheChest() throws {
        for stage in try frames(.adultDefibrillator).stages {
            #expect(simd_distance(stage.people[1].joints.position("head"), stage.people[2].joints.position("head")) > 0.22)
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
                    for body in parts(figure) {
                        let line = body.to - body.from
                        let near = body.from + line * min(1, max(0, simd_dot(point - body.from, line) / simd_length_squared(line)))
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
                    guard from.y < 0.062, to.y < 0.062 else { continue }
                    #expect(simd_length(V3(to.x - from.x, 0, to.z - from.z)) * Float(frames) / seconds < 0.15, "\(scene) \(frame) \(side)")
                }
            }
            before = now
        }
    }

    @Test func theHeadStartsBeforeTheTrunkAndTheTrunkBeforeTheHand() throws {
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
            story.stage(at: position, clock: clock).people.map(\.joints.positions)
        }
        for position: Float in [0, 0.4, 1] {
            let still = joints(position, nil), early = joints(position, 1.3), late = joints(position, 2.9)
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
