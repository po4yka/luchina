#if DEBUG
import Foundation
import simd

private let routeUp = V3(0, 1, 0)
private let atRest = FootTravel(0, distance: 0)

extension SceneDrawing {
    /// Both people can walk. Keep the report outside. No response or diagnosis is implied.
    mutating func freshAir(_ t: Float) {
        threshold()
        let step = phase(t, 0, 0.68)
        let report = phase(t, 0.69, 0.82)
        let attend = phase(t, 0.81, 1)
        walker(at: [-1.72, 0, 0.55], gait: FootTravel(step, distance: 2.86), shirt: .blue,
               glance: 0.64 * step + 0.56 * attend, pitch: 0.07 + 0.31 * attend)
        walker(at: [-1.23, 0, -0.55], gait: FootTravel(step, distance: 2.86, lead: -1),
               shirt: .teal, glance: -0.75 * report, pitch: 0.29)
        group(visible: report > 0) { d in
            // Keep the cue clear of both walkers in the overview.
            let cue = V3(2.58, 2.11 + 0.27 * report, -0.08)
            d.box(cue - [0, 0, 0.088], [0.51, 0.56, 0.062], .porcelain, radius: 0.029)
            d.receiver(at: cue)
        }
    }

    /// Two paths with the same starting points. The wall stops the wind marks on its far side.
    mutating func shelteredRoute(_ t: Float, alternate: Bool = false) {
        floorSlab(width: 5.32, depth: 3.82)
        let p = phase(t, 0.04, 0.96)
        group(visible: !alternate) { d in
            d.box([1.29, 0.002, 0], [2.49, 0.004, 3.54], .wood)
            d.box([1.27, 1.2, -1.74], [2.53, 2.4, 0.1], .porcelain, radius: 0.04)
            d.box([0.04, 1.25, -1.52], [0.15, 2.5, 0.48], .slate, radius: 0.035)
            d.box([0.04, 0.15, 1.57], [0.15, 0.3, 0.43], .slate, radius: 0.035)
            d.box([0.04, 0.002, 0], [0.14, 0.004, 2.82], .brass)
            for i in 0 ... 8 {
                d.box([0.88 + Float(i) * 0.143, 0.66, -1.59], [0.134, 0.95, 0.2], .sand, radius: 0.065)
            }
            d.rod([0.81, 0.41, -1.57], [2.19, 0.41, -1.57], radius: 0.083, .brass)
        }
        group(visible: alternate) { d in
            for i in 0 ... 9 {
                d.box([0.96 + Float(i) * 0.143, 1.14, -1.5], [0.141, 2.28, 0.19], .wood, radius: 0.04)
            }
            for h: Float in [0.45, 1.64] {
                d.box([1.62, h, -1.38], [1.61, 0.13, 0.1], .slate, radius: 0.025)
            }
            for lane: Float in [-1, 0, 1] {
                let tip = V3(1.66 + 0.44 * lane, 1.85 + 0.23 * lane, -2.2 + 0.49 * p)
                d.rod(tip, tip - [0, 0, 0.81], radius: 0.026, .sky)
                for x: Float in [-0.115, 0.115] {
                    d.rod(tip, tip + [x, 0, -0.18], radius: 0.026, .sky)
                }
            }
        }
        for side: Float in [-1, 1] {
            let gait = FootTravel(p, distance: alternate ? 3.46 : 3.04, count: 9, lead: side, clearance: 0.075)
            walker(at: [-1.81 + side * 0.086, 0, side * 0.532], gait: gait,
                   shirt: side > 0 ? .blue : .teal, glance: side > 0 ? 0.63 * (1 - p) : 0)
        }
    }

    mutating func sharedSeat(_ t: Float) {
        floorSlab(width: 2.76, depth: 2.1)
        box([0, 0.264, -0.362], [2.41, 0.45, 0.86], .graphite, radius: 0.12)
        box([0, 0.508, -0.337], [2.39, 0.112, 0.814], .fabric, radius: 0.052)
        box([0, 0.998, -0.831], [2.47, 1.29, 0.305], .slate, radius: 0.136)
        for side: Float in [-1, 1] {
            let x = side * 0.552
            for offset: Float in [-0.109, 0.109] {
                rod([x + offset, 1.59, -0.84], [x + offset, 1.81, -0.84], radius: 0.029, .aluminum)
            }
            box([x, 1.879, -0.84], [0.58, 0.37, 0.28], .fabric, radius: 0.124)
            box([side * 1.271, 0.737, -0.086], [0.163, 1.395, 1.77], .blue, radius: 0.057)
            box([side * 1.271, 1.45, -0.086], [0.18, 0.082, 1.783], .porcelain, radius: 0.038)
            occupant(at: [x, 0.699, -0.39], side: side, time: t)
        }
    }

