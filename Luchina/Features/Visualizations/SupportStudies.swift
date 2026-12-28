#if DEBUG
import Foundation
import simd

private let up = V3(0, 1, 0)
private let east = V3(1, 0, 0)
private let front = V3(0, 0, 1)

private extension SceneDrawing {
    mutating func supportSurface(_ width: Float, _ depth: Float) {
        box([0, -0.074, 0], [width, 0.148, depth], .silver, radius: 0.069)
        contact([0, -0.148, 0], width: width + 0.17, depth: depth + 0.16)
    }

    mutating func directoryPerson(_ p: V3, _ shirt: SceneTint, scale: Float = 1) {
        let s = scale
        cylinder(p + up * (0.048 * s), radius: 0.238 * s, height: 0.096 * s, shirt)
        ball(p + up * (0.231 * s), [0.42, 0.427, 0.327] * s, shirt)
        ball(p + up * (0.53 * s), [0.3, 0.343, 0.31] * s, .skin)
        ball(p + V3(0, 0.645, -0.021) * s, [0.317, 0.154, 0.309] * s, .leather)
    }

    // The line measures the part of a path under review. It never acknowledges a message.
    mutating func supportLink(_ from: V3, _ to: V3, _ portion: Float, tint: SceneTint = .teal) {
        let end = from + (to - from) * max(0.002, portion)
        rod(from, to, radius: 0.023, .slate)
        rod(from, end, radius: 0.048, tint)
        ball(end, [0.124, 0.115, 0.124], .gold)
    }

    mutating func caseBook(_ p: V3, _ tint: SceneTint) {
        box(p + up * 0.054, [0.599, 0.108, 0.756], tint, radius: 0.041)
        box(p + [0.028, 0.061, 0], [0.56, 0.061, 0.724], .porcelain, radius: 0.018)
        box(p + up * 0.114, [0.601, 0.033, 0.755], tint, radius: 0.016)
        box(p + [-0.217, 0.135, 0], [0.025, 0.012, 0.721], .brass)
        box(p + [0.032, 0.137, -0.152], [0.313, 0.015, 0.093], .porcelain)
    }

    mutating func supportCar(_ p: V3) {
        box(p + up * 0.185, [0.998, 0.224, 0.491], .teal, radius: 0.094)
        box(p + up * 0.328, [0.61, 0.276, 0.44], .water, radius: 0.096)
        box(p + up * 0.463, [0.494, 0.045, 0.389], .teal, radius: 0.019)
        for s: Float in [-1, 1] {
            box(p + [0, 0.368, 0.215 * s], [0.036, 0.154, 0.027], .graphite)
            for x: Float in [-0.29, 0.29] {
                let hub = p + V3(x, 0.12, 0.234 * s)
                rod(hub - front * 0.051, hub + front * 0.051, radius: 0.119, .rubber)
                rod(hub, hub + front * (s * 0.058), radius: 0.052, .aluminum)
            }
        }
    }

    mutating func helpHouse(_ p: V3, roof: SceneTint) {
        box(p + up * 0.256, [0.843, 0.51, 0.683], .porcelain, radius: 0.027)
        for s: Float in [-1, 1] {
            box(p + [s * 0.221, 0.592, 0], [0.546, 0.097, 0.82], roof,
                radius: 0.02, rotation: simd_quatf(angle: -s * 0.461, axis: front))
            box(p + [s * 0.259, 0.308, 0.345], [0.139, 0.166, 0.028], .water)
        }
        box(p + [0, 0.179, 0.353], [0.186, 0.358, 0.055], .wood)
    }

    mutating func requestCloud(_ p: V3, value: Float) {
        let c = p + up * (value * 0.118)
        group(visible: value > 0.01) { d in
            d.box(c, [0.86, 0.458, 0.119], .porcelain, radius: 0.059)
            d.rod(c - up * 0.14, c - up * 0.32 - east * 0.146, radius: 0.06, .porcelain)
            for i in -1 ... 1 {
                d.group(visible: value > Float(i + 1) * 0.33) {
                    $0.ball(c + [Float(i) * 0.182, 0, 0.066], V3(repeating: 0.093), .blue)
                }
            }
        }
    }

