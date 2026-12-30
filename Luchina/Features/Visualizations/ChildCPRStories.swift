import simd

/// The poses of the child and infant CPR guide. The axes are the same as in `CPRPoses`: the patient lies along X with the head at negative X.
enum ChildPoses {
    typealias P = CPRPoses

    /// Points on the skin in the rest pose of each model, and the depth of the chest shape at full press.
    static let childChest = V3(0, 0.896, 0.0460), childDepth: Float = 0.05
    static let infantChest = V3(0, 0.458, 0.0490), infantDepth: Float = 0.04
    static let childFace = P.Face(mouth: [0, 1.0707, 0.0755], chin: [0, 1.0479, 0.0498], forehead: [0, 1.1816, 0.0701], nose: [0, 1.1053, 0.0764])
    static let infantFace = P.Face(mouth: [0, 0.5454, 0.0602], chin: [0, 0.5314, 0.0421], forehead: [0, 0.6412, 0.0665], nose: [0, 0.5779, 0.0677])
    private static let limp = SIMD8<Float>(0.1, 0.25, 0.3, 0.33, 0.36, 0, 0, 0)

    /// Bend the neck until the back of the head is on the floor.
    private static func rest(_ pose: BodyPose, _ rig: BodyRig, back points: [V3], hair: Float) -> BodyPose {
        var pose = pose, low: Float = -1, high: Float = 1.2
        for _ in 0 ..< 14 {
            pose.nod = (low + high) / 2
            let joints = BodyJoints(pose, rig: rig)
            if points.map({ joints.point("head", $0).y }).min() ?? 0 > hair { low = pose.nod } else { high = pose.nod }
        }
        return pose
    }

    /// `back` tilts the head back and lifts the chin.
    static func child(back: Float = 0) -> BodyPose {
        func side(_ side: Float) -> (BodyPose.Hand, BodyPose.Foot) {
            (.init(wrist: [0.345, 0.062, -0.172 * side], fingers: [1, -0.08, 0.02], palm: [0, -0.3, side], elbow: [0, -0.2, -side], curl: limp),
             .init(ankle: [0.876, 0.041, -0.11 * side], turn: simd_quatf(angle: -0.44 * side, axis: [1, 0, 0]) * P.lying, knee: [0, 1, -0.4 * side]))
        }
        let (left, leftFoot) = side(1), (right, rightFoot) = side(-1)
        return rest(BodyPose(hips: [0.3075, 0.070, 0], pelvis: P.lying, chest: P.lying, head: P.lying * P.tilt(-back), left: left, right: right, leftFoot: leftFoot, rightFoot: rightFoot),
                    .child, back: [[0, 1.111, -0.078], [0, 1.133, -0.094], [0, 1.166, -0.096], [0, 1.200, -0.080], [0, 1.222, -0.058]], hair: 0.006)
    }

    /// The arms and the legs of the infant lie loosely to the sides. At zero the head is in line with the neck. A negative `back` bends the head to the chest.
    static func infant(back: Float = 0) -> BodyPose {
        func side(_ side: Float) -> (BodyPose.Hand, BodyPose.Foot) {
            (.init(wrist: [0.060, 0.020, -0.225 * side], fingers: [0.5, 0, -side], palm: [0, 1, 0], elbow: [1, 0, 0], curl: limp),
             .init(ankle: [0.415, 0.028, -0.115 * side], turn: simd_quatf(angle: -0.9 * side, axis: [1, 0, 0]) * P.lying, knee: [0, 0.6, -side]))
        }
        let (left, leftFoot) = side(1), (right, rightFoot) = side(-1)
        return rest(BodyPose(hips: [0.181, 0.056, 0], pelvis: P.lying, chest: P.lying, head: P.lying * P.tilt(-back), left: left, right: right, leftFoot: leftFoot, rightFoot: rightFoot),
                    .infant, back: [[0, 0.577, -0.078], [0, 0.596, -0.083], [0, 0.623, -0.085], [0, 0.645, -0.079], [0, 0.675, -0.060]], hair: 0.003)
    }

    static let childRests = BodyJoints(child(), rig: .child), childTilted = BodyJoints(child(back: 0.32), rig: .child)
    static let infantRests = BodyJoints(infant(back: -0.4), rig: .infant), infantOpen = BodyJoints(infant(back: 0.06), rig: .infant)
    static let chest = childRests.point("spine02", childChest)

    /// On a small chest, the reader must see that no finger of the upper hand goes to the ribs.
    private static func raised(_ pose: BodyPose) -> BodyPose {
        var pose = pose
        pose.right.curl = SIMD8(0.1, 0.22, 0.22, 0.22, 0.22, 0, 0, 0)
        pose.right.thumb = 0.2
        return pose
    }

    /// Both hands or one hand on the chest of the child, released and pressed.
    static let released = raised(P.press(chest, knees: -0.32)), pressed = raised(P.press(chest - [0, childDepth, 0], knees: -0.32))
    static let oneReleased = P.press(chest, knees: -0.32, both: false), onePressed = P.press(chest - [0, childDepth, 0], knees: -0.32, both: false)
    static func compressions(_ count: Int, both: Bool = true) -> SceneCycle {
        both ? P.compressions(count, from: released, to: pressed) : P.compressions(count, from: oneReleased, to: onePressed)
    }

    // The helper kneels at the feet of the infant. The infant lies along Z with the head at positive Z.
    private static let turned = P.yaw(.pi / 2)
    static let lifted = infant(back: 0.06).placed(turned, [0, 0.018, 0.073])
    static let infantPoint = BodyJoints(lifted, rig: .infant).point("spine02", infantChest)