    mutating func neighbourOffer(_ t: Float, alternate: Bool = false) {
        floorSlab(width: 4.6, depth: 2.56)
        for x: Float in [-1.585, 1.585] {
            box([x, 1.24, -1.16], [1.273, 2.48, 0.14], .slate, radius: 0.058)
            box([x, 1.168, -1.074], [1.087, 2.336, 0.079], .wood, radius: 0.031)
            ball([x * 0.75, 1.09, -0.985], V3(repeating: 0.103), .brass)
            box([x, 0.005, -0.66], [1.144, 0.01, 0.604], .fabric)
        }
        let step = phase(t, 0, alternate ? 1 : 0.41)
        let ask = alternate ? 0 : phase(t, 0.33, 0.74)
        let approach = alternate ? FootTravel(step, distance: 3.44, count: 8)
                                 : FootTravel(step, distance: 0.98, count: 3)
        walker(at: [-1.75, 0, 0.6], gait: approach,
               shirt: .blue, glance: 0.52 * ask, carry: .offer(ask))
        walker(at: [1.34, 0, -0.52], gait: atRest, shirt: .clay, facing: -1,
               glance: 0.45 * ask, carry: .cane, older: true)
        let cue = phase(t, 0.46, 0.97)
        group(visible: !alternate && cue > 0) { d in
            d.question(at: [-0.317 + 1.076 * cue, 2.29, 0.364 - cue * 0.58], water: false)
        }
    }

    /// Three separate agreements on a tabletop. The rail joins a pair of stationary bases.
    mutating func contactMatch(_ t: Float) {
        floorSlab(width: 4.27, depth: 2.47)
        for (i, member) in PlanMember.allCases.enumerated() {
            let x = Float(i - 1) * 1.38
            let p = phase(t * 3 - Float(i), 0, 1)
            let yaw = simd_quatf(angle: -0.78 * (1 - p), axis: routeUp)
            box([x, 0.04, 0], [1.286, 0.08, 2.216], .porcelain, radius: 0.039)
            for z: Float in [-0.64, 0.64] {
                cylinder([x, 0.119, z], radius: 0.401, height: 0.078, .slate)
            }
            portrait(member, at: [x, 0.484, -0.64], scale: 0.9, plane: yaw)
            portrait(PlanMember.allCases[(i + 1) % 3], at: [x, 0.484, 0.64], scale: 0.9)
            let length = 0.022 + 0.51 * phase(p, 0.27, 0.98)
            box([x, 0.108, -0.266 + length / 2], [0.097, 0.04, length], .amber, radius: 0.01)
            // House, ear with hearing device, and handset distinguish the three relatives.
            let badge = V3(x + 0.405, 0.662, 0.782)
            switch i {
            case 0:
                box(badge, [0.224, 0.212, 0.109], .wood, radius: 0.015)
                for side: Float in [-1, 1] {
                    rod(badge + [0, 0.208, 0], badge + [side * 0.162, 0.078, 0], radius: 0.036, .clay)
                }
                box(badge + [0, -0.031, 0.06], [0.089, 0.15, 0.024], .ink)
            case 1:
                ball(badge, [0.178, 0.298, 0.108], .skin)
                ball(badge + [0.005, 0, 0.047], [0.101, 0.185, 0.043], .clay)
                rod(badge + [0.089, -0.043, 0], badge + [0.084, 0.114, 0], radius: 0.048, .blue)
                rod(badge + [0.084, 0.114, 0], badge + [0, 0.14, 0.046], radius: 0.015, .blue)
            default:
                receiver(at: badge)
            }
        }
    }

