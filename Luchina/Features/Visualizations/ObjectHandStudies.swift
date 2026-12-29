#if DEBUG
import Foundation
import simd

private let objectUp = V3(0, 1, 0)
private let objectFront = V3(0, 0, 1)
private let objectRight = V3(1, 0, 0)

private func objectSpin(_ radians: Float, _ axis: V3) -> simd_quatf {
    simd_quatf(angle: radians, axis: axis)
}

private extension SceneProfile {
    static let openRim = SceneProfile([
        [0, 0.95], [0.03, 1], [0.965, 1], [1, 0.97], [1, 0.904], [0.97, 0.899], [0, 0.899],
    ], hollow: true)
    static let gripRing = SceneProfile([
        [0, 0.9], [0.15, 1], [0.83, 1], [1, 0.9], [1, 0.58], [0.8, 0.51], [0.07, 0.51], [0, 0.58],
    ], hollow: true)
    static let bottleTeat = SceneProfile([
        [0, 1], [0.17, 0.98], [0.34, 0.72], [0.55, 0.35], [0.73, 0.31], [0.91, 0.35], [1, 0.16],
    ])
    static let linerBody = SceneProfile([
        [0, 0.64], [0.039, 0.79], [0.153, 0.95], [0.42, 1], [0.7, 0.97], [1, 0.975],
        [1, 0.91], [0.69, 0.918], [0.42, 0.949], [0.11, 0.87], [0, 0.54],
    ], hollow: true)
}

private extension SceneDrawing {
    mutating func objectBench(width: Float, depth: Float, x: Float = 0) {
        box([x, -0.058, 0], [width, 0.116, depth], .wood, radius: 0.052)
        contact([x, -0.116, 0], width: width + 0.4, depth: depth + 0.4)
    }
}

extension SceneDrawing {
    /// Compare smoke at the closed door with smoke that appears only after it opens.
    mutating func doorBackCheck(_ t: Float, alternate: Bool) {
        let alert = phase(t, 0.457, 0.57)
        let grip = phase(t, 0.635, 0.714)
        let opening = phase(t, 0.74, 0.90)
        let closing = phase(t, 0.90, 0.982)
        let turn: Float = alternate ? 0.69 * (opening - closing) : 0
        let hinge = V3(-1.042, 0, -0.053)
        let frame = objectSpin(turn, objectUp)
        func point(_ x: Float, _ y: Float, _ z: Float) -> V3 { hinge + frame.act([x, y, z]) }
        objectBench(width: 3.17, depth: 1.355)
        for side: Float in [-1, 1] {
            box([side * 1.125, 1.296, -0.072], [0.14, 2.592, 0.191], .slate, radius: 0.025)
        }
        box([0, 2.55, -0.072], [2.365, 0.127, 0.191], .slate, radius: 0.024)
        box(point(1.04, 1.242, 0), [2.08, 2.45, 0.106], .wood, radius: 0.027, rotation: frame)
        for y: Float in [0.346, 2.128] {
            cylinder(hinge + [0, y, 0.066], radius: 0.044, height: 0.186, .brass)
        }
        let axle = frame * objectSpin(.pi / 2, objectRight)
        cylinder(point(1.764, 0.82, 0.071), radius: 0.122, height: 0.033, .brass, rotation: axle)
        cylinder(point(1.764, 0.82, 0.242), radius: 0.062, height: 0.316, .brass, rotation: axle)
        cylinder(point(1.764, 0.82, 0.413), radius: 0.095, height: 0.028, .graphite, rotation: axle)
        let handle = point(1.764, 0.82, 0.254)
        group(visible: t < 0.615 || !alternate) { d in
            let approach = phase(t, 0, 0.158)
            let lift = phase(t, 0.219, 0.308)
            let lower = phase(t, 0.275, 0.404)
            let test = phase(t, 0.395, 0.454)
            let retreat = phase(t, 0.51, 0.615)
            // The back lies one palm thickness (0.23 * 0.6) behind the working surface.
            // Lift clear of the projecting knob before moving down to its end face.
            let panel = V3(0.255, 1.526, 0.138)
            let cap = point(1.764, 0.82, 0.427) + V3(-0.0276, 0, 0.138)
            var surface = panel + V3(0.54, 0.217, 0.6) * (1 - approach)
            surface.x += (cap.x - panel.x) * lower
            surface.y += (cap.y - panel.y) * lower
            surface.z += 0.631 * lift - (panel.z + 0.631 - cap.z) * test
            // The open hand and the grip share a wrist at the transition.
            let end = alternate ? handle + [0.381, 0.242, 0.426] : cap + [0.39, 0.236, 0.514]
            surface += (end - cap) * retreat
            let pitch = -Float.pi / 2 * approach - 0.52 * (1 - approach)
            let back = objectSpin(pitch * (1 - retreat), objectRight)
            d.workingHand(at: surface, .palm(curl: 0, spread: 0.36), rotation: back, scale: 0.6)
        }
        group(visible: alternate && t >= 0.615) { d in
            let hand = handle + V3(0.261, 0.18, 0.426) * (1 - phase(t, 0.615, 0.686))
            let wrist = frame * objectSpin(1.22 * phase(t, 0.676, 0.763), objectFront)
            d.workingHand(at: hand, .grip(radius: 0.062, open: 1 - grip), rotation: wrist, scale: 0.6)
        }
        group(visible: !alternate && alert > 0) { d in
            for i in -2 ... 2 {
                let x = 0.41 + 0.217 * Float(i)
                let y = 2.45 + 0.149 * alert + 0.066 * sin(Float(i) + t * 9)
                d.ball([x, y, 0.044 + 0.127 * alert], V3(0.38, 0.29, 0.233) * max(0.001, alert), .graphite)
            }
        }
        let smoke = phase(t, 0.862, 0.9) - phase(t, 0.925, 0.957)
        group(visible: alternate && smoke > 0) { d in
            for i in 0 ... 4 {
                let y = 1.33 + Float(i) * 0.202
                let z = -0.29 - 0.13 * sin(Float(i))
                d.ball([0.851, y, z], V3(0.37, 0.39, 0.416) * max(0.001, smoke), .graphite)
            }
        }
        group(visible: alternate ? closing > 0.95 : alert > 0.5) { d in
            for i in 0 ... 1 {
                let x = -0.711 + Float(i) * 0.302
                for side: Float in [-1, 1] {
                    d.rod([x, 0.027, 0.357], [x + 0.186, 0.027, 0.357 + side * 0.146], radius: 0.026, .amber)
                }
            }
        }
    }

