#if DEBUG
import Foundation
import simd

private let aidUp = V3(0, 1, 0)
private let supine = simd_quatf(simd_float3x3(columns: (V3(0, 0, -1), V3(-1, 0, 0), aidUp)))

extension SceneDrawing {
    /// Safe setting only. A change of gaze precedes the question. The model gives no response.
    mutating func adultResponse(_ t: Float) {
        adultTrainer(drop: 0, landmarks: false)
        let turn = phase(t, 0, 0.34)
        let approach = phase(t, 0.32, 0.73)
        let lean = simd_quatf(angle: 0.16 + 0.48 * approach, axis: [1, 0, 0])
        let hip = V3(-0.22, 0.404, -0.97)
        let head = hip + lean.act([0, 0.926, 0])
        let yaw = 0.77 - 1.46 * turn + 0.26 * approach
        let look = simd_quatf(angle: yaw, axis: aidUp) * simd_quatf(angle: 0.07 + 0.98 * approach, axis: [1, 0, 0])
        kneelingTorso(hip, lean, look: look)
        for side: Float in [-1, 1] {
            let knee = V3(hip.x + side * 0.226, 0.139, -0.576)
            kneelingLeg(hip + [side * 0.143, 0, 0], knee, floor: 0)
            let shoulder = hip + lean.act([0.29 * side, 0.622, 0])
            let wrist = knee + V3(0.049 * side, 0.172, -0.139)
            let delta = wrist - shoulder
            let axis = simd_normalize(delta)
            let outside = V3(side, 0, -1)
            let bend = simd_normalize(outside - axis * simd_dot(outside, axis))
            let along = (0.415 * 0.415 - 0.37 * 0.37 + simd_length_squared(delta)) / (2 * simd_length(delta))
            let elbow = shoulder + axis * along + bend * sqrt(max(0, 0.415 * 0.415 - along * along))
            limb(shoulder, elbow, width: 0.2, overlap: 0.149, profile: .sleeve, tint: .blue)
            limb(elbow, wrist, width: 0.142, overlap: 0.063, profile: .forearm, tint: .skin)
            ball(shoulder, V3(repeating: 0.184), .blue)
            ball(elbow, V3(repeating: 0.147), .skin)
            fingers(wrist: wrist, forward: [0, -0.24254, 0.97014], palm: [0, -0.97014, -0.24254], side: side, flex: 0.17)
        }
        // A question from the helper. The static model does not signal a diagnosis.
        let speak = phase(t, 0.68, 0.91)
        group(visible: speak > 0) { d in
            let p = head + V3(-0.394, 0.043 + 0.06 * speak, 0.08)
            d.box(p, [0.3, 0.255, 0.068], .porcelain, radius: 0.033)
            d.rod(p + [0.088, -0.068, 0], p + [0.174, -0.126, 0], radius: 0.033, .porcelain)
            let points: [SIMD2<Float>] = [[-0.042, 0.038], [-0.027, 0.067], [0.008, 0.073],
                                          [0.04, 0.053], [0.036, 0.022], [0, -0.006], [0, -0.028]]
            for (a, b) in zip(points, points.dropFirst()) {
                d.rod(p + [a.x, a.y, 0.036], p + [b.x, b.y, 0.036], radius: 0.014, .ink)
            }
            d.ball(p + [0, -0.075, 0.036], V3(repeating: 0.032), .ink)
        }
    }

    mutating func adultHeel(_ t: Float) {
        let first = phase(t, 0, 0.43)
        let other = phase(t, 0.45, 0.77)
        // At the full height of the insert, a kneeling adult cannot hold the arms straight.
        let drop: Float = 0.069
        adultTrainer(drop: drop, landmarks: true, onePieceFace: true)
        box([-0.12, 0.036, -0.95], [0.82, 0.072, 0.84], .slate, radius: 0.035)
        contact([-0.12, 0, -0.95], width: 1.08, depth: 1.09)
        let hip = V3(-0.12, 0.776, -0.49)
        // The shoulders come over the chest together with the first hand. The side of the upper hand is higher.
        let lean = simd_quatf(angle: 0.41 + 0.22 * first, axis: [1, 0, 0]) * simd_quatf(angle: -0.14, axis: [0, 0, 1])
        let look = simd_quatf(angle: 0.94 + 0.26 * first, axis: [1, 0, 0])
        // The hands were drawn for a helper who faces -Z. This helper kneels on the far side, as in the first study.
        let turn = simd_quatf(angle: .pi, axis: aidUp)
        asHelper { helper in
            helper.rotated(turn) { hands in
                hands.heelPair(surface: 0.517 - drop, lowerGap: 0.19 * (1 - first), upperGap: 0.201 * (1 - other),
                               link: phase(t, 0.78, 0.99)) { side in
                    turn.act(hip + lean.act([-0.29 * side, 0.685, 0]))
                }
            }
            helper.kneelingTorso(hip, lean, look: look, stature: 1.07, onePieceFace: true)
            for side: Float in [-1, 1] {
                helper.kneelingLeg(hip + [side * 0.143, 0, 0], [hip.x + side * 0.2, 0.184, -0.55], floor: 0.072)
            }
        }
    }

