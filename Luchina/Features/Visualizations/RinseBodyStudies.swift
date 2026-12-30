import Foundation
import simd

private let vertical = V3(0, 1, 0)
private let horizontal = V3(1, 0, 0)
private let near = V3(0, 0, 1)

extension SceneDrawing {
    mutating func eyewearAside(_ t: Float) {
        rinseBasin(width: 1.243, depth: 0.804)
        let tray = V3(-0.408, 0.129, -0.038)
        box(tray, [0.376, 0.047, 0.526], .slate, radius: 0.022)
        for side: Float in [-1, 1] {
            let lens = tray + V3(side * 0.081, 0.047, -0.06)
            cylinder(lens, radius: 0.071, height: 0.021, .brass)
            cylinder(lens + vertical * 0.004, radius: 0.062, height: 0.019, .sky)
            let hinge = lens + horizontal * (side * 0.068)
            rod(hinge, hinge + [0, 0.024, -0.161], radius: 0.009, .brass)
            let well = tray + V3(side * 0.061, 0.033, 0.139)
            cylinder(well, radius: 0.056, height: 0.021, .silver)
            ball(well + [0, 0.009, 0], [0.075, 0.027, 0.075], .water)
        }
        rod(tray + [-0.023, 0.048, -0.061], tray + [0.023, 0.048, -0.061], radius: 0.009, .brass)
        let center = V3(0.167, 0.286, -0.011)
        let rub = sin(5 * .pi * t) * 0.052
        let angle = 1.18 * sin(5.1 * t)
        let normal = V3(cos(angle), sin(angle), 0)
        let axis = -near
        for side: Float in [-1, 1] {
            let wrist = center + normal * (side * 0.037) + near * (0.129 + side * rub)
            let elbow = wrist + simd_normalize(V3(side * 0.4, 0.315, 1)) * 0.37
            limb(elbow, wrist, width: 0.118, overlap: 0.026, profile: .forearm, tint: .skin)
            rod(elbow, elbow + simd_normalize(wrist - elbow) * 0.089, radius: 0.077, .teal)
            fingers(wrist: wrist, forward: axis, palm: -normal * side, side: side, flex: 0.04)
        }
        for j in 0 ... 8 {
            let a = Float(j) * 2.4
            let offset = V3(0.072 * cos(a), 0.051 + 0.027 * sin(a), 0.009 * Float(j) + rub)
            ball(center + offset, V3(repeating: 0.033 + 0.009 * cos(a)), .porcelain)
        }
        let nozzle = center + [0, 0.238, 0]
        rinseTap(at: nozzle, from: [0.169, 0.084, -0.34])
        stream(from: nozzle, to: center + vertical * 0.054, radius: 0.021, time: t)
        stream(from: center - vertical * 0.048, to: [0.158, 0.072, 0.021], radius: 0.012, time: t)
    }

    mutating func coolPatch(_ t: Float) {
        forearmRinse(t, slideCuff: false)
    }

    mutating func looseCuff(_ t: Float) {
        forearmRinse(t, slideCuff: true)
    }

    mutating func dressedHand(_ t: Float) {
        box([0, 0.034, 0], [1.159, 0.068, 0.638], .slate, radius: 0.031)
        contact([0, 0, 0], width: 1.259, depth: 0.764)
        let elbow = V3(-0.266, 0.182, 0)
        let angle = 0.854 * phase(t, 0.694, 0.989)
        let axis = V3(cos(angle), sin(angle), 0)
        let normal = V3(-axis.y, axis.x, 0)
        let wrist = elbow + axis * 0.37
        let palm = wrist + axis * 0.061
        box(elbow - vertical * 0.095, [0.284, 0.038, 0.372], .fabric, radius: 0.018)
        contact([elbow.x, 0.106, 0], width: 0.237, depth: 0.242)
        ball(elbow, V3(repeating: 0.152), .skin)
        limb(elbow, wrist, width: 0.145, overlap: 0.041, profile: .forearm, tint: .skin)
        rod(elbow + [-0.127, 0.177, 0], elbow + [-0.031, 0.042, 0], radius: 0.092, .teal)
        fingers(wrist: wrist, forward: axis, palm: -normal, side: 1, flex: 0.055)
        rod([0.105, 0.182, -0.195], [0.329, 0.182, -0.195], radius: 0.009, .amber)
        // The towel moves normal to the palm. Its path does not follow the later lift.
        let remove = phase(t, 0.207, 0.414)
        let height = 0.239 + 0.147 * (1 - phase(t, 0, 0.184)) + 0.209 * remove
        let towel = V3(0.165, height, 0.267 * phase(t, 0.339, 0.523))
        box(towel, [0.186, 0.046, 0.197], .sky, radius: 0.021)
        for i: Float in [-1, 1] {
            box(towel + [i * 0.061, 0.023, 0], [0.017, 0.005, 0.184], .blue, radius: 0.002)
        }
        let away = 1 - phase(t, 0.46, 0.657)
        let dressing = palm + normal * 0.044 + V3(0, 0.18, -0.219) * away
        let frame = simd_quatf(angle: angle, axis: near)
        box(dressing, [0.13, 0.026, 0.149], .porcelain, radius: 0.012, rotation: frame)
        for sign: Float in [-1, 1] {
            box(dressing + axis * (sign * 0.036), [0.031, 0.036, 0.15], .fabric, radius: 0.008, rotation: frame)
        }
    }

