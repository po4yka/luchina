#if DEBUG
import Foundation
import simd

// Schematic school-age model. Child coordinates are left, towards the crown, anterior.
// The head length, head width and shoulder span follow the ratios in FC 4-740-14N,
// table B-1, age six. These proportions do not determine the child's weight.
struct ChildPose {
    let tilt: Float
    static let flat = simd_quatf(simd_float3x3(columns: (V3(0, 0, -1), V3(-1, 0, 0), V3(0, 1, 0))))
    static let support: Float = 0.075
    static let occiput: V3 = [0.303, 0.371, 0.301]
    static let hairCenter: V3 = [0, 0.038, -0.05]

    var rotation: simd_quatf {
        Self.flat * simd_quatf(angle: -tilt, axis: [1, 0, 0])
    }

    // Keep the rear of the skull on the support as the head moves.
    var center: V3 {
        let radii = Self.occiput / 2
        let normal = rotation.inverse.act([0, 1, 0])
        let radius = simd_length(normal * radii)
        let height = Self.support + radius - simd_dot(Self.hairCenter, normal)
        return [-0.98 - 0.117 * sin(tilt), height, 0]
    }

    func head(_ offset: V3) -> V3 {
        center + rotation.act(offset)
    }

    func body(_ offset: V3) -> V3 {
        V3(0, Self.support + 0.158, 0) + Self.flat.act(offset)
    }
}

private extension SceneProfile {
    static let schoolHead = SceneProfile([
        [0, 0.11], [0.042, 0.42], [0.104, 0.64], [0.22, 0.81], [0.34, 0.924],
        [0.49, 0.989], [0.61, 1], [0.71, 0.966], [0.82, 0.85], [0.93, 0.56], [1, 0.124],
    ])
    static let schoolChest = SceneProfile([
        [0, 0.735], [0.11, 0.827], [0.24, 0.833], [0.37, 0.89], [0.55, 0.973],
        [0.66, 1], [0.83, 1], [0.9, 0.947], [0.96, 0.687], [1, 0.381],
    ])
}

extension SceneDrawing {
    mutating func childBreathing(_ t: Float) {
        // Contrast the fixed rail with repeated short excursions. Playback is not a rate scale.
        let rise = 0.033 * (1 - cos(9 * .pi * t))
        let pose = ChildPose(tilt: 0)
        childOnSupport(pose, full: false, rise: rise)
        let mark = pose.body([-0.274, 0.526, 0.158])
        rod(mark - [0.107, 0, 0], mark + [0.107, 0, 0], radius: 0.006, .silver)
        let seam = pose.body([0, 0.53, 0.162 + rise])
        rod(seam - [0.081, 0, 0], seam + [0.081, 0, 0], radius: 0.009, .amber)
    }

    // The clear location is already selected. The voice cue comes from the helper's side.
    mutating func childResponse(_ t: Float) {
        let pose = ChildPose(tilt: 0)
        childOnSupport(pose, full: true)
        // Keep the voice cue in the first still position with Reduce Motion.
        let speech = 1 - phase(t, 0.29, 0.45)
        group(visible: speech > 0) { drawing in
            let p = V3(-1.052, 0.557 + speech * 0.059, -0.391)
            drawing.box(p, [0.364, 0.191, 0.078], .porcelain, radius: 0.039)
            drawing.box(p + [0.093, -0.08, 0], [0.08, 0.08, 0.061], .porcelain,
                        radius: 0.018, rotation: simd_quatf(angle: .pi / 4, axis: [0, 0, 1]))
            for i in -1 ... 1 {
                drawing.ball(p + [Float(i) * 0.09, 0, 0.04], V3(repeating: 0.042), .blue)
            }
        }
        let gap = 1 - phase(t, 0.21, 0.66)
        let hand = pose.body([0.262 + 0.187 * gap, 0.604 - 0.088 * gap, 0.116 + 0.247 * gap])
        let f = V3(-1, 0, 0)
        adultSleeve(wrist: hand, elbow: hand + [0.295, 0.204, -0.251])
        fingers(wrist: hand, forward: f, palm: [0, -1, 0], side: -1, flex: 0)
    }

    // Older child only. The two hands stay in the head frame once contact starts.
    mutating func childAirway(_ t: Float) {
        let close = phase(t, 0.055, 0.36)
        let pose = ChildPose(tilt: 0.312 * phase(t, 0.38, 0.88))
        childOnSupport(pose, full: false)
        let gap = 1 - close
        let forehead = pose.head([0.062, 0.061, 0.205 + 0.13 * gap])
        let frame = pose.rotation
        adultSleeve(wrist: forehead, elbow: forehead + frame.act([0.362, 0.133, 0.171]))
        fingers(wrist: forehead, forward: frame.act([-1, 0, 0]), palm: frame.act([0, 0, -1]),
                side: 1, flex: 0)
        chinSupport(pose, gap: gap)
    }