    /// The bottle and the holding hand share an axis. Only a reported result changes the exit path.
    mutating func wristDrops(_ t: Float, alternate: Bool) {
        objectBench(width: 2.97, depth: 1.123)
        let rest = V3(-0.434, 0.341, 0.097)
        let open = objectSpin(.pi, objectRight)
        let scale: Float = 0.826
        workingHand(at: rest, .palm(curl: 0.112, spread: 0.18), rotation: open, side: -1, scale: scale, sleeve: false)
        let wrist = rest + V3(0.312, -0.115, 0) * scale
        let landing = wrist + objectUp * (0.1065 * scale)
        let forearm = objectSpin(-.pi / 2, objectFront)
        turned(wrist + [0.34, 0, 0], [0.263, 0.584, 0.267], .forearm, .skin, rotation: forearm)
        turned(wrist + [0.691, 0, 0], [0.333, 0.271, 0.342], .sleeve, .blue, rotation: forearm)
        box([0.08, 0.057, 0.088], [1.046, 0.114, 0.633], .fabric, radius: 0.049)
        contact([0.08, 0.114, 0.088], width: 1.015, depth: 0.47)
        let tip = phase(t, 0.018, 0.317) - phase(t, 0.656, 0.865)
        let away: Float = alternate ? phase(t, 0.793, 1) : 0
        let frame = objectSpin(2.499 * tip, objectFront)
        let offset = frame.act([0, 0.521, 0])
        let center = V3(landing.x + 0.644 * (1 - tip) - offset.x, 1.082, landing.z - 0.227 * (1 - tip))
            + V3(0.59 * away, -0.742 * away, 0)
        func at(_ h: Float) -> V3 { center + frame.act([0, h, 0]) }
        cylinder(at(-0.024), radius: 0.112, height: 0.592, .porcelain, rotation: frame)
        cylinder(at(-0.33), radius: 0.116, height: 0.02, .teal, rotation: frame)
        cylinder(at(0.285), radius: 0.117, height: 0.073, .teal, rotation: frame)
        cylinder(at(0.321), radius: 0.091, height: 0.022, .brass, rotation: frame)
        turned(at(0.425), [0.157, 0.192, 0.157], .bottleTeat, .sand, rotation: frame)
        workingHand(at: center, .grip(radius: 0.112, open: 0), rotation: frame * objectSpin(.pi / 2, objectRight),
                    scale: 0.66)
        for j in 0 ... 1 {
            let start = 0.326 + Float(j) * 0.15
            let progress = min(1, max(0, (t - start) / 0.138))
            let p = at(0.521) + (landing - at(0.521)) * (progress * progress)
            group(visible: t > start && progress < 1) { d in
                d.ball(p, [0.041, 0.061, 0.041], .porcelain)
            }
            let wet = phase(t, start + 0.129, start + 0.156)
            group(visible: wet > 0) { d in
                d.ball(landing + [0, 0, -0.014 * Float(j)], [0.075 * max(0.001, wet), 0.011, 0.041 * max(0.001, wet)], .porcelain)
            }
        }
        contact([center.x, 0, center.z], width: 0.356, depth: 0.34, strength: 0.084 + 0.361 * away)
    }

