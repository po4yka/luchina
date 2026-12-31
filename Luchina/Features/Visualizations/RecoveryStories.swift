import simd

/// The poses of the guide for a person who breathes, but does not respond. The axes are the same as in `CPRPoses`.
/// The helper is at negative Z, so the left arm of the patient is the near one. The stories show the mirror image.
enum RecoveryPoses {
    typealias P = CPRPoses
    typealias V2 = SIMD2<Float>

    private static let along = V3(1, 0, 0), limp = SIMD8<Float>(0.1, 0.25, 0.3, 0.33, 0.36, 0, 0, 0)
    private static let fore: Float = 0.231
    private static let thigh: Float = 0.3818, shin: Float = 0.4317

    /// The turn towards the helper. At a right angle the left side is on the floor.
    private static func turned(_ angle: Float) -> simd_quatf { simd_quatf(angle: -angle, axis: along) * P.lying }
    /// A turn in the plane of the floor and the body axis. A positive angle lowers the head.
    private static func dip(_ angle: Float) -> simd_quatf { simd_quatf(angle: angle, axis: [0, 0, 1]) }

    /// The patient as five movements. Each one goes from 0 to 1.
    struct Patient {
        /// The near arm goes to a right angle with the body. The elbow bends and the palm turns up.
        var arm: Float = 0
        /// The far hand goes over the chest to the near cheek.
        var cheek: Float = 0
        /// The far knee goes up until the foot is flat on the floor.
        var knee: Float = 0
        var roll: Float = 0
        /// The upper leg goes to a right angle at the hip and the knee.
        var angle: Float = 0
        /// The head goes back and the chin goes up.
        var open: Float = 0
        /// The near knee lies to the side before the helper straightens the legs.
        var loose: Float = 0
        /// After an injury, the head stays in line with the trunk and somebody holds it.
        var aligned = false

        static func mix(_ a: Self, _ b: Self, _ t: Float) -> Self {
            func at(_ part: (Self) -> Float) -> Float { simd_mix(part(a), part(b), t) }
            return Self(arm: at(\.arm), cheek: at(\.cheek), knee: at(\.knee), roll: at(\.roll), angle: at(\.angle), open: at(\.open), loose: at(\.loose), aligned: b.aligned)
        }

        var joints: BodyJoints { BodyJoints(pose, rig: .adult) }

        var pose: BodyPose {
            var pose = P.patient()
            // The near hand lies a little away from the body, so the bent knee does not touch it.
            pose.left.wrist = [0.44, 0.060, -0.33]
            // The pull on the leg turns the pelvis first. The chest follows it.
            let hip = 1.72 * roll, chest = aligned ? hip : 1.66 * simd_smoothstep(0, 1, roll) * 0.4 + 1.66 * roll * 0.6
            pose.hips = [0.42, simd_length(V2(0.184 * sin(hip), 0.088 * cos(hip))), -0.17 * roll]
            pose.pelvis = dip(-0.11 * roll) * turned(hip)
            pose.chest = dip(-0.11 * roll) * turned(chest)
            pose.head = dip((aligned ? -0.11 : 0.38) * roll) * turned(chest) * P.tilt(-0.42 * open)
            pose.nod = (0.39 - 0.49 * open) * (1 - roll) + (0.10 - 0.20 * open) * roll
            near(&pose)
            legs(&pose)
            far(&pose)
            return pose
        }

        /// The arm slides along the floor. The elbow bends first, so the hand does not go far from the body.
        private func near(_ pose: inout BodyPose) {
            let shoulder = BodyJoints(pose, rig: .adult).position("upperarm01_L"), start = pose.left
            let side = simd_mix(0.25, 1.84, arm), bent = side + 1.28 * simd_smoothstep(0, 0.6, arm)
            func floor(_ angle: Float) -> V3 { [cos(angle), 0, -sin(angle)] }
            var elbow = shoulder + floor(side) * 0.252, wrist = elbow + floor(bent) * fore
            (elbow.y, wrist.y) = (0.048, 0.046)
            // During the turn, the hand and the elbow stay on their places.
            elbow = simd_mix(elbow, [-0.07, 0.048, -0.455], V3(repeating: min(1, 3 * roll)))
            wrist = simd_mix(wrist, [-0.305, 0.046, -0.47], V3(repeating: min(1, 3 * roll)))
            let free = simd_smoothstep(0, 0.12, arm), up = simd_smoothstep(0, 0.6, arm)
            pose.left = .init(wrist: simd_mix(start.wrist, wrist, V3(repeating: free)), fingers: simd_mix(start.fingers, floor(bent) + [0, 0.04, 0], V3(repeating: free)),
                              palm: simd_normalize(simd_mix(V3(0, 0.05, 1), V3(0, 1, 0.05), V3(repeating: up))), elbow: elbow - (shoulder + wrist) / 2, curl: limp)
        }

        private func legs(_ pose: inout BodyPose) {
            let flat = P.yaw(.pi / 2), start = pose.rightFoot, side = turned(1.60 * roll + 0.02)
            // The foot goes along the floor to its place below the knee.
            let ankle = simd_mix(start.ankle, V3(0.81, 0.094, 0.135), V3(repeating: knee))
            pose.rightFoot = .init(ankle: ankle, turn: simd_slerp(start.turn, flat, simd_smoothstep(0, 0.7, knee)), knee: simd_mix(V3(0, 1, 0.4), V3(0, 1, 0.05), V3(repeating: knee)))
            if roll > 0 {
                // From the bent knee on, the thigh falls to the helper and the shin follows it above the other leg.
                let from = BodyJoints(P.patientWithKnee, rig: .adult), hip = pose.hips + pose.pelvis.act([-0.11, 0, 0])
                let high = simd_normalize(from.position("lowerleg01_R") - from.position("upperleg01_R")), low = simd_normalize(from.position("foot_R") - from.position("lowerleg01_R"))
                func swing(_ a: V3, _ b: V3) -> V3 { simd_slerp(BodyPose.level, simd_quatf(from: a, to: simd_normalize(b)), roll).act(a) }
                let bent = hip + swing(high, simd_mix(V3(0.40, -0.46, -0.80), V3(0.05, -0.50, -0.86), V3(repeating: angle))) * thigh, end = bent + swing(low, [1, -0.01, 0.06]) * shin
                pose.rightFoot = .init(ankle: end, turn: simd_slerp(flat, side, simd_smoothstep(0.1, 0.9, roll)), knee: bent - (hip + end) / 2)
            }
            let still = pose.leftFoot
            pose.leftFoot = .init(ankle: simd_mix(still.ankle, V3(1.205, 0.055, -0.13), V3(repeating: roll)) - [0.13 * loose, 0, 0], turn: simd_slerp(simd_quatf(angle: -0.5 * loose, axis: along) * still.turn, side, roll),
                                  knee: simd_mix(still.knee, V3(0, 0.05, -1), V3(repeating: max(roll, min(1, 4 * loose)))))
        }

