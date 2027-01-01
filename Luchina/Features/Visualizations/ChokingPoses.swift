import simd

/// The poses of the choking guide. The choking person stands at the origin and faces positive Z. The floor is at zero.
enum ChokingPoses {
    typealias P = CPRPoses
    typealias R = RecoveryPoses

    /// The places on the skin in the rest pose of a model.
    struct Body {
        let rig: BodyRig
        /// The middle of the back between the shoulder blades.
        let back: V3
        /// The middle between the navel and the lower end of the breastbone.
        let belly: V3
        /// The lower half of the breastbone, as in CPR.
        let breastbone: V3
        let throat: V3
        let face: P.Face

        static let adult = Self(rig: .adult, back: [0, 1.245, -0.152], belly: [0, 1.120, 0.068], breastbone: P.breastbone, throat: [0, 1.445, 0.012], face: .adult)
        static let child = Self(rig: .child, back: [0, 0.885, -0.111], belly: [0, 0.800, 0.062], breastbone: ChildPoses.childChest, throat: [0, 1.020, 0.014], face: ChildPoses.childFace)

        /// The place of the fist for a thrust: the middle of the breastbone or the abdomen.
        func thrust(chest: Bool) -> V3 { chest ? breastbone + V3(0, 0.055, -0.0085) * rig.scale : belly }
    }

    /// The choking person. Each part goes from 0 to 1, and the lean is an angle in radians.
    struct Person {
        var body = Body.adult
        var lean: Float = 0.10
        /// Both hands go from the throat to the thighs.
        var rest: Float = 0
        /// The hands go to the sides, so that the arms of the helper have space at the trunk.
        var apart: Float = 0
        /// A cough bends the upper part of the trunk.
        var cough: Float = 0
        /// The trunk moves with a blow or a thrust.
        var push = V3.zero

        static func mix(_ a: Self, _ b: Self, _ t: Float) -> Self {
            func at(_ part: (Self) -> Float) -> Float { simd_mix(part(a), part(b), t) }
            return Self(body: b.body, lean: at(\.lean), rest: at(\.rest), apart: at(\.apart), cough: at(\.cough), push: simd_mix(a.push, b.push, V3(repeating: t)))
        }

        var joints: BodyJoints { BodyJoints(pose, rig: body.rig) }

        var pose: BodyPose {
            let k = body.rig.scale, hip = body.rig.position("upperleg01_L").y, ankle = body.rig.position("foot_L").y
            func foot(_ side: Float, _ z: Float) -> BodyPose.Foot { .init(ankle: [0.135 * side * k, ankle, z * k], turn: P.yaw(0.20 * side), knee: [0.18 * side, 0, 1]) }
            let none = BodyPose.Hand(wrist: [0, 1, 0.2], fingers: [0, -1, 0], palm: [0, 0, -1], elbow: [0, 0, -1])
            var pose = BodyPose(hips: V3(0, hip - (0.006 + 0.055 * sin(lean)) * k, (-0.055 - 0.20 * sin(lean)) * k) + push, pelvis: P.tilt(lean * 0.72), chest: P.tilt(lean + 0.24 * cough), head: P.tilt(lean * 0.9 + 0.10 + 0.34 * cough),
                                left: none, right: none, leftFoot: foot(1, 0.0), rightFoot: foot(-1, -0.10))
            let joints = BodyJoints(pose, rig: body.rig)
            for side in BodyPose.Side.allCases { pose[side] = hand(side, joints, k) }
            return pose
        }

        private func hand(_ side: BodyPose.Side, _ joints: BodyJoints, _ k: Float) -> BodyPose.Hand {
            let s = side.sign, chest = joints.turn("spine01")
            // One hand lies on the throat and the other one lies over it.
            let high = side == .right, neck = joints.point("neck01", body.throat)
            let throat = palm(neck + chest.act([0.012 * s, high ? 0.004 : -0.022, high ? 0.010 : 0.034] * k), chest.act([-0.80 * s, 0.55, -0.10]), chest.act([-0.10 * s, 0, -1]), elbow: [s * 0.8, -0.8, 0.1], curl: 0.30, thumb: 0.2, k)
            let knee = joints.position("lowerleg01" + side.suffix), hip = joints.position("upperleg01" + side.suffix), along = simd_normalize(knee - hip)
            let out = simd_normalize(V3(0.25 * s, 0, 1) - along * simd_dot(V3(0.25 * s, 0, 1), along))
            let thigh = palm(simd_mix(hip, knee, V3(repeating: simd_mix(0.42, 0.72, simd_smoothstep(0.35, 0.95, lean)))) + out * 0.088 * k, along + [-0.25 * s, 0, 0], -out, elbow: [0.35 * s, 0.1, -0.8], curl: 0.22, thumb: 0.7, k)
            let shoulder = joints.position("upperarm01" + side.suffix)
            let side = BodyPose.Hand(wrist: shoulder + V3(0.32 * s, -0.20, 0.20) * k, fingers: [0.35 * s, -0.45, 0.8], palm: [-0.2 * s, -1, -0.4], elbow: [s, 0.1, -0.5], curl: SIMD8(0.1, 0.3, 0.3, 0.3, 0.35, 0, 0, 0), spread: 0.06, thumb: 0.2)
            return .mix(.mix(throat, thigh, rest), side, apart)
        }
    }