    mutating func keyPass(_ t: Float) {
        objectBench(width: 3.149, depth: 2.277)
        let shelf = V3(0, 0.031, -0.591)
        box(shelf, [2.452, 0.062, 0.774], .slate, radius: 0.031)
        for i in 0 ... 2 {
            let x = -0.968 + Float(i) * 0.31
            cylinder([x, 0.274, -0.563], radius: 0.136, height: 0.424, .silver)
            cylinder([x, 0.274, -0.563], radius: 0.137, height: 0.309, i == 1 ? .teal : .amber)
            cylinder([x, 0.489, -0.563], radius: 0.104, height: 0.017, .aluminum)
        }
        box([0.484, 0.264, -0.563], [0.949, 0.404, 0.601], .porcelain, radius: 0.073)
        box([0.38, 0.473, -0.563], [0.51, 0.025, 0.348], .ink, radius: 0.012)
        for z: Float in [-0.646, -0.47] {
            cylinder([0.763, 0.485, z], radius: 0.055, height: 0.038, .slate)
        }
        let receive = phase(t, 0, 0.273)
        let release = phase(t, 0.363, 0.46)
        let withdraw = phase(t, 0.455, 0.61)
        let settle = phase(t, 0.451, 0.616)
        let hand = V3(-0.324 - 0.385 * (1 - receive) - 0.229 * withdraw, 0.325, 0.495)
        workingHand(at: hand, .palm(curl: 0.268 * settle, spread: 0.248 - 0.177 * settle),
                    rotation: objectSpin(.pi, objectFront), side: -1, scale: 0.803)
        let transfer = phase(t, 0.021, 0.343)
        let bow = hand + [0.213, 0.095, 0] + V3(1.029, 0.29, -0.02) * (1 - transfer)
        let frame = objectSpin(-.pi / 2 * settle, objectRight)
        func key(_ x: Float, _ y: Float, _ z: Float) -> V3 {
            bow + frame.act([x, y + 0.076, z]) - objectUp * 0.076
        }
        turned(key(0, 0, 0), [0.19, 0.045, 0.19], .gripRing, .brass, rotation: frame * objectSpin(.pi / 2, objectRight))
        box(key(-0.185, -0.046, 0), [0.282, 0.059, 0.03], .brass, radius: 0.008, rotation: frame)
        for i in 0 ... 2 {
            let length = 0.042 + Float(i % 2) * 0.025
            box(key(-0.214 - 0.046 * Float(i), -0.018 + length / 2, 0),
                [0.032, length, 0.031], .brass, radius: 0.004, rotation: frame)
        }
        let point = phase(t, 0.616, 0.734)
        let device = phase(t, 0.789, 0.965)
        let tip = V3(-0.659 + 1.422 * device, 0.564 + 0.315 * (1 - point) + 0.194 * sin(.pi * device), -0.476)
        let gesture = objectSpin(0.399, objectFront)
        let size: Float = 0.597
        group(visible: t < 0.615) { d in
            let pinch = HandAction.pinch(gap: 0.045, open: release)
            let extent = WorkingHand(.index(bend: 0.49), scale: size).base - WorkingHand(pinch, scale: size).base
            let edge = key(0.071, 0, 0)
            let next = tip + gesture.act(extent)
            let lift = objectUp * (0.183 * sin(.pi * withdraw))
            d.workingHand(at: edge + (next - edge) * withdraw + lift, pinch, rotation: gesture, scale: size)
        }
        group(visible: t >= 0.615) { d in
            d.workingHand(at: tip, .index(bend: 0.49), rotation: gesture, scale: size)
        }
        contact([hand.x, 0, hand.z], width: 1.078, depth: 0.619)
    }
}