        /// The back of the hand lies on the cheek and stays there during the turn.
        private func far(_ pose: inout BodyPose) {
            guard cheek > 0 else { return }
            let start = pose.right, joints = BodyJoints(pose, rig: .adult), head = joints.turn("head")
            let fingers = head.act(simd_normalize([0.05, 0.94, -0.28])), palm = head.act([1, 0, 0.12])
            let end = BodyPose.Hand(wrist: joints.point("head", RecoveryPoses.cheek) - fingers * RecoveryPoses.knuckles + palm * 0.020, fingers: fingers, palm: palm,
                                    elbow: pose.chest.act([-0.35, -0.75, 0.55]), curl: SIMD8(0.1, 0.12, 0.12, 0.12, 0.12, 0, 0, 0))
            pose.right = .mix(start, end, cheek)
            pose.right.wrist.y += 0.24 * sin(.pi * cheek)
        }
    }

    /// A point on the skin of the left cheek in the rest pose of the model.
    static let cheek = V3(0.072, 1.550, -0.004)
    /// The distance from the wrist to the part of the hand that touches the cheek. The mouth stays free, because the wrist is below the jaw.
    static let knuckles: Float = 0.110

    /// A hand with the middle of its palm on a point.
    static func palm(_ point: V3, _ fingers: V3, _ palm: V3, elbow: V3, curl: Float = 0.3, thumb: Float = 0.2) -> BodyPose.Hand {
        let along = simd_normalize(fingers), out = simd_normalize(palm - along * simd_dot(palm, along))
        return .init(wrist: point - along * 0.075 - out * 0.024, fingers: along, palm: out, elbow: elbow, curl: SIMD8(0.15, curl, curl, curl, curl, 0, 0, 0), thumb: thumb)
    }

    /// The helper takes the wrist of the far arm from above. On the way, the palm goes to the palm of the patient and holds the hand at the cheek.
    static func holdFar(_ patient: BodyPose, _ cheek: Float) -> BodyPose.Hand {
        let hand = patient.right, along = simd_normalize(hand.fingers)
        let above = palm(hand.wrist + [0, 0.044, 0], [-0.35, -0.15, 1], [0, -1, -0.15], elbow: [-1, 0.4, -0.3], curl: 0.35, thumb: 0.5)
        let against = palm(hand.wrist + along * 0.080 + simd_normalize(hand.palm) * 0.034, hand.fingers * 0.9 - hand.palm * 0.35 + [0, -0.30, 0], -hand.palm, elbow: [-0.6, 1, -0.3], curl: 0.10, thumb: 0.3)
        return .mix(above, against, simd_smoothstep(0.05, 0.7, cheek))
    }

    /// The right hand has the forearm of the near arm above the wrist, the left hand is at the elbow.
    static func holdNear(_ patient: BodyJoints) -> (left: BodyPose.Hand, right: BodyPose.Hand) {
        (palm(patient.position("lowerarm01_L") + [0.02, 0.070, -0.01], [-0.35, 0.2, 1], [0, -1, 0.2], elbow: [1, 0.4, -0.3], curl: 0.22, thumb: 0.4),
         palm(simd_mix(patient.position("wrist_L"), patient.position("lowerarm01_L"), V3(repeating: 0.25)) + [0, 0.048, 0], [0.1, -0.2, 1], [0, -1, -0.2], elbow: [-1, 0.4, -0.3], curl: 0.35, thumb: 0.5))
    }

    /// The hands are on both sides of the head, with the fingers along the neck. The helper is behind the head.
    static func holdHead(_ patient: BodyJoints) -> (left: BodyPose.Hand, right: BodyPose.Hand) {
        func hand(_ side: Float) -> BodyPose.Hand {
            palm(patient.point("head", [0.082 * side, 1.575, -0.052]), patient.turn("head").act([0.02 * side, -1, -0.16]), patient.turn("head").act([-side, 0, 0.25]),
                 elbow: patient.turn("head").act([side, 0.6, 0]) + [0, 0.2, 0], curl: 0.12, thumb: 0.5)
        }
        return (hand(1), hand(-1))
    }

    /// On the side: the right hand is on the forehead and two fingers of the left hand lift the chin.
    static func openAirway(_ pose: inout BodyPose, _ patient: BodyJoints) {
        let head = patient.turn("head"), out = head.act([0, 0, 1]), chin = head.act([0, -1, 0]), up = head.act([-1, 0, 0])
        pose.right = palm(patient.point("head", P.Face.adult.forehead + [0, 0.012, 0]), -up - chin * 0.2, -out, elbow: [-1, 0.5, -0.3], curl: 0.12, thumb: 0.2)
        pose.left = .init(wrist: .zero, fingers: -out - up * 0.4 + chin * 0.15, palm: -chin, elbow: [1, -0.2, -0.3], curl: SIMD8(0.6, 0.15, 0.15, 1.4, 1.4, 0, 0, 0), spread: 0.16, thumb: -0.2)
        let joints = BodyJoints(pose, rig: .adult), tips = (P.tip(joints, "finger2", .left) + P.tip(joints, "finger3", .left)) / 2
        pose.left.wrist = joints.position("wrist_L") + patient.point("head", P.Face.adult.chin) + chin * 0.009 - tips
    }

