import simd

/// The poses of the adult CPR guide. The patient lies along X with the head at negative X. The helper kneels at negative Z.
/// The stories show the mirror image: the helper is on the right side of the patient, and the left side is open for a pad.
enum CPRPoses {
    static func tilt(_ angle: Float) -> simd_quatf { simd_quatf(angle: angle, axis: [1, 0, 0]) }
    static func yaw(_ angle: Float) -> simd_quatf { simd_quatf(angle: angle, axis: [0, 1, 0]) }

    /// On the back: the left side of the patient is at the helper.
    static let lying = simd_quatf(simd_float3x3(columns: ([0, 0, -1], [-1, 0, 0], [0, 1, 0])))
    private static let relaxed = SIMD8<Float>(0.1, 0.25, 0.3, 0.33, 0.36, 0, 0, 0)

    /// `back` tilts the head and lifts the chin. The neck rises with it, so the back of the head stays on the floor.
    /// With `apart`, the left arm is away from the side. A hand with a pad fits between the arm and the chest.
    static func patient(back: Float = 0, apart: Bool = false) -> BodyPose {
        BodyPose(hips: [0.42, 0.088, 0], pelvis: lying, chest: lying, head: lying * tilt(-back), nod: 0.39 - 1.17 * back,
                 left: .init(wrist: [0.455, 0.084, -0.235], fingers: [1, -0.08, 0.02], palm: [0, -0.3, 1], elbow: [0, -0.2, -1], curl: relaxed),
                 right: .init(wrist: apart ? [0.36, 0.081, 0.47] : [0.43, 0.081, 0.295], fingers: [1, -0.08, apart ? 0.5 : -0.05], palm: [0, -0.5, -1], elbow: [0, 0, 1], curl: relaxed),
                 leftFoot: .init(ankle: [1.232, 0.052, -0.15], turn: simd_quatf(angle: -0.44, axis: [1, 0, 0]) * lying, knee: [0, 1, -0.4]),
                 rightFoot: .init(ankle: [1.232, 0.052, 0.15], turn: simd_quatf(angle: 0.44, axis: [1, 0, 0]) * lying, knee: [0, 1, 0.4]))
    }

    /// Points on the skin in the rest pose of the model.
    static let breastbone = V3(0, 1.250, 0.0575), mouth = V3(0, 1.513, 0.078)
    /// The points of the head that the hands of a helper touch.
    struct Face {
        let mouth: V3, chin: V3, forehead: V3, nose: V3
        static let adult = Self(mouth: CPRPoses.mouth, chin: [0, 1.48, 0.049], forehead: [0, 1.643, 0.069], nose: [0, 1.553, 0.078])
    }
    /// The depth of the chest shape in the model at full press.
    static let depth: Float = 0.055

    static let resting = BodyJoints(patient(), rig: .adult)
    static let tilted = BodyJoints(patient(back: 0.42), rig: .adult)
    static let chest = resting.point("spine02", breastbone)

    /// Kneel with both knees and the tops of the feet on the floor. `back` moves the hips behind the knees.
    static func kneel(_ x: Float, knees z: Float = -0.37, back: Float, lean: Float, chest: simd_quatf? = nil, head: simd_quatf? = nil) -> BodyPose {
        let height = 0.058 + (0.3825 * 0.3825 - 0.0004 - back * back).squareRoot()
        func foot(_ side: Float) -> BodyPose.Foot {
            let hip = V3(x + 0.11 * side, height, z - back), knee = V3(x + 0.13 * side, 0.058, z), ankle = V3(x + 0.15 * side, 0.07, z - 0.432)
            return .init(ankle: ankle, turn: tilt(2.95), knee: knee - (hip + ankle) / 2)
        }
        // The hands lie on the front of the thighs. Their distance goes along the normal, because the thigh is steep in a high kneel.
        let down = simd_normalize(V3(0, 0.058 - height, back)), out = V3(0, down.z, -down.y)
        func thigh(_ side: Float) -> BodyPose.Hand {
            .init(wrist: V3(x + 0.13 * side, height, z - back) + 0.13 * down + 0.115 * out, fingers: down + [-0.1 * side, 0, 0], palm: -out,
                  elbow: [side, 0, -0.6], curl: SIMD8(0.1, 0.2, 0.2, 0.2, 0.2, 0, 0, 0), thumb: 0.5)
        }
        return BodyPose(hips: [x, height, z - back], pelvis: tilt(lean * 0.55), chest: chest ?? tilt(lean), head: head ?? tilt(lean + 0.1),
                        left: thigh(1), right: thigh(-1), leftFoot: foot(1), rightFoot: foot(-1))
    }

    /// The wrist for a hand that puts its heel on a point.
    static func heel(_ point: V3, _ fingers: V3, _ palm: V3) -> V3 {
        let along = simd_normalize(fingers), out = simd_normalize(palm - along * simd_dot(palm, along))
        return point - along * 0.03 - out * 0.027
    }

    /// `turn` is the angle of the fingers around the point.
    static func lowerHand(_ point: V3, firm: Float = 0, turn: Float = 0) -> BodyPose.Hand {
        let fingers = yaw(turn).act([-0.14, 0.48, 1]), palm = yaw(turn).act([0, -1, 0.48])
        return .init(wrist: heel(point, fingers, palm), fingers: fingers, palm: palm, elbow: [1, 0.2, 0.3],
                     curl: SIMD8(repeating: -0.1), spread: 0.09, thumb: 0.9, firm: firm)
    }

    /// The fingers go down between the fingers of the lower hand. The hand is half a finger to the side for this.
    static func upperHand(_ point: V3, firm: Float = 0) -> BodyPose.Hand {
        let fingers = V3(0.10, 0.43, 1), palm = V3(0, -1, 0.43)
        return .init(wrist: heel(point + [0.010, 0.030, 0], fingers, palm), fingers: fingers, palm: palm, elbow: [-1, 0.2, 0.3],
                     curl: SIMD8(0.2, 0.5, 0.5, 0.5, 0.5, 0, 0, 0), spread: 0.09, thumb: 0.6, firm: firm)
    }