    /// A hand with the middle of its palm on a point. `k` is the size of the person.
    static func palm(_ point: V3, _ fingers: V3, _ palm: V3, elbow: V3, curl: Float, thumb: Float, _ k: Float = 1) -> BodyPose.Hand {
        let along = simd_normalize(fingers), out = simd_normalize(palm - along * simd_dot(palm, along))
        return .init(wrist: point - along * 0.075 * k - out * 0.024 * k, fingers: along, palm: out, elbow: elbow, curl: SIMD8(0.15, curl, curl, curl, curl, 0, 0, 0), thumb: thumb)
    }

    /// A helper who stands. The hips go back with the lean. `drop` bends the knees.
    static func stand(drop: Float, lean: Float, left: V3, right: V3, back: Float = 0) -> BodyPose {
        func foot(_ side: Float, _ at: V3) -> BodyPose.Foot { .init(ankle: [at.x, 0.094, at.z], turn: P.yaw(0.22 * side), knee: [0.22 * side, 0, 1]) }
        let hand = BodyPose.Hand(wrist: [0, 1, 0.2], fingers: [0, -1, 0], palm: [0, 0, -1], elbow: [0, 0, -1])
        var pose = BodyPose(hips: [(left.x + right.x) / 2, 0.895 - drop, (left.z + right.z) / 2 + 0.02 - 0.16 * sin(lean) - back], pelvis: P.tilt(lean * 0.6), chest: P.tilt(lean), head: P.tilt(lean * 0.7 + 0.1),
                            left: hand, right: hand, leftFoot: foot(1, left), rightFoot: foot(-1, right))
        // The arms hang down beside the body.
        let joints = BodyJoints(pose, rig: .adult)
        for side in BodyPose.Side.allCases {
            pose[side] = .init(wrist: joints.position("upperarm01" + side.suffix) + [0.10 * side.sign, -0.455, 0.07], fingers: [0.05 * side.sign, -1, 0.12], palm: [-side.sign, 0, -0.2], elbow: [0.3 * side.sign, 0, -1],
                               curl: SIMD8(0.1, 0.3, 0.33, 0.36, 0.4, 0, 0, 0), thumb: 0.2)
        }
        return pose
    }

    /// Turn the head and the eyes to a point.
    static func look(_ pose: inout BodyPose, at point: V3, yaw: Float) {
        let joints = BodyJoints(pose, rig: .adult), way = P.yaw(-yaw).act(point - joints.point("head", [0, 1.60, 0.05]))
        pose.gaze = point
        pose.head = P.yaw(yaw) * P.yaw(max(-0.8, min(0.8, atan2(way.x, max(0.05, way.z))))) * P.tilt(max(-0.2, min(1.25, atan2(-way.y, simd_length(SIMD2(way.x, way.z))))))
    }

    /// A helper who stands near the person before the help starts and looks at the face.
    static func wait(_ person: Person, yaw: Float, at place: V3) -> BodyPose {
        var pose = stand(drop: 0.01, lean: 0.08, left: [0.13, 0, 0.04], right: [-0.13, 0, -0.04]).placed(P.yaw(yaw), place)
        // The hands are ready at the sides, so they do not meet the hips of the person on the next step.
        for side in BodyPose.Side.allCases { pose[side] = free(pose, side, yaw: yaw, [0.20 * side.sign, -0.39, 0.04]) }
        look(&pose, at: person.joints.point("head", person.body.face.mouth), yaw: yaw)
        return pose
    }