    /// The hand is on the far knee. While the knee falls to the helper, the hand goes from the kneecap to the outer side.
    static func holdKnee(_ patient: BodyJoints, _ roll: Float) -> BodyPose.Hand {
        let share = simd_smoothstep(0.1, 0.8, roll), knee = patient.turn("lowerleg01_R")
        let point = simd_mix(V3(-0.150, 0.555, 0.035), V3(-0.232, 0.555, -0.020), V3(repeating: share))
        let into = simd_mix(V3(0.2, -0.5, -0.8), V3(1, 0, 0), V3(repeating: share)), fingers = simd_mix(V3(-1, 0, -0.2), V3(-0.1, 0.25, -1), V3(repeating: share))
        return palm(patient.point("lowerleg01_R", point), knee.act(fingers), knee.act(simd_normalize(into)), elbow: [1, 0.3, -0.3], curl: 0.6, thumb: 0.5)
    }

    /// Kneel and lean until both hands reach their places. A hand without a place lies on the thigh.
    static func helper(_ x: Float, knees: Float, back: Float = 0.06, turn: Float = 0, left: BodyPose.Hand? = nil, right: BodyPose.Hand? = nil, look: V3, least: Float = 0.25) -> BodyPose {
        func pose(_ lean: Float) -> BodyPose {
            var pose = P.kneel(x, knees: knees, back: back, lean: lean, chest: P.yaw(turn * min(1, lean)) * P.tilt(lean))
            if let left { pose.left = left }
            if let right { pose.right = right }
            return pose
        }
        func far(_ pose: BodyPose) -> Float {
            let joints = BodyJoints(pose, rig: .adult)
            return max(left.map { simd_distance(joints.position("upperarm01_L"), $0.wrist) } ?? 0, right.map { simd_distance(joints.position("upperarm01_R"), $0.wrist) } ?? 0)
        }
        // The first lean that brings the shoulders near enough. A larger one can go past a near hand.
        var high = least
        while high < 1.6, far(pose(high)) > 0.455 { high += 0.1 }
        if high > least {
            var low = high - 0.1
            for _ in 0 ..< 4 {
                let middle = (low + high) / 2
                if far(pose(middle)) > 0.455 { low = middle } else { high = middle }
            }
        }
        var found = pose(high)
        let joints = BodyJoints(found, rig: .adult), eyes = joints.point("head", [0, 1.60, 0.05]), way = look - eyes
        // A far lean takes a free hand off the thigh.
        for side in BodyPose.Side.allCases where (side == .left ? left : right) == nil {
            let shoulder = joints.position("upperarm01" + side.suffix), arm = found[side].wrist - shoulder
            found[side].wrist = shoulder + arm * min(1, 0.45 / simd_length(arm))
        }
        found.head = P.yaw(max(-0.9, min(0.9, atan2(way.x, max(0.05, way.z))))) * P.tilt(max(high - 0.3, min(high + 0.75, atan2(-way.y, simd_length(V2(way.x, way.z))))))
        return found
    }

    /// A helper who kneels behind the head and looks along the body.
    /// Without a patient, the hands lie on the thighs.
    static func behind(_ patient: BodyJoints?) -> BodyPose {
        let turn = P.yaw(.pi / 2), back = turn.inverse, knees: Float = -0.66
        guard let patient else { return P.kneel(0, knees: knees, back: 0.24, lean: 0.35, head: P.tilt(0.8)).placed(turn, .zero) }
        let hands = holdHead(patient), head = patient.position("head")
        func local(_ hand: BodyPose.Hand) -> BodyPose.Hand {
            var hand = hand
            (hand.wrist, hand.fingers, hand.palm, hand.elbow) = (back.act(hand.wrist), back.act(hand.fingers), back.act(hand.palm), back.act(hand.elbow))
            return hand
        }
        return helper(back.act(head).x, knees: knees, back: 0.2, left: local(hands.left), right: local(hands.right), look: back.act(patient.position("spine03")), least: 0.4).placed(turn, .zero)
    }
}

extension CPRPoses {
    /// The far knee is up and the foot is flat on the floor.
    static let patientWithKnee = RecoveryPoses.Patient(knee: 1).pose
}

extension VisualScene {
    /// The examples of the guide for a person who breathes, but does not respond.
    var recoveryStory: SceneStory? {
        switch self {
        case .infantHold: RecoveryStories.infant
        case .recoveryArm: RecoveryStories.arm
        case .recoveryCheek: RecoveryStories.cheek
        case .recoveryRoll: RecoveryStories.roll
        case .alignedRoll: RecoveryStories.aligned
        case .recoveryBreathing: RecoveryStories.breathing
        case .recoveryNeck: RecoveryStories.neck
        case .recoveryWatch: RecoveryStories.watch
        default: nil
        }
    }
}

enum RecoveryStories {
    private typealias P = CPRPoses
    private typealias R = RecoveryPoses
    private typealias Patient = RecoveryPoses.Patient

    private static func shot(_ scene: VisualScene, _ center: V3, _ half: Float, yaw: Float, up: Float) -> SceneFocus {
        CPRStories.shot(scene, center, half, yaw: yaw, up: up)
    }
    private static func stage(_ patient: Patient, _ helpers: BodyPose..., point: V3, focus: SceneFocus) -> SceneStage {
        let looks: [ScenePerson.Look] = [.helper, .second]
        return SceneStage(people: [ScenePerson(look: .patient, pose: patient.pose, eyesClosed: 1, expression: .relaxed)]
                          + zip(looks, helpers).map { ScenePerson(look: $0, pose: $1, expression: .attention) }, focus: focus, point: point)
    }

