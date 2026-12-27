#if DEBUG
import Foundation
import simd

private extension SceneProfile {
    static let signalPipe = SceneProfile([
        [0, 0.97], [0.012, 1], [0.988, 1], [1, 0.97],
        [1, 0.79], [0.98, 0.76], [0.02, 0.76], [0, 0.79],
    ], hollow: true)
    static let signalRing = SceneProfile([
        [0, 0.89], [0.19, 0.99], [0.74, 1], [1, 0.89], [1, 0.81], [0, 0.81],
    ], hollow: true)
    static let foodTin = SceneProfile([
        [0, 0.94], [0.03, 1], [0.064, 1], [0.09, 0.94], [0.9, 0.94],
        [0.936, 1], [0.981, 1], [1, 0.94],
    ])
}

extension SceneDrawing {
    /// The index pad meets the cap before it moves. The speaker gives no simulated reply.
    mutating func alarmPress(_ t: Float) {
        let advance = phase(t, 0.03, 0.35)
        let press = phase(t, 0.35, 0.48) - phase(t, 0.57, 0.68)
        let retract = phase(t, 0.68, 0.89)
        let rim = V3(-0.804, 0.864, 0)
        let alongX = simd_quatf(angle: -.pi / 2, axis: [0, 0, 1])
        contact([-0.994, 0, 0], width: 0.75, depth: 2.12)
        box([-1.016, 1.024, 0], [0.226, 2.048, 1.426], .ink, radius: 0.105)
        box([-0.919, 1.024, 0], [0.109, 1.966, 1.351], .aluminum, radius: 0.051)
        for y: Float in [0.175, 1.873] {
            for z: Float in [-0.538, 0.538] {
                cylinder([-0.86, y, z], radius: 0.048, height: 0.017, .slate, rotation: alongX)
                box([-0.85, y, z], [0.006, 0.014, 0.067], .rubber, radius: 0.002)
            }
        }
        // Fixed speaker grille and an unlit waiting indicator below the alarm.
        box([-0.854, 1.613, 0], [0.038, 0.382, 0.972], .graphite, radius: 0.018)
        for i in -2 ... 2 {
            box([-0.834, 1.613 + Float(i) * 0.064, 0], [0.009, 0.029, 0.809],
                .rubber, radius: 0.004)
        }
        box([-0.853, 0.261, 0], [0.037, 0.179, 0.553], .ink, radius: 0.018)
        for i in -1 ... 1 {
            cylinder([-0.828, 0.261, Float(i) * 0.149], radius: 0.035, height: 0.018, .slate, rotation: alongX)
        }
        cylinder(rim - [0.026, 0, 0], radius: 0.449, height: 0.112, .graphite, rotation: alongX)
        cylinder(rim + [0.026, 0, 0], radius: 0.408, height: 0.064, .silver, rotation: alongX)
        cylinder(rim + [0.048, 0, 0], radius: 0.351, height: 0.036, .rubber, rotation: alongX)
        let cap = rim + V3(0.107 - press * 0.092, 0, 0)
        cylinder(cap, radius: 0.312, height: 0.17, .amber, rotation: alongX)
        let face = cap + [0.085, 0, 0]
        // A raised bell on the moving cap.
        ball(face + [0, 0.05, 0], [0.018, 0.218, 0.237], .ink)
        box(face + [0, -0.024, 0], [0.017, 0.134, 0.232], .ink, radius: 0.008)
        box(face + [0, -0.1, 0], [0.018, 0.041, 0.321], .ink, radius: 0.008)
        ball(face + [0, -0.139, 0], [0.018, 0.075, 0.089], .ink)
        let gap = 0.624 * (1 - advance) + 0.464 * retract
        let pad = face + V3(0.009 + 0.06 + gap, 0.05 - gap * 0.17, 0)
        studyHand(at: pad, pointing: true, angle: 0)
    }

