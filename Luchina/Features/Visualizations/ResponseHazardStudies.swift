#if DEBUG
import simd

extension SceneDrawing {
    /// The attachment sits at the origin. The wide abdomen extends away from the two jaws.
    mutating func tickLift(_ t: Float) {
        let closed = phase(t, 0.06, 0.33)
        let lift = 0.623 * phase(t, 0.38, 0.94)
        let p = V3(0, 0.292 + lift, 0)
        box([0, 0.098, 0], [1.92, 0.196, 1.45], .clay, radius: 0.065)
        box([0, 0.244, 0], [1.92, 0.096, 1.45], .skin, radius: 0.041)
        contact([0, 0, 0], width: 2.09, depth: 1.59)
        contact([0, 0.292, -0.197], width: 0.63 + lift, depth: 0.884 + lift, strength: 0.46 - lift * 0.6)
        for (i, root) in [V3(-0.64, 0.292, 0.27), V3(0.57, 0.292, 0.35), V3(-0.46, 0.292, -0.52),
                          V3(0.73, 0.292, -0.33), V3(-0.31, 0.292, 0.51)].enumerated() {
            let bend = root + V3(-0.043, i.isMultiple(of: 2) ? 0.126 : 0.08, -0.02)
            rod(root, bend, radius: 0.009, .leather)
            rod(bend, bend + [-0.08, 0.085, -0.035], radius: 0.006, .leather)
        }

        let tilt = simd_quatf(angle: 0.44, axis: [1, 0, 0])
        ball(p + [0, 0.258, -0.302], [0.376, 0.27, 0.519], .leather, rotation: tilt)
        ball(p + [0, 0.227, -0.121], [0.276, 0.156, 0.264], .ink, rotation: tilt)
        ball(p + [0, 0.11, -0.041], [0.157, 0.127, 0.164], .graphite, rotation: tilt)
        cylinder(p + [0, 0.037, 0], radius: 0.043, height: 0.109, .leather)
        for side: Float in [-1, 1] {
            for i in 0 ..< 4 {
                let u = Float(i)
                let root = p + V3(side * 0.093, 0.152 + u * 0.024, -0.102 - u * 0.063)
                let joint = root + V3(side * (0.12 + 0.012 * u), 0.031, 0.056 - u * 0.053)
                let foot = p + V3(side * (0.309 + 0.022 * u), 0.015 + lift * 0.051, 0.081 - u * 0.189)
                rod(root, joint, radius: 0.019, .ink)
                ball(joint, V3(repeating: 0.041), .ink)
                rod(joint, foot, radius: 0.014, .leather)
                rod(foot, foot + [side * 0.035, -0.006, -0.026], radius: 0.009, .ink)
            }

            // The shanks approach from the front. The narrow tips meet below the shield.
            let gap = 0.122 * (1 - closed)
            let tip = p + V3(side * (0.055 + gap), 0.036, 0)
            let bend = p + V3(side * (0.174 + gap), 0.387, 0.258)
            let top = p + V3(side * 0.012, 1.035, 0.581)
            box(tip, [0.024, 0.046, 0.064], .aluminum, radius: 0.006)
            rod(tip + [0, 0, 0.018], bend, radius: 0.021, .silver)
            let axis = simd_normalize(top - bend)
            let frame = simd_quatf(from: [0, 1, 0], to: axis)
            box((top + bend) / 2, [0.037, simd_length(top - bend), 0.103], .aluminum,
                radius: 0.012, rotation: frame)
            for i in 0 ..< 5 {
                let grip = bend + axis * (0.118 + Float(i) * 0.045)
                box(grip, [0.046, 0.015, 0.107], .slate, radius: 0.005, rotation: frame)
            }
        }
    }

    /// The moving lines mark sight lines only. No possessions change position.
    mutating func roomSurvey(_ t: Float) {
        box([0, 0.047, 0], [2.692, 0.094, 1.447], .sand, radius: 0.038)
        contact([0, 0, 0], width: 2.88, depth: 1.66)
        box([0, 0.916, -0.695], [2.692, 1.732, 0.056], .silver, radius: 0.024)
        box([-0.487, 0.53, 0.067], [1.592, 0.091, 0.965], .wood, radius: 0.024)
        box([-0.487, 0.669, 0.067], [1.535, 0.187, 0.94], .porcelain, radius: 0.072)
        box([-1.223, 0.619, 0.067], [0.085, 0.721, 0.965], .wood, radius: 0.032)
        box([-0.975, 0.818, 0.067], [0.365, 0.153, 0.732], .sand, radius: 0.074)
        box([-0.134, 0.759, 0.067], [0.827, 0.115, 0.989], .teal, radius: 0.052)
        box([-0.134, 0.643, 0.54], [0.827, 0.293, 0.073], .teal, radius: 0.035)
        for x: Float in [-1.192, 0.218] {
            for z: Float in [-0.329, 0.462] {
                box([x, 0.29, z], [0.095, 0.392, 0.095], .wood, radius: 0.018)
                contact([x, 0.094, z], width: 0.22, depth: 0.19)
            }
        }
        for x: Float in [0.46, 1.237] {
            box([x, 0.891, -0.21], [0.069, 1.594, 0.779], .wood, radius: 0.017)
        }
        for y: Float in [0.131, 1.239, 1.65] {
            box([0.85, y, -0.21], [0.777, 0.074, 0.779], .wood, radius: 0.014)
        }
        for i in 0 ..< 3 {
            box([0.747, 1.329 + 0.102 * Float(i), -0.137], [0.412, 0.102, 0.462],
                i == 1 ? .blue : .fabric, radius: 0.048)
        }
        box([1.02, 0.305, -0.246], [0.323, 0.274, 0.371], .sage, radius: 0.029)
        box([1.02, 0.433, -0.246], [0.344, 0.063, 0.394], .teal, radius: 0.015)

        let bed = -1.111 + phase(t, 0.05, 0.46) * 1.247
        let shelf = 0.526 + phase(t, 0.53, 0.95) * 0.638
        for (x, floor, height, z) in [(bed, Float(0.116), Float(0.46), Float(0.52)),
                                     (shelf, 0.192, 1.167, 0.175)] {
            let end = V3(x, floor, z)
            rod(end, [x, height, z], radius: 0.015, .amber)
            rod(end, [x, floor, z - (x < 0.4 ? 0.885 : 0.714)], radius: 0.012, .gold)
            ball(end, V3(repeating: 0.057), .gold)
        }
    }