    mutating func watchPan(_ t: Float, alternate: Bool = false) {
        floorSlab(width: 4.6, depth: 2.81)
        let shift = phase(t, 0.04, 0.51)
        let gaze = phase(t, 0.48, 0.96)
        // The adult walks a short distance beside the burner. The child stays beyond the boundary.
        walker(at: [-0.49, 0, -0.324], gait: FootTravel(shift, distance: 0.437, count: 2),
               shirt: .blue, glance: -0.278, pitch: 0.48 + 0.24 * shift - 0.13 * gaze)
        box([-1.149, 0.004, 0], [0.063, 0.008, 2.59], .amber)
        schoolObserver(at: [-1.762, 0, 0.284], turn: 0.18 * shift)
        box([1.39, 0.525, 0], [1.566, 1.05, 1.787], .slate, radius: 0.085)
        box([1.39, 1.095, 0], [1.637, 0.09, 1.87], .aluminum, radius: 0.044)
        let hub = V3(1.277, 1.152, -0.259)
        cylinder(hub, radius: 0.441, height: 0.038, .ink)
        for i in 0 ... 3 {
            let a = Float(i) * .pi / 2 + .pi / 8
            let support = hub + V3(0.364 * sin(a), 0.0575, 0.364 * cos(a))
            box(support, [0.041, 0.077, 0.151], .graphite, radius: 0.009,
                rotation: simd_quatf(angle: a, axis: routeUp))
        }
        let off = alternate ? phase(t, 0.38, 0.55) : 0
        let knob = V3(1.43, 0.864, 0.931)
        let spin = simd_quatf(angle: -1.57 * (1 - off), axis: [0, 0, 1])
        cylinder(knob, radius: 0.132, height: 0.112, .graphite,
                 rotation: simd_quatf(angle: .pi / 2, axis: [1, 0, 0]))
        box(knob + spin.act([0, 0.068, 0.059]), [0.03, 0.101, 0.012], .porcelain, radius: 0.005, rotation: spin)
        group(visible: off < 1) { d in
            for i in 0 ... 7 {
                let a = Float(i) * .pi / 4
                let h = (0.15 + 0.032 * sin(11 * t + a)) * (1 - 0.93 * off)
                d.ball(hub + [0.31 * sin(a), 0.067, 0.31 * cos(a)], [0.123, h, 0.111], .blue)
            }
        }
        cylinder(hub + [0, 0.183, 0], radius: 0.469, height: 0.174, .graphite)
        cylinder(hub + [0, 0.272, 0], radius: 0.431, height: 0.019, .wood)
        rod(hub + [0.325, 0.229, -0.193], hub + [0.898, 0.294, -0.477], radius: 0.056, .ink)
        cylinder([1.29, 1.177, 0.593], radius: 0.469, height: 0.072, .porcelain)
        cylinder([1.29, 1.227, 0.593], radius: 0.112, height: 0.075, .ink)
        group(visible: alternate && t > 0.25 && t < 0.96) { d in
            let rise = phase(t, 0.25, 0.96)
            for i in -2 ... 2 {
                let width = 0.045 + 0.193 * sin(.pi * rise)
                d.ball(hub + [Float(i) * 0.128 + rise * 0.18, 0.32 + rise * (0.86 - abs(Float(i)) * 0.17), 0],
                       [width, width * 1.33, width], .slate)
            }
        }
    }

    /// Each lane has one destination. The helper stops beside the other person, never behind them.
    mutating func routePartner(_ t: Float) {
        floorSlab(width: 3.97, depth: 6.39)
        for i in 0 ... 2 {
            let z = Float(i - 1) * 2.04
            let p = phase(t, Float(i) * 0.256, 0.488 + Float(i) * 0.256)
            let glance = phase(p, 0.28, 0.79) - phase(p, 0.81, 1)
            walker(at: [-1.445, 0, z + 0.511], gait: FootTravel(p, distance: 2.036, count: 5),
                   shirt: .blue, glance: 0.95 * glance, pitch: 0.093 + (i == 0 ? 0.36 : 0.05) * glance)
            let wait = V3(0.591, 0, z - 0.492)
            if i == 0 {
                schoolObserver(at: wait, turn: 0.622 * glance)
            } else {
                walker(at: wait, gait: atRest, shirt: i == 1 ? .clay : .teal,
                       glance: -0.687 * glance, carry: i == 2 ? .cane : .free, older: i == 1)
            }
            for side: Float in [-1, 1] {
                rod([1.615, 0.019, z], [1.371, 0.019, z + 0.218 * side], radius: 0.03, .amber)
            }
            box([0, 0.004, z + 0.995], [3.81, 0.008, 0.044], .porcelain)
        }
    }