extension SceneDrawing {
    mutating func floodTin(_ t: Float) { tinSequence(t, flood: true) }

    mutating func tinBeforeHeat(_ t: Float) { tinSequence(t, flood: false) }

    /// Both drawstrings tighten before the inner bag leaves the support. The outer shell stays put.
    mutating func linerChange(_ t: Float, alternate: Bool) {
        objectBench(width: 3.446, depth: 1.342)
        let start = V3(0, 0.019, 0)
        let bin = V3(-1.096, 0.019, 0)
        let spare = V3(1.107, 0.019, 0)
        for center in [start, bin] {
            contact([center.x, 0, 0], width: 1.112, depth: 1.066)
            cylinder(center - objectUp * 0.0095, radius: 0.456, height: 0.019, .graphite)
            turned(center + objectUp * 0.347, [0.91, 0.694, 0.91], .openRim,
                   center == start ? .glass : .slate)
            turned(center + objectUp * 0.685, [0.967, 0.055, 0.967], .openRim, .silver)
        }
        let gather = phase(t, 0.015, 0.19)
        let tie = phase(t, 0.193, 0.305)
        let lift = phase(t, 0.318, 0.436) - phase(t, 0.558, 0.686)
        let carry = phase(t, 0.439, 0.555)
        let position = start + (bin - start) * carry + objectUp * (0.81 * lift)
        let rise: Float = alternate ? 0.237 : 0.44
        let top = position + objectUp * (0.753 + 0.129 * gather - 0.37 * phase(t, 0.56, 0.686))
        let radius = 0.363 - 0.316 * gather
        bagPleats(from: position, to: top, level: rise, opening: radius, tint: .sage)
        cylinder(position + objectUp * (rise - 0.036), radius: 0.308, height: 0.035, .fabric)
        let release = phase(t, 0.686, 0.742)
        for side: Float in [-1, 1] {
            let end = top + V3(side * (radius + 0.226 * tie), 0.063 + 0.099 * gather, 0.019)
            let cross = top + V3(-side * radius, 0, 0.004)
            let twist = top + [0, 0.065 * gather + 0.012, side * 0.031]
            rod(cross, twist, radius: 0.018, .gold)
            rod(twist, end, radius: 0.018, .gold)
            group(visible: tie > 0.33) { d in
                let loop = twist + [0.057 * side, 0.049, 0]
                d.turned(loop, [0.151, 0.036, 0.087], .gripRing, .gold,
                         rotation: objectSpin(.pi / 2, objectRight))
            }
            let letGo = side < 0 ? phase(t, 0.298, 0.376) : release
            group(visible: letGo < 1) { d in
                let target = end + V3(side * 0.318, 0.264, 0.147) * letGo
                let turn = objectSpin(side > 0 ? 0.243 : .pi - 0.243, objectFront)
                let pose = side > 0 ? turn : turn * objectSpin(.pi, objectRight)
                d.workingHand(at: target, .pinch(gap: 0.035, open: letGo), rotation: pose,
                              side: side, scale: 0.443, glove: true)
            }
        }
        let close = phase(t, 0.746, 0.935)
        let lid = objectSpin((-1 + close) * 1.43, objectRight)
        let pivot = bin + [0, 0.747, -0.475]
        let cover = pivot + lid.act([0, 0, 0.475])
        cylinder(cover, radius: 0.487, height: 0.068, .slate, rotation: lid)
        box(cover + lid.act([0, 0.06, 0]), [0.227, 0.061, 0.079], .silver, radius: 0.029, rotation: lid)
        let replace = phase(t, 0.755, 0.821) - phase(t, 0.892, 0.977)
        let travel = phase(t, 0.822, 0.891)
        let lower = spare + (start - spare) * travel + objectUp * (replace * 0.816)
        let rim = lower + objectUp * 0.758
        bagPleats(from: lower, to: rim, level: 0.41, opening: 0.378, tint: .sky)
        let open = 1 - phase(t, 0.711, 0.754) + phase(t, 0.977, 1)
        group(visible: t > 0.71) { d in
            let target = rim + [0.378 + open * 0.133, 0.004 + open * 0.124, 0]
            d.workingHand(at: target, .pinch(gap: 0.037, open: open), rotation: objectSpin(0.459, objectFront),
                          scale: 0.437, glove: true)
        }
    }