    /// An inside view of a practice setup. The keeper, hinges and supplies are fixed.
    mutating func insideLatch(_ t: Float) {
        box([0, 0.045, 0], [2.58, 0.09, 1.541], .sand, radius: 0.034)
        contact([0, 0, 0], width: 2.8, depth: 1.8)
        box([0.653, 1.035, -0.601], [1.265, 1.89, 0.086], .silver, radius: 0.025)
        for x: Float in [-1.171, 0.035] {
            box([x, 1.034, -0.571], [0.133, 1.888, 0.135], .slate, radius: 0.019)
        }
        box([-0.568, 1.926, -0.571], [1.275, 0.104, 0.135], .slate, radius: 0.018)
        let hinge = V3(-1.101, 0.09, -0.513)
        let turn = simd_quatf(angle: -0.889 * (1 - phase(t, 0.05, 0.55)), axis: [0, 1, 0])
        func local(_ p: V3) -> V3 { hinge + turn.act(p) }
        box(local([0.53, 0.889, -0.043]), [1.06, 1.762, 0.086], .wood, radius: 0.022, rotation: turn)
        for y: Float in [0.318, 1.445] {
            cylinder(hinge + [0, y, 0], radius: 0.034, height: 0.194, .brass)
            box(local([0.523, y, 0.006]), [0.828, 0.469, 0.023], .sand, radius: 0.011, rotation: turn)
        }
        box(local([0.924, 0.818, 0.027]), [0.093, 0.155, 0.059], .graphite, radius: 0.018, rotation: turn)
        rod(local([0.925, 0.818, 0.068]), local([0.766, 0.818, 0.068]), radius: 0.029, .brass)
        let slide = phase(t, 0.629, 0.921) * 0.206
        let axis = simd_quatf(angle: -.pi / 2, axis: [0, 0, 1])
        for x: Float in [0.714, 0.955] {
            box(local([x, 1.073, 0.048]), [0.081, 0.145, 0.119], .slate, radius: 0.022, rotation: turn)
        }
        box([0.038, 1.163, -0.469], [0.111, 0.148, 0.131], .graphite, radius: 0.021)
        cylinder(local([0.792 + slide, 1.073, 0.061]), radius: 0.036, height: 0.48, .gold, rotation: turn * axis)
        ball(local([0.583 + slide, 1.073, 0.124]), [0.085, 0.091, 0.112], .amber, rotation: turn)

        box([0.691, 0.613, -0.105], [1.056, 0.093, 0.761], .wood, radius: 0.027)
        for x: Float in [0.22, 1.161] {
            box([x, 0.328, -0.106], [0.08, 0.476, 0.695], .wood, radius: 0.018)
        }
        box([0.513, 0.853, -0.291], [0.538, 0.385, 0.261], .teal, radius: 0.06)
        box([0.513, 1.063, -0.291], [0.215, 0.067, 0.093], .graphite, radius: 0.023)
        for size: V3 in [[0.187, 0.056, 0.021], [0.056, 0.187, 0.021]] {
            box([0.513, 0.853, -0.157], size, .porcelain, radius: 0.009)
        }
        cylinder([1, 0.883, -0.267], radius: 0.126, height: 0.446, .water)
        cylinder([1, 1.144, -0.267], radius: 0.069, height: 0.077, .blue)
        box([0.459, 0.686, 0.091], [0.398, 0.052, 0.218], .ink, radius: 0.024)
        box([0.459, 0.713, 0.091], [0.339, 0.012, 0.18], .sky, radius: 0.006)
        box([0.459, 0.722, 0.091], [0.164, 0.012, 0.071], .teal, radius: 0.005)
        cylinder([0.932, 0.737, 0.092], radius: 0.069, height: 0.392, .slate, rotation: axis)
        cylinder([0.752, 0.74, 0.092], radius: 0.081, height: 0.112, .brass, rotation: axis)
    }
}
#endif