    // One-hand option. Stop at the heel contact. No force or rhythm is modelled.
    mutating func childPalm(_ t: Float) {
        let pose = ChildPose(tilt: 0)
        childOnSupport(pose, full: false, showLandmark: true)
        let approach = 1 - phase(t, 0.12, 0.797)
        let heel = pose.body([0.109 * approach, 0.444, 0.158 + 0.011 + 0.043 + 0.247 * approach])
        let wrist = heel + V3(0, 0.032, 0)
        adultSleeve(wrist: wrist, elbow: wrist + [0, 0.439, 0])
        ball(heel, [0.119, 0.086, 0.113], .skin)
        let angle = 0.32 + 0.18 * phase(t, 0, 0.51)
        let forward = V3(0, sin(angle), cos(angle))
        let palm = V3(0, -cos(angle), sin(angle))
        fingers(wrist: heel, forward: forward, palm: palm, side: 1, flex: 0)
    }

    // Adult-size pads on two views of one training shell in the lower-weight branch.
    // Markers float in front of the surface. They do not show an attachment procedure.
    mutating func childPads(_ t: Float) {
        for front in [true, false] {
            let root = V3(front ? -0.44 : 0.44, 0.139, 0)
            let frame = simd_quatf(angle: front ? 0 : .pi, axis: [0, 1, 0])
            func point(_ v: V3) -> V3 { root + frame.act(v) }
            contact([root.x, 0, 0], width: 0.885, depth: 0.644)
            cylinder([root.x, 0.037, 0], radius: 0.342, height: 0.074, .slate)
            cylinder([root.x, 0.083, 0], radius: 0.285, height: 0.027, .aluminum)
            cylinder([root.x, 0.117, 0], radius: 0.148, height: 0.084, .graphite)
            turned(point([0, 0.38, 0]), [0.47, 0.76, 0.316], .schoolChest, .sky, rotation: frame)
            cylinder(point([0, 0.792, 0]), radius: 0.081, height: 0.125, .sky)
            cylinder(point([0, 0.857, 0]), radius: 0.073, height: 0.008, .teal)
            for side: Float in [-1, 1] {
                let shoulder = point([0.254 * side, 0.639, 0])
                let arm = point([0.316 * side, 0.385, 0])
                ball(shoulder, [0.155, 0.159, 0.175], .sky)
                limb(shoulder, arm, width: 0.155, overlap: 0.083, profile: .sleeve, tint: .sky)
                if side > 0 {
                    let axis = simd_normalize(shoulder - arm)
                    rod(arm + axis * 0.004, arm + axis * 0.079, radius: 0.072, .blue)
                    rod(arm + axis * 0.015, arm + axis * 0.026, radius: 0.073, .bone)
                }
                let slope = frame * simd_quatf(angle: -0.46 * side, axis: [0, 1, 0])
                ball(point([0.137 * side, 0.565, -0.124]), [0.131, 0.2, 0.043], .bone, rotation: slope)
                rod(point([0.016 * side, 0.651, 0.153]), point([0.164 * side, 0.679, 0.103]),
                    radius: 0.013, .bone)
            }
            childSternum(at: root, frame: frame)
            let remaining = 1 - phase(t, 0.08, 0.865)
            let side: Float = front ? 1 : -1
            let local = V3(front ? 0.094 : 0, front ? 0.536 : 0.555, side * (0.193 + 0.218 * remaining))
            // Keep the front marker on the child's left even in a paused intermediate frame.
            // The rear marker follows the midline. Both start clear of the shoulders.
            let pad = point(local) + V3(0, 0.456 * (1 - phase(t, 0.04, 0.66)), 0)
            box(pad, [0.153, 0.191, 0.022], .amber, radius: 0.011)
            box(pad + [0, 0, 0.013], [0.133, 0.17, 0.012], .gold, radius: 0.006)
            box(pad + [0, 0.096, 0], [0.064, 0.035, 0.018], .graphite, radius: 0.008)
        }
    }
}