    /// Straight arms with the shoulders over the hands. The trunk leans until the lower arm is straight.
    /// With one hand, the other hand stays on the thigh.
    static func press(_ point: V3, knees: Float = -0.37, both: Bool = true, turn: Float = 0) -> BodyPose {
        func pose(_ lean: Float) -> BodyPose {
            var pose = kneel(point.x, knees: knees, back: 0.06, lean: lean)
            pose.left = lowerHand(point, firm: both ? 0 : 1, turn: turn)
            if both { pose.right = upperHand(point, firm: 1) }
            return pose
        }
        var low: Float = 0.3, high: Float = 1.4
        for _ in 0 ..< 14 {
            let middle = (low + high) / 2, joints = BodyJoints(pose(middle), rig: .adult)
            if simd_distance(joints.position("upperarm01_L"), pose(middle).left.wrist) > 0.489 { low = middle } else { high = middle }
        }
        return pose(low)
    }

    static let released = press(chest), pressed = press(chest - [0, depth, 0])

    /// One compression from the released chest to the full depth.
    static func press(_ stage: inout SceneStage, _ share: Float, from released: BodyPose = released, to pressed: BodyPose = pressed) {
        stage.people[0].press = share
        stage.people[1].pose = .mix(released, pressed, share)
    }

    /// Even compressions. Each one releases the chest completely.
    static func compressions(_ count: Int, from released: BodyPose = released, to pressed: BodyPose = pressed) -> SceneCycle {
        SceneCycle { stage, part in press(&stage, 0.5 - 0.5 * cos(2 * .pi * Float(count) * part), from: released, to: pressed) }
    }

    /// Lean until a point of the head is at its goal.
    static func bend(_ x: Float, knees: Float, point: V3, to goal: V3, chest: (Float) -> simd_quatf = tilt, head: simd_quatf) -> BodyPose {
        var back: Float = 0.1, lean: Float = 1.2, pose = kneel(x, knees: knees, back: back, lean: lean, chest: chest(lean), head: head)
        func error(_ back: Float, _ lean: Float) -> (BodyPose, V3) {
            let pose = kneel(x, knees: knees, back: back, lean: lean, chest: chest(lean), head: head)
            return (pose, goal - BodyJoints(pose, rig: .adult).point("head", point))
        }
        for _ in 0 ..< 8 {
            let (now, miss) = error(back, lean), a = error(back + 0.01, lean).1, b = error(back, lean + 0.01).1
            pose = now
            let ba = (miss - a) / 0.01, bb = (miss - b) / 0.01, det = ba.y * bb.z - ba.z * bb.y
            guard abs(det) > 1e-6 else { break }
            back = min(max(back + (miss.y * bb.z - miss.z * bb.y) / det, -0.1), 0.34)
            lean = min(max(lean + (ba.y * miss.z - ba.z * miss.y) / det, 0.2), 2.05)
        }
        pose.hips.x += error(back, lean).1.x
        return pose
    }

    /// Put a joint of the hand on a point. The direction of the hand does not change.
    static func touch(_ pose: inout BodyPose, _ side: BodyPose.Side, _ joint: String, _ goal: V3) {
        let joints = BodyJoints(pose, rig: .adult)
        pose[side].wrist = goal - (joints.position(joint + side.suffix) - joints.position("wrist" + side.suffix))
    }

    /// Stand with the feet at different depths. The floor is at zero.
    static func stand(_ x: Float, left: Float, right: Float, lean: Float = 0.08) -> BodyPose {
        func foot(_ side: Float, _ z: Float) -> BodyPose.Foot { .init(ankle: [x + 0.11 * side, 0.094, z], turn: yaw(0.12 * side), knee: [0.1 * side, 0, 1]) }
        let hand = BodyPose.Hand(wrist: .zero, fingers: [0, -1, 0.2], palm: [0, 0, -1], elbow: [0, 0, -1])
        return BodyPose(hips: [x, abs(left - right) > 0.1 ? 0.833 : 0.883, (left + right) / 2 - 0.01], pelvis: tilt(lean * 0.5), chest: tilt(lean), head: tilt(lean + 0.15),
                        left: hand, right: hand, leftFoot: foot(1, left), rightFoot: foot(-1, right))
    }

    /// The hands hold a box by its sides. The box is 24 cm wide and its base is at the point.
    static func carry(_ pose: inout BodyPose, _ base: V3) {
        for side in BodyPose.Side.allCases {
            pose[side] = .init(wrist: base + [side.sign * 0.152, 0.045, -0.075], fingers: [-0.05 * side.sign, -0.25, 1], palm: [-side.sign, 0, 0],
                               elbow: [side.sign, -0.5, -0.6], curl: SIMD8(0.1, 0.12, 0.12, 0.12, 0.12, 0, 0, 0), thumb: 0.3)
        }
    }

    /// The places of the pads on the bare chest, before the mirror. In the scene they are below the right collarbone
    /// and on the left side below the armpit.
    enum Pad { case collarbone, side }

    /// The left pad is directly below the armpit, in the middle between the front and the back of the chest.
    /// The numbers fit the skin of the model. The pad bends across and along by these curvatures.
    static func pad(_ pad: Pad) -> (center: V3, turn: simd_quatf, out: V3, bend: SIMD2<Float>) {
        let high = pad == .collarbone, body = resting.turn("spine02")
        let rest = high ? V3(0.079, 1.328, 0.0226) : V3(-0.1403, 1.1855, -0.050)
        let out = simd_normalize(high ? V3(0.377, 0.274, 0.885) : V3(-0.988, -0.145, 0.060)), up = high ? V3(-0.35, 1, 0) : V3(0, 1, -0.2)
        let long = simd_normalize(up - out * simd_dot(up, out))
        let turn = simd_quatf(simd_float3x3(columns: (simd_cross(out, long), out, long)))
        return (resting.point("spine02", rest + out * 0.002), body * turn, body.act(out), high ? [6, 5.7] : [15.4, -2.4])
    }