    mutating func eyeFlow(_ t: Float) {
        eyeRinse(t, mode: .guide)
    }

    mutating func openEye(_ t: Float) {
        eyeRinse(t, mode: .lids)
    }

    mutating func dustRinse(_ t: Float) {
        eyeRinse(t, mode: .dust)
    }
}

private enum EyeExample { case guide, lids, dust }

private extension SceneDrawing {
    mutating func rinseBasin(width: Float, depth: Float) {
        let x = width / 2, z = depth / 2
        box([0, 0.034, 0], [width, 0.068, depth], .porcelain, radius: 0.032)
        box([0, 0.065, 0], [width - 0.083, 0.013, depth - 0.083], .sky, radius: 0.006)
        contact([0, 0, 0], width: width + 0.16, depth: depth + 0.162)
        for side: Float in [-1, 1] {
            box([side * (x - 0.025), 0.071, 0], [0.05, 0.07, depth], .porcelain, radius: 0.022)
            box([0, 0.071, side * (z - 0.025)], [width, 0.07, 0.05], .porcelain, radius: 0.022)
        }
        cylinder([0.022, 0.071, 0], radius: 0.047, height: 0.006, .aluminum)
        cylinder([0.022, 0.075, 0], radius: 0.031, height: 0.005, .slate)
    }

    mutating func rinseTap(at nozzle: V3, from base: V3) {
        let bend = V3(base.x, nozzle.y + 0.048, base.z)
        rod(base, bend, radius: 0.028, .aluminum)
        rod(bend, nozzle + vertical * 0.048, radius: 0.027, .aluminum)
        rod(nozzle, nozzle + vertical * 0.056, radius: 0.026, .graphite)
        ball(bend, V3(repeating: 0.056), .aluminum)
        ball(nozzle + vertical * 0.048, V3(repeating: 0.054), .aluminum)
        cylinder(base, radius: 0.053, height: 0.035, .aluminum)
    }

    mutating func stream(from a: V3, to b: V3, radius: Float, time: Float) {
        rod(a, b, radius: radius, .water)
        let frame = simd_quatf(from: vertical, to: simd_normalize(b - a))
        for j in 0 ..< 5 {
            let u = (2.72 * time + Float(j) / 5).truncatingRemainder(dividingBy: 1)
            let p = a + (b - a) * u
            ball(p, V3(2.38, 3.83, 2.38) * radius, .sky, rotation: frame)
        }
    }

    mutating func forearmRinse(_ t: Float, slideCuff: Bool) {
        rinseBasin(width: 0.955, depth: 0.618)
        let elbow = V3(-0.236, 0.218, 0)
        let wrist = elbow + horizontal * 0.37
        let target = elbow + [0.209, 0.063, 0]
        box([-0.339, 0.112, 0], [0.28, 0.06, 0.374], .slate, radius: 0.025)
        contact([elbow.x, 0.142, 0], width: 0.162, depth: 0.231)
        ball(elbow, V3(repeating: 0.152), .skin)
        limb(elbow, wrist, width: 0.145, overlap: 0.041, profile: .forearm, tint: .skin)
        // During cooling, the wrist turns the mark under the tap without lifting the elbow.
        // In the cuff study the arm is already in position.
        let turn: Float = slideCuff ? 0 : 0.612 * (1 - phase(t, 0, 0.49))
        let rotation = simd_quatf(angle: turn, axis: horizontal)
        fingers(wrist: wrist, forward: horizontal, palm: rotation.act(-vertical), side: 1, flex: 0.071)
        let axis = target - vertical * 0.063
        let surface = axis + rotation.act([0, 0.063, 0])
        let mark = rotation * simd_quatf(angle: 0.15, axis: near)
        ball(surface, [0.096, 0.019, 0.081], .amber, rotation: mark)
        let pull: Float = slideCuff ? phase(t, 0.171, 0.791) : 1
        let edge = elbow + horizontal * (0.122 - 0.136 * pull)
        rod(elbow - horizontal * 0.156, edge, radius: 0.092, .teal)
        rod(edge, edge + horizontal * 0.026, radius: 0.094, .fabric)
        if slideCuff {
            box(target + [-0.03, 0.004, 0.023], [0.031, 0.013, 0.036], .graphite, radius: 0.005)
            for i in 1 ... 3 {
                let start = edge - horizontal * (Float(i) * (0.055 - pull * 0.022))
                rod(start, start + horizontal * 0.013, radius: 0.097, .teal)
            }
        }
        let tap = target + [0, 0.242, -0.016]
        rinseTap(at: tap, from: [0, 0.101, -0.272])
        let top = surface + rotation.act([0, 0.008, 0])
        stream(from: tap, to: top, radius: 0.016, time: t)
        for side: Float in [-1, 1] {
            let edge = axis + rotation.act([0.004, 0.006, side * 0.073])
            let curve = axis + rotation.act([0, 0.058, side * 0.045])
            rod(top, curve, radius: 0.009, .water)
            rod(curve, edge, radius: 0.009, .water)
            stream(from: edge, to: edge + [0.02, 0.076 - edge.y, side * 0.028], radius: 0.008, time: t)
        }
    }