    /// Even, quiet breaths.
    private static func breaths(_ count: Int) -> SceneCycle {
        SceneCycle { stage, part in stage.people[0].breath = 0.5 - 0.5 * cos(2 * .pi * Float(count) * part) }
    }

    /// A helper who moves with the patient. The trunk goes through solved poses, and the hands keep their contacts.
    private struct Guide {
        let person: Int
        let body: @Sendable (Patient) -> BodyPose
        let hands: @Sendable (inout BodyPose, Patient, BodyPose, BodyJoints) -> Void
    }

    /// Move the patient by the hands of the helpers.
    private static func move(_ story: inout SceneStory, _ travel: Float, hold: Float = 0, _ caption: String.LocalizationValue?, _ from: Patient, _ to: Patient, steps: Int = 1, by guides: [Guide],
                             _ change: (inout SceneStage) -> Void = { _ in }) {
        story.helpersMovePatient = true
        let poses = guides.map { guide in (0 ... steps).map { guide.body(.mix(from, to, Float($0) / Float(steps))) } }
        story.go(travel, hold: hold, caption, cycle: SceneCycle { stage, part in
            let share = simd_smoothstep(0, 1, part), now = Patient.mix(from, to, share), pose = now.pose, joints = BodyJoints(pose, rig: .adult)
            stage.people[0].pose = pose
            let place = share * Float(steps), step = min(steps - 1, Int(place))
            for (guide, poses) in zip(guides, poses) {
                var body = BodyPose.mix(poses[step], poses[step + 1], place - Float(step))
                guide.hands(&body, now, pose, joints)
                stage.people[guide.person].pose = body
            }
        }) { stage in
            stage.people[0].pose = to.pose
            for (guide, poses) in zip(guides, poses) { stage.people[guide.person].pose = poses[steps] }
            change(&stage)
        }
    }

    // MARK: The near arm

    static let arm: SceneStory = {
        let loose = Patient(loose: 1), flat = Patient(), placed = Patient(arm: 1), scene = VisualScene.recoveryArm
        @Sendable func legs(_ patient: BodyJoints) -> (left: BodyPose.Hand, right: BodyPose.Hand) {
            (R.palm(patient.position("foot_L") + [-0.09, 0.078, 0], [0.1, 0, 1], [0, -1, 0], elbow: [1, 0.4, -0.3], curl: 0.08, thumb: 0.8),
             R.palm(patient.position("lowerleg01_L") + [0, 0.092, -0.052], [-0.1, 0.1, 1], [0, -1, 0.25], elbow: [-1, 0.4, -0.3], curl: 0.08, thumb: 0.8))
        }
        let straighten = Guide(person: 1, body: { patient in
            let joints = patient.joints, hands = legs(joints)
            return R.helper(0.88, knees: -0.66, left: hands.left, right: hands.right, look: joints.position("lowerleg01_L"))
        }, hands: { body, _, _, joints in (body.left, body.right) = legs(joints) })
        let sweep = Guide(person: 1, body: { patient in
            let joints = patient.joints, hands = R.holdNear(joints)
            return R.helper(0.17 - 0.05 * patient.arm, knees: -0.76, left: hands.left, right: hands.right, look: joints.position("lowerarm01_L"))
        }, hands: { body, _, _, joints in (body.left, body.right) = R.holdNear(joints) })

        // The glasses and the object from the pocket keep their place in the hand.
        let joints = flat.joints, eyes = joints.point("head", [0, 1.592, 0.071]), turn = joints.turn("head"), pocket = V3(0.475, 0.140, -0.135), tucked = simd_quatf(angle: -0.75, axis: [1, 0, 0])
        func carry(_ pose: BodyPose, _ side: BodyPose.Side, _ center: V3, _ turn: simd_quatf) -> SceneProp.Place {
            let joints = BodyJoints(pose, rig: .adult), name = "wrist" + side.suffix, hand = joints.turn(name).inverse
            return .hand(1, side, hand.act(center - joints.position(name)), hand * turn)
        }
        func pinch(_ side: BodyPose.Side, _ goal: V3, _ fingers: V3, _ palm: V3) -> BodyPose.Hand {
            var pose = P.kneel(0, back: 0, lean: 0)
            pose[side] = .init(wrist: [0.25 * side.sign, 0.6, 0.1], fingers: fingers, palm: palm, elbow: [side.sign, 0.4, -0.2], curl: SIMD8(0.15, 0.45, 0.5, 0.6, 0.7, 0, 0, 0), thumb: 0.35)
            let solved = BodyJoints(pose, rig: .adult), grip = (P.tip(solved, "finger1", side) + P.tip(solved, "finger2", side)) / 2
            pose[side].wrist = goal - grip + solved.position("wrist" + side.suffix)
            return pose[side]
        }
        let near = eyes + turn.act([0.066, 0.006, -0.008])
        let take = R.helper(0.02, knees: -0.52, right: pinch(.right, near, [-0.45, -0.62, 0.64], [0.2, -0.75, -0.6]), look: eyes)
        let aside = V3(-0.52, 0.022, -0.16), put = R.helper(-0.16, knees: -0.56, right: pinch(.right, aside + [0.06, 0.01, 0], [-0.55, -0.65, 0.5], [0, -0.7, -0.7]), look: aside)
        let grip = V3(-0.05, 0.012, -0.01), search = R.helper(0.28, knees: -0.56, left: pinch(.left, pocket + grip, [0.45, -0.62, 0.64], [-0.2, -0.75, -0.6]), look: pocket)
        // The object lies beside the helper, out of the way of the turn.
        let away = V3(0.54, 0.014, -0.66), drop = R.helper(0.28, knees: -0.76, back: 0.24, left: pinch(.left, away + grip, [0.55, -0.70, 0.45], [0, -0.6, -0.8]), look: away)

        var first = stage(loose, P.kneel(0.88, knees: -0.66, back: 0.2, lean: 0.25), point: loose.joints.position("lowerleg01_L"), focus: shot(scene, [0.42, 0.34, -0.24], 0.92, yaw: -0.10, up: 0.55))
        first.props = [SceneProp(kind: .glasses, place: .scene(eyes, turn)), SceneProp(kind: .wallet, place: .scene(pocket, tucked))]
        var story = SceneStory("Kneel beside the person.", hold: 1.6, first)
        story.go(1.4) { $0.people[1].pose = straighten.body(loose) }
        move(&story, 1.8, hold: 1.2, "Straighten the legs.", loose, flat, by: [straighten]) { $0.point = flat.joints.position("lowerleg01_L") }
        walk(&story, 3.6, hold: 0.2, to: take) {
            $0.props[0].place = carry(take, .right, eyes, turn)
            $0.point = eyes
            $0.focus = shot(scene, [-0.10, 0.34, -0.22], 0.56, yaw: 0.35, up: 0.52)
        }
        story.go(1.4, hold: 1.2, "Take off the glasses.") {
            $0.people[1].pose = put
            $0.props[0].place = .scene(aside, P.yaw(-0.5) * P.tilt(-.pi / 2) * P.tilt(.pi / 2))
            $0.point = aside
        }
        story.go(1.8, hold: 0.2) {
            $0.people[1].pose = search
            $0.props[1].place = carry(search, .left, pocket, tucked)
            $0.point = pocket
            $0.focus = shot(scene, [0.20, 0.30, -0.26], 0.66, yaw: 0.10, up: 0.55)
        }
        story.go(1.9, hold: 1.4, lift: 0.06, "Remove bulky things from the pockets.") {
            $0.people[1].pose = drop
            $0.props[1].place = .scene(away, P.yaw(0.4))
            $0.point = away
        }
        story.go(1.6) {
            $0.people[1].pose = sweep.body(flat)
            $0.point = flat.joints.position("lowerarm01_L")
            $0.focus = shot(scene, [0.02, 0.30, -0.34], 0.58, yaw: 0.25, up: 0.72)
        }
        move(&story, 2.8, hold: 3.6, "Put the near arm at a right angle to the body, with the elbow bent and the palm up.", flat, placed, steps: 8, by: [sweep]) { $0.point = placed.joints.position("lowerarm01_L") }
        story.go(1.4, "The near arm is ready.") {
            $0.people[1].pose = P.kneel(0.12, knees: -0.76, back: 0.2, lean: 0.35)
            $0.focus = shot(scene, [0.30, 0.36, -0.30], 0.92, yaw: 0.10, up: 0.62)
        }
        story.mirror = true
        return story
    }()

