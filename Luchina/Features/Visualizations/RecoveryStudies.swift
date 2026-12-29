#if DEBUG
import Foundation
import simd

private let verticalAxis = V3(0, 1, 0)
private let longitudinal = V3(1, 0, 0)
private let towardHelper = V3(0, 0, -1)

private func blend(_ a: V3, _ b: V3, _ t: Float) -> V3 {
    a * (1 - t) + b * t
}

/// One timeline for all three excerpts. The person starts with straight legs and clear pockets.
extension SceneDrawing {
    mutating func recoveryArm(_ t: Float) { recovery(t) }
    mutating func recoveryCheek(_ t: Float) { recovery(1 + t) }
    mutating func recoveryRoll(_ t: Float) { recovery(2 + t) }
}

/// The long axis runs from head to feet. The helper faces positive Z.
private extension SceneDrawing {
    mutating func recovery(_ t: Float) {
        let open = phase(t, 0.05, 0.93)
        let cross = phase(t, 1.12, 1.51)
        let bend = phase(t, 1.62, 1.97)
        let roll = phase(t, 2.025, 2.66)
        let lift = phase(t, 2.81, 2.985)
        let angle = Float.pi / 2 * roll
        let tilt = simd_quatf(angle: -angle, axis: longitudinal)
        let supine = simd_float3x3(columns: (towardHelper, -longitudinal, verticalAxis))
        let frame = tilt * simd_quatf(supine)
        let hip = V3(0, 0.21 + 0.185 * sin(angle), -0.19 * sin(angle))
        let head = V3(-0.941, 0.204 + 0.046 * sin(angle), hip.z)
        let look = frame * simd_quatf(angle: -0.235 * lift, axis: longitudinal)
        let front = frame.act([0, 0, 1])
        let side = frame.act([1, 0, 0])

        box([0.04, -0.048, -0.553], [3.139, 0.088, 2.742], .silver, radius: 0.041)
        box([-0.03, -0.002, -0.189], [2.879, 0.004, 1.716], .fabric, radius: 0.002)
        contact([0.04, -0.092, -0.553], width: 3.44, depth: 3.07)
        contact([-0.285, 0, hip.z], width: 2.47, depth: 1.037)
        contact([head.x, 0, head.z], width: 0.539, depth: 0.504)
        recoveryTorso(hip, frame, .teal)
        face(at: head, look: look, tiedHair: false, closedEyes: true)
        rod(hip - longitudinal * 0.676, head, radius: 0.082, .skin)

        // The near forearm passes through the vertical plane. Its palm ends facing up.
        let shoulder = hip - longitudinal * 0.634 + front * 0.01
        let near = shoulder + side * AdultFigure.shoulder
        let sweep = 0.185 + (Float.pi / 2 - 0.185) * open
        let drop = 0.082 - near.y
        let reach = sqrt(AdultFigure.upperArm * AdultFigure.upperArm - drop * drop)
        let elbow = near + V3(reach * cos(sweep), drop, -reach * sin(sweep))
        let fold = Float.pi * open
        let forearm = V3(cos(fold), sin(fold), 0)
        let wrist = elbow + forearm * AdultFigure.forearm
        let palm = simd_quatf(angle: (open - 1) * 1.17, axis: forearm)
            .act(V3(sin(fold), -cos(fold), 0))
        recoveryArmLinks(near, elbow, wrist, .teal)
        fingers(wrist: wrist, forward: forearm, palm: palm, side: 1, flex: 0.087)
        contact([elbow.x, 0, elbow.z], width: 0.483, depth: 0.289)

        // Both hand surfaces are defined relative to the head. They travel with it through the roll.
        let cheek = head + look.act([0.112, -0.037, 0.106])
        let outward = simd_quatf(angle: -(.pi / 2 * cross + angle), axis: longitudinal).act(verticalAxis)
        let hand = blend([-0.3, 0.463, 0.169], cheek + outward * 0.034, cross)
            + verticalAxis * (0.282 * sin(.pi * cross))
        let turn = Float.pi / 2 * cross
        let spread = 0.79 * (1 - cross)
        let fingerAxis = simd_normalize(V3(-0.74 - 0.26 * cross, -spread * sin(turn), -spread * cos(turn)))
        let farWrist = hand - fingerAxis * 0.049
        let far = shoulder - side * AdultFigure.shoulder
        let pole = tilt.act([1, -0.93 + 1.81 * cross, 0.51 - 0.68 * cross])
        recoveryArm(far, farWrist, pole: pole, .teal)
        fingers(wrist: farWrist, forward: fingerAxis, palm: outward, side: -1, flex: 0.113)

        let lowerHip = hip + side * 0.146
        let knee = recoverySegment(lowerHip, 0.57, 0.169, -0.183)
        let ankle = recoverySegment(knee, 0.553, 0.145, -0.192)
        recoveryLeg(lowerHip, knee, ankle)
        recoveryShoe(ankle, rotation: tilt)

        // Flex the far knee before rotation. The knee moves towards the helper and down to its support.
        let upperHip = hip - side * 0.146
        let thighAngle = -0.072 + 1.002 * bend + (Float.pi / 2 - 0.93) * roll
        let azimuth = 2.34 * roll
        let thigh = V3(cos(thighAngle), sin(thighAngle) * cos(azimuth), -sin(thighAngle) * sin(azimuth))
        let upperKnee = upperHip + thigh * 0.57
        let soleHeight = 0.145 - 0.019 * bend + 0.055 * sin(.pi * bend) + 0.019 * roll
        let arch = sin(.pi * roll)
        let upperAnkle = recoverySegment(upperKnee, 0.553, soleHeight + 0.3 * arch, upperKnee.z + 0.124 * arch)
        recoveryLeg(upperHip, upperKnee, upperAnkle)
        let plant = simd_quatf(angle: -.pi / 2 * bend * (1 - roll), axis: [0, 0, 1])
        recoveryShoe(upperAnkle, rotation: tilt * plant)

        // The helper guides the near forearm, then holds the other hand. The free hand follows the knee.
        let transfer = phase(t, 0.92, 1.12)
        let toChin = phase(t, 2.43, 2.81)
        // Keep the guide hand on the surface, including when the forearm is vertical.
        let radial = verticalAxis - forearm * forearm.y + towardHelper * sin(fold)
        let support = elbow + forearm * 0.214 + simd_normalize(radial) * 0.099
        let hold = blend(support, hand + outward * 0.068, transfer)
            + verticalAxis * (0.267 * sin(.pi * transfer))
        let chin = head + look.act([0, -0.123, 0.101])
        let chinSupport = chin + V3(0.086, 0, -0.034)
        let leftPalm = blend(hold, chinSupport, toChin) + towardHelper * (0.142 * sin(.pi * toChin))
        let contactNormal = blend(verticalAxis, outward, transfer)
        let normal = simd_normalize(blend(-contactNormal, V3(-0.85, 0.16, 0.62), toChin))
        let guide = V3(0.56 - 0.96 * open, -0.5, 0.54 - 0.55 * open)
        let direction = blend(guide, V3(-0.25 - 0.67 * cross, -0.13, 0.87 - 0.89 * cross), transfer)
        let leftDirection = simd_normalize(blend(direction, V3(-0.67, -0.2, 0.58), toChin))
        let grip = phase(t, 1.39, 1.62)
        let holdKnee = upperKnee + V3(0, 0.126, -0.049)
        let rightPalm = blend([0.04, 0.33, -0.759], holdKnee, grip)
            + verticalAxis * (0.202 * sin(.pi * grip))
        let grasp = V3(0.63 - 0.97 * bend - 0.28 * roll, -0.26 - 0.29 * roll, 0.9 - 0.56 * roll)
        let rightDirection = simd_normalize(blend([-0.43, -0.84, -0.33], grasp, grip))
        let left = leftPalm - 0.049 * leftDirection
        let right = rightPalm - 0.049 * rightDirection
        recoveryHelper(t, left, right)
        recoveryHands(left, leftDirection, normal, -1)
        recoveryHands(right, rightDirection, -verticalAxis, 1)
    }
}