    /// The proximal knuckle of the middle finger touches the top of the tube.
    mutating func pipeTap(_ t: Float) {
        let axis = simd_quatf(angle: -.pi / 2, axis: [0, 0, 1])
        let center = V3(0, 0.565, 0)
        contact([0, 0, 0], width: 3.6, depth: 1.63)
        box([0, 0.064, 0], [3.104, 0.128, 1.061], .slate, radius: 0.059)
        turned(center, [0.614, 3.268, 0.614], .signalPipe, .aluminum, rotation: axis)
        for side: Float in [-1, 1] {
            let x = side * 1.205
            box([x, 0.175, 0], [0.332, 0.094, 0.923], .graphite, radius: 0.042)
            turned(center + [x, 0, 0], [0.732, 0.194, 0.732], .signalRing, .fabric, rotation: axis)
            for z: Float in [-0.372, 0.372] {
                cylinder([x, 0.241, z], radius: 0.056, height: 0.04, .brass)
                box([x, 0.263, z], [0.013, 0.009, 0.077], .ink, radius: 0.004)
            }
        }
        let lifted = 1 - phase(t, 0.09, 0.44) + 0.81 * phase(t, 0.51, 0.83)
        let knuckle = center + V3(0.205 * lifted, 0.307 + 0.069 + 0.485 * lifted, 0)
        studyHand(at: knuckle, pointing: false, angle: .pi / 2 - 0.365 - 0.32 * lifted)
        // These bands trace the signal along the stationary pipe. They measure no distance or speed.
        let wave = phase(t, 0.56, 0.97)
        group(visible: wave > 0) { drawing in
            for side: Float in [-1, 1] {
                let offset = V3(side * (0.035 + 1.001 * wave), 0, 0)
                drawing.turned(center + offset, [0.668, 0.064, 0.668], .signalRing, .amber, rotation: axis)
            }
        }
    }

    /// The axle stays on the opener. The knob turns on the end of the crank.
    mutating func canOpener(_ t: Float) {
        contact([0, 0, 0.305], width: 3.9, depth: 3.14)
        box([0, 0.074, 0.305], [3.145, 0.148, 2.572], .wood, radius: 0.063)
        box([0, 0.272, -0.921], [3.133, 0.395, 0.102], .leather, radius: 0.046)
        for z: Float in [-0.446, 0.298] {
            let base = V3(-1.106, 0.148, z)
            contact(base, width: 0.967, depth: 0.951)
            turned(base + [0, 0.406, 0], [0.679, 0.812, 0.679], .foodTin, .aluminum)
            cylinder(base + [0, 0.413, 0], radius: 0.322, height: 0.524, z < 0 ? .teal : .fabric)
            cylinder(base + [0, 0.815, 0], radius: 0.271, height: 0.012, .slate)
            cylinder(base + [0, 0.823, 0], radius: 0.252, height: 0.012, .silver)
            cylinder(base + [0, 0.831, 0], radius: 0.199, height: 0.01, .aluminum)
        }
        let stow = phase(t, 0.78, 1)
        let tray = V3(0.317, 0.192, 1.036 - 1.227 * stow)
        contact([tray.x, 0.148, tray.z], width: 2.56, depth: 1.387)
        box(tray, [1.994, 0.088, 0.978], .slate, radius: 0.043)
        for side: Float in [-1, 1] {
            box(tray + [0, 0.075, 0.453 * side], [1.991, 0.098, 0.072], .fabric, radius: 0.035)
            box(tray + [side * 0.961, 0.075, 0], [0.072, 0.098, 0.909], .fabric, radius: 0.035)
        }
        let hub = tray + [-0.538, 0.12, 0]
        for sign: Float in [-1, 1] {
            let neck = hub + [0.415, 0, sign * 0.106]
            rod(hub, neck, radius: 0.066, .aluminum)
            rod(neck, hub + [1.272, 0, sign * 0.106], radius: 0.053, .silver)
            box(hub + [0.889, 0, sign * 0.106], [0.978, 0.152, 0.183], .rubber, radius: 0.073)
            box(hub + [1.211, 0.073, sign * 0.106], [0.193, 0.024, 0.093], .teal, radius: 0.011)
        }
        cylinder(hub, radius: 0.227, height: 0.143, .aluminum)
        cylinder(hub + [-0.189, 0.041, 0.05], radius: 0.135, height: 0.089, .slate)
        cylinder(hub + [-0.189, 0.089, 0.05], radius: 0.049, height: 0.02, .brass)
        cylinder(hub + [0, 0.101, 0], radius: 0.124, height: 0.112, .graphite)
        let angle = 2 * Float.pi * phase(t, 0.15, 0.65)
        let arm = simd_quatf(angle: angle, axis: [0, 1, 0])
        let pin = hub + [0, 0.181, 0]
        let end = pin + arm.act([0, 0, 0.276])
        rod(pin, end, radius: 0.049, .brass)
        cylinder(pin, radius: 0.071, height: 0.117, .silver)
        box(pin + [0, 0.058, 0], [0.089, 0.012, 0.015], .graphite, radius: 0.005, rotation: arm)
        rod(end, end + [0, 0.149, 0], radius: 0.031, .slate)
        let knob = end + [0, 0.209, 0]
        cylinder(knob, radius: 0.05, height: 0.16, .amber)
        let free = 1 - phase(t, 0, 0.15) + phase(t, 0.65, 0.78)
        // Keep the released hand outside the moving tray.
        let grip = knob + V3(0.186 * free, 0.27 * free, 0.085 * free + 1.227 * stow)
        pinch(at: grip, yaw: -0.36, opening: free)
    }

