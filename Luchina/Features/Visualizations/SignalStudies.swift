import Foundation
import simd

private let up = V3(0, 1, 0)
private let along = V3(1, 0, 0)
private let across = V3(0, 0, 1)

extension SceneDrawing {
    private func cycle(_ t: Float) -> Float { t - floor(t) }

    private mutating func trailPin(_ p: V3, _ tint: SceneTint) {
        cylinder(p + up * 0.044, radius: 0.147, height: 0.088, tint)
        cylinder(p + up * 0.093, radius: 0.061, height: 0.013, .porcelain)
        for s: Float in [-1, 1] { rod(p + [0.093 * s, 0.04, 0.083], p + [0, 0.041, 0.248], radius: 0.044, tint) }
    }

    mutating func trailPhone(_ p: V3, bars: Int = 3) {
        box(p + up * 0.101, [1.24, 0.202, 2.365], .graphite, radius: 0.097)
        box(p + up * 0.206, [1.115, 0.036, 2.19], .sky, radius: 0.014)
        box(p + [0, 0.228, -1.029], [0.282, 0.02, 0.054], .ink, radius: 0.009)
        for j in 0 ..< 3 {
            let h = 0.071 + Float(j) * 0.044
            group(visible: j < bars) {
                $0.box(p + [0.277 + Float(j) * 0.083, 0.233, -0.83 - h / 2], [0.056, 0.026, h], .graphite)
            }
        }
        box(p + [0, 0.238, 0.982], [0.423, 0.019, 0.038], .graphite)
    }

    mutating func receiver(_ p: V3, _ tint: SceneTint) {
        rod(p + [-0.219, 0.061, -0.064], p + [0.219, 0.061, -0.064], radius: 0.061, tint)
        for s: Float in [-1, 1] {
            rod(p + [0.215 * s, 0.061, -0.064], p + [0.257 * s, 0.061, 0.062], radius: 0.07, tint)
            box(p + [0.257 * s, 0.066, 0.099], [0.188, 0.132, 0.121], tint, radius: 0.043)
        }
    }

    enum ReportItem { case identity, place, incident, injury, party, number }

    mutating func reportItem(_ item: ReportItem, _ p: V3) {
        switch item {
        case .identity, .party:
            for i in (item == .identity ? 0 ... 0 : -1 ... 1) {
                let x = Float(i) * 0.174
                let scale: Float = i == 1 ? 0.73 : 1
                ball(p + [x, 0.102 * scale, -0.053 * scale], V3(0.145, 0.172, 0.145) * scale, .blue)
                ball(p + [x, 0.052, 0.089], [0.198, 0.109, 0.139], .blue)
            }
        case .place:
            trailPin(p, .teal)
        case .incident:
            let pts = [V3(-0.164, 0.037, 0.127), V3(0, 0.037, -0.173), V3(0.164, 0.037, 0.127)]
            for i in 0 ..< 3 { rod(p + pts[i], p + pts[(i + 1) % 3], radius: 0.034, .clay) }
            box(p + [0, 0.044, 0.009], [0.045, 0.053, 0.109], .ink)
        case .injury:
            for i in 0 ... 1 {
                box(p + up * 0.042, [0.319, 0.084, 0.102], .clay, radius: 0.016, rotation: trailHeading(Float(i) * .pi / 2))
            }
        case .number:
            receiver(p, .graphite)
        }
    }

    private mutating func reportSheet(_ items: [ReportItem], at p: V3, t: Float) {
        box(p - up * 0.059, [1.83, 0.118, 2.47], .porcelain, radius: 0.05)
        box(p - across * 1.152, [0.854, 0.121, 0.186], .slate, radius: 0.046)
        for (i, item) in items.enumerated() {
            let start = Float(i) * 0.154
            let width = 0.071 + 0.699 * phase(t, start, start + 0.14)
            let row = p + across * (Float(i) * 0.427 - 0.84)
            group(visible: t >= start) { d in
                d.reportItem(item, row - along * 0.464)
                d.box(row + along * (0.014 + width / 2) + up * 0.028, [width, 0.056, 0.102], .blue, radius: 0.02)
            }
        }
    }

    mutating func trailSound(_ p: V3, radius r: Float, side: Float, tint: SceneTint) {
        func point(_ i: Int) -> V3 {
            let a = 0.115 * Float(i)
            return p + V3(side * cos(a), 0, sin(a)) * r
        }
        for i in -4 ..< 4 { rod(point(i), point(i + 1), radius: 0.029, tint) }
    }