    /// One isolated deflection of a training model. There is no rhythm or depth scale.
    mutating func adultRecoil(_ t: Float) {
        let load = phase(t, 0.14, 0.49) - phase(t, 0.53, 0.91)
        let drop = 0.069 * load
        adultTrainer(drop: drop, landmarks: true)
        // Begin with the hands linked, as at the end of the placement study. Do not lift them between poses.
        heelPair(surface: 0.517 - drop, lowerGap: 0, upperGap: 0, link: 1)
        // The two fixed rails allow a side comparison with the height at rest.
        for z: Float in [-0.407, 0.407] {
            rod([-0.172, 0.084, z], [-0.172, 0.517, z], radius: 0.009, .silver)
            rod([-0.172, 0.517, z], [0.125, 0.517, z], radius: 0.012, .gold)
            group(visible: t >= 0.14) { drawing in
                drawing.ball([-0.172, 0.517 - drop, z], V3(repeating: 0.045), .water)
            }
        }
    }
}

private extension SceneDrawing {
    /// `stature` changes the lengths along the back. The widths stay the same.
    mutating func kneelingTorso(_ hip: V3, _ lean: simd_quatf, look: simd_quatf, stature: Float = 1,
                                onePieceFace: Bool = false) {
        func point(_ y: Float) -> V3 { hip + lean.act([0, y * stature, 0]) }
        let chest = point(0.38), head = point(0.926)
        face(at: head, look: look, tiedHair: true, onePiece: onePieceFace)
        rod(chest, head, radius: 0.086, .skin)
        turned(chest, [0.628, 0.756 * stature, 0.403], .jacket, .blue, rotation: lean)
        turned(point(0.728), [0.284, 0.083, 0.259], .knuckle, .fabric, rotation: lean)
        ball(hip, [0.498, 0.28, 0.388], .graphite)
    }

    /// The shin and the shoe lie behind the knee on the floor.
    mutating func kneelingLeg(_ hip: V3, _ knee: V3, floor: Float) {
        let ankle = V3(knee.x, floor + 0.118, knee.z - 0.544)
        limb(hip, knee, width: 0.266, overlap: 0.152, profile: .trousers, tint: .graphite)
        limb(knee, ankle, width: 0.206, overlap: 0.14, profile: .shin, tint: .slate)
        ball(knee, [0.226, 0.225, 0.225], .graphite)
        ball(ankle - [0, 0.036, 0.093], [0.173, 0.157, 0.323], .fabric)
        contact([knee.x, floor, knee.z - 0.277], width: 0.41, depth: 1.14)
    }

    /// A torso trainer on a mat. The back, head and shoulder pivots stay on their supports.
    mutating func adultTrainer(drop: Float, landmarks: Bool, onePieceFace: Bool = false) {
        box([-0.152, 0.036, 0], [1.646, 0.072, 1.032], .slate, radius: 0.035)
        contact([-0.152, 0, 0], width: 1.96, depth: 1.41)
        contact([-0.042, 0.073, 0], width: 1.415, depth: 1.056)
        for side: Float in [-1, 1] {
            ball([-0.255, 0.217, 0.308 * side], [0.27, 0.257, 0.246], .fabric)
            cylinder([-0.255, 0.222, 0.416 * side], radius: 0.075, height: 0.015, .teal,
                     rotation: simd_quatf(angle: .pi / 2, axis: [1, 0, 0]))
        }
        let head: V3 = [-0.671, 0.277, 0]
        rod(head, [-0.29, 0.258, 0], radius: 0.104, .skin)
        face(at: head, look: supine, tiedHair: false, closedEyes: true, onePiece: onePieceFace)
        turned([0.05, 0.239, 0], [0.665, 0.993, 0.336], .jacket, .teal, rotation: supine)
        turned([0.49, 0.219, 0], [0.513, 0.096, 0.291], .knuckle, .ink, rotation: supine)
        // Flexible chest insert. Its lower edge stays seated in the shell.
        let top = 0.509 - drop
        ball([0, (top + 0.206) / 2, 0], [0.793, top - 0.206, 0.635], .sage)
        if landmarks {
            box([-0.074, top - 0.006, 0], [0.286, 0.019, 0.052], .bone, radius: 0.009)
            cylinder([0, top + 0.004, 0], radius: 0.083, height: 0.008, .amber)
            for side: Float in [-1, 1] {
                let joint = V3(-0.225, top - 0.035, 0.042 * side)
                rod(joint, [-0.27, top - 0.071, 0.151 * side], radius: 0.012, .bone)
                rod([-0.27, top - 0.071, 0.151 * side], [-0.249, top - 0.09, 0.208 * side], radius: 0.012, .bone)
            }
        }
    }