    mutating func helpClock(_ p: V3, sweep: Float, r: Float = 0.43) {
        cylinder(p + up * 0.05, radius: r, height: 0.1, .graphite)
        cylinder(p + up * 0.1, radius: r * 0.89, height: 0.035, .porcelain)
        for i in 0 ..< 12 {
            let a = .pi * Float(i) / 6
            let c = p + V3(sin(a), 0, -cos(a)) * (r * 0.76)
            ball(c + up * 0.12, V3(repeating: r * 0.073), .slate)
        }
        for (i, a) in [sweep, sweep / 12 - 1.25].enumerated() {
            let c = p + up * (0.145 + Float(i) * 0.019)
            rod(c, c + V3(sin(a), 0, -cos(a)) * (r * (i == 0 ? 0.65 : 0.425)), radius: 0.025, i == 0 ? .clay : .blue)
        }
    }

    mutating func helpShield(_ p: V3) {
        box(p + up * 0.063, [0.56, 0.116, 0.443], .blue, radius: 0.056)
        for s: Float in [-1, 1] {
            rod(p + [s * 0.215, 0.061, 0.159], p + [0, 0.061, 0.361], radius: 0.065, .blue)
        }
        cylinder(p + up * 0.129, radius: 0.117, height: 0.04, .gold)
    }
}

extension SceneDrawing {
    mutating func quietRequest(_ t: Float, alternate: Bool) {
        supportSurface(3.08, 1.725)
        directoryPerson([-0.65, 0, 0.24], .teal, scale: 1.47)
        directoryPerson([-0.035, 0, 0.39], .amber, scale: 0.89)
        requestCloud([-0.39, 1.426, 0.36], value: phase(t, 0.06, 0.54))
        // Both examples stop at the request. No lift, response or permission is shown.
        group(visible: alternate) { d in
            let p = V3(0.839, 0.26, -0.17)
            d.box(p, [0.916, 0.526, 0.334], .porcelain, radius: 0.063)
            d.box(p + front * 0.18, [0.338, 0.102, 0.038], .clay)
            d.box(p + front * 0.18, [0.102, 0.338, 0.038], .clay)
        }
        group(visible: !alternate) { d in
            d.ball([0.923, 0.169, 0.274], [0.337, 0.337, 0.337], .amber)
            d.caseBook([0.543, 0, -0.355], .blue)
        }
        supportLink([-0.56, 0.025, -0.449], [0.159, 0.025, -0.449], phase(t, 0.46, 0.91), tint: .amber)
    }

    mutating func dailyRhythm(_ t: Float) {
        supportSurface(3.886, 2.83)
        let sweep = 4 * Float.pi * t
        helpClock(.zero, sweep: sweep, r: 0.669)
        let marker = V3(0.889 * sin(sweep), 0.089, -0.847 * cos(sweep))
        ball(marker, V3(repeating: 0.167), .amber)
        cylinder([-1.304, 0.03, -0.54], radius: 0.465, height: 0.065, .porcelain)
        for i in 0 ... 3 {
            let a = Float(i) * 1.571
            ball([-1.304 + sin(a) * 0.171, 0.14, -0.54 + cos(a) * 0.17], [0.251, 0.157, 0.212],
                 i.isMultiple(of: 2) ? .wood : .sage)
        }
        cylinder([-1.341, 0.237, 0.572], radius: 0.213, height: 0.474, .sky)
        cylinder([-1.341, 0.483, 0.572], radius: 0.183, height: 0.027, .water)
        caseBook([1.365, 0, 0.614], .teal)
        box([1.344, 0.08, -0.567], [0.871, 0.156, 0.773], .fabric, radius: 0.07)
        ball([1.34, 0.214, -0.801], [0.795, 0.201, 0.255], .porcelain)
    }