extension SceneDrawing {
    mutating func childOnSupport(_ pose: ChildPose, full: Bool, showLandmark: Bool = false, rise: Float = 0) {
        let x: Float = full ? 0 : -0.611
        let width: Float = full ? 2.58 : 1.345
        let top = ChildPose.support
        let frame = ChildPose.flat
        contact([x, 0, 0], width: width + 0.25, depth: 1.41)
        box([x, top / 2, 0], [width, top, 1.099], .slate, radius: 0.036)
        box([x, top - 0.014, 0], [width - 0.021, 0.028, 1.086], .silver, radius: 0.014)
        contact([x, top, 0], width: width * 0.993, depth: 0.806, strength: 0.58)
        contact([pose.center.x, top, 0], width: 0.481, depth: 0.444, strength: 0.54)
        turned(pose.body([0, 0.38, rise / 2]), [0.47, 0.76, 0.316 + rise], .schoolChest, .teal, rotation: frame)
        turned(pose.body([0, 0.047, 0]), [0.398, 0.081, 0.291], .knuckle, .fabric, rotation: frame)
        rod(pose.body([0, 0.687, 0]), pose.head([0, -0.112, -0.023]), radius: 0.074, .skin)
        turned(pose.body([0, 0.726, 0]), [0.229, 0.069, 0.237], .knuckle, .fabric, rotation: frame)
        if showLandmark {
            childSternum(at: pose.body([0, 0, 0]), frame: frame)
        }
        schoolFace(at: pose.center, rotation: pose.rotation, closedEyes: true)
        for side: Float in [-1, 1] {
            let shoulder = pose.body([side * 0.262, 0.653, 0])
            let elbow = pose.body([side * 0.329, 0.292, -0.073])
            ball(shoulder, V3(repeating: 0.164), .teal)
            limb(shoulder, elbow, width: 0.159, overlap: 0.077, profile: .sleeve, tint: .teal)
            let direction = simd_normalize(shoulder - elbow)
            rod(elbow + direction * 0.032, elbow + direction * 0.079, radius: 0.072, .fabric)
            ball(elbow, V3(repeating: 0.129), .skin)
            let wrist = pose.body([side * 0.363, -0.038, -0.109])
            limb(elbow, wrist, width: 0.123, overlap: 0.05, profile: .forearm, tint: .skin)
            if full {
                ball(wrist, V3(repeating: 0.082), .skin)
                ball(wrist + [0.044, -0.013, 0], [0.116, 0.064, 0.112], .skin)
                for lane: Float in [-1.5, -0.5, 0.5, 1.5] {
                    let p = wrist + [0.083, -0.025, lane * 0.023]
                    rod(p, p + [0.087 - 0.014 * abs(lane), -0.003, 0], radius: 0.012, .skin)
                }
                ball(wrist + [0.068, -0.011, side * 0.056], [0.074, 0.039, 0.035], .skin)
                childLeg(pose, side: side)
            } else {
                turned(wrist, [0.104, 0.045, 0.089], .knuckle, .fabric, rotation: frame)
            }
        }
    }

    private mutating func childLeg(_ pose: ChildPose, side: Float) {
        let frame = ChildPose.flat
        ball(pose.body([side * 0.076, -0.017, -0.017]), [0.251, 0.251, 0.281], .graphite)
        let hip = pose.body([side * 0.108, -0.049, -0.025])
        let knee = pose.body([side * 0.125, -0.545, -0.04])
        let ankle = pose.body([side * 0.153, -1.047, -0.084])
        limb(hip, knee, width: 0.208, overlap: 0.089, profile: .trousers, tint: .graphite)
        ball(knee, V3(repeating: 0.159), .slate)
        limb(knee, ankle, width: 0.166, overlap: 0.042, profile: .shin, tint: .slate)
        turned(ankle + [0.02, 0, 0], [0.155, 0.095, 0.151], .knuckle, .fabric, rotation: frame)
        let feet = simd_quatf(angle: side * -0.17, axis: [1, 0, 0])
        turned(ankle + [0.038, 0.058, 0], [0.143, 0.267, 0.139], .shoe, .blue, rotation: feet)
        turned(ankle + [0.09, 0.058, 0], [0.151, 0.267, 0.04], .outsole, .rubber, rotation: feet)
        contact([ankle.x, ChildPose.support, ankle.z], width: 0.264, depth: 0.197, strength: 0.45)
    }

    private mutating func childSternum(at root: V3, frame: simd_quatf) {
        let center = root + frame.act([0, 0.512, 0.158])
        box(center, [0.034, 0.28, 0.022], .bone, radius: 0.011, rotation: frame)
        box(center + frame.act([0, 0.109, 0]), [0.061, 0.062, 0.019], .bone, radius: 0.009, rotation: frame)
    }
}