    // MARK: The far arm and the far knee

    /// The right hand of the helper holds the far hand, the left hand is on the far knee.
    private static func side(_ person: Int, knee: Bool, _ place: @escaping @Sendable (Patient) -> (x: Float, knees: Float)) -> Guide {
        Guide(person: person, body: { patient in
            let pose = patient.pose, joints = BodyJoints(pose, rig: .adult), place = place(patient)
            return R.helper(place.x, knees: place.knees, back: -0.06 + 0.24 * patient.roll, left: knee ? R.holdKnee(joints, patient.roll) : nil, right: R.holdFar(pose, patient.cheek), look: joints.position(knee && patient.roll < 0.5 ? "lowerleg01_R" : "head"))
        }, hands: { body, patient, pose, joints in
            body.right = R.holdFar(pose, patient.cheek)
            if knee { body.left = R.holdKnee(joints, patient.roll) }
        })
    }

    static let cheek: SceneStory = {
        let first = Patient(arm: 1), held = Patient(arm: 1, cheek: 1), bent = Patient(arm: 1, cheek: 1, knee: 1), scene = VisualScene.recoveryCheek
        let reach = side(1, knee: false) { (0.47 - 0.17 * $0.cheek, -0.42) }, lift = side(1, knee: true) { _ in (0.29, -0.42) }
        let face = held.joints.point("head", R.cheek)
        var story = SceneStory("The near arm lies at a right angle to the body.", hold: 2.4, stage(first, P.kneel(0.40, knees: -0.42, back: 0.2, lean: 0.3), point: first.pose.left.wrist, focus: shot(scene, [0.26, 0.36, -0.22], 0.78, yaw: 0.35, up: 0.58)))
        story.go(1.5, hold: 0.8, lift: 0.12, "Take the far arm.") {
            $0.people[1].pose = reach.body(first)
            $0.point = first.pose.right.wrist
        }
        move(&story, 2.8, hold: 3.2, "Bring it across the chest. Hold the back of the hand against the near cheek.", first, held, steps: 8, by: [reach]) {
            $0.point = face
            $0.focus = shot(scene, [-0.02, 0.30, -0.18], 0.52, yaw: 0.55, up: 0.55)
        }
        story.go(1.5, hold: 1.2, lift: 0.08, "With your other hand, take the far knee.") {
            $0.people[1].pose = lift.body(held)
            $0.point = held.joints.position("lowerleg01_R")
            $0.focus = shot(scene, [0.36, 0.34, -0.14], 0.72, yaw: 0.55, up: 0.55)
        }
        move(&story, 2.4, hold: 2.4, "Pull it up until the foot is flat on the floor. Keep the hand at the cheek.", held, bent, steps: 4, by: [lift]) { $0.point = bent.joints.position("foot_R") }
        story.mirror = true
        return story
    }()