    /// The end of a finger. The last joint is under the nail.
    static func tip(_ joints: BodyJoints, _ finger: String, _ side: BodyPose.Side) -> V3 {
        let last = BodyRig.adult.position(finger + "-3" + side.suffix), before = BodyRig.adult.position(finger + "-2" + side.suffix)
        return joints.point(finger + "-3" + side.suffix, last + simd_normalize(last - before) * 0.022)
    }

    /// The heel of the hand stays on the forehead. The thumb and the index finger close the nose from both sides.
    private static func pinch(_ pose: inout BodyPose, _ patient: BodyJoints, _ nose: V3) {
        let turn = patient.turn("head") * simd_quatf(angle: -0.37, axis: [0, 0, 1]) * tilt(-0.50) * yaw(0.073)
        pose.right = .init(wrist: .zero, fingers: turn.act([0, -1, 0]), palm: turn.act([0, 0, -1]), elbow: [-1, 0.5, 0],
                           curl: SIMD8(0.02, 0.61, 0.86, 0.96, 1.01, 0, 0, 0))
        let joints = BodyJoints(pose, rig: .adult), grip = (tip(joints, "finger1", .right) + tip(joints, "finger2", .right)) / 2
        pose.right.wrist = joints.position("wrist_R") + patient.point("head", nose) - grip
    }

    /// The hands tilt the head: the right one is on the forehead, two fingers of the left one lift the chin.
    static func holdHead(_ pose: inout BodyPose, _ patient: BodyJoints, _ face: Face = .adult, pinch: Bool, steep: Bool = false) {
        let along = patient.turn("head").act([0, -1, 0]), out = patient.turn("head").act([0, 0, 1])
        // The fingers go across the forehead. The eyes, the nose and the mouth stay free.
        pose.right = .init(wrist: .zero, fingers: [0, 0, 1], palm: -out, elbow: [-1, 0.5, 0],
                           curl: SIMD8(0, 0.35, 0.35, 0.35, 0.35, 0, 0, 0), thumb: 0.2)
        pose.right.wrist = patient.point("head", face.forehead) - pose.right.fingers * 0.085 + out * 0.026 - along * 0.012
        if pinch { self.pinch(&pose, patient, face.nose) }
        // When the chin is near the chest, the hand comes from above and does not go through the clothes.
        pose.left = .init(wrist: .zero, fingers: steep ? [-0.3, -0.9, 0.3] : [-0.7, -0.55, 0.2], palm: steep ? [-0.9, 0.3, 0] : [-0.6, 0.7, 0], elbow: [1, 0.6, 0],
                          curl: SIMD8(1.2, 0.25, 0.25, 1.4, 1.4, 0, 0, 0), thumb: -0.4)
        // The tips of the index and the middle finger are on the bone of the chin, on both sides of its middle.
        let joints = BodyJoints(pose, rig: .adult), tips = (tip(joints, "finger2", .left) + tip(joints, "finger3", .left)) / 2
        pose.left.wrist = joints.position("wrist_L") + patient.point("head", face.chin) - along * 0.014 + out * 0.004 - tips
    }
}

extension VisualScene {
    /// The example as a list of poses with captions. The older studies have none.
    var story: SceneStory? {
        guard BodyRig.bundled != nil else { return nil }
        return switch self {
        case .adultResponse: CPRStories.response
        case .adultCall: CPRStories.call
        case .adultStart: CPRStories.start
        case .adultHeel: CPRStories.hands
        case .adultRecoil: CPRStories.compressions
        case .adultBreaths: CPRStories.breaths
        case .adultBlocked: CPRStories.blocked
        case .adultDefibrillator: CPRStories.defibrillator
        case .adultPads: CPRStories.pads
        case .adultClear: CPRStories.clear
        case .adultResume: CPRStories.resume
        case .adultUntil: CPRStories.until
        default: childStory ?? recoveryStory ?? chokingStory
        }
    }
}

enum CPRStories {
    private typealias P = CPRPoses
    /// The camera looks from this side and height, whatever the overview of the scene is.
    static func shot(_ scene: VisualScene, _ center: V3, _ half: Float, yaw: Float, up: Float) -> SceneFocus {
        let overview = SceneViewpoint.overview(scene)
        // The stories show the mirror image, so the turn has the other sign.
        return SceneFocus(center: center, half: half, turn: overview.yaw - yaw, tilt: up - overview.elevation)
    }

    /// The straight arms, the shoulders and the depth of a compression from the side.
    private static func press(_ scene: VisualScene, yaw: Float = -0.75) -> SceneFocus { shot(scene, [0.0, 0.41, -0.20], 0.53, yaw: yaw, up: 0.30) }
    private static func airway(_ scene: VisualScene) -> SceneFocus { shot(scene, P.tilted.point("head", P.mouth) + [0.13, 0.13, -0.10], 0.42, yaw: 0.62, up: 0.34) }
    private static func lips(_ scene: VisualScene) -> SceneFocus { shot(scene, P.tilted.point("head", P.mouth) + [0.05, 0.11, -0.06], 0.36, yaw: 0.95, up: 0.20) }

    private static func stage(_ helper: BodyPose, back: Float = 0) -> SceneStage {
        // The face of the patient is relaxed. Who starts at the compressions already shows a light effort.
        SceneStage(people: [ScenePerson(look: .patient, pose: P.patient(back: back), eyesClosed: 1, expression: .relaxed),
                            ScenePerson(look: .helper, pose: helper, expression: helper.right.firm > 0 ? .effort : .attention)], point: P.chest)
    }

    /// The points where the steps happen.
    private static let mouth = P.tilted.point("head", P.mouth), face = P.resting.point("head", P.mouth)
    private static let near = P.resting.position("upperarm01_L") + [0, 0.05, 0]

    private static let beside = P.kneel(P.chest.x, back: 0.2, lean: 0.25)
    private static let atHead = P.kneel(-0.16, knees: -0.36, back: 0.2, lean: 0.3)