    /// A cutaway keeps the water level horizontal. Only the bowl enters the water in the second path.
    mutating func storedWater(_ t: Float, alternate: Bool) {
        objectBench(width: 3.294, depth: 1.267)
        let raise = phase(t, 0.016, 0.245) - phase(t, 0.718, 0.977)
        let tilt: Float = alternate ? 0 : 0.748 * (phase(t, 0.201, 0.472) - phase(t, 0.648, 0.832))
        let frame = objectSpin(tilt, objectFront)
        let move: Float = alternate ? 0 : raise
        let origin = V3(0.322 - 0.412 * move, 0.493 * move, 0)
        func local(_ x: Float, _ y: Float, _ z: Float) -> V3 { origin + frame.act([x, y, z]) }
        box(local(0, 0.02, 0), [0.824, 0.04, 0.765], .teal, radius: 0.016, rotation: frame)
        for side: Float in [-1, 1] {
            box(local(0, 0.469, 0.364 * side), [0.824, 0.858, 0.031], .glass, radius: 0.013, rotation: frame)
            box(local(0.394 * side, 0.469, 0), [0.036, 0.858, 0.699], .glass, radius: 0.014, rotation: frame)
            box(local(0, 0.897, 0.364 * side), [0.824, 0.035, 0.039], .teal, radius: 0.014, rotation: frame)
            box(local(0.394 * side, 0.897, 0), [0.036, 0.035, 0.699], .teal, radius: 0.014, rotation: frame)
            let z = side * 0.258
            rod(local(0.399, 0.81, z), local(0.667, 0.81, z), radius: 0.03, .teal)
        }
        rod(local(0.667, 0.81, -0.258), local(0.667, 0.81, 0.258), radius: 0.061, .graphite)
        let transfer = phase(t, 0.434, 0.667)
        let liquidLevel: Float = alternate ? 0.602 : min(0.602 - 0.075 * transfer, 0.866 - 0.376 * tan(tilt))
        for i in 0 ..< 28 {
            let x = (Float(i) - 13.5) * 0.0268
            let height = min(0.857, liquidLevel - x * tan(tilt))
            box(local(x, 0.04 + height / 2, 0), [0.027, height, 0.684], .water, rotation: frame)
        }
        let end = V3(-1.016, 0, 0)
        let fill: Float = alternate ? 0 : 0.225 * phase(t, 0.455, 0.715)
        turned(end + objectUp * 0.217, [0.572, 0.434, 0.572], .openRim, .porcelain)
        cylinder(end + objectUp * 0.021, radius: 0.27, height: 0.042, .porcelain)
        cylinder(end + objectUp * (0.025 + fill / 2), radius: 0.25, height: 0.028 + fill, .water)
        contact(end, width: 0.715, depth: 0.687)
        contact([origin.x, 0, 0], width: 1.017, depth: 1.006, strength: 0.49 - 0.386 * move)
        group(visible: !alternate) { d in
            d.workingHand(at: local(0.667, 0.81, 0), .grip(radius: 0.061, open: 0),
                          rotation: frame, scale: 0.475)
        }
        let flow = phase(t, 0.435, 0.516) - phase(t, 0.616, 0.679)
        group(visible: !alternate && flow > 0) { d in
            let lip = local(-0.416, 0.914, 0)
            let high = phase(t, 0.616, 0.679)
            let low = phase(t, 0.435, 0.516)
            func path(_ p: Float) -> V3 {
                lip + V3(-0.099 * p, (0.042 + fill - lip.y) * p * p, 0)
            }
            for i in 0 ..< 8 {
                let a = high + Float(i) * (low - high) / 8
                let b = a + (low - high) / 8
                d.rod(path(a), path(b), radius: 0.027, .water)
            }
        }
        let lower = phase(t, 0.09, 0.477) - phase(t, 0.602, 0.911)
        let lift = phase(t, 0.474, 0.651)
        let bowl = origin + V3(-0.114 - 0.294 * phase(t, 0.877, 1), 1.152 - lower * 0.622, 0)
        group(visible: alternate) { d in
            d.turned(bowl, [0.338, 0.171, 0.338], .openRim, .aluminum)
            d.cylinder(bowl - objectUp * 0.078, radius: 0.159, height: 0.026, .aluminum)
            let handle = bowl + [0.528, 0.735, 0]
            d.rod(bowl + [0.132, 0.057, 0], handle, radius: 0.032, .aluminum)
            d.rod(handle - 0.192 * objectFront, handle + 0.192 * objectFront, radius: 0.053, .teal)
            d.workingHand(at: handle, .grip(radius: 0.053, open: 0), scale: 0.461)
            d.group(visible: lift > 0) { inner in
                inner.cylinder(bowl - objectUp * 0.011, radius: 0.148, height: 0.111, .water)
            }
        }
    }
}