    /// The person lies on the side. Both hands of the helper move the upper leg to a right angle.
    private static func bend(_ person: Int) -> Guide {
        @Sendable func hold(_ patient: BodyJoints) -> (left: BodyPose.Hand, right: BodyPose.Hand) {
            let knee = patient.position("lowerleg01_R"), foot = patient.position("foot_R")
            // The hand at the knee follows the slope of the thigh.
            let thigh = simd_normalize(patient.position("upperleg01_R") - knee), out = simd_normalize(V3(0, 1, 0) - thigh * thigh.y)
            return (R.palm(simd_mix(knee, foot, V3(repeating: 0.55)) + [0, 0.078, 0], [0.15, -0.05, 1], [0, -1, -0.05], elbow: [1, 0.4, -0.3], curl: 0.12, thumb: 0.8),
                    R.palm(knee + thigh * 0.05 + out * 0.092, thigh, -out, elbow: [-1, 0.4, -0.3], curl: 0.08, thumb: 0.8))
        }
        return Guide(person: person, body: { patient in
            let joints = patient.joints, hands = hold(joints)
            return R.helper(0.52, knees: -0.84, left: hands.left, right: hands.right, look: joints.position("lowerleg01_R"))
        }, hands: { body, _, _, joints in (body.left, body.right) = hold(joints) })
    }

    /// A helper on the knees goes to a pose in short steps.
    private static func walk(_ story: inout SceneStory, _ travel: Float, hold: Float = 0, _ person: Int = 1, to pose: BodyPose, _ change: (inout SceneStage) -> Void = { _ in }) {
        let start = story.beats[story.beats.count - 1].stage, from = start.people[person].pose, way = pose.hips - from.hips
        let steps = max(1, Int((simd_length(V3(way.x, 0, way.z)) / 0.30).rounded(.up)))
        func knees(_ pose: BodyPose) -> Float { (pose.leftFoot.ankle.z + pose.rightFoot.ankle.z) / 2 + 0.432 }
        var end = start
        end.people[person].pose = pose
        change(&end)
        for step in 1 ..< steps {
            let share = Float(step) / Float(steps)
            story.go(travel / Float(steps)) {
                $0.people[person].pose = P.kneel(simd_mix(from.hips.x, pose.hips.x, share), knees: simd_mix(knees(from), knees(pose), share), back: 0.12, lean: 0.45)
                if let a = start.point, let b = end.point { $0.point = simd_mix(a, b, V3(repeating: share)) }
                $0.focus = .mix(start.focus, end.focus, share)
            }
        }
        story.go(travel / Float(steps), hold: hold) {
            $0.people[person].pose = pose
            change(&$0)
        }
    }

    // MARK: The turn

    static let roll: SceneStory = {
        let ready = Patient(arm: 1, cheek: 1, knee: 1), scene = VisualScene.recoveryRoll
        var turned = ready, angled = ready, open = ready
        turned.roll = 1
        (angled.roll, angled.angle) = (1, 1)
        (open.roll, open.angle, open.open) = (1, 1, 1)
        let both = side(1, knee: true) { (0.13 + 0.06 * $0.roll, -0.62 + 0.03 * $0.roll) }
        @Sendable func airway(_ patient: Patient) -> BodyPose {
            let joints = patient.joints
            var hands = P.kneel(0, back: 0, lean: 0)
            R.openAirway(&hands, joints)
            return R.helper(-0.04, knees: -0.64, left: hands.left, right: hands.right, look: joints.point("head", P.mouth))
        }
        let tilt = Guide(person: 1, body: airway) { body, _, _, joints in R.openAirway(&body, joints) }
        let face = open.joints.point("head", P.mouth)
        var story = SceneStory("Keep the hand against the cheek and hold the far leg.", hold: 2.6, stage(ready, both.body(ready), point: ready.joints.position("lowerleg01_R"), focus: shot(scene, [0.26, 0.34, -0.28], 0.90, yaw: 0.70, up: 0.60)))
        move(&story, 4.2, hold: 2.2, "Pull the far leg. The person rolls towards you onto the side.", ready, turned, steps: 6, by: [both]) {
            $0.point = turned.joints.position("lowerleg01_R")
            $0.focus = shot(scene, [0.24, 0.26, -0.30], 0.90, yaw: -0.10, up: 1.10)
        }
        walk(&story, 2.2, hold: 0.1, to: bend(1).body(turned)) {
            $0.focus = shot(scene, [0.43, 0.24, -0.34], 0.86, yaw: -0.25, up: 0.95)
        }
        move(&story, 1.8, hold: 1.8, "Bend the top leg at a right angle.", turned, angled, steps: 2, by: [bend(1)]) { $0.point = angled.joints.position("lowerleg01_R") }
        walk(&story, 3.4, hold: 0.2, to: airway(angled)) {
            $0.point = face
            $0.focus = shot(scene, [-0.24, 0.20, -0.28], 0.34, yaw: 2.50, up: 0.50)
        }
        move(&story, 1.8, hold: 3, "If there is no injury, gently tilt the head back and lift the chin.", angled, open, steps: 2, by: [tilt]) { $0.point = face }
        story.go(1.8, hold: 0.6) {
            $0.people[1].pose = R.helper(0.02, knees: -0.76, back: 0.24, look: open.joints.position("spine01"), least: 0.3)
            $0.point = open.joints.position("spine01") + [0, 0.12, 0]
            $0.focus = shot(scene, [0.24, 0.26, -0.38], 0.90, yaw: 1.92, up: 0.52)
        }
        story.go(6.4, "Stay and keep checking the breathing.", cycle: breaths(2))
        story.mirror = true
        return story
    }()

    // MARK: The turn after an injury