    mutating func privateRecall(_ t: Float, alternate: Bool) {
        supportSurface(4.76, 2.81)
        brightCoat([-1.565, 0, -0.48], spread: 0.82)
        supportCar([0, 0, -0.64])
        helpHouse([1.546, 0, -0.636], roof: .slate)
        for i in 0 ..< 11 {
            let height = 0.127 + 0.38 * abs(sin(Float(i) * 0.9))
            box([-1.985 + Float(i) * 0.084, 0.04, 0.656], [0.05, 0.079, height], .blue)
        }
        for i in 0 ... 3 {
            let x: Float = i == 0 ? -1.57 : (Float(i) - 2) * 1.547
            let c = V3(x, 0.032, i == 0 ? 1.046 : 0.115)
            let h = phase(t, Float(i) * 0.19, Float(i + 1) * 0.19)
            box(c + east * (0.425 * h - 0.425), [0.012 + 0.85 * h, 0.061, 0.069], .amber)
        }
        group(visible: alternate && t > 0.776) { $0.receiver([1.536, 0, 0.664], .teal) }
    }

    mutating func visibleHands(_ t: Float) {
        supportSurface(3.89, 3.036)
        box([0, 0.371, -1.432], [3.856, 0.742, 0.121], .porcelain)
        box([-1.153, 0.385, -1.357], [0.831, 0.766, 0.083], .wood)
        box([1.094, 0.462, -1.352], [0.983, 0.405, 0.078], .sky)
        box([1.094, 0.462, -1.301], [0.063, 0.409, 0.046], .slate)
        // The person is already on the floor. Only the inspection marks move.
        let frame = simd_quatf(angle: -.pi / 2, axis: up) * simd_quatf(angle: .pi / 2, axis: east)
        let hip = V3(0.067, 0.211, 0.107)
        recoveryTorso(hip, frame, .teal)
        let head = hip + frame.act([0, 0.956, -0.009])
        rod(hip - east * 0.676, head, radius: 0.084, .skin)
        face(at: head, look: frame, tiedHair: false)
        contact(hip - up * 0.211 - east * 0.341, width: 1.36, depth: 0.64, strength: 0.21)
        for s: Float in [-1, 1] {
            let knee = hip + [0.56, -0.103, 0.18 * s]
            let ankle = hip + [1.117, -0.073, 0.229 * s]
            recoveryLeg(hip + front * (0.141 * s), knee, ankle)
            ball(ankle + [0.079, -0.046, 0], [0.355, 0.184, 0.173], .rubber)
            let elbow = hip + [-0.672, -0.108, 0.691 * s]
            let wrist = hip + [-1.046, -0.17, 0.662 * s]
            limb(hip + [-0.604, 0, 0.274 * s], elbow, width: 0.191, overlap: 0.119, profile: .sleeve, tint: .teal)
            limb(elbow, wrist, width: 0.122, overlap: 0.078, profile: .forearm, tint: .skin)
            fingers(wrist: wrist, forward: -east, palm: -up, side: s, flex: 0.09)
            contact(wrist - east * 0.081 - up * wrist.y, width: 0.427, depth: 0.214)
            let start: Float = s < 0 ? 0.031 : 0.387
            let reach = phase(t, start, start + 0.541)
            let p = wrist + [-0.339, -0.013, 0.227 * s]
            box(p + east * (0.241 * reach), [0.016 + 0.482 * reach, 0.055, 0.061], .amber)
            box(p - front * (s * reach * 0.218), [0.061, 0.056, 0.014 + reach * 0.436], .amber)
            ball(p + east * (0.482 * reach) + up * 0.022, [0.119, 0.102, 0.119], .amber)
        }
    }

    mutating func publicDestination(_ t: Float, alternate: Bool) {
        supportSurface(4.15, 2.776)
        let x: Float = alternate ? 1.012 : -1.012
        for s: Float in [-1, 1] {
            let c = V3(s * 1.012, 0, -0.79)
            box(c + up * 0.514, [1.263, 1.032, 0.736], .porcelain, radius: 0.048)
            for a: Float in [-1, 1] {
                for row in 0 ... 2 {
                    box(c + [a * 0.414, 0.207 + Float(row) * 0.301, 0.377], [0.206, 0.189, 0.032], .water)
                }
            }
            box(c + [0, 0.238, 0.383], [0.358, 0.476, 0.061], .slate)
            if s < 0 {
                box(c + [0, 0.77, 0.394], [0.337, 0.093, 0.042], .clay)
                box(c + [0, 0.77, 0.394], [0.093, 0.337, 0.042], .clay)
            } else {
                box(c + [0, 0.59, 0.505], [0.629, 0.086, 0.359], .amber)
                for i in -1 ... 1 { ball(c + [Float(i) * 0.144, 0.841, 0.395], V3(repeating: 0.083), .gold) }
            }
        }
        let from = V3(0, 0.041, 0.982)
        let to = V3(x, 0.041, -0.151)
        let f = phase(t, 0.029, 0.711)
        supportLink(from, to, f)
        directoryPerson(from + (to - from) * f, .clay, scale: 0.762)
        group(visible: t > 0.73) { $0.receiver([x * 1.25, 0, 0.578], .blue) }
    }