    static let response: SceneStory = {
        var shoulders = P.kneel(-0.02, back: 0.0, lean: 1.27)
        for side in BodyPose.Side.allCases {
            // The right hand of the helper takes the near shoulder.
            let near = side == .right
            let goal = P.resting.position(near ? "upperarm01_L" : "upperarm01_R") + V3(near ? -0.02 : -0.015, 0.075, near ? 0 : 0.03)
            shoulders[side] = .init(wrist: goal + V3(near ? -0.02 : 0.03, near ? 0.03 : 0.05, -0.09), fingers: [near ? 0.1 : -0.2, near ? 0 : -0.35, 1], palm: [0, -1, near ? 0 : -0.35],
                                    elbow: [side.sign, 0.3, -0.2], spread: 0.05)
        }
        var story = SceneStory("Make sure that the place is safe. Kneel beside the person.", hold: 2.8, stage(beside))
        story.go(1.4, lift: 0.08) {
            $0.people[1].pose = shoulders
            $0.people[1].expression = .speech
            $0.point = near
            $0.focus = shot(.adultResponse, [-0.05, 0.38, -0.20], 0.56, yaw: 0.45, up: 0.38)
        }
        story.go(1.6, hold: 1.2, "Shake the shoulders gently and ask loudly: “Are you all right?”", cycle: .init { stage, part in
            let shake = 0.012 * sin(6 * .pi * part) * sin(.pi * part)
            stage.people[1].pose.left.wrist.z += shake
            stage.people[1].pose.right.wrist.z += shake
            stage.people[0].pose.chest = simd_quatf(angle: shake * 2, axis: [1, 0, 0]) * stage.people[0].pose.chest
        })
        story.go(1, hold: 4, "Watch for a reply or a movement on purpose. If there is none, shout for help.") {
            // The helper looks up and shouts. The hands stay on the shoulders.
            $0.people[1].pose.head = P.yaw(0.5) * P.tilt(0.35)
        }
        story.go(1.4, lift: 0.05, "The person does not react. Go to the next step.") {
            $0.people[1].expression = .attention
            $0.point = face
            $0.people[1].pose = beside
            $0.focus = .whole
        }
        story.mirror = true
        return story
    }()

    /// The helper holds a phone in one hand and has a finger of the other hand at the screen.
    static func phone(_ pose: BodyPose) -> (pose: BodyPose, place: SceneProp.Place, screen: V3) {
        var phone = pose
        phone.right = .init(wrist: [-0.03, 0.60, -0.26], fingers: [0.62, 0.62, 0.25], palm: [0, 0.35, -1], elbow: [-1, -0.7, -0.1], curl: SIMD8(0.35, 0.25, 0.3, 0.35, 0.4, 0, 0, 0))
        phone.head = P.tilt(0.62)
        let grip = SceneProp.palm(1, .right, along: 0.10, out: 0.030)
        phone.left = .init(wrist: .zero, fingers: [-0.75, 0.45, 0.35], palm: [-0.1, -0.5, 1], elbow: [1, -0.7, 0], curl: SIMD8(0.3, 0.05, 0.9, 1, 1, 0, 0, 0))
        let screen = SceneProp(kind: .phone, place: grip).transform([P.resting, BodyJoints(phone, rig: .adult)])
        P.touch(&phone, .left, "finger2-3", screen.center + screen.turn.act([0.01, 0.035, 0.02]))
        return (phone, grip, screen.center)
    }

    /// The hand puts the phone on the floor beside the head.
    static func putPhone(_ floor: V3) -> BodyPose {
        var put = P.kneel(floor.x + 0.34, knees: -0.40, back: 0.26, lean: 1.25)
        put.right = .init(wrist: floor + [0.08, 0.076, -0.06], fingers: [-0.7, -0.1, 0.7], palm: [0, -1, 0], elbow: [-1, 0.4, -0.3], curl: SIMD8(0, 0.1, 0.1, 0.1, 0.1, 0, 0, 0))
        return put
    }

    /// The ear is over the mouth of the patient. The eyes look along the chest.
    static func listen(_ x: Float, knees: Float, _ patient: BodyJoints, _ face: CPRPoses.Face) -> BodyPose {
        let ear = V3(-0.078, 1.563, -0.034), turn = simd_quatf(simd_float3x3(columns: ([0, 1, 0], [0, 0, 1], [1, 0, 0])))
        var listen = P.bend(x, knees: knees, point: ear, to: patient.point("head", face.mouth) + [0, 0.035, 0],
                            chest: { P.yaw(0.35) * P.tilt($0) }, head: simd_quatf(angle: -0.2, axis: [0, 0, 1]) * turn)
        P.holdHead(&listen, patient, face, pinch: false)
        return listen
    }

    static let call: SceneStory = {
        let phone = Self.phone(beside), floor = V3(-0.46, 0.001, -0.33), put = putPhone(floor), listen = Self.listen(-0.16, knees: -0.36, P.tilted, .adult)
        var first = stage(phone.pose)
        first.props = [SceneProp(kind: .phone, place: phone.place, open: 0)]
        first.focus = SceneFocus(center: [0.05, 0.70, -0.32], half: 0.50)
        first.point = phone.screen
        first.people[1].expression = .speech
        var story = SceneStory("Call the emergency number.", hold: 2, first)
        story.go(0.8, hold: 1.2, "Turn on the speaker.") {
            $0.props[0].open = 1
            $0.people[1].expression = .attention
        }
        story.go(1.3, hold: 1, "Put the phone beside the head.") {
            $0.people[1].pose = put
            $0.props[0].place = .scene(floor, P.yaw(0.5))
            $0.point = floor + [0, 0.01, 0]
            $0.focus = shot(.adultCall, [-0.16, 0.34, -0.28], 0.58, yaw: 0.62, up: 0.44)
        }
        story.go(1.5, hold: 1.9, lift: 0.08, "Gently tilt the head back and lift the chin.") {
            $0.people[1].pose = listen
            $0.point = mouth
            $0.people[0].pose = P.patient(back: 0.42)
            $0.focus = airway(.adultCall)
        }
        story.go(4, "Look, listen and feel for normal breathing. The chest does not rise.")
        story.mirror = true
        return story
    }()