    /// Both palms point away from the helper. The upper fingers approach through the spaces
    /// between the lower fingers. Only the base of the lower palm rests on the insert.
    /// Without `shoulders`, the two arms hang above the hands.
    /// shortcut: those hands also keep the thumbs on the wrong side, until the recoil study gets a helper with a body.
    mutating func heelPair(surface: Float, lowerGap: Float, upperGap: Float, link: Float,
                           shoulders: ((Float) -> V3)? = nil) {
        for side: Float in [-1, 1] {
            let upper = side > 0
            let hasBody = shoulders != nil
            let base = V3(0.014 * side + (upper ? upperGap * 0.54 : 0),
                          surface + lowerGap + 0.039 + (upper ? 0.078 + upperGap : 0), 0)
            let wrist = base + V3(0.046 * side, 0.062, upper ? -0.018 : 0.035)
            let above = wrist + V3(0.088 * side, 0.374, 0)
            let shoulder = shoulders?(side) ?? above + V3(0.104 * side, 0.401, 0)
            let elbow = !hasBody ? above : recoveryElbow(shoulder, wrist, [side, 0, 0.6])
            limb(elbow, wrist, width: 0.145, overlap: 0.047, profile: .forearm, tint: .skin)
            limb(shoulder, elbow, width: 0.194, overlap: 0.129, profile: .sleeve, tint: .blue)
            ball(elbow, V3(repeating: 0.148), .skin)
            rod(elbow + aidUp * 0.044, elbow + aidUp * 0.075, radius: 0.081, .fabric)
            ball(wrist, [0.099, 0.128, 0.109], .skin)
            ball(base, [0.145, 0.078, 0.114], .skin)
            let tilt = simd_quatf(angle: -.pi / 2 + 0.227, axis: [1, 0, 0])
            turned(base + [0, 0.013, -0.055], [0.151, 0.151, 0.064], .palm, .skin, rotation: tilt)
            for index in 0 ..< 4 {
                // The index finger is next to the thumb on both hands.
                let length: Float = [0.116, 0.134, 0.126, 0.104][hasBody && !upper ? 3 - index : index]
                let x = (Float(index) - 1.5) * 0.038 - side * 0.0045
                var joint = base + V3(x, 0.026, -0.112)
                for part in 0 ..< 3 {
                    let angle: Float = upper ? -[0.34, 0.91, 1.54][part] * link : 0.21 + link * 0.148
                    let fraction: Float = [0.43, 0.33, 0.24][part]
                    let end = joint + V3(0, sin(angle), -cos(angle)) * (fraction * length)
                    limb(joint, end, width: 0.022, overlap: 0.016, profile: .knuckle, tint: .skin)
                    if part == 2 {
                        ball((joint + end) / 2 + [0, 0.009 * cos(angle), 0.009 * sin(angle)],
                             [0.015, 0.006, 0.02], .nail, rotation: simd_quatf(angle: angle, axis: [1, 0, 0]))
                    }
                    joint = end
                }
            }
            let inner = hasBody ? -side : side
            let thumb = base + V3(0.062 * inner, 0.013, -0.04)
            let bend = thumb + V3(0.035 * inner, 0.017, -0.058)
            limb(thumb, bend, width: 0.042, overlap: 0.027, profile: .knuckle, tint: .skin)
            limb(bend, bend + [0, 0.009, -0.048], width: 0.036, overlap: 0.024, profile: .knuckle, tint: .skin)
        }
    }
}
#endif