    mutating func effectsCase(_ t: Float) {
        supportSurface(4.94, 3.09)
        let base = V3(-0.956 + 1.904 * phase(t, 0.633, 0.945), 0, 0)
        box(base + up * 0.063, [1.938, 0.126, 1.655], .leather, radius: 0.046)
        for s: Float in [-1, 1] {
            box(base + east * (s * 0.93) + up * 0.25, [0.078, 0.5, 1.657], .leather)
            box(base + front * (s * 0.79) + up * 0.25, [1.792, 0.5, 0.078], .leather)
        }
        // A folded garment and a notebook share the translation only after landing.
        let drop = 1 - phase(t, 0.064, 0.353)
        for i in 0 ... 2 {
            box(base + [-0.374, 0.184 + Float(i) * 0.108 + drop * 1.235, 0],
                [0.893, 0.116, 1.177], i == 1 ? .fabric : .teal, radius: 0.049)
        }
        caseBook(base + [0.519, 0.126 + 1.17 * (1 - phase(t, 0.278, 0.601)), 0.07], .blue)
        helpShield([1.007, 0, -1.298])
        contact([base.x, 0, 0], width: 2.13, depth: 1.834)
    }
}

extension SceneDrawing {
    // The bottom of each phone stays on the desk. A second device is optional.
    mutating func secondLine(_ t: Float, alternate: Bool) {
        supportSurface(4.59, 2.912)
        let a = V3(-1.328, 0, 0)
        let b = V3(1.328, 0, 0)
        trailPhone(a)
        group(visible: !alternate) { $0.trailPhone(b) }
        group(visible: alternate) { $0.helpClock(b, sweep: phase(t, 0.07, 0.44) * 3.8, r: 0.566) }
        let end: Float = alternate ? 0.46 : 0.99
        group(visible: t < end) { d in
            d.receiver(a + up * 0.227, .clay)
            // The first caller is still on the line while the check runs on the other device.
            for i in -3 ... 3 {
                let x = Float(i) * 0.103
                let length = 0.049 + abs(sin(4 * .pi * t + Float(i))) * 0.26
                d.box(a + [x, 0.253, -0.534], [0.069, 0.041, length], .clay)
            }
        }
        let check = phase(t, alternate ? 0.49 : 0.09, 0.83)
        let phone = alternate ? a : b
        group(visible: check > 0) { d in
            d.reportItem(.identity, phone + [0, 0.226, -0.442])
            d.receiver(phone + [0, 0.229, 0.43], .teal)
            d.box(phone + [0.36 * (check - 1), 0.254, 0.048], [0.019 + 0.72 * check, 0.054, 0.064], .teal)
        }
        helpShield([0, 0, 0.861])
    }

    mutating func policeLine(_ t: Float, alternate: Bool) {
        supportSurface(4.32, 2.827)
        let first = V3(-1.288, 0, 0)
        let second = V3(0.14, 0, 0)
        trailPhone(first)
        group(visible: !alternate) { $0.trailPhone(second) }
        group(visible: !alternate || t < 0.37) { $0.receiver(first + up * 0.23, .clay) }
        let f = phase(t, alternate ? 0.386 : 0.04, 0.877)
        let start = (alternate ? first : second) + V3(0, 0.24, -0.18)
        group(visible: f > 0) { d in
            d.receiver(start + front * 0.528, .blue)
            d.supportLink(start, [1.326, 0.24, -0.177], f, tint: .blue)
        }
        helpShield([1.581, 0, -0.177])
    }