private extension SceneDrawing {
    mutating func bagPleats(from base: V3, to lip: V3, level: Float, opening: Float, tint: SceneTint) {
        turned(base + objectUp * (level / 2), [0.722, level, 0.722], .linerBody, tint)
        cylinder(base + objectUp * 0.016, radius: 0.242, height: 0.032, tint)
        let height = lip.y - base.y - level
        for i in 0 ..< 24 {
            let angle = Float.pi * Float(i) / 12
            let direction = V3(sin(angle), 0, cos(angle))
            let lower = base + objectUp * level + direction * 0.342
            let upper = lip + direction * opening
            let turn = objectSpin(angle, objectUp) * objectSpin(atan2(opening - 0.342, height), objectRight)
            // Two different widths describe the pleat as its corners approach the tie.
            for j in 0 ..< 3 {
                let f = (Float(j) + 0.5) / 3
                let width = 0.279 * (0.342 + (opening - 0.342) * f)
                box(lower + (upper - lower) * f, [width, simd_distance(lower, upper) / 3 + 0.004, 0.023],
                    tint, rotation: turn)
            }
            let next = angle + .pi / 12
            rod(upper, lip + V3(sin(next), 0, cos(next)) * opening, radius: 0.017, .fabric)
        }
    }
}

private extension SceneDrawing {
    /// A fixed arc unwinds at the front tangent. The two marks travel with the same strip of paper.
    mutating func tinLabel(_ root: V3, _ peel: Float, lower: Float, open: Float, visible: Bool) {
        let pitch: Float = 0.055
        let unroll: Float = 0.194 + 1.964 * peel
        let lay = objectSpin(-.pi / 2 * lower, objectRight)
        func paper(_ distance: Float) -> (V3, simd_quatf) {
            let free = unroll - distance
            let arc = min(0, free) / 0.321
            let local = V3(0.321 * sin(arc) + max(0, free), 0.389 - 0.38 * lower, 0.321 * cos(arc) + 0.434 * lower)
            return (root + local, lay * objectSpin(arc, objectUp))
        }
        for i in 0 ..< 36 {
            let (p, rotation) = paper((Float(i) + 0.5) * pitch)
            box(p, [pitch + 0.001, 0.481, 0.014], .teal, rotation: rotation)
            if (1 ... 4).contains(i) {
                box(p + rotation.act([0, 0.086, 0.012]), [pitch + 0.001, 0.065, 0.012], .amber,
                    rotation: rotation)
                if i != 4 {
                    box(p + rotation.act([0, -0.066, 0.012]), [pitch + 0.001, 0.052, 0.012], .porcelain,
                        rotation: rotation)
                }
            }
        }
        let (edge, frame) = paper(0.018)
        let point = edge + frame.act([0, 0.192, 0]) + V3(0.144, 0.206, 0) * open
        group(visible: visible) { d in
            d.workingHand(at: point, .pinch(gap: 0.014, open: open), rotation: frame * objectSpin(0.54, objectFront),
                          scale: 0.431)
        }
    }