    /// The hands go around the chest. The thumbs lie side by side on the breastbone and the fingers support the back.
    /// Only the thumbs move, so the turn and the curl of the thumb have a value for each depth.
    static func encircle(_ share: Float) -> BodyPose {
        var pose = P.kneel(0, knees: -0.44, back: 0.08, lean: 1.32)
        let turn = simd_quatf(angle: 0.045, axis: [0, 1, 0]) * simd_quatf(angle: 1.138, axis: [1, 0, 0])
        for side in BodyPose.Side.allCases {
            let mirror = V3(side.sign, 1, 1), goal = infantPoint + [0.011 * side.sign, 0.007 - infantDepth * share, 0]
            pose[side] = .init(wrist: .zero, fingers: turn.act([0, 0, 1]) * mirror, palm: turn.act([-1, 0, 0]) * mirror, elbow: [side.sign, 0.2, -0.3],
                               curl: SIMD8(simd_mix(0.659, 0.130, share), 0.020, 0.235, 0.284, 0.120, 0, 0, 0), spread: 0.137, thumb: simd_mix(1.120, -0.190, share))
            let joints = BodyJoints(pose, rig: .adult)
            pose[side].wrist = joints.position("wrist" + side.suffix) + goal - P.tip(joints, "finger1", side)
        }
        return pose
    }
    /// The heel of one hand, for a helper with weak thumbs. The fingers go across the chest and not to the face.
    static func heel(_ share: Float) -> BodyPose {
        var pose = P.press(infantPoint - [0, infantDepth * share, 0], knees: -0.47, both: false, turn: -1.2)
        // The fingers stay above the small chest.
        for finger in 1 ... 4 { pose.left.curl[finger] -= 0.25 }
        return pose
    }
    static let heelReleased = heel(0), heelPressed = heel(1)
    static let around = encircle(0), squeezed = encircle(1)

    /// The mouth of the helper on the mouth of the child, or on the mouth and the nose of the infant.
    typealias Breath = (hold: BodyPose, blow: BodyPose, look: BodyPose)
    static let childBreath = breath(childTilted, childFace, on: childFace.mouth, knees: -0.32, pinch: true)
    static let infantBreath = breath(infantOpen, infantFace, on: (infantFace.mouth + infantFace.nose) / 2, knees: -0.30, pinch: false)

    static func breath(_ patient: BodyJoints, _ face: P.Face, on place: V3, knees: Float, pinch: Bool) -> Breath {
        let mouth = patient.point("head", place), x = mouth.x + 0.03
        var blow = P.bend(x, knees: knees, point: P.mouth, to: mouth - [0, 0.008, 0], head: P.tilt(1.42))
        var look = P.bend(x, knees: knees, point: P.mouth, to: mouth + [0.05, 0.13, -0.03], head: P.yaw(0.75) * P.tilt(1.35))
        P.holdHead(&blow, patient, face, pinch: pinch)
        P.holdHead(&look, patient, face, pinch: pinch)
        // Without a pinch the patient is an infant. The elbow stays above the short legs.
        if !pinch { blow.left.elbow = [0.3, 1, -0.8] }
        return (hold(patient, face, knees: knees), blow, look)
    }

    /// One hand on the forehead and the fingertips of the other hand on the bone of the chin.
    static func hold(_ patient: BodyJoints, _ face: P.Face, knees: Float, steep: Bool = false) -> BodyPose {
        let mouth = patient.point("head", face.mouth)
        var hold = P.bend(mouth.x + 0.03, knees: knees, point: P.mouth, to: mouth + [0, 0.16, -0.05], head: P.tilt(1.45))
        P.holdHead(&hold, patient, face, pinch: false, steep: steep)
        return hold
    }
}

extension VisualScene {
    /// The examples of the child and infant CPR guide.
    var childStory: SceneStory? {
        switch self {
        case .childResponse: ChildStories.response
        case .childCall: ChildStories.call
        case .childAirway: ChildStories.airway
        case .infantAirway: ChildStories.infantAirway
        case .childCheck: ChildStories.check
        case .childBreaths: ChildStories.breaths
        case .infantBreaths: ChildStories.infantBreaths
        case .childObject: ChildStories.object
        case .childPalm: ChildStories.palm
        case .infantThumbs: ChildStories.thumbs
        case .childDepth: ChildStories.depth
        case .infantDepth: ChildStories.infantDepth
        case .childCycle: ChildStories.cycle
        case .childDefibrillator: ChildStories.defibrillator
        case .childMode: ChildStories.mode
        case .childClear: ChildStories.clear
        case .childUntil: ChildStories.until
        case .childGasps: ChildStories.gasps
        default: nil
        }
    }
}

enum ChildStories {
    typealias P = CPRPoses
    typealias C = ChildPoses
    private typealias A = CPRStories

    private static func shot(_ scene: VisualScene, _ center: V3, _ half: Float, yaw: Float, up: Float) -> SceneFocus {
        A.shot(scene, center, half, yaw: yaw, up: up)
    }

    private static func stage(_ helper: BodyPose, _ pose: BodyPose = C.child(), look: ScenePerson.Look = .child, point: V3 = C.chest, focus: SceneFocus) -> SceneStage {
        SceneStage(people: [ScenePerson(look: look, pose: pose, eyesClosed: 1, expression: .relaxed),
                            ScenePerson(look: .helper, pose: helper, expression: helper.left.firm + helper.right.firm > 0 ? .effort : .attention)],
                   focus: focus, point: point)
    }