    mutating func callNotes(_ t: Float) {
        supportSurface(4.462, 2.944)
        trailPhone([-1.372, 0, 0])
        let photo = V3(-1.366, 0.268, -0.374)
        for i in 0 ... 1 {
            box([-1.384 + 0.11 * Float(i), 0.266, 0.19 + 0.333 * Float(i)], [0.678, 0.071, 0.207], i == 0 ? .teal : .blue, radius: 0.033)
        }
        group(visible: t < 0.69) { $0.box(photo, [0.839, 0.073, 0.57], .slate, radius: 0.027) }
        let f = phase(t, 0.069, 0.608)
        let copy = photo + V3(2.868 * f, 0.519 * sin(.pi * f) - 0.229 * f, 0.168 * f)
        box(copy, [0.839, 0.077, 0.57], .slate, radius: 0.024)
        for s: Float in [-1, 1] {
            box(copy + front * (s * 0.25), [0.832, 0.095, 0.061], .porcelain)
            box(copy + east * (s * 0.39), [0.061, 0.095, 0.566], .porcelain)
        }
        box([0.129, 0.092, 0], [1.292, 0.181, 2.231], .sand, radius: 0.047)
        box([0.129, 0.188, 0], [1.151, 0.033, 2.102], .porcelain)
        box([0.129, 0.238, -1.008], [0.536, 0.091, 0.21], .aluminum, radius: 0.039)
        for i in 0 ... 5 {
            let start = Float(i) * 0.103 + 0.308
            let w = 0.04 + phase(t, start, start + 0.143) * (i == 3 ? 0.514 : 0.877)
            box([-0.324 + w / 2, 0.219, -0.677 + Float(i) * 0.288], [w, 0.026, 0.067], i < 2 ? .blue : .slate)
        }
        helpClock([1.51, 0, 0.742], sweep: 1.06, r: 0.383)
    }

    mutating func recordingNotice(_ t: Float, alternate: Bool) {
        supportSurface(4.73, 2.916)
        for x: Float in [-1.47, 1.47] {
            trailPhone([x, 0, 0])
            receiver([x, 0.231, 0.382], .graphite)
            for i in 0 ... 2 {
                let step = Float(i) * 0.132
                group(visible: !alternate && t > 0.086 + step) {
                    $0.trailSound([x, 0.279, -0.364], radius: 0.127 + step, side: x < 0 ? 1 : -1, tint: .clay)
                }
            }
        }
        // Independent recorder. The phone feature, where available, notifies both ends.
        box([0, 0.169, 0.225], [0.816, 0.339, 1.501], .graphite, radius: 0.088)
        box([0, 0.362, -0.047], [0.658, 0.061, 0.421], .sky, radius: 0.027)
        for x: Float in [-0.199, 0.199] {
            rod([x, 0.171, -0.488], [x, 0.171, -0.906], radius: 0.161, .aluminum)
            for i in 0 ... 3 {
                box([x, 0.332, -0.598 - Float(i) * 0.084], [0.213, 0.018, 0.024], .ink)
            }
        }
        cylinder([0, 0.361, 0.583], radius: 0.147, height: 0.055, .clay)
        for i in 0 ... 6 {
            let length = 0.037 + abs(sin(5 * .pi * t + Float(i))) * 0.27
            box([Float(i - 3) * 0.083, 0.41, -0.047], [0.049, 0.035, length], .graphite)
        }
    }

    mutating func limitedCircle(_ t: Float) {
        supportSurface(4.53, 3.205)
        directoryPerson([-1.44, 0, 0.562], .teal)
        directoryPerson([-1.44, 0, -0.696], .amber)
        helpShield([0.395, 0, -0.035])
        supportLink([-1.44, 0.036, 0.562], [-1.44, 0.036, -0.696], phase(t, 0.019, 0.371))
        supportLink([-1.44, 0.036, 0.562], [0.395, 0.036, -0.035], phase(t, 0.446, 0.947), tint: .blue)
        // No path enters the wider address book.
        box([1.446, 0.073, 0], [1.219, 0.145, 2.818], .fabric, radius: 0.046)
        for i in -1 ... 1 {
            let p = V3(1.247, 0.151, 0.841 * Float(i))
            reportItem(.identity, p)
            box(p + east * 0.438 + up * 0.037, [0.371, 0.074, 0.073], .porcelain)
        }
    }