    mutating func petCarer(_ t: Float, alternate: Bool = false) {
        floorSlab(width: 5.46, depth: 2.831)
        box([-2.076, 1.205, -1.255], [1.075, 2.41, 0.147], .wood, radius: 0.035)
        ball([-1.734, 1.05, -1.133], V3(repeating: 0.086), .brass)
        let notice = phase(t, 0, 0.36)
        let leave = alternate ? phase(t, 0.35, 1) : 0
        walker(at: [-2.05, 0, -0.555], gait: atRest, shirt: .clay,
               glance: -0.42, carry: .offer(notice * (1 - leave)))
        let handle = walker(at: [-0.84, 0, 0.57], gait: FootTravel(leave, distance: 2.26, count: 6),
                            shirt: .blue, glance: 0.19 + 0.785 * notice - 0.788 * leave,
                            pitch: 0.08 + 0.85 * notice - 0.65 * leave, carry: .leash)
        let approach = phase(t, 0.26, 0.88)
        let dogGait = alternate ? FootTravel(leave, distance: 2.26, count: 11, clearance: 0.061)
            : FootTravel(approach, distance: 0.44, count: 3, clearance: 0.051)
        let collar = dog(at: [-0.539, 0, -0.469], gait: dogGait)
        let slack = sqrt(max(0.001, 1.12 - simd_distance_squared(handle, collar))) * 0.46
        var previous = handle
        for line in 1 ... 10 {
            let k = Float(line) / 10
            let end = handle + (collar - handle) * k - routeUp * (4 * k * (1 - k) * slack)
            rod(previous, end, radius: 0.016, .amber)
            previous = end
        }
    }
}

private extension SceneProfile {
    static let flameStudy = SceneProfile([[0, 0.857], [0.26, 1], [0.71, 0.57], [1, 0.046]])
}

private extension SceneDrawing {
    mutating func receiver(at p: V3) {
        // A handset marks a report or a contact. It has no connection to the phone app.
        let slope = simd_quatf(angle: 0.586, axis: [0, 0, 1])
        func local(_ v: V3) -> V3 { p + slope.act(v) }
        rod(local([0, -0.14, 0]), local([0, 0.14, 0]), radius: 0.043, .blue)
        for sign: Float in [-1, 1] {
            let bend = local([0.047, sign * 0.132, 0])
            rod(local([0, sign * 0.103, 0]), bend, radius: 0.041, .blue)
            ball(bend, [0.146, 0.109, 0.103], .blue, rotation: slope)
            ball(local([0.108, sign * 0.132, 0]), [0.048, 0.111, 0.105], .ink, rotation: slope)
        }
    }

    /// School-age ratios from the child model, in the same world units as the standing adult.
    mutating func schoolObserver(at origin: V3, turn: Float) {
        let frame = simd_quatf(angle: .pi / 2, axis: routeUp)
        func point(_ v: V3) -> V3 { origin + frame.act(v * 0.682) }
        let look = simd_quatf(angle: -turn, axis: routeUp) * frame
        schoolFace(at: point([0, 2.137, 0]), rotation: look, scale: 0.682)
        rod(point([0, 1.617, 0]), point([0, 2.034, 0]), radius: 0.049, .skin)
        turned(point([0, 1.422, 0]), [0.33, 0.527, 0.232], .jacket, .sage, rotation: frame)
        turned(point([0, 1.12, 0]), [0.291, 0.139, 0.199], .knuckle, .blue, rotation: frame)
        ball(point([0, 1.033, 0]), [0.302, 0.172, 0.198], .graphite)
        for side: Float in [-1, 1] {
            let shoulder = point([side * 0.262, 1.746, 0])
            let elbow = point([side * 0.329, 1.385, -0.073])
            let hand = point([side * 0.363, 1.061, 0.023])
            ball(shoulder, V3(repeating: 0.113), .sage)
            limb(shoulder, elbow, width: 0.108, overlap: 0.061, profile: .sleeve, tint: .sage)
            limb(elbow, hand, width: 0.083, overlap: 0.046, profile: .forearm, tint: .skin)
            ball(hand - [0, 0.041, 0], [0.086, 0.132, 0.061], .skin)
            let hip = point([side * 0.108, 1.087, 0])
            let knee = point([side * 0.125, 0.596, 0.071])
            let ankle = point([side * 0.153, 0.107, 0])
            limb(hip, knee, width: 0.149, overlap: 0.079, profile: .trousers, tint: .graphite)
            limb(knee, ankle, width: 0.113, overlap: 0.056, profile: .shin, tint: .slate)
            ball(knee, V3(repeating: 0.127), .graphite)
            let sole = point([side * 0.153, 0.023, 0.052])
            box(sole, [0.208, 0.031, 0.118], .rubber, radius: 0.014)
            ball(sole + [0, 0.052, 0], [0.203, 0.107, 0.115], .blue)
            contact([sole.x, 0.005, sole.z], width: 0.288, depth: 0.176)
        }
    }