    mutating func eyeRinse(_ t: Float, mode: EyeExample) {
        // A cropped view shows the eye, the support of the neck and the runoff separately.
        let head = V3(-0.026, 0.336, -0.048)
        let pose = simd_quatf(angle: -0.417, axis: near) * simd_quatf(angle: 0.173, axis: horizontal)
        func p(_ x: Float, _ y: Float, _ z: Float) -> V3 { head + pose.act([x, y, z]) }
        let eye = p(0.055, 0.008, 0.173)
        let collar = p(0, -0.23, -0.06)
        box([0, 0.033, 0.035], [0.734, 0.066, 0.531], .slate, radius: 0.031)
        contact([0, 0, 0.035], width: 0.824, depth: 0.664)
        box([0.132, 0.071, 0.191], [0.426, 0.027, 0.193], .sky, radius: 0.013)
        turned(collar, [0.303, 0.141, 0.214], .jacket, .teal, rotation: pose)
        rod(collar, head, radius: 0.079, .skin)
        face(at: head, look: pose, tiedHair: false)
        ball(p(0.055, 0.008, 0.161), [0.051, 0.033, 0.017], .porcelain, rotation: pose)
        ball(p(0.055, 0.008, 0.17), [0.024, 0.028, 0.008], .ink, rotation: pose)
        let spread: Float = mode == .lids ? 0.006 * (1 - phase(t, 0, 0.29)) : 0
        for side: Float in [-1, 1] {
            let y = 0.008 + (0.018 - spread) * side
            ball(p(0.055, y, 0.162), [0.051, 0.008, 0.013], .clay, rotation: pose)
        }
        let nozzle = eye + [-0.021, 0.171, 0.096]
        rinseTap(at: nozzle, from: [-0.263, 0.078, 0.232])
        stream(from: nozzle, to: eye, radius: 0.007, time: t)
        let edge = p(0.099, -0.034, 0.159)
        stream(from: eye, to: edge, radius: 0.005, time: t)
        stream(from: edge, to: [edge.x + 0.041, 0.085, edge.z + 0.056], radius: 0.006, time: t)
        switch mode {
        case .guide:
            group(visible: t >= 0.31) { draw in
                let tile = V3(0.243, 0.32 + 0.094 * phase(t, 0.31, 0.75), -0.031)
                draw.box(tile, [0.149, 0.181, 0.025], .porcelain, radius: 0.012)
                draw.ball(tile + [0, 0.027, 0.016], [0.105, 0.056, 0.012], .blue)
                draw.ball(tile + [0, 0.027, 0.022], [0.035, 0.035, 0.009], .porcelain)
                for y: Float in [-0.027, -0.052] {
                    draw.box(tile + [0, y, 0.014], [0.087, 0.007, 0.007], .slate, radius: 0.003)
                }
            }
        case .lids, .dust:
            // Two pads touch the lid margins. Neither tip traverses the eye.
            let hand = p(0.264, 0.014, 0.162)
            ball(hand, [0.141, 0.126, 0.081], .skin, rotation: pose)
            for sign: Float in [-1, 1] {
                let base = p(0.216, 0.01 + sign * 0.032, 0.162)
                let middle = p(0.134, 0.007 + sign * 0.052, 0.199)
                let end = p(0.064, 0.008 + sign * (0.026 - spread), 0.174)
                limb(base, middle, width: 0.039, overlap: 0.026, profile: .knuckle, tint: .skin)
                limb(middle, end, width: 0.033, overlap: 0.023, profile: .knuckle, tint: .skin)
                ball(end, [0.025, 0.025, 0.025], .skin)
            }
            for j in 0 ... 2 {
                let start = hand + pose.act([0.005, 0.018 * Float(j), -0.025])
                let tip = p(0.168, 0.01 + Float(j) * 0.021, 0.125)
                limb(start, tip, width: 0.027, overlap: 0.018, profile: .knuckle, tint: .skin)
            }
            if mode == .dust {
                // The water carries the specks away. No finger moves them.
                for j in 0 ... 3 {
                    let away = phase(t, 0.12 + 0.13 * Float(j), 0.42 + 0.13 * Float(j))
                    let start = p(0.047 + 0.006 * Float(j), 0.014 - 0.005 * Float(j), 0.177)
                    group(visible: away < 1) { draw in
                        draw.ball(start + (edge - start) * away, V3(repeating: 0.006), .leather)
                    }
                }
            }
        }
    }
}