    mutating func restrictedLink(_ t: Float, alternate: Bool) {
        supportSurface(4.532, 3.459)
        directoryPerson(.zero, .teal)
        for s: Float in [-1, 1] {
            for z: Float in [-1, 1] {
                let end = V3(s * 1.568, 0.043, z * 1.054)
                let affected = z > 0 && s < 0
                let p = phase(t, 0.112, 0.822)
                let open = affected ? 1 - 0.648 * p : 1
                rod(up * 0.042, end * open, radius: 0.051, .teal)
                if affected {
                    let c = end * 0.564
                    group(visible: alternate && p > 0) {
                        $0.box(c + up * (0.357 * p), [0.097, 0.001 + 0.716 * p, 0.705], .clay)
                    }
                    group(visible: !alternate && p > 0) {
                        $0.requestCloud(c + up * 0.412, value: p)
                    }
                }
            }
        }
        helpHouse([-1.568, 0, -1.054], roof: .blue)
        directoryPerson([-1.568, 0, 1.054], .amber)
        caseBook([1.568, 0, 1.054], .blue)
        box([1.568, 0.259, -1.054], [0.884, 0.518, 0.298], .leather, radius: 0.058)
        rod([1.37, 0.58, -1.054], [1.757, 0.58, -1.054], radius: 0.065, .graphite)
    }

    mutating func supportChoices(_ t: Float, alternate: Bool) {
        supportSurface(4.63, 3.01)
        let base = V3(0, 0.038, 0.99)
        directoryPerson(base, .teal)
        let friend = V3(-1.652, 0.039, -0.858)
        let home = V3(0, 0.037, -0.858)
        let service = V3(1.652, 0.038, -0.858)
        directoryPerson(friend, .amber)
        helpHouse(home, roof: .sage)
        box(service + up * 0.237, [1.125, 0.478, 0.781], .porcelain, radius: 0.05)
        reportItem(.injury, service + up * 0.477)
        // The service is an independent option, even at the start of the review.
        for (i, p) in [friend, home, service].enumerated() {
            let start = 0.02 + Float(i) * 0.282
            let active = alternate ? i == 2 : i != 2
            supportLink(base, p, active ? phase(t, alternate ? 0.052 : start, alternate ? 0.736 : start + 0.321) : 0)
        }
    }

    mutating func lateSymptoms(_ t: Float, alternate: Bool) {
        supportSurface(4.445, 2.664)
        // No duration has a safe colour or a countdown. The help sign moves with the symptom.
        helpClock([-1.55, 0, -0.678], sweep: 3.74, r: 0.398)
        for i in 1 ... 3 {
            let p = V3(-1.55 + Float(i) * 1.032, 0, -0.662)
            box(p + up * 0.098, [0.774, 0.19, 0.782], .porcelain, radius: 0.038)
            box(p + [0, 0.204, -0.292], [0.768, 0.026, 0.166], .clay)
            for k in 0 ..< (i * 3) {
                let offset = V3(Float(k % 3 - 1) * 0.194, 0.209, Float(k / 3) * 0.148 - 0.08)
                box(p + offset, [0.132, 0.033, 0.091], .slate)
            }
        }
        rod([-1.651, 0.084, 0.444], [1.647, 0.084, 0.444], radius: 0.036, .slate)
        group(visible: alternate) { d in
            d.caseBook([-1.594, 0, 0.667], .blue)
            d.reportItem(.injury, [-1.552, 0.142, 0.766])
        }
        let x = -0.948 + phase(t, 0.031, 0.949) * 2.53
        cylinder([x, 0.131, 0.445], radius: 0.174, height: 0.188, .amber)
        reportItem(.injury, [x, 0.011, 0.992])
    }

    mutating func listeningPause(_ t: Float, alternate: Bool) {
        observerFloor(3.746, 2.213)
        let nod = phase(t, 0.083, 0.253) - phase(t, 0.26, 0.438)
        let answer = alternate ? 0 : phase(t, 0.584, 0.885)
        let listener = Mannequin.seated(-0.795, 0.988, 0.06, 0.035 + 0.258 * nod)
        let speaker = Mannequin.seated(0.795, -0.947, 0.045, 0.246 - 0.22 * answer)
        observerBody(listener, turn: 0.238)
        restingHands(listener)
        observerBody(speaker, turn: 0.314 - 0.506 * answer)
        restingHands(speaker)
        speech(listener, turn: 0.238, amount: syllable(t, 0.053))
        speech(speaker, turn: 0.314 - 0.506 * answer, amount: alternate ? 0 : syllable(t, 0.697))
    }