    private static let tilted = C.child(back: 0.32), open = C.infant(back: 0.06)
    private static let mouth = C.childTilted.point("head", C.childFace.mouth), infantMouth = C.infantOpen.point("head", C.infantFace.mouth)
    private static let beside = P.kneel(C.chest.x, knees: -0.32, back: 0.2, lean: 0.25)

    /// The straight arms, the shoulders and the depth of a compression from the side.
    private static func press(_ scene: VisualScene, yaw: Float = -0.35) -> SceneFocus { shot(scene, [0.02, 0.38, -0.18], 0.50, yaw: yaw, up: 0.32) }
    private static func head(_ scene: VisualScene, _ mouth: V3) -> SceneFocus { shot(scene, mouth + [0.13, 0.13, -0.10], 0.42, yaw: 0.62, up: 0.34) }
    private static func lips(_ scene: VisualScene, _ mouth: V3) -> SceneFocus { shot(scene, mouth + [0.04, 0.06, -0.03], 0.26, yaw: 0.65, up: 0.18) }

    /// Gasps with long pauses between them. The patient has no other breath.
    private static func gasps(_ stage: inout SceneStage, _ part: Float) {
        let gasp = max(0, 1 - abs(part - 0.14) * 14) + max(0, 1 - abs(part - 0.76) * 14)
        stage.people[0].breath = 0.6 * gasp
        stage.people[0].pose.head = stage.people[0].pose.head * P.tilt(-0.12 * gasp)
    }

    static let response: SceneStory = {
        var touch = P.kneel(0.05, knees: -0.32, back: 0.0, lean: 1.42)
        let shoulder = C.childRests.position("upperarm01_L")
        touch.right = .init(wrist: shoulder + [-0.03, 0.092, -0.085], fingers: [0.1, -0.1, 1], palm: [0, -1, -0.1], elbow: [-1, 0.3, -0.2], curl: SIMD8(0.1, 0.15, 0.15, 0.15, 0.15, 0, 0, 0), spread: 0.05)
        var story = SceneStory("Make sure that the place is safe for you and the child.", hold: 2.8, stage(beside, focus: shot(.childResponse, [0.22, 0.36, -0.20], 0.72, yaw: 0.45, up: 0.38)))
        story.go(1.4, lift: 0.06) {
            $0.people[1].pose = touch
            $0.people[1].expression = .speech
            $0.point = shoulder
            $0.focus = shot(.childResponse, [0.0, 0.32, -0.18], 0.50, yaw: 0.45, up: 0.38)
        }
        story.go(2.4, hold: 1.4, "Speak to the child and touch the child. Do not cause pain.", cycle: .init { stage, part in
            // Three light pats on the shoulder.
            stage.people[1].pose.right.wrist.y += 0.018 * abs(sin(3 * .pi * part))
        })
        story.go(1, hold: 4.8, "No response? Call the emergency number at once on speaker, or have somebody call.") { $0.people[1].pose.head = P.yaw(0.5) * P.tilt(0.35) }
        story.go(1.4, hold: 1, lift: 0.05, "If there is severe bleeding, control it at once.") {
            $0.people[1].expression = .attention
            $0.people[1].pose = beside
            $0.point = C.chest
            $0.focus = shot(.childResponse, [0.22, 0.36, -0.20], 0.72, yaw: 0.45, up: 0.38)
        }
        story.mirror = true
        return story
    }()

    static let call: SceneStory = {
        let phone = A.phone(beside), floor = V3(-0.40, 0.001, -0.27)
        var watch = P.kneel(-0.02, knees: -0.32, back: 0.2, lean: 0.35)
        watch.head = P.yaw(-0.35) * P.tilt(0.75)
        var first = stage(phone.pose, point: phone.screen, focus: shot(.childCall, [0.05, 0.66, -0.30], 0.52, yaw: 0.42, up: 0.44))
        first.props = [SceneProp(kind: .phone, place: phone.place, open: 0)]
        first.people[1].expression = .speech
        var story = SceneStory("If nobody has called, call the emergency number at once.", hold: 2.6, first)
        story.go(0.8, hold: 1.4, "Turn on the speaker.") {
            $0.focus = shot(.childCall, phone.screen + [0, 0.04, 0], 0.26, yaw: 0.42, up: 0.44)
            $0.props[0].open = 1
            $0.people[1].expression = .attention
        }
        story.go(1.3, hold: 1.2, "You can put the phone beside the child.") {
            $0.people[1].pose = A.putPhone(floor)
            $0.props[0].place = .scene(floor, P.yaw(0.5))
            $0.point = floor + [0, 0.01, 0]
            $0.focus = shot(.childCall, [-0.06, 0.32, -0.24], 0.58, yaw: 0.62, up: 0.44)
        }
        story.go(1.3, hold: 4.4, lift: 0.05, "Follow the operator. If you are alone and the call connects, stay with the child.") {
            $0.people[1].pose = watch
            $0.people[1].expression = .speech
            $0.point = C.childRests.point("head", C.childFace.mouth)
        }
        story.mirror = true
        return story
    }()