    /// The two hip joints stay above the bench. The ribs lean in after the wrap reaches the shoulders.
    mutating func occupant(at hip: V3, side: Float, time t: Float) {
        let wrap = phase(t, 0.03, 0.59)
        let lean = phase(t, 0.51, 1)
        let frame = simd_quatf(angle: side * 0.215 * lean, axis: [0, 0, 1])
        func point(_ offset: V3) -> V3 { hip + frame.act(offset) }
        let shirt: SceneTint = side < 0 ? .teal : .blue
        let cloth: SceneTint = side < 0 ? .gold : .sage
        let head = point([0, 0.946, 0.006])
        let look = frame * simd_quatf(angle: -side * 0.469 * lean, axis: routeUp)
        face(at: head, look: look, tiedHair: false)
        rod(point([0, 0.586, 0]), head, radius: 0.089, .skin)
        turned(point([0, 0.353, 0]), [0.628, 0.767, 0.42], .jacket, shirt, rotation: frame)
        ball(hip, [0.51, 0.27, 0.377], .graphite)
        contact([hip.x - side * 0.067 * lean, 0.565, hip.z], width: 0.763, depth: 0.612)
        for sign: Float in [-1, 1] {
            let root = hip + [0.143 * sign, 0, 0]
            let knee = root + [0, -0.036, 0.569]
            let ankle = knee + [0, -0.551, 0.046]
            limb(root, knee, width: 0.269, overlap: 0.15, profile: .trousers, tint: .graphite)
            ball(knee, V3(repeating: 0.218), .graphite)
            limb(knee, ankle, width: 0.207, overlap: 0.082, profile: .shin, tint: .slate)
            let sole = ankle + [0, -0.08, 0.087]
            let foot = simd_quatf(angle: .pi / 2, axis: [1, 0, 0])
            turned(sole, [0.181, 0.398, 0.058], .outsole, .rubber, rotation: foot)
            turned(sole + [0, 0.064, 0], [0.185, 0.391, 0.129], .shoe, .fabric, rotation: foot)
            contact([sole.x, 0.005, sole.z], width: 0.31, depth: 0.51)
            let shoulder = point([0.286 * sign, 0.629, 0])
            let wrist = root + [0, 0.143, 0.316]
            let delta = wrist - shoulder
            let dist = simd_length(delta)
            let axis = delta / dist
            let pole = V3(0.27 * sign, -1, -0.6)
            let bend = simd_normalize(pole - axis * simd_dot(pole, axis))
            let a = (dist * dist + 0.415 * 0.415 - 0.37 * 0.37) / (2 * dist)
            let elbow = shoulder + axis * a + bend * sqrt(max(0, 0.415 * 0.415 - a * a))
            ball(shoulder, V3(repeating: 0.195), shirt)
            limb(shoulder, elbow, width: 0.202, overlap: 0.124, profile: .sleeve, tint: shirt)
            limb(elbow, wrist, width: 0.145, overlap: 0.047, profile: .forearm, tint: .skin)
            fingers(wrist: wrist, forward: [0, 0, 1], palm: [0, -1, 0], side: sign, flex: 0)
        }

        // A folded wrap opens around the chest. The hood moves on an arc clear of the face.
        let height = 0.163 + 0.591 * wrap
        turned(point([0, height / 2, 0]), [0.821, height, 0.549], .jacket, cloth, rotation: frame)
        turned(point([0, height - 0.051, 0]), [0.838, 0.095, 0.562], .knuckle, .sand, rotation: frame)
        let angle = -1.95 * (1 - phase(t, 0.29, 0.73))
        let hood = look * simd_quatf(angle: angle, axis: [1, 0, 0])
        ball(head + hood.act([0, 0.133, -0.041]), [0.397, 0.234, 0.463], cloth, rotation: hood)
        turned(head + hood.act([0, 0.074, -0.031]), [0.406, 0.067, 0.455], .knuckle, .sand, rotation: hood)
    }
}
#endif