extension SceneDrawing {
    func recoverySegment(_ start: V3, _ length: Float, _ y: Float, _ z: Float) -> V3 {
        let dy = y - start.y, dz = z - start.z
        return [start.x + sqrt(max(0, length * length - dy * dy - dz * dz)), y, z]
    }

    func recoveryElbow(_ shoulder: V3, _ wrist: V3, _ pole: V3) -> V3 {
        let axis = simd_normalize(wrist - shoulder)
        let distance = simd_distance(wrist, shoulder)
        let along = (AdultFigure.upperArm * AdultFigure.upperArm - AdultFigure.forearm * AdultFigure.forearm + distance * distance) / (2 * distance)
        let perpendicular = simd_normalize(pole - axis * simd_dot(pole, axis))
        return shoulder + axis * along + perpendicular * sqrt(max(0, AdultFigure.upperArm * AdultFigure.upperArm - along * along))
    }

    mutating func recoveryHands(_ wrist: V3, _ direction: V3, _ normal: V3, _ side: Float) {
        let palm = simd_normalize(normal - direction * simd_dot(normal, direction))
        fingers(wrist: wrist, forward: direction, palm: palm, side: side, flex: 0.23)
    }

    /// Move the shoulder towards a hand that the straight arm cannot reach.
    func reachingShoulder(_ shoulder: V3, _ wrist: V3) -> V3 {
        let travel = wrist - shoulder
        let distance = simd_length(travel)
        return shoulder + travel / distance * min(AdultFigure.girdle, max(0, distance - AdultFigure.reach))
    }

