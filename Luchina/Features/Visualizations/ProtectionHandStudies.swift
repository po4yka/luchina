#if DEBUG
import Foundation
import simd

private let upright = V3(0, 1, 0)
private let lateral = V3(1, 0, 0)
private let toward = V3(0, 0, 1)
private let neutral = simd_quatf(real: 1, imag: .zero)

extension SceneDrawing {
    /// School-age child only. The model starts after a breath with no visible rise.
    /// The only reachable object projects outside the lip. There is no inward sweep.
    mutating func visibleAtLip(_ t: Float, alternate: Bool) {
        let approach = phase(t, 0.02, 0.18)
        let close = phase(t, 0.19, 0.29)
        let out = phase(t, 0.31, 0.56)
        let adjust = phase(t, 0.75, 0.98)
        let pose = ChildPose(tilt: 0.063 + 0.205 * adjust)
        childOnSupport(pose, full: false)
        let lip = pose.head([0, -0.094, 0.159])
        let object = lip + V3(-0.088 * out, 0.024 + 0.316 * out, 0.128 * out)
        group(visible: !alternate && t < 0.58) { d in
            d.ball(lip, [0.05, 0.009, 0.082], .leather)
            d.ball(object, [0.045, 0.055, 0.041], .amber)
            let p = object + upright * (0.177 * (1 - approach))
            d.workingHand(at: p, .pinch(gap: 0.041, open: 1 - close),
                          rotation: simd_quatf(angle: 1.36, axis: toward), scale: 0.287)
        }
        let support = phase(t, alternate ? 0.12 : 0.59, 0.74)
        group(visible: alternate || t >= 0.58) { d in
            d.chinSupport(pose, gap: 1 - support)
            let forehead = pose.head([0, 0.061, 0.165 + 0.148 * (1 - support)])
            d.workingHand(at: forehead, .palm(curl: 0.06, spread: 0.15),
                          rotation: pose.rotation * simd_quatf(angle: -.pi / 2, axis: lateral),
                          side: -1, scale: 0.239)
        }
    }

    /// The hand has an open posture even at its nearest point. The object is stationary.
    mutating func protectEye(_ t: Float) {
        let come = phase(t, 0, 0.27)
        let withdraw = phase(t, 0.31, 0.95)
        let head = V3(-0.196, 0.309, 0)
        let eye = head + V3(0.055, 0.008, 0.158)
        let end = eye + V3(0.041, 0.018, 0.125)
        face(at: head, look: neutral, tiedHair: false)
        rod(head - upright * 0.253, head, radius: 0.079, .skin)
        box([head.x, 0.037, 0], [0.448, 0.074, 0.273], .teal, radius: 0.035)
        contact([head.x, 0, 0], width: 0.53, depth: 0.32)
        rod(eye, end, radius: 0.009, .brass)
        ball(end, [0.022, 0.023, 0.022], .amber)
        let frame = simd_quatf(angle: -1.06, axis: toward) * simd_quatf(angle: -1.11, axis: upright)
        let center = end + V3(0.234 - 0.047 * come + 0.148 * withdraw,
                              -0.103 - 0.098 * withdraw, 0.432 - 0.109 * come + 0.081 * withdraw)
        workingHand(at: center, .palm(curl: 0.065 + 0.06 * withdraw, spread: 0.23 + 0.6 * withdraw),
                    rotation: frame, scale: 0.254)
        let phone = V3(0.172, 0.356, -0.103)
        box(phone, [0.151, 0.274, 0.032], .ink, radius: 0.015)
        box(phone + toward * 0.017, [0.133, 0.247, 0.012], .sky, radius: 0.006)
        let icon = phone + [0, -0.056, 0.031]
        let a = icon + [-0.023, 0.031, 0]
        let b = icon + [0.029, -0.025, 0]
        rod(a, icon - lateral * 0.015, radius: 0.009, .ink)
        rod(icon - lateral * 0.015, b, radius: 0.009, .ink)
        for p in [a, b] { ball(p, [0.029, 0.028, 0.014], .ink) }
        let mark = phone + [0, 0.05, 0.03]
        box(mark, [0.08, 0.023, 0.009], .porcelain)
        box(mark, [0.023, 0.08, 0.009], .porcelain)
    }