    static let aligned: SceneStory = {
        let scene = VisualScene.alignedRoll, first = Patient(aligned: true), arm = Patient(arm: 1, aligned: true), cheek = Patient(arm: 1, cheek: 1, aligned: true)
        let ready = Patient(arm: 1, cheek: 1, knee: 1, aligned: true), turned = Patient(arm: 1, cheek: 1, knee: 1, roll: 1, aligned: true), angled = Patient(arm: 1, cheek: 1, knee: 1, roll: 1, angle: 1, aligned: true)
        let head = Guide(person: 1, body: { R.behind($0.joints) }, hands: { body, _, _, joints in (body.left, body.right) = R.holdHead(joints) })
        let near = Guide(person: 2, body: { patient in
            let joints = patient.joints, hands = R.holdNear(joints)
            return R.helper(0.17 - 0.05 * patient.arm, knees: -0.76, left: hands.left, right: hands.right, look: joints.position("lowerarm01_L"))
        }, hands: { body, _, _, joints in (body.left, body.right) = R.holdNear(joints) })
        let far = side(2, knee: false) { (0.47 - 0.13 * $0.cheek, -0.46) }, lift = side(2, knee: true) { _ in (0.29, -0.44) }, pull = side(2, knee: true) { (0.16 + 0.03 * $0.roll, -0.62 + 0.03 * $0.roll) }
        let face = first.joints.point("head", P.mouth)
        var story = SceneStory("Injured, and the airway does not stay open? Turn the person onto the side.", hold: 4.2, stage(first, R.behind(nil), P.kneel(0.30, knees: -0.70, back: 0.2, lean: 0.3), point: face, focus: shot(scene, [0.14, 0.34, -0.26], 1.0, yaw: 0.20, up: 0.62)))
        story.go(1.5, hold: 2.2, "One helper holds the head and neck.") { $0.people[1].pose = R.behind(first.joints) }
        story.go(1.2) { $0.people[2].pose = near.body(first) }
        move(&story, 1.6, hold: 0.1, nil, first, arm, steps: 8, by: [near]) { $0.point = arm.joints.position("lowerarm01_L") }
        story.go(1.4, lift: 0.16) { $0.people[2].pose = far.body(arm) }
        move(&story, 1.6, hold: 0.1, nil, arm, cheek, steps: 8, by: [far]) { $0.point = cheek.joints.point("head", R.cheek) }
        story.go(1.2, lift: 0.10) {
            $0.people[2].pose = lift.body(cheek)
            $0.point = ready.joints.position("lowerleg01_R")
        }
        move(&story, 1.4, hold: 0.3, "The other one prepares the arms and the far leg as in the steps above.", cheek, ready, steps: 4, by: [lift])
        story.go(1.2, hold: 0.1) {
            $0.people[2].pose = pull.body(ready)
            $0.point = turned.joints.position("spine03") + [0, 0.1, 0]
        }
        move(&story, 4.6, hold: 2.4, "Turn the whole body in one piece. The head turns together with the body.", ready, turned, steps: 6, by: [head, pull]) {
            $0.focus = shot(scene, [0.14, 0.28, -0.28], 0.94, yaw: 0.05, up: 0.95)
        }
        walk(&story, 2, hold: 0.1, 2, to: bend(2).body(turned))
        move(&story, 1.6, hold: 0.2, nil, turned, angled, steps: 2, by: [bend(2)])
        // The view goes to the front, because the face and the open airway are what the helpers watch.
        // It goes around the feet and a little higher on the way. On the other way, the back of the first helper hides the head.
        let start = story.beats[story.beats.count - 1].stage
        var front = start
        front.people[2].pose = R.helper(0.40, knees: -0.88, back: 0.24, look: turned.joints.position("head"), least: 0.3)
        front.point = angled.joints.point("head", P.mouth)
        front.focus = shot(scene, [-0.04, 0.26, -0.24], 0.80, yaw: 2.75 - 2 * .pi, up: 0.40)
        for step in 1 ... 8 {
            let share = Float(step) / 8
            story.go(4.4 / 8, hold: step == 8 ? 0.2 : 0) {
                $0 = .mix(start, front, share)
                $0.focus.tilt += 0.3 * sin(.pi * share)
            }
        }
        story.go(6.4, "Keep holding the head and neck. Watch the breathing.", cycle: breaths(2))
        story.mirror = true
        return story
    }()

    // MARK: The checks

    static let breathing: SceneStory = {
        let scene = VisualScene.recoveryBreathing, mouth = P.tilted.point("head", P.mouth), knees: Float = -0.36
        func person(_ back: Float) -> BodyPose { P.patient(back: back) }
        let first = stage(Patient(), P.kneel(-0.16, knees: knees, back: 0.2, lean: 0.3), point: P.resting.point("head", P.mouth), focus: shot(scene, [0.02, 0.44, -0.20], 0.70, yaw: 0.30, up: 0.42))
        var story = SceneStory("No response? Call emergency services on speaker.", hold: 3.4, first)
        story.go(1.4, hold: 0.2, lift: 0.06, "Open the airway.") {
            $0.people[1].pose = ChildPoses.hold(P.resting, .adult, knees: knees)
            $0.focus = shot(scene, mouth + [0.13, 0.13, -0.10], 0.46, yaw: 0.62, up: 0.36)
        }
        story.go(1.8, hold: 4.2, "Lift the chin and gently tilt the head only as needed. Keep the head of an infant neutral.") {
            $0.people[0].pose = person(0.42)
            $0.people[1].pose = ChildPoses.hold(P.tilted, .adult, knees: knees)
            $0.point = mouth
        }
        story.go(1.4, hold: 0.2) {
            $0.people[1].pose = CPRStories.listen(-0.16, knees: knees, P.tilted, .adult)
            $0.focus = shot(scene, [-0.02, 0.26, -0.14], 0.50, yaw: 0.45, up: 0.34)
        }
        story.go(6.4, hold: 0.4, "While you call, watch the chest, listen and feel for airflow for up to 10 seconds.", cycle: breaths(2))
        // The head sinks a little, so that the second opening is visible.
        story.go(1.4, hold: 0.1) {
            $0.people[0].pose = person(0.16)
            $0.people[1].pose = ChildPoses.hold(BodyJoints(person(0.16), rig: .adult), .adult, knees: knees)
        }
        story.go(1.2, hold: 3.8, "Chest moving without airflow? Open the airway again at once.") {
            $0.people[0].pose = person(0.42)
            $0.people[1].pose = ChildPoses.hold(P.tilted, .adult, knees: knees)
        }
        story.go(6.4, hold: 0.2, "If the breathing is normal, check for a possible injury before you turn the person.", cycle: breaths(2))
        story.go(7, "Breathing not normal, or unsure? Do not turn onto the side. Follow the operator. No response: start CPR.")
        story.helpersMovePatient = true
        story.mirror = true
        return story
    }()