    static let airway: SceneStory = {
        let face = C.childRests.point("head", C.childFace.mouth)
        var story = SceneStory("Open the airway only if the child does not respond.", hold: 2.4, stage(beside, point: face, focus: shot(.childAirway, [0.0, 0.34, -0.16], 0.56, yaw: 0.62, up: 0.36)))
        story.go(1.4, hold: 3.4, lift: 0.06, "Put one hand on the forehead and the fingertips of the other hand on the bone of the chin.") {
            $0.people[1].pose = C.hold(C.childRests, C.childFace, knees: -0.32)
            $0.focus = head(.childAirway, face)
        }
        story.go(2.4, hold: 5.4, "If a neck injury is possible, move the neck as little as possible. Tilt the head slowly, only until the airway opens.") {
            $0.people[0].pose = C.child(back: 0.10)
            $0.people[1].pose = C.hold(BodyJoints(C.child(back: 0.10), rig: .child), C.childFace, knees: -0.32)
        }
        // The other case starts again from the head at rest.
        story.go(0.9, hold: 0.3) {
            $0.people[0].pose = C.child()
            $0.people[1].pose = C.hold(C.childRests, C.childFace, knees: -0.32)
        }
        story.go(1.4, hold: 5.4, "If you do not suspect a neck injury, tilt the head and lift the chin. An older child needs more tilt than an infant.") {
            $0.people[0].pose = tilted
            $0.people[1].pose = C.childBreath.hold
            $0.point = mouth
            $0.focus = shot(.childAirway, mouth + [0.06, 0.06, 0], 0.26, yaw: 0.25, up: 0.16)
        }
        story.mirror = true
        return story
    }()

    static let infantAirway: SceneStory = {
        let face = C.infantRests.point("head", C.infantFace.mouth)
        var story = SceneStory("Open the airway only if the infant does not respond.", hold: 2, stage(P.kneel(face.x + 0.1, knees: -0.30, back: 0.2, lean: 0.3), C.infant(back: -0.4), look: .infant, point: face,
                                                                                                    focus: shot(.infantAirway, face + [0.12, 0.05, -0.03], 0.30, yaw: 0.25, up: 0.20)))
        story.go(1.4, hold: 3.2, lift: 0.06, "Lift the chin with the fingertips on the bone, not on the soft part under it.") {
            $0.people[1].pose = C.hold(C.infantRests, C.infantFace, knees: -0.30, steep: true)
            $0.focus = shot(.infantAirway, infantMouth + [0.05, 0.05, 0], 0.22, yaw: 0.25, up: 0.16)
        }
        story.go(1.8, hold: 1.4, "Tilt the head of an infant only slightly.") {
            $0.people[0].pose = open
            $0.people[1].pose = C.infantBreath.hold
            $0.point = infantMouth
        }
        story.go(0.4, hold: 4.2, "The head is in line with the neck. Do not bend it far back.")
        story.mirror = true
        return story
    }()

    static let check: SceneStory = {
        let listen = A.listen(mouth.x + 0.05, knees: -0.32, C.childTilted, C.childFace)
        var story = SceneStory("Keep the airway open. Slow, laboured, irregular breathing, gasps and panting are not normal.", hold: 4.4, stage(C.childBreath.hold, tilted, point: mouth, focus: head(.childCheck, mouth)))
        // The whole check takes less than 10 seconds.
        story.go(1.4) {
            $0.people[1].pose = listen
            $0.focus = shot(.childCheck, mouth + [0.16, 0.12, -0.08], 0.46, yaw: 0.40, up: 0.30)
        }
        story.go(6.4, hold: 0.4, "For no more than 10 seconds, look for signs of life and chest movement, listen and feel for breathing on your cheek.", cycle: .init(move: gasps))
        story.go(1.4, "If the child does not respond, start CPR when the breathing is absent, not normal or uncertain.") { $0.people[1].pose = C.childBreath.hold }
        story.mirror = true
        return story
    }()

    /// One rescue breath: the lips meet, the chest rises, and the chest falls.
    private static func blow(_ story: inout SceneStory, _ breath: C.Breath, _ mouth: V3, _ chest: V3, last: String.LocalizationValue? = nil, hold: Float = 0) {
        story.go(0.7) {
            $0.people[1].pose = breath.blow
            $0.people[1].expression = .rescueBreath
            $0.point = mouth
        }
        story.go(1, hold: 0.1) { $0.people[0].breath = 1 }
        story.go(0.8, hold: hold, last) {
            $0.people[1].pose = breath.look
            $0.people[1].expression = .attention
            $0.people[0].breath = 0
            $0.point = chest
        }
    }

    static let breaths: SceneStory = {
        var story = SceneStory("Slow demonstration for a child aged 1 year or older. The head is tilted and the chin is lifted.", hold: 3, stage(C.childBreath.hold, tilted, point: mouth, focus: head(.childBreaths, mouth)))
        story.go(0.4, hold: 5, "If you cannot or will not give breaths, start compressions at once.")
        // The face of the helper hides the seal, so the reader first sees the pinched nose and the free mouth.
        story.go(1.8, hold: 0.1) {
            $0.people[1].pose = C.childBreath.look
            $0.focus = lips(.childBreaths, mouth)
        }
        story.go(1.6, hold: 3, "Pinch the soft part of the nose. Seal your lips around the mouth of the child.") {
            $0.people[1].pose = C.childBreath.blow
            $0.people[1].expression = .rescueBreath
        }
        // The reader gets the time before the breath. A pause after it looks like a long breath.
        story.go(2.6, hold: 0.1)
        story.go(1, hold: 0.2, "Blow for about 1 second until the chest rises.") {
            $0.people[0].breath = 1
            $0.focus = head(.childBreaths, mouth)
        }
        story.go(1, hold: 2.8, "Take your mouth away and watch the chest fall.") {
            $0.people[1].pose = C.childBreath.look
            $0.people[1].expression = .attention
            $0.people[0].breath = 0
            $0.point = C.chest
        }
        for _ in 0 ..< 3 { blow(&story, C.childBreath, mouth, C.chest) }
        blow(&story, C.childBreath, mouth, C.chest, last: "Make 5 attempts at rescue breaths in all.", hold: 3)
        story.mirror = true
        return story
    }()