    /// Two separate close views. The warm indoor setting is a precondition.
    mutating func freeFinger(_ t: Float, alternate: Bool) {
        let reach = phase(t, 0, 0.18)
        let pinch = phase(t, 0.18, 0.31)
        let slide = phase(t, 0.32, 0.85)
        let clear = phase(t, 0.86, 1)
        let origin = V3(0.345, 0.183, 0)
        let hand = WorkingHand(.palm(curl: 0, spread: 0.95))
        box([0.29, 0.057, 0], [1.327, 0.114, 1.161], .slate, radius: 0.052)
        box([0.56, 0.1485, 0], [0.772, 0.069, 1.138], .fabric, radius: 0.012)
        contact([0.29, 0, 0], width: 1.47, depth: 1.24)
        contact(origin, width: 1.06, depth: 0.58)
        workingHand(at: origin, .palm(curl: 0, spread: 0.95))
        let base = origin + hand.joints[0][0]
        let axis = simd_normalize(hand.joints[0][3] - hand.joints[0][0])
        let radial = simd_normalize(simd_cross(axis, toward))
        let across = simd_cross(radial, axis)
        let ring = base + axis * (0.17 + 0.54 * slide) + upright * (0.142 * clear)
        group(visible: !alternate) { d in
            var last = ring + radial * 0.084
            for j in 1 ... 32 {
                let a = Float(j) * .pi / 16
                let p = ring + (radial * cos(a) + across * sin(a)) * 0.084
                d.rod(last, p, radius: 0.014, .brass)
                last = p
            }
            // The fingers close on opposite edges of the band, clear of the skin.
            let holder = ring + radial * (0.075 + 0.22 * (1 - reach))
            let turn = simd_quatf(simd_float3x3(columns: (radial, -across, axis)))
            d.workingHand(at: holder, .pinch(gap: 0.028, open: 1 - pinch),
                          rotation: turn, side: -1, scale: 0.75)
        }
        // The mitten follows the grip at the end. It does not pull the arm with it.
        let mitten = origin + V3(-0.248 - 1.277 * slide, 0.113 + 0.183 * clear, 0)
        group(visible: alternate) { d in
            let flat = simd_quatf(angle: .pi / 2, axis: toward) * simd_quatf(angle: .pi / 2, axis: upright)
            d.turned(mitten, [0.868, 1.289, 0.331], .palm, .teal, rotation: flat)
            d.ball(mitten + [0.143, -0.006, 0.388], [0.548, 0.269, 0.347], .teal, rotation: neutral)
            d.turned(mitten + [0.513, 0, 0], [0.704, 0.146, 0.325], .knuckle, .water, rotation: flat)
            let seam = mitten + [-0.598, 0.048, 0]
            d.box(seam, [0.152, 0.066, 0.128], .fabric, radius: 0.03)
            let angle = simd_quatf(angle: .pi, axis: upright) * simd_quatf(angle: 0.24, axis: toward)
            d.workingHand(at: seam - lateral * (0.056 + 0.23 * (1 - reach)),
                          .pinch(gap: 0.128, open: 1 - pinch), rotation: angle, scale: 0.74)
        }
    }

    /// The first hand always checks the water. Only the warm branch moves the second hand in.
    mutating func waterCheck(_ t: Float, alternate: Bool) {
        let dip = phase(t, 0.015, 0.26) - phase(t, 0.36, 0.56)
        let lower = alternate ? 0 : phase(t, 0.61, 0.94)
        let away = phase(t, 0.39, 0.67)
        box([0, 0.047, 0], [1.527, 0.094, 1.173], .teal, radius: 0.045)
        contact([0, 0, 0], width: 1.716, depth: 1.34)
        for side: Float in [-1, 1] {
            box([side * 0.745, 0.193, 0], [0.046, 0.327, 1.163], .teal, radius: 0.022)
            box([0, 0.193, side * 0.564], [1.488, 0.327, 0.049], side < 0 ? .teal : .glass, radius: 0.022)
        }
        box([0, 0.206, 0], [1.448, 0.227, 1.086], .water, radius: 0.024)
        // The first fingers enter through the surface. The sleeve stays above the rim.
        let check = V3(0.316 + 0.384 * away, 0.692 - 0.239 * dip + 0.116 * away, -0.166)
        let angle = simd_quatf(angle: 0.38 + 0.129 * dip, axis: toward)
        workingHand(at: check, .palm(curl: 0.053 * dip, spread: 0.38), rotation: angle, scale: 0.641)
        let other = V3(-0.466 + 0.266 * lower, 0.672 - 0.396 * lower, 0.207)
        let frame = simd_quatf(angle: .pi, axis: upright) * simd_quatf(angle: 0.234 - 0.119 * lower, axis: toward)
        workingHand(at: other, .palm(curl: 0.008, spread: 0.177), rotation: frame, side: -1, scale: 0.64)
        let cuff = other + frame.act([0.467, 0.079, 0])
        cylinder(cuff, radius: 0.135, height: 0.043, .amber,
                 rotation: frame * simd_quatf(angle: .pi / 2, axis: toward))
        let stem = V3(0, 0.42, -0.563)
        box(stem, [0.107, 0.442, 0.055], .porcelain, radius: 0.025)
        for i in 0 ... 4 {
            box(stem + [0.024, 0.072 * Float(i - 2), 0.031], [0.043, 0.01, 0.012], .slate)
        }
        let level = phase(t, 0.21, 0.37) * (alternate ? 0.296 : 0.172)
        rod(stem + [-0.023, -0.151, 0.034], stem + [-0.023, level - 0.149, 0.034], radius: 0.011, .clay)
        ball(stem + [-0.023, -0.148, 0.034], V3(repeating: 0.054), .clay)
    }
}
#endif