    static let start: SceneStory = {
        var watch = atHead
        watch.head = P.yaw(0.5) * P.tilt(0.6)
        var story = SceneStory("The person does not respond.", hold: 1.4, { var first = stage(watch, back: 0.2); first.point = face; first.focus = shot(.adultStart, [0.02, 0.50, -0.20], 0.74, yaw: -0.40, up: 0.38); return first }())
        story.go(4, hold: 2, "Slow, laboured breathing, gasps and panting are not normal.", cycle: .init { stage, part in
            // Two short gasps with a long pause between them.
            let gasp = max(0, 1 - abs(part - 0.12) * 14) + max(0, 1 - abs(part - 0.78) * 14)
            stage.people[0].breath = 0.6 * gasp
            stage.people[0].pose.head = stage.people[0].pose.head * P.tilt(-0.14 * gasp)
        })
        story.go(1.6, hold: 1.3, lift: 0.1, "Start CPR at once, also when you are not sure.") {
            $0.people[1].pose = P.released
            $0.people[1].expression = .effort
            $0.point = P.chest
            $0.focus = press(.adultStart)
        }
        story.go(4.4, "Continue CPR.", cycle: P.compressions(8))
        story.mirror = true
        return story
    }()

    static let hands: SceneStory = {
        var above = P.kneel(P.chest.x, back: 0.1, lean: 0.8)
        above.left = P.lowerHand(P.chest + [0, 0.12, -0.02])
        above.right = P.upperHand(P.chest + [-0.12, 0.16, -0.06])
        var one = P.kneel(P.chest.x, back: 0.03, lean: 1.12)
        one.right = above.right
        one.left = P.lowerHand(P.chest)
        var two = one
        two.right = P.upperHand(P.chest)
        var story = SceneStory("The person lies on the back. Kneel beside the chest.", hold: 3.1, stage(beside))
        story.go(1.4, hold: 0.3, "Find the centre of the chest.") {
            $0.people[1].pose = above
            $0.focus = shot(.adultHeel, [0.0, 0.43, -0.20], 0.58, yaw: -0.65, up: 0.32)
        }
        story.go(1, hold: 2.2, "Put the heel of one hand on the lower half of the breastbone.") {
            $0.people[1].pose = one
            $0.focus = shot(.adultHeel, P.chest + [0, 0.06, 0], 0.21, yaw: -0.55, up: 0.42)
        }
        story.go(1.2, hold: 3.5, "Put the heel of the other hand on top. Interlock the fingers and do not press on the ribs.") { $0.people[1].pose = two }
        story.go(1.4, "Keep the arms straight and the shoulders above the chest.") {
            $0.people[1].pose = P.released
            $0.focus = press(.adultHeel)
        }
        story.mirror = true
        return story
    }()

    static let compressions: SceneStory = {
        var story = SceneStory("The arms are straight. The shoulders are above the chest.", hold: 3.2, stage(P.released))
        story.go(1.2, hold: 3.8, "Slow demonstration. Press straight down at least 5 cm, but not more than 6 cm.") {
            P.press(&$0, 1)
            $0.focus = shot(.adultRecoil, [0.0, 0.42, -0.16], 0.50, yaw: -0.85, up: 0.24)
        }
        story.go(1.2, hold: 2.4, "Let the chest rise completely. Do not lean on it.") { P.press(&$0, 0) }
        story.go(6.6, "Press 100 to 120 times per minute, with as few pauses as possible.", cycle: P.compressions(12)) { $0.focus = press(.adultRecoil) }
        story.mirror = true
        return story
    }()

    static let breath: (hold: BodyPose, blow: BodyPose, look: BodyPose) = {
        let mouth = P.tilted.point("head", P.mouth)
        // The faces are at a right angle to each other and almost parallel, so the lips meet around the whole mouth.
        let down = P.tilt(1.42)
        var blow = P.bend(-0.18, knees: -0.36, point: P.mouth, to: mouth - [0, 0.010, 0], head: down)
        var hold = P.bend(-0.18, knees: -0.36, point: P.mouth, to: mouth + [0, 0.16, -0.05], head: P.tilt(1.45))
        // Look at the chest between the breaths.
        var look = P.bend(-0.18, knees: -0.36, point: P.mouth, to: mouth + [0.05, 0.13, -0.03], head: P.yaw(0.75) * P.tilt(1.35))
        P.holdHead(&hold, P.tilted, pinch: false)
        P.holdHead(&blow, P.tilted, pinch: true)
        P.holdHead(&look, P.tilted, pinch: true)
        return (hold, blow, look)
    }()

    static let breaths: SceneStory = {
        var story = SceneStory("These are the last of the 30 compressions.", hold: 0.3, { var first = stage(P.released); first.focus = press(.adultBreaths, yaw: 0.75); return first }())
        story.go(5.45, hold: 0.3, "Not trained? Continue compressions without pauses. After drowning, give breaths if you can.", cycle: P.compressions(10))
        story.go(1.5, hold: 3.5, lift: 0.1, "Slow demonstration. Gently tilt the head back and lift the chin.") {
            $0.people[0].pose = P.patient(back: 0.42)
            $0.people[1].pose = breath.hold
            $0.people[1].expression = .attention
            $0.point = mouth
            $0.focus = airway(.adultBreaths)
        }
        story.go(1, hold: 4.7, "Pinch the soft part of the nose. Take a breath. Seal your lips around the mouth of the person.") {
            $0.people[1].pose = breath.blow
            $0.people[1].expression = .rescueBreath
            $0.focus = lips(.adultBreaths)
        }
        story.go(1.4, hold: 2.2, "Blow in just enough air to make the chest start to rise.") {
            $0.people[0].breath = 1
            $0.focus = airway(.adultBreaths)
        }
        story.go(1.2, hold: 2.6, "Take your mouth away and watch the chest fall.") {
            $0.people[1].pose = breath.look
            $0.people[1].expression = .attention
            $0.people[0].breath = 0
            $0.point = P.chest
        }
        story.go(0.9) {
            $0.people[1].pose = breath.blow
            $0.people[1].expression = .rescueBreath
            $0.point = mouth
        }
        story.go(1.4, hold: 0.4, "Give the second breath.") { $0.people[0].breath = 1 }
        story.go(0.9) {
            $0.people[1].pose = breath.look
            $0.people[1].expression = .attention
            $0.people[0].breath = 0
        }
        story.go(1.4, lift: 0.1) {
            $0.people[1].pose = P.released
            $0.people[1].expression = .effort
            $0.people[0].breath = 0
            $0.people[0].pose = P.patient()
            $0.point = P.chest
            $0.focus = press(.adultBreaths, yaw: 0.75)
        }
        story.go(4.36, "Start the next 30 compressions at once. In real CPR the pause is shorter.", cycle: P.compressions(8))
        story.mirror = true
        return story
    }()