    static let infantBreaths: SceneStory = {
        let chest = C.infantOpen.point("spine02", C.infantChest)
        var story = SceneStory("Slow demonstration. The head of the infant is in line with the neck. The chin is lifted.", hold: 3.6, stage(C.infantBreath.hold, open, look: .infant, point: infantMouth, focus: head(.infantBreaths, infantMouth)))
        story.go(0.4, hold: 5, "If you cannot or will not give breaths, start compressions at once.")
        story.go(1.8, hold: 0.1) {
            $0.people[1].pose = C.infantBreath.look
            $0.focus = lips(.infantBreaths, infantMouth)
        }
        story.go(1.6, hold: 3, "Cover the mouth and the nose of the infant with your mouth.") {
            $0.people[1].pose = C.infantBreath.blow
            $0.people[1].expression = .rescueBreath
        }
        // The reader gets the time before the breath. A pause after it looks like a long breath.
        story.go(2.6, hold: 0.1)
        story.go(1, hold: 0.2, "Blow for about 1 second until the chest rises.") {
            $0.people[0].breath = 1
            $0.focus = head(.infantBreaths, infantMouth)
        }
        story.go(1, hold: 2.8, "Take your mouth away and watch the chest fall.") {
            $0.people[1].pose = C.infantBreath.look
            $0.people[1].expression = .attention
            $0.people[0].breath = 0
            $0.point = chest
        }
        for _ in 0 ..< 3 { blow(&story, C.infantBreath, infantMouth, chest) }
        blow(&story, C.infantBreath, infantMouth, chest, last: "Make 5 attempts at rescue breaths in all.", hold: 3)
        story.mirror = true
        return story
    }()

    static let object: SceneStory = {
        let less = C.child(back: 0.20), start = BodyJoints(less, rig: .child), lip = C.childFace.mouth + [0, 0, 0.004]
        let first = C.breath(start, C.childFace, on: C.childFace.mouth, knees: -0.32, pinch: true), bead = start.point("head", lip)
        // The same grip as at the nose, but at the object between the lips.
        var grip = C.hold(start, C.childFace, knees: -0.32)
        P.holdHead(&grip, start, .init(mouth: lip, chin: C.childFace.chin, forehead: C.childFace.forehead, nose: lip), pinch: true)
        // The palm turns to the reader, so that the object is visible between the fingertips.
        var away = grip
        away.right = .init(wrist: bead + [-0.13, 0.05, -0.17], fingers: [0.35, 1, 0.1], palm: [0.25, -0.2, 1], elbow: [-1, -0.5, -0.3], curl: grip.right.curl)
        let floor = V3(-0.36, 0.0075, -0.27)
        var down = grip
        down.right.wrist += floor - bead
        let wrist = BodyJoints(grip, rig: .adult), turn = wrist.turn("wrist_R").inverse
        let held = SceneProp.Place.hand(1, .right, turn.act(bead - wrist.position("wrist_R")), turn)
        var story = SceneStory("Slow demonstration. You blow, but the chest does not rise.", hold: 2.6, {
            var stage = Self.stage(first.blow, less, point: bead, focus: head(.childObject, bead))
            stage.people[1].expression = .rescueBreath
            stage.props = [SceneProp(kind: .bead, place: .scene(bead, BodyPose.level))]
            return stage
        }())
        story.go(1.2, hold: 2, "Look into the mouth.") {
            $0.people[1].pose = C.hold(start, C.childFace, knees: -0.32)
            $0.people[1].expression = .attention
            $0.focus = lips(.childObject, bead)
        }
        story.go(1.2, hold: 3.2, "Remove an object only if you see it and can take it out easily.") { $0.people[1].pose = grip }
        story.go(0.05) { $0.props[0].place = held }
        story.go(1.2, hold: 2.8, "Do not search blindly and do not push the object deeper.") {
            $0.people[1].pose = away
            $0.point = $0.props[0].transform($0.people.map(\.joints)).center
        }
        story.go(1.1, hold: 0.1) {
            $0.people[1].pose = down
            $0.props[0].place = .scene(floor, BodyPose.level)
        }
        story.go(1.4, hold: 3, "Tilt the head or lift the chin more, but do not bend the neck too far.") {
            $0.people[0].pose = tilted
            $0.people[1].pose = C.childBreath.hold
            $0.point = mouth
            $0.focus = head(.childObject, mouth)
        }
        story.go(1) {
            $0.people[1].pose = C.childBreath.blow
            $0.people[1].expression = .rescueBreath
        }
        story.go(1, hold: 2, "If you have made fewer than 5 attempts, blow again.") { $0.people[0].breath = 1 }
        story.mirror = true
        return story
    }()

    static let palm: SceneStory = {
        var above = P.kneel(C.chest.x, knees: -0.32, back: 0.1, lean: 0.8)
        above.left = P.lowerHand(C.chest + [0, 0.12, -0.02])
        var story = SceneStory("After 5 attempts at rescue breaths, start compressions at once if there are no clear signs of life, even if the chest did not rise.", hold: 3.4, stage(beside, focus: shot(.childPalm, [0.10, 0.38, -0.18], 0.60, yaw: -0.65, up: 0.32)))
        story.go(1.2) { $0.people[1].pose = above }
        story.go(1, hold: 5.6, "Slow demonstration for a child aged 1 year or older. Put the heel of one hand on the lower half of the breastbone.") {
            $0.people[1].pose = C.oneReleased
            $0.focus = shot(.childPalm, C.chest + [0, 0.06, 0], 0.21, yaw: -0.55, up: 0.42)
        }
        story.go(0.8, hold: 2.6, "Keep the fingers off the ribs and the arm straight.") {
            $0.people[1].expression = .effort
            $0.focus = press(.childPalm)
        }
        story.go(2.18, hold: 0.6, "Press with one hand or with both hands.", cycle: C.compressions(4, both: false))
        story.go(1.2, hold: 2.4, "With two hands, put the heel of the other hand on top.") {
            $0.people[1].pose = C.released
            $0.focus = shot(.childPalm, C.chest + [0, 0.06, 0], 0.21, yaw: -0.55, up: 0.42)
        }
        story.go(1) { $0.focus = press(.childPalm) }
        story.go(3.27, "Keep both arms straight.", cycle: C.compressions(6))
        story.mirror = true
        return story
    }()