    mutating func brightCloth(_ p: V3, spread: Float) {
        box(p + up * 0.017, [0.48, 0.034, 0.86], .clay, radius: 0.012)
        let hinge = p + V3(0.24, 0.037, 0)
        let q = simd_quatf(angle: 3.05 * (1 - spread), axis: across)
        box(hinge + q.act([0.24, 0, 0]), [0.48, 0.03, 0.86], .clay, radius: 0.012, rotation: q)
        for z: Float in [-0.39, 0.39] {
            box(p + V3(0, 0.036, z), [0.47, 0.008, 0.05], .gold)
            box(hinge + q.act([0.24, 0.016, z]), [0.47, 0.008, 0.05], .gold, rotation: q)
        }
    }

    mutating func brightCoat(_ p: V3, spread: Float) {
        box(p + up * 0.038, [0.475, 0.076, 0.721], .clay, radius: 0.036)
        box(p + up * 0.082, [0.034, 0.021, 0.719], .gold)
        ball(p - across * 0.36 + up * 0.072, [0.331, 0.139, 0.295], .clay)
        for s: Float in [-1, 1] {
            let shoulder = p + [0.196 * s, 0.088, -0.243]
            let cuff = shoulder + V3(s * sin(spread * 1.32), 0, cos(spread * 1.32)) * 0.474
            rod(shoulder, cuff, radius: 0.091, .clay)
            rod(cuff - (cuff - shoulder) * 0.148, cuff, radius: 0.094, .gold)
        }
    }
}

extension SceneDrawing {
    mutating func trailDistance(_ t: Float, alternate: Bool) {
        campPlot()
        box([-1.53, 0.016, 0], [0.39, 0.032, 3.051], .sand)
        trailWalker([-1.53, 0.032, -0.44], 0.76, .blue, yaw: 1.19)
        trailWalker([-0.34, 0, 0.06], 0.827, .amber, yaw: -0.61, look: -t * 0.8)
        campFir([1.53, 0, -0.93], 1.47)
        campFir([0.41, 0, -1.12], 0.85)
        let x: Float = -0.34 + (alternate ? 2.07 * phase(t, 0, 0.93) : 0)
        campMeasure([-1.53, 0.079, 0.94], [x, 0.079, 0.94], across, 0.17 + 0.83 * phase(t, 0, 0.39))
        group(visible: alternate) { d in
            for j in 1 ... 8 {
                let step = -0.34 + 0.231 * Float(j)
                d.group(visible: x >= step) {
                    $0.ball([step, 0.019, j.isMultiple(of: 2) ? 0 : 0.159], [0.15, 0.038, 0.084], .slate)
                }
            }
            d.trailPin([x, 0.04, 0.086], .clay)
        }
    }

    mutating func trailContact(_ t: Float, alternate: Bool) {
        campPlot(.sand, width: 4.56)
        let cut = alternate && t >= 0.301
        trailPhone([-1.412, 0, 0], bars: cut ? 0 : 3)
        receiver([-1.412, 0.232, 0.435], .blue)
        trailWalker([-1.412, 0.225, -0.318], 0.878, .teal, look: 0.62 * t)
        let progress = alternate ? min(0.301, t) : t
        reportSheet([.identity, .number, .place, .party, .injury], at: [0.718, 0.139, 0], t: progress)
        group(visible: cut) { d in
            d.rod([-1.831, 0.451, 0.12], [-1.028, 0.451, 0.662], radius: 0.049, .clay)
        }
    }