extension SceneDrawing {
    mutating func schoolFace(
        at center: V3, rotation frame: simd_quatf, closedEyes: Bool = false, scale: Float = 1, recess: Float = 0
    ) {
        func point(_ offset: V3) -> V3 { center + frame.act(offset * scale) }
        func feature(_ p: V3, _ size: V3, _ tint: SceneTint,
                     rotation: simd_quatf = simd_quatf(real: 1, imag: .zero)) {
            ball(p, size * scale, tint, rotation: rotation)
        }
        turned(center, V3(0.29, 0.406, 0.342) * scale, .schoolHead, .skin, rotation: frame)
        feature(point(ChildPose.hairCenter), ChildPose.occiput, .leather, rotation: frame)
        feature(point([0, 0.142, 0.017]), [0.268, 0.142, 0.264], .leather, rotation: frame)
        feature(point([0, -0.142, 0.104]), [0.128, 0.11, 0.123], .skin, rotation: frame)
        for side: Float in [-1, 1] {
            feature(point([side * 0.139, -0.018, 0]), [0.042, 0.074, 0.048], .skin, rotation: frame)
            feature(point([side * 0.156, -0.019, 0.002]), [0.012, 0.045, 0.029], .clay, rotation: frame)
            feature(point([side * 0.123, 0.069, 0.018]), [0.052, 0.122, 0.116], .leather, rotation: frame)
            let brow = frame * simd_quatf(angle: -0.145 * side, axis: [0, 0, 1])
            feature(point([side * 0.054, 0.025, 0.158]), [0.049, 0.012, 0.014], .leather, rotation: brow)
            let eye = point([side * 0.054, -0.02 - 0.004 * recess, 0.156 - 0.008 * recess])
            if closedEyes {
                feature(eye, [0.045, 0.009, 0.012], .ink, rotation: frame)
            } else {
                feature(eye, [0.028, 0.032, 0.018], .ink, rotation: frame)
                feature(eye + frame.act(V3(-0.004, 0.006, 0.008) * scale), V3(repeating: 0.009), .porcelain)
            }
            feature(point([side * 0.066, -0.06, 0.13]), [0.081, 0.074, 0.051], .skin, rotation: frame)
        }
        feature(point([0, -0.043, 0.167]), [0.044, 0.054, 0.048], .skin, rotation: frame)
        feature(point([0, -0.094, 0.151]), [0.058, 0.01, 0.014], .clay, rotation: frame)
    }
}

private extension SceneDrawing {
    mutating func adultSleeve(wrist: V3, elbow: V3) {
        let along = simd_normalize(elbow - wrist)
        limb(elbow, wrist, width: 0.175, overlap: 0.056, profile: .forearm, tint: .skin)
        ball(wrist, V3(repeating: 0.087), .skin)
        limb(elbow + along * 0.073, elbow - along * 0.156, width: 0.206, overlap: 0.062,
             profile: .sleeve, tint: .blue)
        rod(elbow - along * 0.188, elbow - along * 0.151, radius: 0.089, .amber)
        rod(elbow - along * 0.2, elbow - along * 0.186, radius: 0.09, .fabric)
    }
}

extension SceneDrawing {
    mutating func chinSupport(_ pose: ChildPose, gap: Float) {
        // The pads meet the bony tip on either side of its midline, clear of the throat.
        let frame = pose.rotation
        let offset = V3(0.054 * gap, -0.064 * gap, 0.124 * gap)
        func point(_ v: V3) -> V3 { pose.head(v + offset) }
        let wrist = point([0.024, -0.396, 0.241])
        adultSleeve(wrist: wrist, elbow: wrist + frame.act([0.234, -0.268, 0.244]))
        let hand = frame * simd_quatf(angle: -0.415, axis: [1, 0, 0])
        turned(point([0.018, -0.34, 0.213]), [0.146, 0.141, 0.077], .palm, .skin, rotation: hand)
        for i in 0 ..< 4 {
            let x = Float(i) * 0.036 - 0.018
            let knuckle = point([x, -0.288, 0.189])
            let joint = point([x, -0.236, 0.164])
            let extended = i < 2
            let tip = point([x, extended ? -0.2118 : -0.274, extended ? 0.104 : 0.145])
            limb(knuckle, joint, width: 0.036, overlap: 0.026, profile: .knuckle, tint: .skin)
            limb(joint, tip, width: 0.034, overlap: 0.02, profile: .knuckle, tint: .skin)
            ball(tip, V3(repeating: 0.017 * 2), .skin)
        }
        let thumb = point([-0.031, -0.363, 0.217])
        let joint = point([-0.08, -0.302, 0.203])
        limb(thumb, joint, width: 0.053, overlap: 0.04, profile: .knuckle, tint: .skin)
        limb(joint, point([-0.085, -0.245, 0.227]), width: 0.044, overlap: 0.034, profile: .knuckle, tint: .skin)
    }
}
#endif