    /// A transparent panel keeps both items visible below the sliding closure.
    mutating func sealPouch(_ t: Float) {
        contact([0, 0, 0], width: 2.97, depth: 1.09)
        box([0, 0.605, -0.177], [2.234, 1.108, 0.055], .teal, radius: 0.027)
        box([0, 0.605, 0.177], [2.17, 1.108, 0.026], .glass, radius: 0.012)
        box([0, 0.058, 0], [2.234, 0.116, 0.414], .fabric, radius: 0.048)
        for sign: Float in [-1, 1] {
            box([sign * 1.07, 0.632, 0], [0.098, 1.236, 0.415], .fabric, radius: 0.044)
            box([sign * 1.07, 0.639, 0.208], [0.027, 1.083, 0.009], .teal, radius: 0.004)
        }
        let paper = V3(-0.204, 1.777 - 1.185 * phase(t, 0.01, 0.3), -0.08)
        box(paper, [1.39, 0.937, 0.032], .silver, radius: 0.014)
        box(paper + [-0.048, -0.033, 0.041], [1.373, 0.881, 0.035], .porcelain, radius: 0.017)
        box(paper + [-0.421, 0.104, 0.065], [0.387, 0.361, 0.017], .sky, radius: 0.008)
        ball(paper + [-0.421, 0.154, 0.08], [0.143, 0.153, 0.021], .fabric)
        ball(paper + [-0.421, -0.003, 0.08], [0.254, 0.125, 0.021], .fabric)
        for i in 0 ..< 4 {
            let width: Float = i == 3 ? 0.357 : 0.605
            box(paper + [width / 2 - 0.086, 0.238 - Float(i) * 0.093, 0.07],
                [width, 0.038, 0.015], .slate, radius: 0.007)
        }
        let notes = V3(0.488, 1.653 - 1.305 * phase(t, 0.295, 0.56), 0.076)
        box(notes, [0.821, 0.415, 0.028], .sage, radius: 0.013)
        box(notes + [0.028, -0.032, 0.032], [0.837, 0.399, 0.025], .teal, radius: 0.012)
        box(notes + [0.028, -0.032, 0.048], [0.744, 0.31, 0.015], .sage, radius: 0.007)
        let front = simd_quatf(angle: .pi / 2, axis: [1, 0, 0])
        for x: Float in [-0.267, 0, 0.267] {
            let radius: Float = x == 0 ? 0.126 : 0.054
            cylinder(notes + [0.028 + x, -0.032, 0.061], radius: radius, height: 0.01, .bone, rotation: front)
        }
        let slide = phase(t, 0.67, 0.95)
        let slider = V3(2 * slide - 1, 1.255, 0)
        // Each pair of lips meets as the slider passes. The open gap admits both stacks.
        for i in 0 ..< 20 {
            let x = (Float(i) - 9.5) * 0.1
            let closed = phase(slider.x, x - 0.107, x + 0.055)
            for sign: Float in [-1, 1] {
                let edge = V3(x, 1.212, sign * (0.171 - 0.145 * closed))
                let seam = V3(x, 1.142, sign * 0.177)
                let tilt = simd_quatf(from: [0, 1, 0], to: simd_normalize(edge - seam))
                box((seam + edge) / 2, [0.1, simd_distance(seam, edge), 0.026],
                    .teal, radius: 0.005, rotation: tilt)
                box(edge, [0.103, 0.094, 0.049], .teal, radius: 0.023)
                box(edge + [0, 0.045, 0], [0.066, 0.02, 0.045], .silver, radius: 0.009)
            }
        }
        box(slider, [0.166, 0.113, 0.274], .graphite, radius: 0.049)
        let stud = slider + [0, 0.187, 0]
        cylinder(stud, radius: 0.05, height: 0.273, .amber)
        let free = 1 - phase(t, 0.549, 0.67) + phase(t, 0.95, 1)
        pinch(at: stud + V3(0.089, 0.22, 0.461) * free, yaw: -1.09, opening: free)
    }
}