    mutating func tinRecord(_ t: Float) {
        let record = V3(-1.147, 0.027, 0.072)
        box(record, [0.831, 0.054, 0.648], .slate, radius: 0.025)
        let first = phase(t, 0.019, 0.092)
        let next = phase(t, 0.092, 0.132)
        let second = phase(t, 0.132, 0.217)
        let leave = phase(t, 0.218, 0.253)
        for i in 0 ... 1 {
            let line = record + V3(-0.283, 0.035, -0.117 + 0.243 * Float(i))
            let length = i == 0 ? 0.489 * first : 0.357 * second
            box(line + [0.271, -0.005, 0], [0.542, 0.006, 0.085], .graphite)
            group(visible: length > 0) { d in
                d.box(line + objectRight * (length / 2), [max(0.001, length), 0.013, 0.073], i == 0 ? .amber : .porcelain)
            }
        }
        group(visible: t < 0.253) { d in
            let x = 0.489 * (first - next) + 0.357 * second
            let y = 0.042 + 0.072 * sin(.pi * next) + 0.229 * leave
            let nib = record + V3(-0.283 + x, y, -0.117 + 0.243 * next)
            let angle = objectSpin(-0.277, objectFront)
            let pen = angle.act(objectUp)
            d.rod(nib, nib + pen * 0.069, radius: 0.017, .brass)
            d.rod(nib + pen * 0.069, nib + pen * 0.599, radius: 0.035, .blue)
            d.workingHand(at: nib + pen * 0.202, .pinch(gap: 0.07, open: 0),
                          rotation: objectSpin(0.31, objectFront), scale: 0.431)
        }
    }

    mutating func tinBrush(_ root: V3, _ t: Float) {
        let pass = phase(t, 0.559, 0.693)
        let stroke = 0.406 - 0.228 * cos(4 * .pi * pass)
        for i in 0 ... 6 {
            let angle = -0.412 + Float(i) * 0.137
            let dirt = V3(0.309 * sin(angle), 0.149 + 0.084 * Float(i), 0.309 * cos(angle))
            group(visible: pass < 0.031 + Float(i) * 0.037) { d in
                d.ball(root + dirt, [0.087, 0.048, 0.021], .clay)
            }
        }
        group(visible: t > 0.535 && t < 0.718) { d in
            let gap = 1 - phase(t, 0.535, 0.559) + phase(t, 0.693, 0.718)
            let brush = root + V3(0, stroke + 0.136 * gap, 0.436 + 0.293 * gap)
            d.box(brush, [0.318, 0.134, 0.063], .wood, radius: 0.024)
            for i in -3 ... 3 {
                let x = Float(i) * 0.043
                d.box(brush + [x, 0, -0.077 - x * x * 1.44], [0.033, 0.111, 0.097], .sand, radius: 0.01)
            }
            let handle = brush + objectFront * 0.235
            d.rod(brush, handle + objectFront * 0.199, radius: 0.052, .wood)
            d.workingHand(at: handle, .grip(radius: 0.052, open: 0), scale: 0.429)
        }
    }