    /// The helper stands opposite the person and asks. The open right hand goes towards the person. `ask` is from 0 to 1.
    static func opposite(_ person: Person, ask: Float) -> BodyPose {
        let yaw: Float = 2.60, place = V3(-0.42, 0, 0.74)
        var pose = stand(drop: 0.02, lean: 0.10 + 0.08 * ask, left: [0.14, 0, 0.03], right: [-0.14, 0, -0.03]).placed(P.yaw(yaw), place)
        let joints = BodyJoints(pose, rig: .adult), shoulder = joints.position("upperarm01_L"), ahead = P.yaw(yaw).act([0, 0, 1])
        let open = BodyPose.Hand(wrist: shoulder + ahead * 0.27 + [0.02, -0.22, 0], fingers: ahead + [0, 0.15, 0], palm: [0.25, 0.9, 0.2], elbow: [-0.3, -1, 0.2], curl: SIMD8(0.1, 0.25, 0.22, 0.22, 0.25, 0, 0, 0), spread: 0.05, thumb: 0.1)
        pose.left = .mix(pose.left, open, ask)
        look(&pose, at: person.joints.point("head", person.body.face.mouth), yaw: yaw)
        return pose
    }

    /// A hand in the air at a place from its shoulder, in the axes of the helper.
    private static func free(_ pose: BodyPose, _ side: BodyPose.Side, yaw: Float, _ offset: V3) -> BodyPose.Hand {
        let turn = P.yaw(yaw), shoulder = BodyJoints(pose, rig: .adult).position("upperarm01" + side.suffix)
        return .init(wrist: shoulder + turn.act(offset), fingers: turn.act([0.1 * side.sign, -0.5, 0.8]), palm: turn.act([-side.sign, -0.3, -0.1]), elbow: turn.act([0.6 * side.sign, 0, -1]),
                     curl: SIMD8(0.1, 0.3, 0.33, 0.36, 0.4, 0, 0, 0), thumb: 0.2)
    }

    /// A hand on its way from a free place to a contact. In the middle it is beside the contact, so it goes around the trunk.
    private static func way(_ free: BodyPose.Hand, _ contact: BodyPose.Hand, out: V3 = .zero, _ t: Float) -> BodyPose.Hand {
        var near = contact
        near.wrist += out - simd_normalize(contact.fingers) * 0.14
        return t < 0.5 ? .mix(free, near, 2 * t) : .mix(near, contact, 2 * t - 1)
    }

    // MARK: Back blows

    /// The helper beside and behind the person, without contact. The helper stands for an adult and kneels for a child.
    /// A search over the skins gave the places of the helpers, so that no body goes into the other one.
    private static func beside(_ body: Body, lean: Float = 0) -> (pose: BodyPose, yaw: Float) {
        guard body.rig.scale < 0.9 else { return (stand(drop: 0.02 + 0.017 * lean, lean: 0.10 + 0.41 * lean, left: [0.15, 0, 0.14], right: [-0.15, 0, -0.14]).placed(P.yaw(-1.06), [0.437, 0, -0.14]), -1.06) }
        // Before the contact, the helper is a little farther away. The elbow of the child has space.
        return (P.kneel(0, knees: 0, back: 0.035, lean: 0.10 + 0.29 * lean).placed(P.yaw(-1.11), [0.324 + 0.13 * (1 - lean), 0, -0.19 - 0.05 * (1 - lean)]), -1.11)
    }