// The origin of the hand is the middle of the row of knuckles. Its back faces
// local +Y. The index is on the +Z side, next to the thumb.
private extension SceneDrawing {
    mutating func studyHand(at target: V3, pointing: Bool, angle: Float) {
        let frame = simd_quatf(angle: angle, axis: [0, 0, 1])
        let anchor = pointing ? V3(-0.588, 0, 0.189) : V3(-0.282 * cos(0.365), -0.282 * sin(0.365), 0.064)
        let origin = target - frame.act(anchor)
        func point(_ offset: V3) -> V3 { origin + frame.act(offset) }
        handBase(at: origin, frame: frame)
        for (i, z) in [Float(0.189), 0.064, -0.064, -0.179].enumerated() {
            let reach = pointing && i == 0
            let joint = V3(i == 3 ? 0.047 : 0, 0, z)
            let lengths: [V3] = [[0.271, 0.181, 0.136], [0.282, 0.201, 0.14],
                                  [0.263, 0.189, 0.129], [0.219, 0.147, 0.103]]
            let flex: V3 = reach ? .zero : pointing ? [0.68, 1.97, 3.16] : [0.365, 1.99, 3.26]
            let width: Float = [0.132, 0.144, 0.131, 0.111][i]
            var base = joint
            for j in 0 ..< 3 {
                let axis = V3(-cos(flex[j]), -sin(flex[j]), 0)
                let next = base + axis * lengths[i][j]
                let dorsal = V3(-sin(flex[j]), cos(flex[j]), 0)
                handLink(point(base), point(next), width: width - 0.006 * Float(j),
                         nail: j == 2 ? frame.act(dorsal) : nil)
                base = next
            }
        }
        // The thumb folds across the curved fingers and stays clear of the pipe.
        let thenar = point([0.299, -0.037, 0.193])
        ball(thenar, [0.361, 0.216, 0.219], .skin, rotation: frame)
        let root = point([0.213, -0.085, 0.235])
        let joint = point([0.07, -0.214, 0.244])
        let tip = point([-0.067, -0.266, pointing ? 0.179 : 0.134])
        handLink(root, joint, width: 0.155)
        handLink(joint, tip, width: 0.141, nail: frame.act([0, -0.61, 0.79]))
    }

