#if DEBUG
import Foundation
import simd

private let higher = V3(0, 1, 0)
private let towardsCamera = V3(0, 0, 1)

extension SceneDrawing {
    mutating func rinseAndCall(_ t: Float, alternate: Bool) {
        // The stream and bottle are independent of the helper's arm. The phone never connects.
        box([0, 0.54, 0.32], [3.045, 0.178, 1.527], .wood, radius: 0.058)
        contact([0, 0.448, 0.32], width: 3.35, depth: 1.74)
        let hip = V3(-0.622, 0.753, -0.329)
        let tilt = simd_quatf(angle: 0.806, axis: [1, 0, 0])
        let faceRotation = simd_quatf(angle: -0.5, axis: [0, 0, 1]) * simd_quatf(angle: 1.19, axis: [1, 0, 0])
        let head = hip + tilt.act([0, 0.958, 0])
        let eye = head + faceRotation.act([0.055, 0.008, 0.166])
        recoveryTorso(hip, tilt, .teal)
        rod(hip + tilt.act([0, 0.698, 0]), head, radius: 0.087, .skin)
        face(at: head, look: faceRotation, tiedHair: false)
        let basin = V3(-0.622, 0.695, 0.477)
        box(basin, [1.246, 0.112, 0.97], .porcelain, radius: 0.055)
        box(basin + [0, 0.058, 0], [1.025, 0.017, 0.764], .sky, radius: 0.008)
        for side: Float in [-1, 1] {
            let wrist = basin + [side * 0.568, 0.09, -0.198]
            let shoulder = hip + tilt.act([side * 0.298, 0.632, 0])
            let elbow = recoveryElbow(shoulder, wrist, [side, -0.38, -1])
            recoveryArmLinks(shoulder, elbow, wrist, .teal)
            fingers(wrist: wrist, forward: towardsCamera, palm: -higher, side: side, flex: 0.01)
        }
        let spout = eye + [0.314, 0.102, 0.165]
        let foot = V3(-0.063, 0.745, 0.81)
        rod(foot, foot + higher * (spout.y - foot.y), radius: 0.041, .aluminum)
        rod(foot + higher * (spout.y - foot.y), spout, radius: 0.041, .aluminum)
        ball(spout, V3(repeating: 0.081), .graphite)
        rod(spout, eye, radius: 0.019, .water)
        let runoff = eye + [0.079, 0.765 - eye.y, 0.145]
        rod(eye, runoff, radius: 0.011, .water)
        for i in 0 ... 5 {
            let u = (t * 3.5 + Float(i) / 6).truncatingRemainder(dividingBy: 1)
            ball(eye + (runoff - eye) * u, [0.035, 0.067, 0.035], .sky)
        }
        let bottle = V3(0.236, 0.843, 0.636)
        cylinder(bottle, radius: 0.102, height: 0.428, .sand)
        cylinder(bottle, radius: 0.104, height: 0.166, .amber)
        cylinder(bottle + [0, 0.238, 0], radius: 0.069, height: 0.059, .graphite)
        group(visible: !alternate) { draw in draw.phoneHelper(t) }
        group(visible: alternate) { draw in
            let turn = simd_quatf(angle: -.pi / 2, axis: [1, 0, 0])
            draw.reviewPhone([0.704, 0.648, 0.69], turn)
            for i in 0 ... 3 {
                draw.ball([0.71, 0.68, 0.6 + Float(i) * 0.058], [0.039, 0.016, 0.039], .ink)
            }
        }
    }