    mutating func trailBearing(_ t: Float, alternate: Bool) {
        campPlot(.sand, width: 4.86, depth: 3.45)
        let q = trailHeading(-0.995 * (1 - phase(t, 0.06, 0.85)))
        let p = V3(-0.349, 0.059, 0.084)
        box(p, [2.25, 0.087, 2.019], .porcelain, radius: 0.024, rotation: q)
        let rock = V3(-0.753, 0.049, -0.59)
        let tree = V3(0.735, 0.049, -0.624)
        campFir(p + q.act(tree), 0.447)
        ball(p + q.act(rock), [0.356, 0.384, 0.29], .slate)
        ball(p + rock * 2.34, [0.71, 0.901, 0.561], .slate)
        group(visible: !alternate) { $0.campFir(p + tree * 2.34 - up * 0.174, 1.387) }
        trailWalker(p + up * 0.044, 0.774, .amber, yaw: 2.98, look: 1.3 * t - 0.6)
        for v in [tree, rock] {
            rod(p + up * 0.069, p + q.act(v) + up * 0.022, radius: 0.019, .teal)
        }
        let dial = V3(1.611, 0.117, 0.45)
        cylinder(dial, radius: 0.596, height: 0.234, .graphite)
        cylinder(dial + up * 0.127, radius: 0.513, height: 0.047, .sand)
        for i in 0 ..< 12 {
            let mark = trailHeading(Float(i) * .pi / 6)
            box(dial + mark.act([0, 0.162, 0.438]), [0.029, 0.024, 0.101], .ink, rotation: mark)
        }
        for s: Float in [-1, 1] {
            rod(dial + up * 0.193, dial + [0, 0.193, s * 0.382], radius: 0.055, s < 0 ? .clay : .blue)
        }
        cylinder(dial + up * 0.205, radius: 0.073, height: 0.139, .brass)
    }

    mutating func trailDrop(_ t: Float) {
        campPlot(.slate)
        box([-0.676, 0.607, 0], [3.062, 1.214, 3.07], .sage, radius: 0.104)
        trailWalker([-1.663, 1.214, 0.848], 0.911, .amber, yaw: 1.76, look: 0.82 * t)
        for j in 0 ..< 9 {
            let x = -1.913 + Float(j) * 0.311
            campFir([x, 1.214, -1.003 + 0.18 * sin(Float(j) * 2)], 0.74 + 0.28 * cos(Float(j) * 3))
        }
        for i in 0 ..< 13 {
            let x = -2.073 + Float(i) * 0.232
            ball([x, 1.212, 0.229 * sin(2.2 * x)], [0.538, 0.127, 0.635], .water)
        }
        ball([1.476, 0.016, 0.159], [1.487, 0.149, 1.613], .blue)
        for j in 0 ..< 18 {
            let u = 4.242 * cycle(t * 1.74 + Float(j) / 18)
            let x = min(0.861, u - 2.173)
            let fall = max(0, u - 3.034)
            let z = sin(2.2 * x) * 0.229 + (Float(j % 3) - 1) * 0.163
            let p = V3(x + 0.464 * fall, 1.289 - 0.804 * fall * fall, z)
            ball(p, [0.186, 0.085 + 0.154 * fall, 0.126], .porcelain)
        }
    }

    mutating func trailWarmth(_ t: Float, alternate: Bool) {
        campPlot(.silver)
        let p = V3(-0.36, 0, -0.25)
        campFir([-1.734, 0, -0.616], 1.784)
        group(visible: !alternate) { $0.heatTent(p, scale: 1.172, opening: 1) }
        box(p + [0, 0.067, 0.073], [0.893, 0.064, 0.18 + 1.251 * phase(t, 0, 0.65)], .amber, radius: 0.029)
        trailWalker(p + up * 0.099, 1.041, .blue, look: t * 0.395)
        group(visible: alternate) { d in
            let sheet = V3(1.41, 0.087, 0.312)
            d.box(sheet, [1.179, 0.165, 1.797], .porcelain, radius: 0.062)
            d.campTent(sheet + up * 0.085, 0.61)
            for i in 0 ..< 3 {
                d.box(sheet + [0, 0.106, 0.543 + 0.114 * Float(i)], [0.886, 0.043, 0.042], .slate)
            }
        }
    }