    /// The thumb and index rotate about separate roots. At closure the pads
    /// lie on opposite tangents of the same upright pin in both mechanisms.
    mutating func pinch(at center: V3, yaw: Float, opening: Float) {
        let frame = simd_quatf(angle: yaw, axis: [0, 1, 0])
        func point(_ local: V3) -> V3 { center + frame.act(local) }
        let base = V3(0.457, 0.195, -0.3)
        handBase(at: point(base), frame: frame)
        let index = base + [0, 0, 0.189]
        let spread = simd_quatf(angle: -0.225 * opening, axis: [0, 1, 0])
        func finger(_ local: V3) -> V3 { point(index + spread.act(local - index)) }
        let first = finger([0.224, 0.193, -0.122])
        let second = finger([0.084, 0.112, -0.12])
        let pad = finger([0, 0, -0.108])
        handLink(point(index), first, width: 0.133)
        handLink(first, second, width: 0.125)
        handLink(second, pad, width: 0.116, nail: frame.act([-0.45, 0.37, -0.81]))

        let thumb = V3(0.696, 0.12, -0.074)
        let turn = simd_quatf(angle: 0.198 * opening, axis: [0, 1, 0])
        func opposed(_ local: V3) -> V3 { point(thumb + turn.act(local - thumb)) }
        let root = opposed([0.365, 0.089, 0.128])
        let joint = opposed([0.163, 0.063, 0.146])
        let tip = opposed([0, 0, 0.117])
        ball(point(thumb), [0.394, 0.228, 0.239], .skin, rotation: frame)
        handLink(point(thumb), root, width: 0.188)
        handLink(root, joint, width: 0.157)
        handLink(joint, tip, width: 0.134, nail: frame.act([-0.13, 0.39, 0.91]))
        for (i, z) in [Float(0.064), -0.064, -0.179].enumerated() {
            let scale: Float = [1, 0.913, 0.782][i]
            let knuckle = base + V3(i == 2 ? 0.035 : 0, 0, z)
            let a = knuckle + V3(-0.25, -0.062, 0) * scale
            let b = a + V3(-0.062, -0.165, 0) * scale
            let c = b + V3(0.109, -0.072, 0) * scale
            handLink(point(knuckle), point(a), width: 0.138 * scale)
            handLink(point(a), point(b), width: 0.13 * scale)
            handLink(point(b), point(c), width: 0.12 * scale, nail: frame.act([-0.54, -0.84, 0]))
        }
    }

    mutating func handBase(at base: V3, frame: simd_quatf) {
        func point(_ offset: V3) -> V3 { base + frame.act(offset) }
        let forward = frame * simd_quatf(angle: .pi / 2, axis: [0, 0, 1])
        let flat = forward * simd_quatf(angle: .pi / 2, axis: [0, 1, 0])
        turned(point([0.26, 0, 0]), [0.536, 0.68, 0.24], .palm, .skin, rotation: flat)
        ball(point([0.524, 0, 0]), [0.327, 0.212, 0.337], .skin, rotation: frame)
        turned(point([0.799, 0, 0]), [0.407, 0.423, 0.36], .sleeve, .blue, rotation: flat)
        turned(point([0.623, 0, 0]), [0.397, 0.103, 0.306], .knuckle, .fabric, rotation: flat)
        turned(point([0.676, 0, 0]), [0.391, 0.038, 0.303], .knuckle, .sky, rotation: flat)
    }

    mutating func handLink(_ a: V3, _ b: V3, width: Float, nail: V3? = nil) {
        limb(a, b, width: width, overlap: width * 0.44, profile: .knuckle, tint: .skin)
        ball(a, V3(repeating: width), .skin)
        guard let nail else { return }
        ball(b, V3(repeating: width), .skin)
        let axis = simd_normalize(b - a)
        let across = simd_normalize(simd_cross(axis, nail))
        let normal = simd_cross(across, axis)
        let pose = simd_quatf(simd_float3x3(columns: (across, axis, normal)))
        ball(b - axis * (width * 0.186) + normal * (width * 0.448),
             [width * 0.589, width * 0.782, width * 0.137], .nail, rotation: pose)
    }
}
#endif