    static let blocked: SceneStory = {
        var story = SceneStory("Slow demonstration. The nose is pinched closed and the head is tilted back.", hold: 2.7, { var first = stage(breath.look, back: 0.42); first.focus = airway(.adultBlocked); return first }())
        story.go(0.8) {
            $0.people[1].pose = breath.blow
            $0.people[1].expression = .rescueBreath
            $0.point = mouth
        }
        story.go(1.1, hold: 2.2, "You blow, but the chest does not rise.")
        story.go(0.8) {
            $0.people[1].pose = breath.look
            $0.people[1].expression = .attention
            $0.point = P.chest
        }
        story.go(0.8) {
            $0.people[1].pose = breath.blow
            $0.people[1].expression = .rescueBreath
            $0.point = mouth
        }
        story.go(1.1, hold: 0.6, "The second breath does not raise the chest either.")
        story.go(1.4, lift: 0.1) {
            $0.people[1].pose = P.released
            $0.people[1].expression = .effort
            $0.people[0].pose = P.patient()
            $0.point = P.chest
            $0.focus = press(.adultBlocked, yaw: 0.75)
        }
        story.go(2.18, "Start compressions again at once.", cycle: P.compressions(4))
        story.go(5.45, "An object may block the airway. Do not search the mouth blindly with a finger.", cycle: P.compressions(10))
        story.mirror = true
        return story
    }()

    // The second helper works on the other side of the patient and faces the first one.
    static let across = simd_quatf(angle: .pi, axis: [0, 1, 0])
    static let secondPlace = V3(0.20, 0, 0)
    static let device = V3(-0.54, 0.001, 0.36)
    /// Both helpers from the side of the feet. The second one is not before the chest.
    private static func team(_ scene: VisualScene) -> SceneFocus { shot(scene, [-0.06, 0.42, 0.10], 0.74, yaw: -0.52, up: 0.36) }
    static func device(_ scene: VisualScene, yaw: Float = 0.45) -> SceneFocus { shot(scene, device + [0.18, 0.38, -0.02], 0.72, yaw: yaw, up: 0.48) }

    /// `at` is in the scene. The poses of the second helper are built around its own place.
    static func local(_ at: V3) -> V3 { across.inverse.act(at - secondPlace) }

    static func second(_ pose: BodyPose) -> BodyPose { pose.placed(across, secondPlace) }

    /// Beside the shoulder of the patient, between the device and the chest. The first helper is farther from the head.
    static let atDevice: Float = 0.42
    static let secondKneels = P.kneel(atDevice, knees: -0.36, back: 0.2, lean: 0.25)

    /// One index finger on a point of the device. The other hand is on the case.
    static func pressButton(_ button: V3) -> BodyPose {
        var pose = P.kneel(atDevice, knees: -0.38, back: 0.24, lean: 1.1, head: P.yaw(0.35) * P.tilt(1.2))
        pose.left = .init(wrist: .zero, fingers: [0.1, -0.85, 0.35], palm: [0, -0.35, -0.9], elbow: [1, 0.3, -0.5], curl: SIMD8(0.6, 0.02, 1, 1.1, 1.1, 0, 0, 0))
        P.touch(&pose, .left, "finger2-3", local(button) + [0, 0.022, 0])
        return pose
    }

    static func crew(_ helper: BodyPose, _ other: BodyPose, device place: V3 = device, open: Float = 1) -> SceneStage {
        var stage = stage(helper)
        stage.people.append(ScenePerson(look: .second, pose: second(other), expression: .attention))
        stage.props = [SceneProp(kind: .defibrillator, place: .scene(place, BodyPose.level)),
                       SceneProp(kind: .pad, place: .lid(place, -0.052)), SceneProp(kind: .pad, place: .lid(place, 0.052))]
        put(&stage, place, open: open)
        return stage
    }

    /// The device with both pads in its lid.
    static func put(_ stage: inout SceneStage, _ place: V3, open: Float = 0) {
        stage.props[0].place = .scene(place, BodyPose.level)
        stage.props[1].place = .lid(place, -0.052)
        stage.props[2].place = .lid(place, 0.052)
        for index in stage.props.indices { stage.props[index].open = open }
    }

    /// An open hand flat on a pad in the lid. The fingers point down.
    static func take(_ index: Int, _ hand: BodyPose.Side) -> BodyPose {
        let pad = SceneProp(kind: .pad, place: .lid(device, index == 1 ? -0.052 : 0.052), open: 1).transform([])
        let out = across.inverse.act(pad.turn.act([0, 1, 0])), fingers = across.inverse.act(pad.turn.act([0, 0, -1]))
        var pose = P.kneel(atDevice, knees: -0.38, back: 0.24, lean: 1.1, head: P.yaw(0.35) * P.tilt(1.2))
        pose[hand] = .init(wrist: local(pad.center) + out * 0.028 - fingers * 0.10, fingers: fingers, palm: -out,
                           elbow: [hand.sign, 0.5, -0.3], curl: SIMD8(0.1, 0.05, 0.05, 0.05, 0.05, 0, 0, 0), thumb: 0.7)
        return pose
    }

    /// The mirror moves the device, but its power button stays on its left.
    static let power = device + V3(0.06, 0.079, 0.045), shock = device + V3(-0.06, 0.079, 0.045)

    /// The device stays between the hands while the second helper walks and kneels.
    static func bring(_ stage: inout SceneStage, _ left: Float, _ right: Float) {
        var pose = P.stand(atDevice, left: left, right: right)
        let base = V3(atDevice, 0.98, (left + right) / 2 + 0.30)
        P.carry(&pose, base)
        stage.people[2].pose = second(pose)
        put(&stage, secondPlace + across.act(base))
    }