    mutating func trailReply(_ t: Float, alternate: Bool) {
        campPlot()
        let answer = phase(t, 0.28, 0.44), call = 1 - phase(t, 0.42, 0.6)
        func hiker(_ look: ScenePerson.Look, _ height: Float, at place: V3, yaw: Float, tint: SceneTint, weight: Float, to other: V3) -> ScenePerson {
            var person = ScenePerson(look, .stand(lean: 0.05, weight: weight), at: place, yaw: yaw, scale: 0.6 * height,
                                     shirt: tint, gear: [.hat: tint, .backpack: .slate])
            person.pose.gaze = other
            return person
        }
        let places = [V3(-1.57, 0, -0.26), V3(1.769, 0, -0.23)]
        var near = hiker(.second, 1.126, at: places[0], yaw: 1.441, tint: .amber, weight: 0.8 - 1.2 * phase(t, 0.1, 0.34), to: places[1] + [0, 0.9, 0])
        var far = hiker(.helper, 0.941, at: places[1], yaw: -1.489, tint: .blue, weight: -0.6 + 1.2 * phase(t, 0.4, 0.62), to: places[0] + [0, 1, 0])
        far.cup(.left, amount: call)
        far.cup(.right, amount: call)
        far.expression = .mix(.calm, .speech, call)
        let head = near.joints, front = head.turn("head"), mouth = head.position("head") + front.act(V3(0, -0.035, 0.125) * near.scale)
        if alternate {
            near.cup(.left, amount: answer)
            near.cup(.right, amount: answer)
            near.expression = .mix(.calm, .speech, answer)
        } else {
            near.touch(.right, mouth + front.act(V3(-0.025, 0, 0.03) * near.scale), fingers: front.act([1, 0.35, 0.1]), palm: front.act([0.1, 0.2, -1]),
                       elbow: front.act([-1, -1, 0]), curl: [0.5, 0.9, 1, 1, 1, 0, 0, 0], amount: answer)
        }
        person(near, floor: 0)
        person(far, floor: 0)
        group(visible: !alternate) { d in
            let hand = near.pose.right
            d.box(hand.wrist + (hand.fingers * 0.095 + hand.palm * 0.036) * near.scale, V3(0.03, 0.034, 0.066) * near.scale, .gold,
                  radius: 0.006, rotation: simd_quatf(from: [0, 0, 1], to: hand.palm))
        }
        brightCloth([-0.799, 0, 0.92], spread: phase(t, 0.02, 0.51))
        trailSound([1.64, 0.811, -0.257], radius: 0.09 + 2.87 * phase(t, 0.01, 0.435), side: -1, tint: .blue)
        group(visible: t >= 0.445) { d in
            let radius = 0.19 + (alternate ? 1.13 : 2.713) * phase(t, 0.445, 0.971)
            d.trailSound([-1.461, 0.926, -0.259], radius: radius, side: 1, tint: .gold)
        }
    }

    mutating func trailReturn(_ t: Float, alternate: Bool) {
        campPlot(.sand)
        box([-0.861, 0.053, 0], [2.136, 0.106, 2.71], .porcelain, radius: 0.043)
        let route: [V3] = [[-1.61, 0.151, 0.961], [-1.058, 0.151, 0.32], [-1.439, 0.151, -0.408],
                           [-0.464, 0.151, -0.811], [-0.121, 0.151, 0.273], [-1.61, 0.151, 0.961]]
        for i in 0 ..< 5 { rod(route[i], route[i + 1], radius: 0.037, .blue) }
        trailPin(route[0], .teal)
        campFir([-0.824, 0.106, -0.207], 0.62)
        let dial = V3(1.202, 0.131, -0.503)
        cylinder(dial, radius: 0.713, height: 0.262, .slate)
        cylinder(dial + up * 0.149, radius: 0.611, height: 0.046, .porcelain)
        let pivot = dial + up * 0.242
        let a = phase(t, 0.074, 0.881) * (alternate ? 2.18 : 1.52)
        rod(pivot, pivot + trailHeading(-a).act([0, 0, -0.521]), radius: 0.045, .ink)
        box(pivot + [0.594, -0.03, 0], [0.089, 0.109, 0.116], .amber)
        trailWalker([0.819, 0, 0.873], 0.89, .teal, look: 0.517 * t)
        group(visible: alternate && a > .pi / 2) { $0.receiver([1.569, 0, 0.792], .clay) }
    }
}

extension SceneDrawing {
    mutating func signalReport(_ t: Float) {
        campPlot(.silver)
        reportSheet([.place, .incident, .injury, .party, .number], at: [-0.94, 0.119, 0], t: t)
        trailPhone([1.063, 0, 0])
        let power = V3(1.053, 0.294, -0.486)
        box(power, [0.767, 0.111, 0.394], .graphite, radius: 0.037)
        box(power + [0.413, 0, 0], [0.093, 0.081, 0.169], .graphite)
        for i in -1 ... 1 {
            box(power + [0.215 * Float(i), 0.059, 0], [0.163, 0.049, 0.266], .teal, radius: 0.021)
        }
        group(visible: t > 0.763) { d in
            d.cylinder([1.063, 0.261, 0.369], radius: 0.452, height: 0.071, .blue)
            d.receiver([1.063, 0.297, 0.369], .porcelain)
        }
    }