    static let neck: SceneStory = {
        let scene = VisualScene.recoveryNeck, patient = Patient(aligned: true), joints = patient.joints
        var story = SceneStory("If an injured person does not respond, kneel behind the head.", hold: 3.6, stage(patient, R.behind(nil), point: joints.point("head", P.mouth), focus: shot(scene, [-0.10, 0.40, -0.10], 0.86, yaw: 0.45, up: 0.45)))
        story.go(1.6, hold: 3.4, "Hold the head and neck with your hands so that they do not move.") {
            $0.people[1].pose = R.behind(joints)
            $0.focus = shot(scene, [-0.28, 0.30, 0], 0.54, yaw: 0.50, up: 0.62)
        }
        story.go(6.4, "Keep holding the head and neck while the airway stays open. Watch the breathing.", cycle: breaths(2))
        story.mirror = true
        return story
    }()

    static let watch: SceneStory = {
        let scene = VisualScene.recoveryWatch, patient = Patient(arm: 1, cheek: 1, knee: 1, roll: 1, angle: 1, open: 1), joints = patient.joints
        let rest = R.helper(0.02, knees: -0.76, back: 0.24, look: joints.position("spine01"), least: 0.3), shoulder = joints.position("upperarm01_R")
        let ask = R.helper(-0.02, knees: -0.76, right: R.palm(shoulder + [0.0, 0.056, -0.01], [0.1, -0.1, 1], [0, -1, -0.1], elbow: [-1, 0.3, -0.3], curl: 0.22, thumb: 0.7), look: joints.point("head", P.mouth))
        var story = SceneStory("Stay with the person until help arrives.", hold: 2.4, stage(patient, rest, point: joints.position("spine01") + [0, 0.12, 0], focus: shot(scene, [0.24, 0.28, -0.38], 0.92, yaw: 1.90, up: 0.52)))
        story.go(6.4, hold: 0.4, "Keep checking the breathing and the response. Check a child at least every minute.", cycle: breaths(2)) { $0.focus = shot(scene, [0.04, 0.32, -0.40], 0.78, yaw: 1.98, up: 0.46) }
        story.go(1.6, hold: 2, "Speak to the person and check the response.") {
            $0.people[1].pose = ask
            $0.people[1].expression = .speech
            $0.point = joints.point("head", P.mouth)
        }
        story.go(0.4) { $0.people[1].expression = .attention }
        story.go(6, "No response and no normal breathing? Turn the person onto the back and start CPR.")
        story.mirror = true
        return story
    }()

    // MARK: The infant

    static let infant: SceneStory = {
        let scene = VisualScene.infantHold
        // At 0 the head is as high as the hips. At 1 it is about 5 cm lower.
        @Sendable func baby(_ low: Float) -> BodyPose {
            var pose = ChildPoses.infant(back: 0.06)
            // The legs hang down over the arm and the near hand lies on the body.
            for side in BodyPose.Side.allCases {
                pose[foot: side].ankle = pose.hips + V3(0.135, -0.015, -0.052 * side.sign)
                pose[foot: side].knee = [0, 1, -0.35 * side.sign]
                pose[side].wrist = pose.hips + V3(-0.045 - 0.03 * side.sign, 0.085, -0.052 * side.sign)
                pose[side].fingers = [0.6, -0.1, 0.8 * side.sign]
                pose[side].palm = [0, -1, 0]
                pose[side].elbow = [0.2, -0.3, -side.sign]
            }
            return pose.placed(simd_quatf(angle: -0.25, axis: [1, 0, 0]) * simd_quatf(angle: 0.20 + 0.22 * low, axis: [0, 0, 1]), [-0.12, 0.61, -0.125])
        }
        @Sendable func hold(_ low: Float) -> BodyPose {
            let joints = BodyJoints(baby(low), rig: .infant), up = joints.turn("spine02").act([0, 0, 1])
            var pose = P.kneel(0.0, knees: -0.20, back: 0.22, lean: 0.10)
            pose.left = R.palm(joints.point("root", [0, 0.43, -0.082]), joints.turn("root").act([0, 1, 0]) + [0, 0, 0.15], up, elbow: [1, 0.9, 0], curl: 0.15, thumb: 0.6)
            pose.right = R.palm(joints.point("head", [0, 0.59, -0.088]), [0.6, 0, 0.75], up, elbow: [-1, -0.4, -0.4], curl: 0.35, thumb: 0.4)
            pose.head = P.yaw(-0.25) * P.tilt(0.75)
            return pose
        }
        let mouth = BodyJoints(baby(1), rig: .infant).point("head", ChildPoses.infantFace.mouth)
        var story = SceneStory("Hold the infant in your arms.", hold: 2, SceneStage(people: [ScenePerson(look: .infant, pose: baby(0), eyesClosed: 1, expression: .relaxed), ScenePerson(look: .helper, pose: hold(0), expression: .attention)],
                               ground: (center: [0, 0, -0.34], width: 1.3, depth: 1.2), focus: shot(scene, [0, 0.56, -0.25], 0.70, yaw: 0.3, up: 0.35), point: mouth))
        story.go(2, hold: 3, "Support the head and keep it a little lower than the body.", cycle: SceneCycle { stage, part in
            let low = simd_smoothstep(0, 1, part)
            (stage.people[0].pose, stage.people[1].pose) = (baby(low), hold(low))
        }) {
            ($0.people[0].pose, $0.people[1].pose) = (baby(1), hold(1))
            $0.focus = shot(scene, [0, 0.70, -0.18], 0.50, yaw: 0.3, up: 0.42)
        }
        story.go(6, hold: 0.4, "Keep checking the breathing and the response until help arrives.", cycle: breaths(3))
        story.go(6.4, "No response and the breathing is absent, not normal or uncertain: place on the back and start CPR.")
        return story
    }()
}