    mutating func recoveryArm(_ shoulder: V3, _ wrist: V3, pole: V3, _ tint: SceneTint) {
        let joint = reachingShoulder(shoulder, wrist)
        recoveryArmLinks(joint, recoveryElbow(joint, wrist, pole), wrist, tint)
    }

    mutating func recoveryArmLinks(_ shoulder: V3, _ elbow: V3, _ wrist: V3, _ tint: SceneTint) {
        ball(shoulder, V3(repeating: 0.182), tint)
        limb(shoulder, elbow, width: AdultFigure.sleeve, overlap: 0.123, profile: .sleeve, tint: tint)
        let axis = simd_normalize(shoulder - elbow)
        rod(elbow + axis * 0.027, elbow + axis * 0.081, radius: 0.075, .fabric)
        ball(elbow, V3(repeating: AdultFigure.elbow), .skin)
        limb(elbow, wrist, width: AdultFigure.forearmWidth, overlap: 0.041, profile: .forearm, tint: .skin)
        let cuff: SceneTint = tint == .blue ? .amber : .sky
        rod(wrist + simd_normalize(elbow - wrist) * 0.033, wrist, radius: 0.055, cuff)
        ball(wrist, V3(repeating: 0.085), .skin)
    }

    mutating func recoveryTorso(
        _ hip: V3, _ frame: simd_quatf, _ tint: SceneTint, pelvis: simd_quatf? = nil, breath: Float = 0
    ) {
        func point(_ y: Float, _ z: Float = 0) -> V3 { hip + frame.act([0, y, z]) }
        ball(hip, [0.515, 0.302, 0.368], .graphite, rotation: pelvis ?? frame)
        turned(point(0.036), [0.517, 0.085, 0.366], .knuckle, .ink, rotation: frame)
        // Keep the back against its support as the front of the jacket moves with the ribs.
        let rise = 0.054 * breath
        turned(point(0.364, rise / 2), [AdultFigure.jacket, 0.773, 0.419 + rise], .jacket, tint, rotation: frame)
        turned(point(0.729), [0.274, 0.061, 0.261], .knuckle, .fabric, rotation: frame)
        rod(point(0.04, 0.18 + 0.91 * rise), point(0.35, 0.174 + 0.92 * rise), radius: 0.01, .slate)
        rod(point(0.35, 0.174 + 0.92 * rise), point(0.65, 0.209 + rise), radius: 0.01, .slate)
        box(point(0.6, 0.205 + rise), [0.039, 0.073, 0.022], .brass, radius: 0.009, rotation: frame)
    }