    mutating func tinSequence(_ t: Float, flood: Bool) {
        objectBench(width: 3.733, depth: 1.871, x: 0.118)
        let root = V3(-0.25, 0, -0.067)
        contact(root, width: 0.798, depth: 0.828)
        turned(root + [0, 0.386, 0], [0.616, 0.77, 0.616], .openRim, .silver)
        for h: Float in [0.027, 0.092, 0.673, 0.731, 0.767] {
            turned(root + objectUp * h, [0.633, 0.035, 0.633], .openRim, .aluminum)
        }
        cylinder(root + objectUp * 0.334, radius: 0.27, height: 0.627, .sand)
        if flood {
            tinRecord(t)
            tinBrush(root, t)
        } else {
            let dial = V3(-1.118, 0.134, 0)
            box(dial - objectUp * 0.067, [0.773, 0.134, 0.703], .graphite, radius: 0.047)
            cylinder(dial + objectUp * 0.057, radius: 0.177, height: 0.114, .silver)
            box(dial + [0, 0.12, -0.083], [0.039, 0.015, 0.155], .ink)
            turned(dial + [0, 0.01, -0.252], [0.078, 0.021, 0.078], .gripRing, .porcelain)
        }
        let start: Float = flood ? 0.248 : 0
        let peel = phase(t, start + 0.039, start + 0.218)
        let lower = phase(t, start + 0.235, start + 0.313)
        let open = 1 - phase(t, start, start + 0.039) + phase(t, start + 0.219, start + 0.256)
        tinLabel(root, peel, lower: lower, open: open, visible: t >= start && t < start + 0.256)
        let wash: Float = flood ? 0.706 : 0.306
        let soap = phase(t, wash, wash + 0.083) - phase(t, wash + 0.126, wash + 0.195)
        let rinse = phase(t, wash + 0.111, wash + 0.147) - phase(t, wash + 0.184, wash + 0.217)
        group(visible: soap > 0) { d in
            for i in 0 ..< 26 {
                let angle = 2.399 * Float(i)
                let y = 0.234 + Float(i % 8) * 0.074 + 0.094 * sin(3 * t + angle)
                let size = (0.091 + Float(i % 3) * 0.023) * max(0.001, soap)
                let foam = V3(0.323 * sin(angle), y, 0.323 * cos(angle))
                d.ball(root + foam, V3(repeating: size), i % 3 == 1 ? .sky : .porcelain)
            }
        }
        group(visible: rinse > 0) { d in
            d.rod(root + [-0.464, 1.237, -0.512], root + [0, 1.237, 0], radius: 0.063, .aluminum)
            d.cylinder(root + [0, 1.18, 0], radius: 0.072, height: 0.154, .silver)
            d.rod(root + [0, 1.105, 0], root + [0, 0.791, 0], radius: 0.052 * max(0.001, rinse), .water)
            for i in -4 ... 4 {
                let out = V3(sin(Float(i) * 0.31), 0, cos(Float(i) * 0.31))
                let edge = root + objectUp * 0.806 + out * 0.339
                d.rod(root + [0, 0.797, 0], edge, radius: 0.015, .water)
                let cycle = t * 16 + 0.343 * Float(i)
                d.rod(edge, edge - objectUp * (0.45 + 0.315 * sin(cycle)), radius: 0.015, .water)
            }
        }
        if !flood {
            // A separate bath marks the disinfection stage without specifying a chemical or dose.
            let bath = phase(t, 0.528, 0.594) - phase(t, 0.662, 0.731)
            group(visible: bath > 0) { d in
                d.turned(root + objectUp * 0.476, [0.973, 0.952, 0.973], .openRim, .glass)
                let height = 0.893 * max(0.001, bath)
                d.cylinder(root + objectUp * (height / 2), radius: 0.427, height: height, .water)
            }
        }
        let lift: Float = flood ? 0 : phase(t, 0.772, 0.955)
        let frame = objectSpin(-1.626 * lift, objectRight)
        let hinge = root + [0, 0.789, -0.292]
        let lid = hinge + frame.act([0, 0, 0.292])
        cylinder(lid, radius: 0.297, height: 0.029, .aluminum, rotation: frame)
        turned(lid + frame.act([0, 0.016, 0]), [0.53, 0.017, 0.53], .gripRing, .silver, rotation: frame)
        if !flood {
            let tab = lid + frame.act([0, 0.087, 0.148])
            turned(tab, [0.141, 0.034, 0.141], .gripRing, .brass,
                   rotation: frame * objectSpin(.pi / 2, objectRight))
            let reach = 1 - phase(t, 0.731, 0.771) + phase(t, 0.956, 1)
            let point = tab + frame.act([0.052, 0.024, 0]) + V3(0.226, 0.21, 0) * reach
            group(visible: t > 0.731) { d in
                d.workingHand(at: point, .pinch(gap: 0.034, open: reach),
                              rotation: frame * objectSpin(0.28, objectFront), scale: 0.443)
            }
        }
    }
}
#endif