    private static let feet = P.kneel(0, knees: -0.44, back: 0.2, lean: 0.35)
    private static func infantStage(_ helper: BodyPose, _ focus: SceneFocus) -> SceneStage {
        var stage = Self.stage(helper, C.lifted, look: .infant, point: C.infantPoint, focus: focus)
        stage.ground = (center: [0, 0, -0.26], width: 1.96, depth: 1.32)
        return stage
    }
    private static func thumbs(_ scene: VisualScene) -> SceneFocus { shot(scene, C.infantPoint + [0, 0.03, -0.01], 0.20, yaw: 2.45, up: 0.80) }
    private static func bent(_ scene: VisualScene) -> SceneFocus { shot(scene, C.infantPoint + [0, 0.24, -0.16], 0.46, yaw: 0.75, up: 0.42) }

    static let thumbs: SceneStory = {
        var over = C.around
        for side in BodyPose.Side.allCases { over[side].wrist += [0.09 * side.sign, 0.10, -0.02] }
        var story = SceneStory("If a firm surface is right there, use it.", hold: 2, infantStage(feet, bent(.infantThumbs)))
        story.go(1.2) { $0.people[1].pose = over }
        story.go(1, hold: 3.2, "Slow demonstration. Put your hands around the chest of the infant.") { $0.people[1].pose = C.around }
        story.go(1.4, hold: 3, "Both thumbs are on the lower half of the breastbone.") {
            $0.people[1].expression = .effort
            $0.focus = thumbs(.infantThumbs)
        }
        story.go(4.36, hold: 0.4, "Press with both thumbs.", cycle: P.compressions(8, from: C.around, to: C.squeezed))
        story.go(1.2, hold: 3.6, lift: 0.05, "If your thumbs are too weak, use the heel of one or both hands.") {
            $0.people[1].pose = C.heelReleased
            // From this side, the reader sees that only the heel of the hand is on the chest.
            $0.focus = shot(.infantThumbs, C.infantPoint + [0, 0.03, -0.01], 0.20, yaw: 2.55, up: 0.44)
        }
        story.go(3.27, "Press with the heel of the hand.", cycle: P.compressions(6, from: C.heelReleased, to: C.heelPressed))
        return story
    }()

    static let depth: SceneStory = {
        var story = SceneStory("Press down at least one third of the depth of the chest: about 5 cm in a child, 5 to 6 cm in an adolescent, never deeper than 6 cm.", hold: 6, stage(C.released, focus: press(.childDepth)))
        story.go(1.2, hold: 2.8, "Slow demonstration. Press on the lower half of the breastbone.") {
            P.press(&$0, 1, from: C.released, to: C.pressed)
            $0.focus = shot(.childDepth, [0.02, 0.36, -0.14], 0.44, yaw: -0.38, up: 0.22)
        }
        story.go(1.2, hold: 2.4, "Let the chest rise completely. Do not lean on it.") { P.press(&$0, 0, from: C.released, to: C.pressed) }
        story.go(6.6, "This is the real speed. Press 100 to 120 times per minute, with as few pauses as possible.", cycle: C.compressions(12)) { $0.focus = press(.childDepth) }
        story.mirror = true
        return story
    }()

    static let infantDepth: SceneStory = {
        let side = shot(.infantDepth, C.infantPoint + [0, 0.02, 0], 0.16, yaw: 2.55, up: 0.58)
        var story = SceneStory("Press down at least one third of the depth of the chest: about 4 cm in an infant.", hold: 5, infantStage(C.around, thumbs(.infantDepth)))
        story.go(1.2, hold: 3.7, "Slow demonstration. Press with both thumbs on the lower half of the breastbone.") {
            P.press(&$0, 1, from: C.around, to: C.squeezed)
            $0.people[1].expression = .effort
            $0.focus = side
        }
        story.go(1.2, hold: 2.4, "Let the chest rise completely. Do not lean on it.") { P.press(&$0, 0, from: C.around, to: C.squeezed) }
        story.go(6.6, "This is the real speed. Press 100 to 120 times per minute, with as few pauses as possible.", cycle: P.compressions(12, from: C.around, to: C.squeezed))
        return story
    }()

    static let cycle: SceneStory = {
        var story = SceneStory("After each series of compressions, give 2 rescue breaths.", hold: 0.3, stage(C.released, focus: press(.childCycle, yaw: 0.75)))
        story.go(2.18, hold: 0.2, cycle: C.compressions(4))
        story.go(1.3, hold: 3, lift: 0.08, "Slow demonstration. Tilt the head and lift the chin again.") {
            $0.people[0].pose = tilted
            $0.people[1].pose = C.childBreath.hold
            $0.people[1].expression = .attention
            $0.point = mouth
            $0.focus = head(.childCycle, mouth)
        }
        blow(&story, C.childBreath, mouth, C.chest)
        blow(&story, C.childBreath, mouth, C.chest, last: "Give 2 breaths.", hold: 0.4)
        story.go(1.2, lift: 0.08) {
            $0.people[0].pose = C.child()
            $0.people[1].pose = C.released
            $0.people[1].expression = .effort
            $0.focus = press(.childCycle, yaw: 0.75)
        }
        story.go(6.55, hold: 0.3, "Give 2 breaths after every 30 compressions. If you are trained in CPR for children, after every 15.", cycle: C.compressions(12))
        story.go(4.36, "If you cannot or will not give breaths, continue compressions only.", cycle: C.compressions(8))
        story.mirror = true
        return story
    }()