    /// The left arm supports the chest. The heel of the right hand strikes between the shoulder blades.
    /// `support` and `strike` bring the hands to their places from the sides of the helper. At `raise` 0 the right hand is on the back.
    static func blow(_ person: Person, support: Float = 1, strike: Float = 1, raise: Float = 1, look point: V3? = nil) -> BodyPose {
        let joints = person.joints, body = person.body, k = body.rig.scale, chest = joints.turn("spine02"), high = joints.turn("spine01"), child = k < 0.9
        var (pose, yaw) = beside(body, lean: max(support, strike))
        // The free right hand stays away from the hips of the person.
        pose.right = free(pose, .right, yaw: yaw, child ? [-0.12, -0.43, 0.04] : [-0.26, -0.33, -0.02])
        if child { pose.left = free(pose, .left, yaw: yaw, [0.14, -0.40, 0.10]) }
        // The arm goes across the front of the chest and the hand holds the far side of it.
        let front = joints.point("spine02", body.breastbone + V3(child ? -0.067 : -0.026, 0.015, child ? -0.004 : -0.001) * k)
        let hold = R.palm(front, chest.act([-1, 0.25, 0.05]), chest.act([0, 0, -1]), elbow: child ? [0.71, -0.94, 0.61] : [-0.40, -1, 0.60], curl: 0.16, thumb: 0.5)
        // On the small back of a child, the fingers lie more to the side, so they stay away from the neck.
        let back = joints.point("spine01", body.back), away = high.act([0, 0, -1]), fingers = high.act(simd_normalize(child ? [-0.94, 0.34, 0] : [-0.86, 0.51, 0]))
        let hit = BodyPose.Hand(wrist: P.heel(back, fingers, -away), fingers: fingers, palm: -away, elbow: child ? [0.1, 0.2, -1] : [0.5, 0.1, -1], curl: SIMD8(repeating: -0.12), spread: 0.02, thumb: 0.6)
        var up = hit
        up.wrist += away * 0.12 + V3(0, 0.10, -0.22)
        up.fingers = simd_normalize(fingers + away * 0.45)
        pose.left = way(pose.left, hold, out: chest.act([0, 0, 0.07]), support)
        pose.right = .mix(pose.right, .mix(hit, up, raise), strike)
        look(&pose, at: point ?? back, yaw: yaw)
        return pose
    }

    // MARK: Thrusts

    /// The helper stands or kneels directly behind the person with both arms around the trunk.
    /// The thumb side of the right fist is on the point, and the left hand holds the fist. `pull` from 0 to 1 is the thrust.
    static func thrust(_ person: Person, chest: Bool, fist: Float = 1, grasp: Float = 1, pull: Float = 0) -> BodyPose {
        let joints = person.joints, body = person.body, k = body.rig.scale, bone = chest ? "spine02" : "spine03", turn = joints.turn(bone)
        let out = turn.act([0, 0, 1]), up = turn.act([0, 1, 0]), across = V3(1, 0, 0), child = k < 0.9
        // The abdomen gives way inwards and upwards. The chest only goes straight back.
        let point = joints.point(bone, body.thrust(chest: chest)) + (chest ? -out * 0.030 : (up * 0.038 - out * 0.026) * k) * pull
        // The helper bends with the person. A search over the skins gave both ends, so that the head and the trunk stay behind the back.
        let bend = min(1, max(0, (person.lean - 0.10) / 0.45))
        func at(_ upright: Float, _ bent: Float) -> Float { simd_mix(upright, bent, bend) }
        var pose = child ? P.kneel(0.05, knees: at(-0.28, -0.24), back: 0.14, lean: at(0.12, 0.30))
            : stand(drop: at(0.110, 0.151), lean: at(0.236, 0.521), left: [0.17, 0, 0.16], right: [-0.15, 0, -0.14]).placed(P.yaw(at(-0.137, -0.169)), [at(0.062, 0.077), 0, at(-0.375, -0.433)])
        // The helper gives way with the trunk of the person.
        pose.hips.z += person.push.z
        let along = simd_normalize(across * 0.94 - out * 0.28), cover = simd_normalize(-across * 0.96 - out * 0.20)
        // The palm looks down and the thumb side is on the body.
        let low: SIMD2<Float> = child ? [-0.1, 0.1] : chest ? [-0.545, 0.627] : [-0.095, -0.042]
        let ready = BodyPose.Hand(wrist: point + out * 0.060 - along * 0.085 + up * 0.010, fingers: along, palm: -up, elbow: [-1, low.x, low.y], curl: SIMD8(0.50, 1.32, 1.30, 1.27, 1.22, 0, 0, 0), spread: -0.12, thumb: -0.95)
        let over = BodyPose.Hand(wrist: point + out * 0.128 - cover * 0.095 + up * 0.004, fingers: cover, palm: -out - up * 0.25, elbow: [1, low.x, low.y], curl: SIMD8(0.45, 1.05, 1.05, 1.10, 1.15, 0, 0, 0), spread: -0.08, thumb: 0.4)
        for side in BodyPose.Side.allCases { pose[side] = free(pose, side, yaw: 0, [0.19 * side.sign, -0.34, 0.16]) }
        pose.right = way(pose.right, ready, fist)
        pose.left = way(pose.left, over, grasp)
        pose.head = P.yaw(child ? -0.35 : at(-0.225, 0.49)) * P.tilt(child ? at(0.30, 0.55) : at(0.155, 0.65))
        return pose
    }
}