    /// The trunk turns to the device. The hands hold it by its near corners.
    static let setDown: BodyPose = {
        var down = P.kneel(atDevice, knees: -0.38, back: 0.30, lean: 1.5, chest: P.yaw(0.2) * P.tilt(1.5), head: P.yaw(0.3) * P.tilt(1.25))
        P.carry(&down, local(device) + [0, 0.045, 0])
        return down
    }()

    static let defibrillator: SceneStory = {
        var first = crew(P.released, secondKneels, open: 0)
        first.focus = shot(.adultDefibrillator, [0.10, 0.62, 0.30], 1.02, yaw: -0.52, up: 0.36)
        bring(&first, -1.36, -1.36)
        var story = SceneStory("If there is no defibrillator here, continue compressions and ask somebody to bring one.", hold: 0.4, first)
        story.go(1.09, cycle: P.compressions(2)) { bring(&$0, -0.90, -1.36) }
        story.go(1.64, hold: 0.2, "Another person brings the device to the free side.", cycle: P.compressions(3)) { bring(&$0, -0.90, -0.90) }
        story.go(2.18, hold: 0.3, "Put the device beside the person.", cycle: P.compressions(4)) {
            $0.people[2].pose = second(setDown)
            put(&$0, device)
            $0.point = device + [0, 0.08, 0]
            $0.focus = device(.adultDefibrillator)
        }
        story.go(3.27, hold: 0.5, "Open the lid. If the device does not start, turn it on.", cycle: P.compressions(6)) {
            $0.people[2].pose = second(pressButton(power))
            put(&$0, device, open: 1)
            $0.point = power
        }
        story.go(4.36, "Do what the voice and the screen of the device tell you.", cycle: P.compressions(8)) {
            $0.people[2].pose = second(secondKneels)
        }
        story.mirror = true
        return story
    }()

    /// The way of a pad to its place. The left pad comes from above, between the arm and the chest.
    private static func way(_ place: P.Pad, _ above: Float) -> V3 {
        place == .collarbone ? P.pad(place).out * above : (P.pad(place).out * 0.25 + [0, 1, 0]) * above
    }

    /// A hand holds a pad by its edge above its place, so that the picture is visible, or presses it flat on the skin.
    private static func stick(_ place: P.Pad, above: Float) -> BodyPose {
        let pad = P.pad(place), high = place == .collarbone
        // For the left pad, the trunk leans less, so that it stays away from the arms of the first helper.
        var pose = P.kneel(atDevice, knees: -0.36, back: high ? 0.10 : 0.22, lean: high ? 1.5 : 1.06)
        let hand: BodyPose.Side = high ? .left : .right, palm = across.inverse.act(-pad.out)
        let toward = across.inverse.act(high ? V3(0.4, -0.4, -1) : V3(1, -0.35, 0)), fingers = simd_normalize(toward - palm * simd_dot(toward, palm))
        pose[hand] = .init(wrist: local(pad.center + pad.out * 0.028 + way(place, above)) - fingers * (above > 0 ? 0.18 : 0.10), fingers: fingers, palm: palm,
                           elbow: [hand.sign, 0.5, -0.3], curl: SIMD8(0.1, 0.05, 0.05, 0.05, 0.05, 0, 0, 0), thumb: 0.7)
        return pose
    }

    private static func pads(_ stage: inout SceneStage) {
        for (index, place) in [(1, P.Pad.collarbone), (2, .side)] {
            let pad = P.pad(place)
            stage.props[index].place = .scene(pad.center, pad.turn)
            stage.props[index].bend = pad.bend
        }
    }

    static let pads: SceneStory = {
        var first = crew(P.released, secondKneels)
        first.people[0].bareChest = true
        first.people[0].pose = P.patient(apart: true)
        first.focus = shot(.adultPads, [-0.02, 0.38, 0.06], 0.74, yaw: 1.30, up: 0.45)
        /// The pad is between the hand and the skin during the whole way.
        func hold(_ stage: inout SceneStage, _ index: Int, _ place: P.Pad, _ above: Float) {
            let pad = P.pad(place), center = pad.center + way(place, above)
            stage.people[2].pose = second(stick(place, above: above))
            stage.props[index].place = .scene(center, pad.turn)
            stage.props[index].bend = above > 0 ? .zero : pad.bend
            stage.point = center
        }
        var story = SceneStory("Bare the chest: remove or cut the clothes. Dry it if it is wet. One helper continues CPR.", hold: 0.4, first)
        story.go(1.09, cycle: P.compressions(2)) {
            $0.people[2].pose = second(take(1, .left))
            $0.point = $0.props[1].transform([]).center
            $0.focus = device(.adultPads, yaw: 1.25)
        }
        story.go(3.27, hold: 0.5, "Take the first pad and remove the backing. Look at the picture on it.", cycle: P.compressions(6)) {
            hold(&$0, 1, .collarbone, 0.13)
            $0.focus = shot(.adultPads, P.chest + [-0.12, 0.24, 0.02], 0.60, yaw: 1.55, up: 0.32)
        }
        story.go(1.64, hold: 1.1, "Stick it below the right collarbone of the person.", cycle: P.compressions(3)) { hold(&$0, 1, .collarbone, 0) }
        story.go(1.64, cycle: P.compressions(3)) {
            $0.people[2].pose = second(take(2, .right))
            $0.point = $0.props[2].transform([]).center
            $0.focus = device(.adultPads, yaw: 0.80)
        }
        story.go(2.18, hold: 0.2, "Take the second pad and remove the backing.", cycle: P.compressions(4)) {
            hold(&$0, 2, .side, 0.26)
            $0.focus = shot(.adultPads, P.chest + [-0.08, 0.26, 0.06], 0.62, yaw: -0.30, up: 0.42)
        }
        story.go(2.18, hold: 1.5, "Stick it on the left side of the person, directly below the armpit.", cycle: P.compressions(4)) { hold(&$0, 2, .side, 0) }
        story.go(3.27, "Continue compressions until the device tells you to stop.", cycle: P.compressions(6)) {
            $0.people[2].pose = second(secondKneels)
            $0.point = P.chest
            $0.focus = team(.adultPads)
        }
        story.mirror = true
        return story
    }()