    /// The team of the adult guide with a child between them. The first helper leans lower over a child, so the second one works farther away.
    private static let apart = V3(-0.12, 0, 0.22), device = A.device + apart
    private static func crew(_ helper: BodyPose, _ pose: BodyPose, open: Float = 1, _ focus: SceneFocus) -> SceneStage {
        var crew = A.crew(helper, pose, device: device, open: open)
        crew.people[0] = stage(helper, focus: focus).people[0]
        crew.people[2].pose = other(pose)
        crew.ground = (center: [0.26, 0, -0.22], width: 2.24, depth: 1.56)
        crew.point = C.chest
        crew.focus = focus
        return crew
    }
    private static func other(_ pose: BodyPose) -> BodyPose { A.second(pose).placed(BodyPose.level, apart) }
    private static func bring(_ stage: inout SceneStage, _ left: Float, _ right: Float) {
        A.bring(&stage, left, right)
        stage.people[2].pose = stage.people[2].pose.placed(BodyPose.level, apart)
        A.put(&stage, stage.props[0].transform([]).center + apart)
    }
    private static func team(_ scene: VisualScene) -> SceneFocus { shot(scene, [-0.08, 0.40, 0.12], 0.78, yaw: -0.52, up: 0.36) }
    private static func aside(_ scene: VisualScene) -> SceneFocus { shot(scene, device + [0.20, 0.38, -0.04], 0.74, yaw: 0.45, up: 0.48) }

    static let defibrillator: SceneStory = {
        var first = crew(C.released, A.secondKneels, open: 0, shot(.childDefibrillator, [0.10, 0.60, 0.30], 1.02, yaw: -0.52, up: 0.36))
        bring(&first, -1.36, -1.36)
        var story = SceneStory("You continue CPR. Your helper makes sure that help is called and then brings a defibrillator.", hold: 0.4, first)
        story.go(1.09, cycle: C.compressions(2)) { bring(&$0, -0.90, -1.36) }
        story.go(2.18, hold: 0.3, "The helper brings the device to the other side of the child.", cycle: C.compressions(4)) { bring(&$0, -0.90, -0.90) }
        story.go(2.18, hold: 0.3, "Your helper puts it beside the child.", cycle: C.compressions(4)) {
            $0.people[2].pose = other(A.setDown)
            A.put(&$0, device)
            $0.point = device + [0, 0.08, 0]
            $0.focus = aside(.childDefibrillator)
        }
        story.go(4.36, "Only a helper goes for a defibrillator. If you are alone, do not leave the child to look for one.", cycle: C.compressions(8)) {
            $0.people[2].pose = other(A.secondKneels)
            $0.focus = team(.childDefibrillator)
        }
        story.mirror = true
        return story
    }()

    static let mode: SceneStory = {
        var first = crew(C.released, A.secondKneels, open: 0, aside(.childMode))
        first.point = device + [0, 0.08, 0]
        let screen = A.device + [0, 0.0765, -0.035]
        var story = SceneStory("One person continues CPR. The other uses the defibrillator at once. No training is needed.", hold: 0.3, first)
        story.go(3.27, hold: 0.7, "Turn it on and do what the voice and the screen tell you.", cycle: C.compressions(6)) {
            $0.people[2].pose = other(A.pressButton(A.power))
            for index in $0.props.indices { $0.props[index].open = 1 }
            $0.point = A.power + apart
        }
        story.go(4.36, hold: 0.6, "Use child mode if the child weighs less than 25 kg (about 8 years).", cycle: C.compressions(8)) {
            $0.people[2].pose = other(A.secondKneels)
            $0.point = screen + apart
            $0.focus = shot(.childMode, device + [0.02, 0.10, 0.0], 0.28, yaw: 0.45, up: 0.62)
        }
        story.go(3.27, hold: 0.6, "From 25 kg, or if there is no child mode, use standard mode.", cycle: C.compressions(6))
        story.go(4.36, "Move the clothing aside and quickly dry a wet chest. The pads go directly on bare skin.", cycle: C.compressions(8)) {
            $0.people[2].pose = other(A.take(1, .left))
            $0.point = $0.props[1].transform([]).center
            $0.focus = aside(.childMode)
        }
        story.mirror = true
        return story
    }()

    /// The pads are on the skin under the clothes. Only the cables come out at the collar.
    private static func ready(_ helper: BodyPose, _ other: BodyPose, _ focus: SceneFocus) -> SceneStage {
        var stage = crew(helper, other, focus)
        let collar = C.childRests.point("neck01", [-0.035, 0.955, -0.02]), way = simd_normalize(V3(-0.5, 0, 1))
        let turn = simd_quatf(simd_float3x3(columns: (simd_cross([0, 1, 0], way), [0, 1, 0], way)))
        for index in 1 ... 2 { stage.props[index].place = .scene(collar + [0.012 * Float(index), 0, 0] - way * 0.045, turn) }
        return stage
    }