    mutating func recoveryLeg(_ hip: V3, _ knee: V3, _ ankle: V3) {
        limb(hip, knee, width: 0.269, overlap: 0.151, profile: .trousers, tint: .graphite)
        limb(knee, ankle, width: 0.207, overlap: 0.081, profile: .shin, tint: .slate)
        ball(knee, V3(repeating: 0.208), .graphite)
        rod(ankle + simd_normalize(knee - ankle) * 0.09, ankle, radius: 0.083, .fabric)
    }

    mutating func recoveryShoe(_ ankle: V3, rotation: simd_quatf) {
        let sole = ankle + rotation.act([0.097, 0.085, 0])
        let shoe = rotation * simd_quatf(angle: -.pi / 2, axis: verticalAxis)
        turned(sole, [0.181, 0.398, 0.058], .outsole, .rubber, rotation: shoe)
        turned(sole - rotation.act([0.063, 0, 0]), [0.185, 0.391, 0.129], .shoe, .fabric, rotation: shoe)
        ball(ankle, [0.169, 0.166, 0.173], .fabric)
        contact([sole.x, 0, sole.z], width: 0.443, depth: 0.395, strength: max(0.05, 0.5 - ankle.y))
    }

    private mutating func recoveryHelper(_ t: Float, _ left: V3, _ right: V3) {
        let shift = phase(t, 1.94, 2.54)
        let clearArm = phase(t, 0.13, 0.43) - phase(t, 0.57, 0.87)
        let reachOver = phase(t, 0.9, 1.055) - phase(t, 1.33, 1.57)
        let drawKnee = phase(t, 1.76, 2) - phase(t, 2.17, 2.48)
        let toKnee = phase(t, 1.42, 1.56) - phase(t, 1.64, 1.86)
        let lean = 1.465 - 0.23 * clearArm - 0.31 * reachOver + 0.06 * toKnee - 0.25 * drawKnee
        let frame = simd_quatf(angle: lean, axis: longitudinal)
        let retreat = 0.082 + 0.113 * shift
        let height = sqrt(0.57 * 0.57 - 0.081 * 0.081 - retreat * retreat)
        let pelvis = V3(-0.246, 0.126 + height, -0.9 - retreat)
        recoveryTorso(pelvis, frame, .blue)
        let center = pelvis + frame.act([0, 0.634, 0.01])
        // As the upper shoulder rises, the helper draws the head back without moving either grip.
        let neck = simd_quatf(angle: lean - 0.94 * phase(t, 2, 2.49), axis: longitudinal)
        let head = center + neck.act([0, 0.276, 0.057])
        let gaze = simd_quatf(angle: -0.44 + 0.79 * phase(t, 1.42, 1.78) - 0.87 * shift, axis: verticalAxis)
        rod(center, head, radius: 0.083, .skin)
        face(at: head, look: gaze * simd_quatf(angle: lean - 0.24, axis: longitudinal), tiedHair: true)
        for sign: Float in [-1, 1] {
            let shoulder = center + longitudinal * (AdultFigure.shoulder * sign)
            let wrist = sign < 0 ? left : right
            let pole = sign < 0 ? V3(0.78, -0.14, -1) : V3(0.36, 0.6, -0.625)
            recoveryArm(shoulder, wrist, pole: pole, .blue)
            let hip = pelvis + longitudinal * (0.146 * sign)
            let knee = V3(hip.x + 0.081 * sign, 0.126, -0.9)
            let ankle = knee + V3(0, 0, -0.553)
            recoveryLeg(hip, knee, ankle)
            let foot = ankle + V3(0, 0.025, -0.104)
            turned(foot, [0.202, 0.352, 0.198], .shoe, .fabric, rotation: simd_quatf(angle: .pi / 2, axis: longitudinal))
            contact([knee.x, 0, knee.z], width: 0.42, depth: 0.45, strength: 0.56)
            contact([foot.x, 0, foot.z], width: 0.41, depth: 0.722)
        }
    }
}
#endif