    mutating func signalDraft(_ t: Float, alternate: Bool) {
        campPlot(.sand, width: 3.621)
        trailPhone([-0.842, 0, 0], bars: 1)
        receiver([-0.842, 0.225, -0.339], .slate)
        let run = phase(t, 0, 0.313)
        rod([-1.272, 0.413, -0.625], [-1.24 + 0.819 * run, 0.413, -0.614 + 0.544 * run], radius: 0.047, .clay)
        let draft = V3(0.84, 0.089, 0.071)
        box(draft, [1.293, 0.178, 1.809], .porcelain, radius: 0.083)
        for i in 0 ... 1 {
            let row = draft + [-0.318, 0.096, -0.511 + Float(i) * 0.628]
            let start = 0.321 + 0.238 * Float(i)
            let w = 0.059 + 0.47 * phase(t, start, start + 0.196)
            group(visible: t > start) { d in
                d.reportItem(i == 0 ? .incident : .place, row)
                d.box(row + [0.296 + w / 2, 0.028, 0], [w, 0.056, 0.088], .blue, radius: 0.018)
            }
        }
        group(visible: alternate) { d in
            let lock = V3(0.843, 0.295, 0.758)
            d.box(lock, [0.453, 0.214, 0.361], .amber, radius: 0.043)
            for s: Float in [-1, 1] {
                d.rod(lock + [s * 0.143, 0, 0], lock + [s * 0.143, 0, -0.323], radius: 0.046, .slate)
            }
            d.rod(lock + [-0.143, 0, -0.323], lock + [0.143, 0, -0.323], radius: 0.046, .slate)
        }
    }

    mutating func signalCadence(_ t: Float, alternate: Bool) {
        campPlot(.slate, width: 4.69)
        group(visible: !alternate) { d in
            d.cylinder([0.346, 0.369, -0.433], radius: 0.366, height: 0.714, .amber)
            d.box([-0.23, 0.317, -0.564], [1.069, 0.371, 0.4], .amber, radius: 0.068)
            d.box([-0.766, 0.326, -0.564], [0.023, 0.173, 0.236], .ink)
            d.box([0.014, 0.331, -0.737], [0.193, 0.259, 0.099], .ink)
            d.cylinder([0.346, 0.735, -0.433], radius: 0.251, height: 0.028, .brass)
        }
        group(visible: alternate) { d in
            let q = simd_quatf(angle: .pi / 2, axis: across)
            for j in 0 ... 4 {
                d.cylinder([-0.729 + 0.259 * Float(j), 0.264, -0.443], radius: 0.231, height: 0.257, .rubber, rotation: q)
            }
            d.cylinder([0.588, 0.264, -0.443], radius: 0.258, height: 0.439, .brass, rotation: q)
            d.cylinder([0.823, 0.264, -0.443], radius: 0.218, height: 0.04, .glass, rotation: q)
            d.box([-0.312, 0.504, -0.44], [0.252, 0.088, 0.119], .amber, radius: 0.034)
        }
        for j in 0 ..< 3 {
            box([1.44 * Float(j - 1), 0.031, 0.794], [1.407, 0.062, 0.719], .ink, radius: 0.025)
            if j == 1 { continue }
            for i in 0 ..< 6 {
                let x = -2.04 + Float(6 * j + i) * 0.24
                box([x, 0.107, 0.783], [0.163, 0.087, 0.361], .porcelain, radius: 0.03)
            }
        }
        box([-2.16 + 4.32 * t, 0.197, 0.783], [0.062, 0.079, 0.789], .gold, radius: 0.026)
    }

    mutating func signalDirection(_ t: Float) {
        campPlot()
        trailWalker([-1.64, 0, -0.18], 1.185, .amber, yaw: 1.46)
        campFir([0.14, 0, -1.167], 1.44)
        let x = 1.837 - 3.01 * phase(t, 0.559, 0.985)
        trailPin([x, 0, -0.18], .blue)
        for j in 0 ..< 3 {
            let a = Float(j) * 0.338
            group(visible: t >= a && (j == 2 || t < a + 0.311)) {
                $0.trailSound([-1.485, 1, -0.18], radius: 0.083 + phase(t, a, a + 0.31) * 2.63, side: 1, tint: .gold)
            }
        }
        group(visible: t >= 0.315 && t < 0.606) {
            $0.trailSound([1.792, 0.29, -0.18], radius: 0.164 + phase(t, 0.315, 0.61) * 2.89, side: -1, tint: .blue)
        }
    }