    mutating func handSupervision(_ t: Float) {
        // Shoulder and hand dimensions are local to the child. No adult model is scaled.
        let child = V3(-0.478, 0.842, 0)
        let slide = sin(t * 5 * .pi) * 0.038
        let center = child + V3(0.049 * sin(t * .pi), 0.126, 0.435)
        let helper = Mannequin.seated(0.731, -0.91, 0.144 + 0.168 * phase(t, 0.15, 0.81), 0.48)
        observerFloor(3.28, 1.879)
        let axis = simd_normalize(center - helper.headCenter)
        let yaw = atan2(axis.x, axis.z)
        let pitch = -asin(axis.y)
        let watching = Mannequin.seated(0.731, -0.91, 0.144 + 0.168 * phase(t, 0.15, 0.81), pitch)
        observerBody(watching, turn: yaw - watching.yaw)
        restingHands(watching)
        let seat = child - higher * 0.176
        box(seat - towardsCamera * 0.042, [0.713, 0.084, 0.59], .wood, radius: 0.031)
        box([seat.x, 0.421, -0.088], [0.586, 0.427, 0.447], .slate, radius: 0.055)
        box([seat.x, 0.17, 0.145], [0.745, 0.16, 0.725], .slate, radius: 0.054)
        let hand = simd_quatf(angle: 1.35, axis: [1, 0, 0])
        // Match the two ellipsoids along the common normal as one hand slides over the other.
        let offset = 0.026 * sqrt(1 - (slide / 0.064) * (slide / 0.064))
        let frame = simd_quatf(angle: 0.09, axis: [1, 0, 0])
        let head = child + frame.act([0, 0.757, 0])
        let neck = child + frame.act([0, 0.504, 0])
        rod(neck, head, radius: 0.071, .skin)
        schoolFace(at: head, rotation: simd_quatf(angle: 0.58, axis: [1, 0, 0]))
        turned(child + [0, 0.254, 0.018], [0.438, 0.582, 0.301], .jacket, .teal, rotation: frame)
        ball(child, [0.396, 0.268, 0.298], .fabric)
        for side: Float in [-1, 1] {
            let joint = child + [side * 0.104, 0, 0]
            let knee = joint + [side * 0.022, 0, 0.357]
            let ankle = knee - higher * 0.477
            limb(joint, knee, width: 0.204, overlap: 0.113, profile: .trousers, tint: .fabric)
            limb(knee, ankle, width: 0.144, overlap: 0.062, profile: .shin, tint: .slate)
            ball(knee, V3(repeating: 0.171), .fabric)
            ball(ankle + [0, -0.036, 0.035], [0.154, 0.158, 0.227], .porcelain)
            let palm = center + hand.act([side * offset, side * slide, 0])
            let wrist = palm - hand.act([0, 0.055, 0])
            let shoulder = child + [side * 0.217, 0.478, 0.048]
            let pole = V3(side, -1, -0.29)
            let delta = wrist - shoulder
            let ray = simd_normalize(delta)
            let outward = simd_normalize(pole - ray * simd_dot(pole, ray))
            let elbow = shoulder + delta * 0.5 + outward * sqrt(max(0, 0.344 * 0.344 - simd_length_squared(delta) / 4))
            ball(shoulder, V3(repeating: 0.156), .teal)
            limb(shoulder, elbow, width: 0.145, overlap: 0.092, profile: .sleeve, tint: .teal)
            ball(elbow, V3(repeating: 0.116), .skin)
            limb(elbow, wrist, width: 0.105, overlap: 0.047, profile: .forearm, tint: .skin)
            ball(palm, [0.052, 0.128, 0.098], .skin, rotation: hand)
            for digit: Float in [-1.5, -0.5, 0.5, 1.5] {
                let joint = palm + hand.act([0, 0.033, 0.021 * digit])
                limb(joint, joint + hand.act([0, 0.081 - 0.009 * abs(digit), 0]), width: 0.022,
                     overlap: 0.014, profile: .knuckle, tint: .skin)
            }
            ball(palm + hand.act([side * 0.031, 0.016, 0.043]), [0.034, 0.06, 0.035], .skin, rotation: hand)
        }
        let tray = V3(-1.077, 0.935, 0.056)
        cylinder(tray, radius: 0.148, height: 0.046, .wood)
        cylinder(tray - higher * 0.434, radius: 0.063, height: 0.845, .slate)
        cylinder(tray + higher * 0.164, radius: 0.081, height: 0.284, .water)
        cylinder(tray + higher * 0.347, radius: 0.043, height: 0.082, .porcelain)
        box(tray + [0.041, 0.398, 0], [0.144, 0.035, 0.05], .porcelain, radius: 0.013)
    }
}

private extension SceneDrawing {
    mutating func phoneHelper(_ t: Float) {
        let rise = phase(t, 0.04, 0.79)
        let helper = Mannequin.seated(0.949, -0.46, 0.118, 0.42 * (1 - rise))
        observerBody(helper, turn: -0.28 * rise, seated: false)
        restingHand(helper, side: 1)
        let tilt = simd_quatf(angle: 0.36 + 0.471 * rise, axis: higher)
            * simd_quatf(angle: -0.8 * rise, axis: towardsCamera)
            * simd_quatf(angle: 1.15 * (1 - rise), axis: [1, 0, 0])
        let ear = helper.headCenter + simd_quatf(angle: -0.74, axis: higher).act([-0.19, -0.075, 0.041])
        let origin = helper.hip + helper.forward * 0.496 + higher * 0.37 - helper.right * 0.15
        let arc = (towardsCamera * 0.12 - helper.right * 0.28) * sin(.pi * rise)
        let phone = origin + (ear - origin) * rise + arc
        let grip = tilt.act(higher)
        let wrist = phone - grip * 0.106 - tilt.act([0, 0, 0.051])
        reachedHand(helper, -1, wrist, grip, tilt.act(towardsCamera), flex: 0.12,
                    elbowPole: -helper.right * 0.7 + helper.forward * 0.55 - higher)
        reviewPhone(phone, tilt)
    }

    mutating func reviewPhone(_ center: V3, _ frame: simd_quatf) {
        box(center, [0.153, 0.279, 0.035], .graphite, radius: 0.017, rotation: frame)
        box(center + frame.act([0, 0, 0.018]), [0.132, 0.244, 0.009], .sky, radius: 0.004, rotation: frame)
    }
}
#endif