    mutating func offerChoices(_ t: Float, alternate: Bool) {
        supportSurface(4.712, 2.735)
        directoryPerson([0, 0, 0.896], .teal)
        requestCloud([0.02, 0.977, 0.768], value: phase(t, 0, 0.282))
        directoryPerson([-1.627, 0, -0.631], .amber, scale: 0.69)
        supportCar([0, 0, -0.631])
        directoryPerson([1.364, 0, -0.631], .teal, scale: 0.82)
        directoryPerson([1.865, 0, -0.631], .blue, scale: 0.82)
        for i in -1 ... 1 {
            let span = 0.286 + 0.161 * Float(i + 1)
            let show = alternate ? i == 1 : i != 1
            supportLink([0, 0.026, 0.87], [1.628 * Float(i), 0.026, -0.631],
                        show ? phase(t, span, span + 0.295) : 0, tint: .amber)
        }
    }

    mutating func supportRemains(_ t: Float, alternate: Bool) {
        supportSurface(4.117, 2.641)
        helpHouse([-1.131, 0, -0.553], roof: .blue)
        directoryPerson([1.269, 0, -0.47], .teal)
        let pause = phase(t, 0.018, 0.372) - phase(t, 0.548, 0.937)
        let x: Float = -1.131 + (alternate ? 1.314 * pause : 0)
        directoryPerson([x, 0, 0.637], .amber)
        // A possible contact, not a delivery trail.
        supportLink([x, 0.041, 0.624], [1.269, 0.041, -0.47], 1)
        let r = 0.334 + 0.312 * phase(t, 0.091, 0.865)
        for s: Float in [-1, 1] { trailSound([1.269, 0.053, -0.47], radius: r, side: s, tint: .teal) }
    }

    mutating func imageFingerprint(_ t: Float) {
        supportSurface(4.977, 3.204)
        trailPhone([-1.592, 0, 0])
        // The tile is opaque and never leaves the screen. Only a symbolic pattern travels.
        box([-1.59, 0.285, -0.184], [0.915, 0.114, 0.958], .ink, radius: 0.052)
        let f = phase(t, 0.195, 0.846)
        let c = V3(-1.594 + f * 3.177, 0.391 + 0.428 * sin(.pi * f) - 0.117 * f, -0.184 - 0.589 * f)
        box(c, [0.75, 0.046, 0.535], .porcelain, radius: 0.019)
        for i in 0 ... 6 {
            let length: Float = i.isMultiple(of: 3) ? 0.374 : 0.217
            box(c + [0.085 * Float(i - 3), 0.045, 0], [0.043, 0.046, length], .blue)
        }
        for z: Float in [-0.772, 0.772] {
            let center = V3(1.589, 0.112, z)
            box(center, [1.373, 0.224, 1.219], .porcelain, radius: 0.071)
            box(center - front * 0.496 + up * 0.122, [1.26, 0.025, 0.113], z < 0 ? .teal : .slate)
        }
        caseBook([-0.038, 0, 0.719], .blue)
        for i in -1 ... 1 {
            ball([0.03 + Float(i) * 0.093, 0.148, 0.816], V3(repeating: 0.047), .porcelain)
        }
    }

    mutating func otherDevice(_ t: Float) {
        supportSurface(4.286, 2.942)
        for s: Float in [-1, 1] { trailPhone([1.142 * s, 0, 0]) }
        let angle = 0.266 * sin(.pi * phase(t, 0, 0.665))
        let look = simd_quatf(angle: angle, axis: up)
        let p = V3(-1.142, 0.987, -0.374)
        ball(p, [0.837, 0.411, 0.414], .porcelain, rotation: look)
        ball(p + look.act([0, -0.101, 0.124]), [0.263, 0.249, 0.123], .graphite, rotation: look)
        group(visible: t > 0.337) { d in
            let c = V3(1.142, 0.226, -0.272)
            d.reportItem(.identity, c)
            d.receiver(c + front * (0.354 + 0.398 * phase(t, 0.34, 0.896)), .teal)
        }
    }
}
#endif