    mutating func signalClearing(_ t: Float, alternate: Bool) {
        campPlot()
        brightCloth([-1.143, 0, -0.843], spread: phase(t, 0, 0.44))
        let q = simd_quatf(angle: phase(t, 0.161, 0.822) * 0.575, axis: along)
        let mirror = V3(1.166, 0.053, -0.441) + q.act([0, 0, -0.406])
        box(mirror, [0.668, 0.084, 0.814], .slate, radius: 0.033, rotation: q)
        box(mirror + q.act(up * 0.051), [0.589, 0.031, 0.723], .silver, radius: 0.01, rotation: q)
        let s: [V3] = [[0.408, 0, -0.566], [-0.408, 0, -0.566], [-0.408, 0, 0],
                       [0.408, 0, 0], [0.408, 0, 0.566], [-0.408, 0, 0.566]]
        let o = [s[0], s[1], s[5], s[4], s[0]]
        for i in -1 ... 1 {
            let path = i == 0 ? o : s
            let p = V3(1.216 * Float(i), 0.057, 0.527)
            for k in 1 ..< path.count {
                group(visible: !alternate && t >= 0.13 + Float(i + 1) * 0.211 + Float(k) * 0.047) {
                    $0.rod(p + path[k - 1], p + path[k], radius: 0.068, .wood)
                }
            }
        }
        group(visible: alternate) { d in
            for side: Float in [-1, 1] {
                for j in 0 ..< 8 {
                    let u = Float(j) / 7
                    d.group(visible: t >= u * 0.43 + (side > 0 ? 0.411 : 0.062)) {
                        $0.ball([side * (1 - u) * 0.54, 0.065, -0.046 + u * 1.134], [0.208, 0.165, 0.198], .graphite)
                    }
                }
            }
        }
        let x: Float = alternate ? -0.835 : -1.912
        campMeasure([x, 0.122, -0.039], [x, 0.122, 1.093], along, phase(t, 0.641, 0.998))
    }

    mutating func signalPosition(_ t: Float, alternate: Bool) {
        campPlot(.sand)
        campFir([-1.564, 0, -0.911], 1.678)
        trailWalker([-0.904, 0, 0.11], 1.147, .teal, look: 0.818 * t)
        trailPhone([1.129, 0, 0])
        let point = V3(-0.65, 0, 0.594)
        trailPin(point, .clay)
        let u = phase(t, 0.044, 0.644)
        trailPin(point + (V3(1.129, 0.229, -0.414) - point) * u + up * (2.37 * u * (1 - u)), .clay)
        group(visible: alternate && t >= 0.69) { $0.receiver([1.129, 0.229, 0.548], .blue) }
    }

    mutating func beaconSky(_ t: Float, alternate: Bool) {
        campPlot(.sand)
        campFir([-1.865, 0, -0.732], 1.768)
        trailWalker([-0.875, 0, 0.344], 1.571, .teal, yaw: 0.887, look: -0.39 * t)
        let p = V3(0.821, 0, 0.167)
        box(p + up * 0.122, [0.774, 0.244, 1.21], .graphite, radius: 0.099)
        box(p + up * 0.235, [0.669, 0.159, 1.117], .amber, radius: 0.071)
        for j in 0 ..< 4 {
            box(p + [0, 0.319, 0.132 + 0.087 * Float(j)], [0.448, 0.036, 0.042], .rubber)
        }
        let hinge = p + [0.258, 0.361, -0.442]
        let a = alternate ? 0 : 1.517 * phase(t, 0.212, 0.762)
        rod(hinge, hinge + V3(0, sin(a), cos(a)) * 0.887, radius: 0.034, .graphite)
        cylinder(p + [-0.071, 0.335, -0.161], radius: 0.114, height: 0.049, .clay)
        group(visible: !alternate && t > 0.763) {
            $0.cylinder(p + [-0.209, 0.331, -0.409], radius: 0.059, height: 0.048, .teal)
        }
        for i in -1 ... 1 {
            ball([-0.915 + 1.324 * t + Float(i) * 0.33, 2.026, -0.479], [0.822, 0.266, 0.513], .silver)
        }
    }
}