    static let clear: SceneStory = {
        // From the head of the child, the reader sees the button and the space between the child and both helpers.
        let around = shot(.childClear, [-0.14, 0.34, 0.0], 1.14, yaw: 1.75, up: 0.84)
        var looks = A.secondAway
        looks.head = P.yaw(-0.5) * P.tilt(0.3)
        var story = SceneStory("The pads are already on bare skin.", hold: 0.3, ready(C.released, A.secondKneels, around))
        story.go(3.27, hold: 0.4, "Continue CPR until the device tells you to stop.", cycle: C.compressions(6))
        story.go(0.9, hold: 4, "Nobody touches the child while the device checks the heart rhythm or gives a shock.") {
            $0.people[1].pose = A.away
            $0.people[1].expression = .speech
            $0.people[2].pose = other(A.secondAway)
        }
        story.go(1, hold: 6, "If a shock is needed, make sure that nobody touches the child. Some devices give the shock by themselves.") {
            $0.people[2].pose = other(looks)
            $0.people[1].expression = .attention
            $0.people[2].expression = .speech
        }
        // The finger comes slowly. The compressions start again as soon as it is on the button.
        story.go(3.5, hold: 0.3, "Press the shock button only when the device tells you to.") {
            $0.people[2].expression = .attention
            $0.people[2].pose = other(A.shocks)
            $0.point = device + [-0.06, 0.079, 0.045]
            $0.focus = shot(.childClear, device + [0.30, 0.30, -0.30], 0.98, yaw: 1.75, up: 0.84)
        }
        story.go(1.2) {
            $0.people[1].pose = C.released
            $0.people[1].expression = .effort
            $0.people[2].pose = other(A.secondKneels)
            $0.point = C.chest
            $0.focus = around
        }
        story.go(4.36, "After a shock, or if none is needed, start compressions again at once.", cycle: C.compressions(8))
        story.mirror = true
        return story
    }()

    /// The child lifts an arm, turns the head and bends a leg.
    private static let moves: BodyPose = {
        var moves = C.child()
        moves.right = .init(wrist: [0.12, 0.27, 0.15], fingers: [-0.4, 0.6, -0.7], palm: [-0.6, -0.3, 0.2], elbow: [0.6, -0.2, 0.7], curl: SIMD8(0.2, 0.4, 0.45, 0.5, 0.5, 0, 0, 0))
        moves.head = P.lying * P.yaw(0.35)
        moves.rightFoot = .init(ankle: [0.74, 0.07, 0.11], turn: simd_quatf(angle: 0.7, axis: [0, 0, -1]) * P.lying, knee: [0, 1, 0.1])
        return moves
    }()

    static let until: SceneStory = {
        var watches = P.kneel(C.chest.x, knees: -0.46, back: 0.26, lean: 0.10)
        watches.head = P.yaw(-0.35) * P.tilt(0.6)
        var story = SceneStory("Continue CPR until professionals take over or the child shows clear signs of life.", hold: 0.4, stage(C.released, focus: press(.childUntil)))
        story.go(5.45, hold: 0.4, "Gasps or irregular breathing do not count as normal breathing.", cycle: C.compressions(10))
        story.go(1.6, hold: 3.2, "Clear signs of life are movement on purpose, coughing or normal breathing.") {
            $0.people[1].pose = watches
            $0.people[1].expression = .attention
            $0.people[0].pose = moves
            $0.people[0].eyesClosed = 0
            $0.people[0].expression = .calm
            $0.focus = shot(.childUntil, [0.10, 0.40, -0.10], 0.70, yaw: -0.75, up: 0.48)
        }
        // The card is for a child who breathes but does not respond.
        story.go(1.6, lift: 0.08) {
            $0.people[0].pose = tilted
            $0.people[1].pose = C.childBreath.hold
            $0.people[0].eyesClosed = 1
            $0.people[0].expression = .relaxed
        }
        story.go(5, "If the child breathes normally but does not respond, use the card “Unconscious but breathing”.", cycle: .init { stage, part in
            stage.people[0].breath = 0.5 - 0.5 * cos(2 * .pi * 1.5 * part)
        }) { $0.people[0].breath = 1 }
        story.mirror = true
        return story
    }()

    static let gasps: SceneStory = {
        var story = SceneStory("Gasps or irregular breaths alone are not signs of life. Continue CPR.", hold: 0.4, stage(C.released, focus: press(.childGasps, yaw: 0.75)))
        story.go(5.45, hold: 0.3, "Do not stop compressions because of gasps.", cycle: .init { stage, part in
            C.compressions(10).move(&stage, part)
            gasps(&stage, part)
        })
        story.go(1.4, hold: 2, lift: 0.06, "Movement on purpose or coughing is a clear sign of life.") {
            $0.people[1].pose = beside
            $0.people[1].expression = .attention
            $0.people[0].pose.right = moves.right
            $0.people[0].pose.rightFoot = moves.rightFoot
            $0.point = C.childRests.point("head", C.childFace.mouth)
        }
        story.go(1.6, hold: 0.6, lift: 0.06) {
            $0.people[0].pose = tilted
            // The knee stays bent until the signs of life stop.
            $0.people[0].pose.rightFoot = moves.rightFoot
            $0.people[1].pose = C.childBreath.hold
            $0.point = mouth
            $0.focus = head(.childGasps, mouth)
        }
        blow(&story, C.childBreath, mouth, C.chest)
        blow(&story, C.childBreath, mouth, C.chest, last: "If the child shows signs of life but does not breathe normally, give only rescue breaths.", hold: 1.6)
        story.go(1.2, lift: 0.08) {
            $0.people[0].pose = C.child()
            $0.people[1].pose = C.released
            $0.people[1].expression = .effort
            $0.focus = press(.childGasps, yaw: 0.75)
        }
        story.go(4.36, "If the signs of life stop, start compressions again.", cycle: C.compressions(8))
        story.mirror = true
        return story
    }()
}