    /// Both helpers sit back. No hand and no knee touches the patient.
    static let away: BodyPose = {
        var pose = P.kneel(P.chest.x, knees: -0.50, back: 0.26, lean: 0.10)
        for side in BodyPose.Side.allCases {
            pose[side] = .init(wrist: [P.chest.x + side.sign * 0.29, 0.84, -0.56], fingers: [side.sign * 0.25, 1, 0.1], palm: [0, -0.2, 1], elbow: [side.sign, -0.8, -0.2], curl: SIMD8(repeating: 0.1), spread: 0.08, thumb: 0.8)
        }
        return pose
    }()

    static let secondAway: BodyPose = {
        var pose = P.kneel(atDevice, knees: -0.48, back: 0.26, lean: 0.10)
        for side in BodyPose.Side.allCases {
            pose[side] = .init(wrist: [atDevice + side.sign * 0.29, 0.84, -0.56], fingers: [side.sign * 0.25, 1, 0.1], palm: [0, -0.2, 1], elbow: [side.sign, -0.8, -0.2], curl: SIMD8(repeating: 0.1), spread: 0.08, thumb: 0.8)
        }
        return pose
    }()

    static let shocks: BodyPose = {
        var pose = pressButton(shock)
        pose.right = secondAway.right
        pose.right.wrist += [0, -0.05, 0.22]
        return pose
    }()

    private static func ready(_ helper: BodyPose, _ other: BodyPose) -> SceneStage {
        var stage = crew(helper, other)
        stage.people[0].bareChest = true
        stage.people[0].pose = P.patient(apart: true)
        pads(&stage)
        return stage
    }

    static let clear: SceneStory = {
        var looks = secondAway
        looks.head = P.yaw(-0.5) * P.tilt(0.3)
        var story = SceneStory("Continue compressions until the device tells you to stop.", hold: 0.3, { var first = ready(P.released, secondKneels); first.focus = team(.adultClear); return first }())
        story.go(0.9, hold: 4.2, "Take the hands away. Nobody touches the person while the device checks the heart rhythm.") {
            $0.people[1].pose = away
            $0.people[1].expression = .speech
            $0.people[2].pose = second(secondAway)
            // From above and from the feet, the reader sees the space between the patient and both helpers.
            $0.focus = shot(.adultClear, [-0.14, 0.44, -0.08], 1.05, yaw: -1.2, up: 0.72)
        }
        story.go(1, hold: 4.1, "If a shock is needed, tell everybody to stand back. Check that nobody touches the person.") {
            $0.people[2].pose = second(looks)
            $0.people[1].expression = .attention
            $0.people[2].expression = .speech
        }
        // The automatic device comes before the button, so that the scene does not look like two shocks in a row.
        story.go(1.4, hold: 2.8, "Some devices have no shock button. They give the shock by themselves.") {
            $0.people[2].pose = second(secondAway)
            $0.people[2].expression = .attention
            $0.point = device + [0, 0.075, 0]
            $0.focus = shot(.adultClear, [-0.20, 0.44, -0.04], 1.03, yaw: -0.1, up: 0.70)
        }
        story.go(1.4, hold: 1.2, "Press the shock button if the device tells you to.") {
            $0.people[2].pose = second(shocks)
            $0.point = shock
            $0.focus = shot(.adultClear, device + [0.34, 0.46, -0.36], 1.02, yaw: 1.0, up: 0.66)
        }
        story.mirror = true
        return story
    }()

    static let resume: SceneStory = {
        var story = SceneStory("The device gave a shock, or no shock is needed.", hold: 0.3, { var first = ready(away, secondAway); first.focus = shot(.adultResume, [-0.06, 0.50, 0.06], 0.94, yaw: -0.52, up: 0.36); return first }())
        story.go(1) {
            $0.people[1].pose = P.released
            $0.people[1].expression = .effort
            $0.people[2].pose = second(secondKneels)
            $0.focus = team(.adultResume)
        }
        story.go(2.18, "Start compressions again at once.", cycle: P.compressions(4))
        story.go(5.45, "Continue CPR until the device tells you to pause. The pads stay on.", cycle: P.compressions(10))
        story.mirror = true
        return story
    }()

    static let until: SceneStory = {
        var watches = P.kneel(P.chest.x, knees: -0.50, back: 0.26, lean: 0.10)
        watches.head = P.yaw(-0.35) * P.tilt(0.6)
        var moves = P.patient(apart: true)
        moves.right = .init(wrist: [0.18, 0.34, 0.20], fingers: [-0.4, 0.6, -0.7], palm: [-0.6, -0.3, 0.2], elbow: [0.6, -0.2, 0.7], curl: SIMD8(0.2, 0.4, 0.45, 0.5, 0.5, 0, 0, 0))
        moves.head = P.lying * P.yaw(0.35)
        moves.rightFoot = .init(ankle: [1.02, 0.09, 0.15], turn: simd_quatf(angle: 0.7, axis: [0, 0, -1]) * P.lying, knee: [0, 1, 0.1])
        var first = ready(P.released, secondKneels)
        first.focus = team(.adultUntil)
        var story = SceneStory("Follow the device and the operator.", hold: 0.4, first)
        story.go(5.45, hold: 0.7, "Continue CPR until professionals take over or tell you to stop, or you are exhausted.", cycle: P.compressions(10))
        story.go(1.6, hold: 2.4, "Stop if the person moves on purpose, speaks or opens the eyes.") {
            $0.people[1].pose = watches
            $0.people[1].expression = .attention
            $0.people[0].pose = moves
            $0.people[0].eyesClosed = 0
            $0.people[0].expression = .calm
            $0.focus = shot(.adultUntil, [0.0, 0.46, 0.0], 0.84, yaw: -0.80, up: 0.50)
        }
        story.go(5, "Stop also if the breathing is clearly normal. Leave the pads on. Watch the response and the breathing.", cycle: .init { stage, part in
            stage.people[0].breath = 0.5 - 0.5 * cos(2 * .pi * 1.5 * part)
        }) { $0.people[0].breath = 1 }
        story.mirror = true
        return story
    }()
}
