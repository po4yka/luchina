#if DEBUG
import Foundation
import simd

// Small figures show a route in section. Close views use the jointed body and hand rigs.
private extension SceneDrawing {
    mutating func studyBase(_ width: Float, _ depth: Float, _ tint: SceneTint = .sand) {
        box([0, -0.06, 0], [width, 0.12, depth], tint, radius: 0.046)
        contact([0, -0.12, 0], width: width + 0.16, depth: depth + 0.16)
    }

    mutating func resident(_ p: V3, _ tint: SceneTint, scale: Float = 1, stride: Float = 0) {
        func point(_ x: Float, _ y: Float, _ z: Float = 0) -> V3 { p + V3(x, y, z) * scale }
        ball(point(0, 0.599), V3(0.198, 0.219, 0.2) * scale, .skin)
        ball(point(0, 0.658, -0.015), V3(0.205, 0.118, 0.196) * scale, .graphite)
        turned(point(0, 0.357), V3(0.237, 0.281, 0.171) * scale, .jacket, tint)
        for side: Float in [-1, 1] {
            let step = side * stride
            let foot = point(0.062 * side, 0.035, step * 0.105)
            rod(point(0.055 * side, 0.259), foot, radius: 0.044 * scale, .graphite)
            ball(foot + [0, 0, 0.021 * scale], V3(0.092, 0.073, 0.146) * scale, .rubber)
            let wrist = point(0.158 * side, 0.241, -step * 0.089)
            rod(point(0.105 * side, 0.435), wrist, radius: 0.039 * scale, tint)
            ball(wrist, V3(repeating: 0.076 * scale), .skin)
        }
    }

    mutating func companion(_ p: V3, scale: Float = 1) {
        func point(_ x: Float, _ y: Float, _ z: Float) -> V3 { p + V3(x, y, z) * scale }
        ball(point(0, 0.144, 0), V3(0.31, 0.175, 0.156) * scale, .wood)
        ball(point(0.143, 0.225, 0), V3(0.183, 0.188, 0.176) * scale, .wood)
        ball(point(0.21, 0.207, 0), V3(0.114, 0.084, 0.121) * scale, .sand)
        ball(point(0.262, 0.231, 0), V3(repeating: 0.042 * scale), .ink)
        rod(point(-0.116, 0.154, 0), point(-0.205, 0.259, 0), radius: 0.026 * scale, .leather)
        for side: Float in [-1, 1] {
            ball(point(0.091, 0.252, side * 0.071), V3(0.074, 0.121, 0.054) * scale, .leather)
            ball(point(0.195, 0.251, side * 0.059), V3(repeating: 0.021 * scale), .ink)
            for x: Float in [-0.09, 0.084] {
                rod(point(x, 0.132, side * 0.046), point(x, 0.006, side * 0.046), radius: 0.024 * scale, .wood)
            }
        }
    }

    mutating func panel(_ hinge: V3, width: Float, height: Float, angle: Float, window: Bool = false) {
        let turn = simd_quatf(angle: angle, axis: [0, 1, 0])
        func point(_ x: Float, _ y: Float, _ z: Float = 0) -> V3 { hinge + turn.act([x, y, z]) }
        box(point(width / 2, height / 2), [width, height, 0.048], window ? .glass : .wood, rotation: turn)
        for u: Float in [0, 1] {
            box(point(width * u, height / 2), [0.05, height, 0.063], .porcelain, rotation: turn)
            box(point(width / 2, height * u), [width, 0.054, 0.063], .porcelain, rotation: turn)
            // A fixed pin belongs to the jamb. Turning the leaf must never move it, even by one ULP.
            cylinder(hinge + [0, height * (0.15 + 0.7 * u), 0], radius: 0.04, height: 0.091, .brass)
        }
        ball(point(width - 0.072, height * 0.51, 0.054), [0.081, 0.081, 0.081], .brass)
    }

    mutating func studyClock(_ p: V3, _ progress: Float) {
        let turn = simd_quatf(angle: .pi / 2, axis: [1, 0, 0])
        cylinder(p, radius: 0.369, height: 0.075, .graphite, rotation: turn)
        cylinder(p + [0, 0, 0.04], radius: 0.332, height: 0.023, .porcelain, rotation: turn)
        func tip(_ a: Float, _ r: Float, _ z: Float) -> V3 { p + V3(sin(a) * r, cos(a) * r, z) }
        for i in 0 ..< 12 {
            let a = Float(i) * .pi / 6
            rod(tip(a, 0.259, 0.055), tip(a, 0.299, 0.055), radius: 0.011, .slate)
        }
        rod(tip(0, 0, 0.065), tip(progress * 3.61, 0.22, 0.065), radius: 0.014, .teal)
        rod(tip(0, 0, 0.087), tip(4.5 + 0.301 * progress, 0.14, 0.087), radius: 0.019, .ink)
    }

    mutating func bulletin(_ p: V3, signal: Float) {
        box(p + [0, 0.211, 0], [0.68, 0.422, 0.246], .graphite, radius: 0.052)
        rod(p + [0.19, 0.392, 0], p + [0.32, 0.775, 0], radius: 0.014, .aluminum)
        ball(p + [0.32, 0.775, 0], V3(repeating: 0.046), .slate)
        for i in 0 ... 5 {
            let x = -0.265 + 0.042 * Float(i)
            box(p + [x, 0.208, 0.124], [0.017, 0.237, 0.011], .ink)
        }
        box(p + [0.146, 0.29, 0.124], [0.267, 0.089, 0.012], .sky)
        box(p + [0.045 + 0.179 * signal, 0.29, 0.133], [0.013, 0.081, 0.009], .ink)
        for x: Float in [0.065, 0.212] {
            rod(p + [x, 0.141, 0.119], p + [x, 0.141, 0.163], radius: 0.047, .silver)
        }
        group(visible: signal > 0) { d in
            for i in -1 ... 1 {
                let root = p + V3(-0.137, 0.48, 0)
                let ray = V3(Float(i) * 0.087, 0.136, 0)
                d.rod(root + ray * 0.32, root + ray * (0.4 + signal), radius: 0.016, .gold)
            }
        }
    }

    mutating func exclusion(_ p: V3, scale: Float, shown: Bool = true) {
        group(visible: shown) { d in
            for s: Float in [-1, 1] {
                let v = V3(s, 1, 0) * scale
                d.rod(p - v, p + v, radius: 0.214 * scale, .amber)
            }
        }
    }

    // The front face is cut away. Pull both zip strips together only after the object clears them.
    mutating func pouch(_ p: V3, _ size: V3, seal: Float, outer: Bool = false) {
        let tint: SceneTint = outer ? .slate : .sky
        let x = size.x / 2, y = size.y, z = size.z / 2
        let lip = z * (1 - 0.95 * seal)
        box(p + [0, 0.014, 0], [size.x, 0.028, size.z], tint)
        box(p + [0, y * 0.36, -z], [size.x, y * 0.72, 0.026], tint)
        for s: Float in [-1, 1] {
            box(p + [s * x, 0.36 * y, 0], [0.026, y * 0.72, size.z], tint)
            rod(p + [s * x, 0, z], p + [s * x, 0.72 * y, z], radius: 0.017, .porcelain)
            for edge: Float in [-1, 1] {
                rod(p + [s * x, 0.72 * y, z * edge], p + [s * x, y, lip * edge], radius: 0.017, tint)
            }
            box(p + [0, y, s * lip], [size.x + 0.042, 0.037, 0.025], .teal)
        }
        box(p + [0, y * 0.105, z], [size.x, y * 0.21, 0.022], tint)
        box(p + [(2 * seal - 1) * x, y, lip], [0.073, 0.072, 0.059], .brass, radius: 0.01)
    }
}

// MARK: - Mercury

extension SceneDrawing {
    mutating func spillExit(_ t: Float) {
        studyBase(3.7, 2.49)
        box([1.29, 0, 0], [1.12, 0.016, 2.46], .sage)
        box([-0.05, 0.64, -1.12], [1.56, 1.28, 0.076], .porcelain)
        box([-1.28, 0.237, -1.12], [0.891, 0.474, 0.076], .porcelain)
        panel([-1.73, 0.49, -1.12], width: 0.871, height: 0.716, angle: 1.33 * phase(t, 0, 0.43), window: true)
        panel([-0.611, 0, 0.977], width: 0.935, height: 0.805, angle: -1.32 * (1 - phase(t, 0.51, 0.98)))
        for s: Float in [-1, 1] {
            box([0.72, 0.484, s * 0.872], [0.088, 0.968, 0.55], .porcelain)
        }
        panel([0.72, 0, 0.573], width: 1.15, height: 0.922, angle: 1.57 - 1.48 * phase(t, 0, 0.32))
        for i in 0 ..< 5 {
            ball([-1.23 + 0.112 * Float(i), 0.049, 0.463 + 0.122 * sin(Float(i) * 3.93)],
                 V3(repeating: 0.098), .silver)
        }
        let walk = phase(t, 0.147, 0.92)
        let follow = phase(t, 0.22, 1)
        resident([-0.17 + 1.604 * walk, 0.013, -0.38], .blue, stride: sin(4 * .pi * walk))
        resident([-0.49 + 1.856 * follow, 0.012, 0.024], .teal, scale: 0.74, stride: sin(6 * .pi * follow))
        companion([-0.393 + 1.449 * follow, 0.012, 0.321])
    }

    mutating func spreadBlocks(_ t: Float) {
        studyBase(3.86, 1.94)
        // The isolated drain, rolling cleaner, bristles and boot soles never touch a bead.
        for i in 0 ... 3 {
            let x = -1.42 + 0.944 * Float(i)
            box([x, 0.027, -0.232], [0.875, 0.054, 1.267], .porcelain, radius: 0.026)
            let slide = phase(t, 0.199 * Float(i), 0.199 * Float(i) + 0.301)
            box([x, 0.063, 0.421], [0.829, 0.126, 0.051], .amber)
            exclusion([x, 0.301 + 0.482 * (1 - slide), 0.489], scale: 0.189)
            ball([x, 0.069, 0.738], V3(repeating: 0.138), .silver)
            ball([x + 0.147, 0.037, 0.784], V3(repeating: 0.074), .silver)
        }
        box([-1.48, 0.263, -0.441], [0.541, 0.343, 0.546], .teal, radius: 0.136)
        for s: Float in [-1, 1] {
            rod([-1.48 + 0.22 * s, 0.173, -0.479], [-1.48 + 0.29 * s, 0.173, -0.479], radius: 0.119, .rubber)
        }
        let hose: [V3] = [[-1.48, 0.38, -0.411], [-1.49, 0.713, -0.39], [-1.213, 0.777, -0.312],
                          [-1.157, 0.65, -0.188], [-1.35, 0.153, 0.151]]
        for i in 1 ..< hose.count { rod(hose[i - 1], hose[i], radius: 0.044, .graphite) }
        box([-1.35, 0.103, 0.151], [0.531, 0.097, 0.201], .slate, radius: 0.034)
        rod([-0.517, 0.286, 0], [-0.313, 1.13, -0.493], radius: 0.035, .wood)
        box([-0.517, 0.292, 0], [0.553, 0.102, 0.211], .teal, radius: 0.027)
        for i in -4 ... 4 {
            rod([-0.517 + 0.055 * Float(i), 0.243, 0], [-0.517 + 0.072 * Float(i), 0.055, 0], radius: 0.03, .gold)
        }
        cylinder([0.474, 0.065, -0.225], radius: 0.334, height: 0.022, .aluminum)
        for i in -2 ... 2 { box([0.47, 0.079, -0.225 + 0.096 * Float(i)], [0.42, 0.01, 0.042], .ink) }
        for x: Float in [1.263, 1.58] {
            box([x, 0.102, -0.195], [0.266, 0.096, 0.628], .rubber, radius: 0.049)
            ball([x, 0.202, -0.117], [0.255, 0.227, 0.506], .leather)
            cylinder([x, 0.307, -0.349], radius: 0.128, height: 0.404, .leather)
            cylinder([x, 0.509, -0.349], radius: 0.106, height: 0.013, .ink)
        }
    }

    mutating func shardWrap(_ t: Float) {
        studyBase(2.89, 2.48, .slate)
        pouch([0, 0, -0.58], [1.317, 0.661, 0.903], seal: phase(t, 0.91, 1))
        let lift = phase(t, 0.416, 0.553), carry = phase(t, 0.552, 0.723)
        let release = phase(t, 0.708, 0.754), drop = phase(t, 0.74, 0.883)
        let paper = V3(0, 0.023 + 0.797 * lift - 0.769 * drop, 0.611 - 1.191 * carry)
        box(paper, [0.838, 0.046, 0.636], .porcelain, radius: 0.012)
        contact([paper.x, 0, paper.z], width: 1.003, depth: 0.77, strength: 0.39 - 0.28 * lift)
        for i in -1 ... 1 {
            let shift = Float(i)
            box(paper + [shift * 0.133, 0.044, shift * 0.073], [0.086, 0.041, 0.297], .glass,
                radius: 0.008, rotation: simd_quatf(angle: shift * 0.558, axis: [0, 1, 0]))
        }
        for s: Float in [-1, 1] {
            let fold = s < 0 ? phase(t, 0.088, 0.302) : phase(t, 0.168, 0.414)
            let angle = fold * Float.pi * s
            let turn = simd_quatf(angle: angle, axis: [0, 0, 1])
            let seam = paper + V3(0.41 * s, fold * 0.105, 0)
            let end = seam + turn.act([0.41 * s, 0, 0])
            box((seam + end) / 2, [0.41, 0.035, 0.634], .fabric, rotation: turn)
            box((seam + paper + [0.41 * s, 0, 0]) / 2, [0.018, 0.034 + 0.105 * fold, 0.632], .porcelain)
            let approach = 1 - phase(t, 0, 0.084)
            let tab = seam + turn.act([0.217 * s, 0, 0])
            let height = 0.048 * (1 - fold)
            let grasp = tab + V3(0, height, 0.114 * s)
            box((grasp + tab + [0, 0, 0.114 * s]) / 2, [0.077, 0.018 + height, 0.105], .fabric)
            box(grasp, [0.083, 0.032, 0.087], .fabric)
            let support = grasp + V3(s * (0.205 * approach + 0.432 * release), 0.18 * approach + 0.77 * drop, 0)
            let hand = simd_quatf(angle: s > 0 ? 0 : .pi, axis: [0, 1, 0])
            workingHand(at: support, .pinch(gap: 0.032, open: approach + release),
                        rotation: hand * simd_quatf(angle: s * .pi / 2, axis: [1, 0, 0]), side: s,
                        scale: 0.375, glove: true)
        }
    }

    mutating func beadLift(_ t: Float, alternate: Bool) {
        studyBase(3.56, 1.779, .graphite)
        pouch([1.069, 0, 0], [1.013, 0.638, 1.079], seal: phase(t, 0.926, 1))
        let pick = phase(t, 0.028, 0.104), lift = phase(t, 0.104, 0.182)
        let transfer = phase(t, 0.183, 0.302), place = phase(t, 0.303, 0.369)
        let clear = phase(t, 0.37, 0.434)
        let pack = phase(t, 0.462, 0.557), lower = phase(t, 0.557, 0.638)
        let towel = V3(-0.14 + 1.209 * pack, 0.024 + 0.785 * phase(t, 0.404, 0.462) - 0.757 * lower, -0.163)
        box(towel, [0.646, 0.044, 0.569], .porcelain, radius: 0.012)
        ball(towel + [0, 0.022, 0], [0.478, 0.012, 0.41], .sky)
        let bead = V3(-1.178 + 1.038 * transfer, 0.079 + 0.243 * lift - 0.192 * place, -0.163)
        let track = towel - V3(-0.14, 0.024, -0.163)
        ball(bead + track, V3(repeating: 0.158), .silver)
        let tool = bead + V3(-0.265 * clear, 0.269 * (1 - pick) + 0.363 * clear, 0)
        group(visible: !alternate) { d in
            d.cylinder(tool + [0, 0.134, 0], radius: 0.037, height: 0.124, .aluminum)
            d.cylinder(tool + [0, 0.408, 0], radius: 0.079, height: 0.433, .glass)
            d.ball(tool + [0, 0.721, 0], [0.21 - 0.053 * (pick - lift + place - clear), 0.285, 0.21], .teal)
        }
        group(visible: alternate) { d in
            for s: Float in [-1, 1] {
                let clamped = pick - clear
                let angle = s * (1.302 - 0.572 * clamped)
                let turn = simd_quatf(angle: angle, axis: [0, 0, 1])
                let edge = tool + V3(s * (0.173 - 0.142 * clamped), -0.077, 0)
                d.box(edge + turn.act([s * 0.222, 0, 0]), [0.444, 0.016, 0.38], .sand, rotation: turn)
            }
        }
        let touch = phase(t, 0.611, 0.69), peel = phase(t, 0.69, 0.748)
        let join = phase(t, 0.748, 0.864), tuck = phase(t, 0.864, 0.924)
        let flecks = V3(-0.916 + 1.985 * join, 0.036 + 0.74 * peel - 0.709 * tuck, 0.363 - 0.08 * join)
        for s: Float in [-1, 1] { ball(flecks + [0.103 * s, 0, 0], V3(repeating: 0.072), .silver) }
        let tape = flecks + V3(0, 0.044 + 0.332 * (1 - touch), 0)
        box(tape, [0.416, 0.018, 0.22], .gold)
        for s: Float in [-1, 1] {
            let turn = simd_quatf(angle: 0.677 * s, axis: [0, 0, 1])
            box(tape + [s * 0.28, 0.058, 0], [0.187, 0.018, 0.22], .amber, rotation: turn)
        }
    }

    mutating func absorbentPatch(_ t: Float, alternate: Bool) {
        studyBase(3.922, 1.863)
        let lift = phase(t, 0.09, 0.31), carry = phase(t, 0.31, 0.625), stow = phase(t, 0.625, 0.872)
        let affected = V3(-0.85 + carry * 1.273, 0.051 + lift * 0.846 - stow * 0.819, 0)
        group(visible: !alternate) { d in
            for i in -1 ... 1 {
                for j in -1 ... 1 where i != 0 || j != 0 {
                    d.box([-0.85 + 0.54 * Float(i), 0.051, 0.54 * Float(j)], [0.531, 0.102, 0.531], .fabric, radius: 0.021)
                }
            }
            d.box(affected, [0.531, 0.102, 0.531], .sage, radius: 0.021)
            for i in -2 ... 2 {
                d.box(affected + [0, 0.051, 0.094 * Float(i)], [0.497, 0.012, 0.017], .teal)
            }
        }
        let gather = phase(t, 0.016, 0.287)
        group(visible: alternate) { d in
            d.rod([-1.712, 1.407, -0.128], [-0.049, 1.407, -0.128], radius: 0.033, .wood)
            for i in -4 ... 4 {
                let step = Float(i) * (0.144 - 0.08 * gather)
                let height = 1.193 - 0.831 * gather
                let fold = affected + V3(step, height / 2, i.isMultiple(of: 2) ? 0.02 : -0.056)
                d.box(fold, [0.154 - 0.083 * gather, height, 0.121], .fabric, radius: 0.03)
                let hook = fold + V3(0, height / 2, 0)
                d.rod(hook, hook + [0, 0.168, -0.112], radius: 0.02, .brass)
            }
        }
        for i in -1 ... 1 {
            ball(affected + [Float(i) * 0.097, 0.107, 0.102], V3(repeating: 0.091), .silver)
        }
        pouch([0.423, 0, 0], [0.833, 0.771, 0.932], seal: phase(t, 0.884, 1), outer: true)
        cylinder([1.471, 0.377, 0], radius: 0.319, height: 0.754, .slate)
        cylinder([1.471, 0.769, 0], radius: 0.349, height: 0.066, .graphite)
        box([1.471, 0.829, 0], [0.22, 0.059, 0.091], .graphite, radius: 0.023)
        exclusion([1.471, 0.421, 0.346], scale: 0.169)
    }

    mutating func wasteLayers(_ t: Float) {
        studyBase(3.938, 1.783)
        box([1.013, 0.007, 0], [1.891, 0.014, 1.76], .sage)
        box([1.021, 0.783, -0.807], [1.77, 1.566, 0.079], .wood)
        box([1.021, 1.582, -0.214], [1.839, 0.088, 1.377], .slate, radius: 0.041)
        let pack = phase(t, 0.01, 0.262), gloves = phase(t, 0.223, 0.398)
        let seal = phase(t, 0.409, 0.517), label = phase(t, 0.509, 0.613)
        let carry = phase(t, 0.647, 0.874)
        let base = V3(-0.68 + 1.728 * carry, 0.014 + 0.128 * sin(.pi * carry), 0.108)
        pouch(base, [1.199, 1.033, 1.041], seal: seal, outer: true)
        let inside = base + V3(0, 1.174 - 1.145 * pack, -0.175)
        pouch(inside, [0.874, 0.537, 0.402], seal: 1)
        box(inside + [0, 0.163, 0], [0.694, 0.208, 0.309], .fabric, radius: 0.04)
        for s: Float in [-1, 1] {
            let palm = base + V3(0.203 * s, 1.318 - 0.906 * gloves, 0.269)
            box(palm, [0.237, 0.221, 0.078], .teal, radius: 0.033)
            box(palm + [0, 0.143, 0], [0.215, 0.083, 0.089], .teal, radius: 0.018)
            for j in 0 ..< 4 {
                let finger = palm + V3(Float(j) * 0.054 - 0.082, -0.094, 0)
                rod(finger, finger + [0, -0.178 + 0.019 * Float(j), 0], radius: 0.024, .teal)
            }
            rod(palm, palm + [0.167 * s, -0.111, 0], radius: 0.035, .teal)
        }
        let tag = base + V3(-0.971 * (1 - label), 0.274, 0.556)
        box(tag, [0.801, 0.303, 0.026], .gold, radius: 0.012)
        rod(tag + [-0.276, 0.094, 0.022], tag + [-0.276, -0.021, 0.022], radius: 0.021, .ink)
        ball(tag + [-0.276, -0.081, 0.022], V3(repeating: 0.048), .ink)
        for y: Float in [-0.051, 0.051] { box(tag + [0.061, y, 0.017], [0.466, 0.025, 0.011], .graphite) }
        group(visible: carry >= 1) { d in d.bulletin([-0.827, 0, 0], signal: phase(t, 0.881, 1)) }
    }

    mutating func airAfterSpill(_ t: Float, alternate: Bool) {
        studyBase(3.581, 1.998)
        panel([-1.678, 0.428, -0.825], width: 1.015, height: 0.872, angle: 1.242, window: true)
        box([-1.162, 0.194, -0.825], [1.097, 0.388, 0.101], .porcelain)
        box([-0.101, 0.673, -0.825], [1.066, 1.346, 0.101], .porcelain)
        panel([0.478, 0, 0.84], width: 1.677, height: 1.104, angle: 1.571)
        resident([0.977, 0, 0.358], .teal, scale: 0.81)
        companion([1.406, 0, 0.385])
        for i in -1 ... 1 {
            let p = V3(-1.195 + 0.21 * Float(i), 0.814 + 0.12 * Float(i), 0.568 - 1.719 * t)
            rod(p, p + [0, 0, -0.523], radius: 0.022, .sky)
            for s: Float in [-1, 1] { rod(p + [0, 0, -0.523], p + [0.087 * s, 0, -0.395], radius: 0.022, .sky) }
        }
        group(visible: alternate) { d in
            d.box([1.165, 0.271, -0.455], [0.723, 0.542, 0.274], .blue, radius: 0.067)
            d.box([1.165, 0.271, -0.311], [0.112, 0.381, 0.03], .porcelain)
            d.box([1.165, 0.271, -0.311], [0.392, 0.112, 0.03], .porcelain)
        }
    }
}

// MARK: - Buildings and shelter

private extension SceneDrawing {
    mutating func brickHouse(_ p: V3, width: Float = 1.192) {
        box(p + [0, 0.505, 0], [width, 1.01, 0.778], .clay, radius: 0.021)
        box(p + [0, 1.054, 0], [width + 0.134, 0.098, 0.931], .slate, radius: 0.029)
        for i in 1 ... 5 {
            box(p + [0, Float(i) * 0.156, 0.391], [width, 0.011, 0.009], .sand)
        }
        for x: Float in [-0.323, 0.323] {
            let q = p + V3(x * width, 0.662, 0.411)
            box(q, [0.251, 0.343, 0.045], .porcelain)
            box(q + [0, 0, 0.026], [0.206, 0.293, 0.019], .sky)
            box(q + [0, 0, 0.039], [0.023, 0.296, 0.019], .porcelain)
        }
        box(p + [0, 0.317, 0.417], [0.387, 0.634, 0.041], .ink)
        box(p + [0, 0.661, 0.483], [0.463, 0.062, 0.174], .silver)
    }

    // The stair void is at the left of the concrete slab. Both routes start outside the same door.
    mutating func refugeSection(_ t: Float, basement: Bool, flood: Bool, pet: Bool) {
        studyBase(4.012, 2.138, .slate)
        box([1.604, 0.534, 0], [0.795, 1.068, 2.089], .sage)
        box([0.337, 1.004, -0.009], [1.764, 0.128, 2.066], .silver)
        box([-1.247, 1.004, -0.561], [1.405, 0.128, 0.967], .silver)
        box([-1.895, 1.071, 0], [0.141, 2.142, 2.053], .silver)
        box([-0.334, 0.492, -0.974], [3.086, 0.984, 0.097], .graphite)
        for i in 0 ... 4 {
            for j in 0 ... 5 {
                let x = -1.59 + 0.504 * Float(j)
                box([x, 1.174 + 0.214 * Float(i), -0.977], [0.493, 0.204, 0.109], .clay)
            }
        }
        for s: Float in [-1, 1] {
            let x = -0.361 + s * 1.046
            panel([x - 0.27, 1.415, -0.894], width: 0.54, height: 0.532, angle: 0, window: true)
        }
        box([-0.274, 1.558, -0.593], [1.507, 0.98, 0.111], .porcelain)
        box([0.585, 1.549, 0.655], [0.128, 0.962, 0.759], .porcelain)
        box([1.149, 1.597, -0.639], [0.103, 1.058, 0.659], .silver)
        box([1.149, 1.597, 0.645], [0.103, 1.058, 0.664], .silver)
        box([1.149, 2.065, 0], [0.146, 0.119, 0.712], .silver)
        for i in 0 ..< 7 {
            let h = 1.068 * (1 - Float(i + 1) / 8)
            box([-0.637 - 0.171 * Float(i), h / 2, 0.414], [0.171, h, 0.849], .wood)
        }
        group(visible: flood) { d in
            let h = 0.158 + 0.25 * phase(t, 0, 0.33)
            d.box([-0.337, h / 2, 0.066], [3.048, h, 1.889], .water)
            d.exclusion([-0.684, 1.276, 0.63], scale: 0.172)
        }
        let enter = phase(t, 0, 0.486)
        let descend: Float = basement ? phase(t, 0.539, 1) : 0
        let across: Float = basement ? phase(t, 0.448, 0.593) : 0
        let x = 1.696 - 1.749 * enter - 0.46 * across - 1.203 * descend
        let y = 1.068 * (1 - descend)
        let p = V3(x, y, 0.044 + 0.511 * phase(t, 0.361, 0.571))
        resident(p, .teal, scale: 0.871, stride: sin(8 * .pi * t))
        group(visible: pet) { $0.companion(p + [0.156, 0, -0.282], scale: 0.731) }
    }

    mutating func studyTorso(_ hip: V3, angle: Float, tint: SceneTint = .teal) -> simd_quatf {
        let frame = simd_quatf(angle: angle, axis: [1, 0, 0])
        let head = hip + frame.act([0, 0.95, 0])
        recoveryTorso(hip, frame, tint)
        rod(hip + frame.act([0, 0.676, 0]), head, radius: 0.083, .skin)
        face(at: head, look: frame, tiedHair: false)
        return frame
    }

    mutating func gateArm(_ p: V3, open: Float) {
        cylinder(p + [0, 0.178, 0], radius: 0.05, height: 0.356, .graphite)
        let pivot = p + V3(0, 0.346, 0)
        let swing = simd_quatf(angle: 1.471 * open, axis: [1, 0, 0])
        for i in 0 ... 5 {
            let z = -0.069 - Float(i) * 0.138
            box(pivot + swing.act([0, 0, z]), [0.066, 0.075, 0.138], i.isMultiple(of: 2) ? .amber : .porcelain, rotation: swing)
        }
    }
}

extension SceneDrawing {
    mutating func innerShelter(_ t: Float, alternate: Bool) {
        refugeSection(t, basement: alternate, flood: false, pet: true)
    }

    mutating func coverThenMove(_ t: Float) {
        studyBase(3.819, 3.769, .sand)
        brickHouse([1.096, 0, -1.306])
        for i in 0 ... 4 {
            box([-1.064, 0.134 + 0.263 * Float(i), 0.221], [0.328, 0.256, 2.814], .slate, radius: 0.023)
        }
        // Knees settle first. The fixed shins support the turn onto the forearms.
        let kneel = phase(t, 0, 0.205), prone = phase(t, 0.143, 0.46)
        let knee = V3(0, 0.109 + 0.553 * cos(1.554 * kneel), -0.691 + 0.553 * sin(1.554 * kneel))
        let angle = 1.414 * prone
        let hip = knee + V3(0, 0.57 * cos(angle), 0.57 * sin(angle))
        let frame = studyTorso(hip, angle: 0.188 + 1.383 * phase(t, 0.022, 0.46))
        for s: Float in [-1, 1] {
            let offset = V3(s * 0.146, 0, 0)
            let ankle = V3(s * 0.146, 0.109, -0.691)
            recoveryLeg(hip + offset, knee + offset, ankle)
            let pitch = simd_quatf(angle: -1.219 * kneel, axis: [1, 0, 0])
            let sole = ankle + pitch.act([0, -0.08, 0.089])
            let shoe = pitch * simd_quatf(angle: .pi / 2, axis: [1, 0, 0])
            turned(sole, [0.181, 0.398, 0.058], .outsole, .rubber, rotation: shoe)
            turned(sole + pitch.act([0, 0.063, 0]), [0.18, 0.396, 0.121], .shoe, .fabric, rotation: shoe)
            let shoulder = hip + frame.act([0.293 * s, 0.641, 0])
            let target = V3(s * 0.367, 0.057, hip.z + 1.005)
            let reach = target - shoulder
            let wrist = shoulder + simd_normalize(reach) * min(0.776, simd_length(reach))
            let pole = V3(0.967 * s, 0, -0.413)
            let elbow = recoveryElbow(shoulder, wrist, pole)
            recoveryArmLinks(shoulder, elbow, wrist, .teal)
            recoveryHands(wrist, [0, 0, 1], [0, -1, 0], s)
            contact([wrist.x, 0, wrist.z], width: 0.246, depth: 0.457, strength: 0.38 * prone + 0.057)
        }
        contact([0, 0, hip.z + 0.34], width: 0.995, depth: 1.528, strength: 0.11 + 0.344 * prone)
        let wave = phase(t, 0.493, 0.756)
        group(visible: wave > 0 && wave < 1) { d in
            for i in -1 ... 1 {
                let x = -1.729 + wave * 3.58 + 0.134 * Float(i)
                d.rod([x, 1.509, -0.703], [x, 1.509, 1.467], radius: 0.039, .gold)
            }
        }
        for i in 0 ... 6 {
            let u = Float(i) / 6
            group(visible: t >= 0.781 + u * 0.187) { d in
                d.cylinder([0.696 + 0.394 * u, 0.017, 1.35 - 2.109 * u], radius: 0.066, height: 0.034, .teal)
            }
        }
    }

    mutating func dustyCoat(_ t: Float) {
        studyBase(3.452, 2.531)
        let loosen = phase(t, 0.016, 0.266), bend = phase(t, 0.259, 0.563)
        let letGo = phase(t, 0.547, 0.602), inBag = phase(t, 0.581, 0.713)
        let clear = phase(t, 0.714, 0.821), move = phase(t, 0.829, 1)
        let actor = Mannequin(x: -0.661, yaw: 0, shirt: .teal, shin: 0.14 + 0.471 * bend,
                              thigh: 0.153 + 0.734 * bend, lean: 0.12 + 0.46 * bend, gaze: 0.16, floorY: 0)
        let frame = studyTorso(actor.hip, angle: 0.12 + 0.46 * bend)
        let pack = V3(actor.hip.x + 1.631 * move, 0, 0.779)
        pouch(pack, [1.193, 0.771, 0.827], seal: clear, outer: true)
        let top = pack + V3(0, 1.776 - 0.211 * loosen - 0.427 * bend - 0.619 * inBag, -0.506 * (1 - loosen))
        let height = 0.603 - 0.279 * bend
        for s: Float in [-1, 1] {
            leg(actor, side: s)
            let edge = top + V3(0.174 * s, -height / 2, 0)
            box(edge, [0.341, height, 0.117], .blue, radius: 0.043)
            box(edge + [s * 0.242, 0, 0], [0.139, 0.881 * height, 0.133], .blue, radius: 0.064)
            box(edge + [s * 0.242, -0.387 * height, 0], [0.145, 0.048, 0.137], .fabric)
            box(edge + [-0.155 * s, 0, 0.061], [0.024, height, 0.014], .brass)
            for i in 0 ..< 4 {
                ball(edge + [0.067 * sin(Float(i)), height * (0.28 - 0.213 * Float(i)), 0.065],
                     V3(repeating: 0.034), .sand)
            }
            let shoulder = actor.hip + frame.act([0.293 * s, 0.64, 0])
            let wrist = top + V3(s * (0.351 + letGo * 0.211) - 1.631 * move, 0.056 + 0.619 * inBag, -0.103)
            let elbow = recoveryElbow(shoulder, wrist, [s * 0.74, -1, -0.164])
            recoveryArmLinks(shoulder, elbow, wrist, .teal)
            recoveryHands(wrist, simd_normalize(V3(-0.062 * s, -0.073, 0.135)), [-s, 0, 0], s)
        }
        companion([-1.2, 0, -0.9], scale: 1.429)
        contact([pack.x, 0, pack.z], width: 1.43, depth: 1.13)
    }

    mutating func washAfterDust(_ t: Float, alternate: Bool) {
        studyBase(3.476, 1.945, .silver)
        let actor = Mannequin(x: -0.781, yaw: 0, shirt: .teal, shin: 0.03, thigh: 0.042,
                              lean: 0.082, gaze: 0.11, floorY: 0)
        person(actor, reach: 0)
        let clean = phase(t, 0.052, 0.517), brush = phase(t, 0.528, 0.739), rinse = phase(t, 0.751, 0.997)
        let head = actor.chest + actor.torso.act([0, 0.146, 0]) + V3(0, 0.164, 0)
        let crown = head + V3(0, 0.192, 0)
        let wipe = phase(t, 0.201, 0.433)
        let cloth = crown + V3(0.371 * wipe, -0.91 * wipe, 0.195 * sin(.pi * wipe))
        group(visible: alternate) { d in
            d.box(cloth, [0.237, 0.092, 0.209], .sky, radius: 0.041,
                  rotation: simd_quatf(angle: 1.398 * wipe, axis: [0, 0, 1]))
            d.workingHand(at: cloth + [0.069, 0.072, 0], .pinch(gap: 0.078, open: 0), scale: 0.38)
        }
        group(visible: !alternate) { d in
            d.rod([-1.442, 0, -0.413], [-1.442, 2.684, -0.413], radius: 0.049, .aluminum)
            d.rod([-1.442, 2.648, -0.413], [-0.778, 2.648, 0.057], radius: 0.04, .aluminum)
            d.cylinder([-0.778, 2.593, 0.057], radius: 0.241, height: 0.073, .slate)
            for i in -2 ... 2 {
                let x = -0.778 + Float(i) * 0.082
                let stream = 0.136 + 0.117 * clean + 1.007 * abs(Float(i)) * clean
                d.rod([x, 2.554, 0.051], [x + 0.122 * Float(i) * clean, 2.554 - stream, 0.197], radius: 0.015, .water)
                d.ball(crown + [0.074 * Float(i), -0.058 * abs(Float(i)), 0.063],
                       V3(repeating: 0.118 - 0.097 * clean), .porcelain)
            }
        }
        for i in 0 ... 5 {
            let dirt = i < 3 ? crown + V3(0.059 * Float(i), -0.027 * Float(i), 0.067)
                            : actor.chest + V3(0.386, -0.126 * Float(i), 0.157)
            group(visible: clean < Float(i + 1) / 6) { $0.ball(dirt, V3(repeating: 0.049), .clay) }
        }
        box([0.916, 0.178, 0], [1.474, 0.356, 0.941], .porcelain, radius: 0.078)
        companion([0.916, 0.356, 0], scale: 2.64)
        let tool = V3(1.028 - 0.355 * brush, 1.104 + 0.219 * rinse, 0)
        group(visible: rinse == 0 || alternate) { d in
            d.box(tool, [0.282, 0.085, 0.284], .teal, radius: 0.029)
            d.rod(tool, tool + [0.349, 0.183, 0], radius: 0.052, .wood)
            for i in -2 ... 2 {
                let q = tool + V3(0.05 * Float(i), 0, 0)
                d.rod(q, q - [0, 0.146, 0], radius: 0.022, .fabric)
            }
        }
        group(visible: rinse > 0 && !alternate) { d in
            let shower = V3(0.67 + 0.429 * rinse, 1.511, 0)
            d.cylinder(shower, radius: 0.145, height: 0.087, .teal)
            d.rod(shower, shower + [0.281, 0.187, 0], radius: 0.047, .aluminum)
            for i in -1 ... 1 {
                let q = shower + V3(Float(i) * 0.067, 0, 0)
                d.rod(q, q - [0, 0.576, 0], radius: 0.019, .water)
            }
        }
    }

    mutating func shelterWait(_ t: Float, alternate: Bool) {
        studyBase(3.644, 1.773)
        box([-0.55, 0.887, -0.746], [2.391, 1.774, 0.128], .slate)
        box([1.616, 0.887, -0.746], [0.243, 1.774, 0.128], .slate)
        box([1.056, 1.659, -0.746], [1.042, 0.231, 0.128], .slate)
        studyClock([-0.866, 1.211, -0.637], t)
        resident([0.119, 0, 0.15], .teal, scale: 1.466)
        let alert: Float = alternate ? phase(t, 0.43, 0.603) : 0
        let open: Float = alternate ? phase(t, 0.607, 0.973) : 0
        bulletin([-0.886, 0, 0.076], signal: alert)
        panel([0.66, 0, -0.767], width: 0.82, height: 1.508, angle: 1.481 * open)
        box([1.081, 0.011, -0.387], [0.647, 0.02, 0.892], .sage)
        // The exit remains shut as time advances. An official message precedes motion.
        group(visible: open > 0.8) { d in
            for s: Float in [-1, 1] {
                d.rod([1.097, 0.041, -0.716], [1.097 + 0.163 * s, 0.041, -0.512], radius: 0.023, .teal)
            }
            d.rod([1.097, 0.041, -0.716], [1.097, 0.041, 0.023], radius: 0.023, .teal)
        }
    }

    mutating func wipeSeals(_ t: Float) {
        studyBase(3.973, 1.786, .sand)
        box([-1.015, 0.495, -0.819], [1.854, 0.99, 0.082], .wood)
        box([-1.386, 0.519, -0.477], [1.083, 0.067, 0.624], .wood)
        for x: Float in [-1.654, -1.184] {
            cylinder([x, 0.767, -0.463], radius: 0.183, height: 0.432, .sage)
            cylinder([x, 0.993, -0.463], radius: 0.192, height: 0.033, .slate)
        }
        let can = V3(-0.371, 0.38, 0.131)
        cylinder(can, radius: 0.361, height: 0.733, .aluminum)
        cylinder(can, radius: 0.366, height: 0.478, .teal)
        for s: Float in [-1, 1] { cylinder(can + [0, 0.357 * s, 0], radius: 0.376, height: 0.041, .silver) }
        ball(can + [0, 0.387, 0.07], [0.127, 0.021, 0.203], .graphite)
        pouch([0.657, 0, 0.13], [0.816, 0.717, 0.754], seal: phase(t, 0.873, 0.987))
        // Roll the pad over the lip. Its normal follows the wall as it sweeps around the can.
        let wipe = phase(t, 0.018, 0.18), edge = phase(t, 0.18, 0.276) * Float.pi / 2
        let arc = phase(t, 0.276, 0.503)
        let carry = phase(t, 0.589, 0.736), stow = phase(t, 0.74, 0.861)
        let angle = 1.371 * arc
        let radius = 0.31 + 0.105 * sin(edge)
        let x = radius * sin(angle)
        let z = radius * cos(angle) - 0.51 * (1 - wipe)
        let height = 0.701 + 0.105 * cos(edge) - 0.422 * arc
        let up = 0.729 * phase(t, 0.507, 0.585) - 0.927 * stow
        let cloth = V3(-0.371 + x + (1.028 - x) * carry, height + up, 0.131 + z * (1 - carry))
        let yaw = simd_quatf(angle: angle * (1 - carry), axis: [0, 1, 0])
        let pitch = simd_quatf(angle: edge * (1 - carry), axis: [1, 0, 0])
        box(cloth, [0.34, 0.096, 0.296], .sky, radius: 0.041, rotation: yaw * pitch)
        for i in 0 ... 3 {
            let a = Float(i) * 0.422
            group(visible: arc < 0.201 + 0.261 * Float(i)) { d in
                d.ball(can + [0.366 * sin(a), 0.154 - 0.071 * Float(i), 0.366 * cos(a)], V3(repeating: 0.051), .clay)
            }
        }
        box([1.526, 0.057, 0], [0.712, 0.114, 1.421], .sage, radius: 0.026)
        for i in -1 ... 1 {
            let fruit = V3(1.526, 0.278, 0.408 * Float(i))
            ball(fruit, [0.375, 0.361, 0.372], .clay)
            ball(fruit + [0.069, 0.184, 0], [0.187, 0.066, 0.092], .teal)
        }
        exclusion([1.534, 0.52, 0.717], scale: 0.189)
    }

    mutating func returnNotice(_ t: Float, alternate: Bool) {
        studyBase(4.142, 2.676, .sage)
        box([0, 0.012, 0.468], [3.728, 0.024, 1.624], .slate)
        for i in -4 ... 4 { box([Float(i) * 0.399, 0.029, 0.474], [0.224, 0.01, 0.022], .porcelain) }
        brickHouse([-1.316, 0, -0.811])
        let leave = phase(t, 0.197, 0.284)
        let crossed = phase(t, 0.303, 0.541)
        let returning: Float = alternate ? phase(t, 0.82, 1) : 0
        let notice: Float = alternate ? phase(t, 0.614, 0.732) : 0
        let back: Float = alternate ? phase(t, 0.733, 0.812) : 0
        bulletin([-0.119, 0, -0.788], signal: phase(t, 0.014, 0.171))
        bulletin([1.137, 0, -0.788], signal: notice)
        gateArm([-0.414, 0.028, 0.472], open: leave)
        gateArm([0.587, 0.028, 1.28], open: back)
        let lane: Float = alternate ? phase(t, 0.74, 0.82) : 0
        resident([-1.323 + 2.696 * (crossed - returning), 0.028, 0.062 + 0.817 * lane], .teal,
                 stride: sin((crossed + returning) * 4 * .pi))
    }
}

// MARK: - Strong wind

private extension SceneDrawing {
    mutating func utilityPole(_ p: V3) {
        cylinder(p + [0, 0.816, 0], radius: 0.063, height: 1.632, .wood)
        box(p + [0, 1.454, 0], [0.68, 0.073, 0.111], .wood)
        for side: Float in [-1, 1] {
            let tip = p + V3(0.265 * side, 1.538, 0)
            cylinder(tip, radius: 0.04, height: 0.137, .porcelain)
            cylinder(tip, radius: 0.075, height: 0.042, .slate)
        }
    }

    mutating func gustTree(_ p: V3, bend: Float) {
        let knot = p + V3(0.067 * bend, 0.744, 0)
        rod(p, knot, radius: 0.086, .wood)
        for i in -1 ... 1 {
            let q = knot + V3(0.225 * Float(i) + 0.231 * bend, 0.45 - 0.221 * abs(Float(i)), 0)
            rod(knot, q, radius: 0.041, .wood)
            ball(q, [0.521, 0.662, 0.577], i == 0 ? .teal : .sage)
        }
    }

    mutating func highVehicle(_ p: V3) {
        box(p + [0, 0.251, 0], [0.692, 0.156, 1.201], .graphite, radius: 0.023)
        box(p + [0, 0.701, 0.147], [0.716, 0.761, 0.913], .silver, radius: 0.026)
        box(p + [0, 0.501, -0.433], [0.649, 0.612, 0.347], .blue, radius: 0.039)
        for s: Float in [-1, 1] {
            box(p + [s * 0.166, 0.709, 0.61], [0.307, 0.681, 0.029], .slate)
            box(p + [s * 0.176, 0.686, 0.631], [0.027, 0.586, 0.022], .aluminum)
            box(p + [s * 0.25, 0.227, 0.611], [0.116, 0.066, 0.022], .clay)
            for z: Float in [-0.39, 0.401] {
                let axle = p + V3(s * 0.299, 0.176, z)
                rod(axle - [0.054, 0, 0], axle + [0.054, 0, 0], radius: 0.172, .rubber)
            }
        }
    }
}

extension SceneDrawing {
    mutating func dryRefuge(_ t: Float, alternate: Bool) {
        refugeSection(t, basement: !alternate, flood: alternate, pet: false)
        for i in -1 ... 1 {
            let y = 1.418 + 0.144 * Float(i)
            let x = 1.404 + 0.21 * sin(9 * t + Float(i))
            rod([x, y, 0.699], [x + 0.484, y, 0.699], radius: 0.023, .sky)
        }
    }

    mutating func leaveTrailer(_ t: Float) {
        studyBase(4.25, 2.056, .sage)
        let behind = phase(t, 0.492, 0.697)
        brickHouse([1.255, 0, -0.371], width: 1.411)
        box([-1.172, 0.602, -0.36], [1.596, 0.747, 0.829], .porcelain, radius: 0.141)
        box([-1.172, 0.876, -0.36], [1.611, 0.159, 0.854], .sky, radius: 0.071)
        box([-1.506, 0.634, 0.061], [0.576, 0.269, 0.04], .slate, radius: 0.018)
        box([-1.506, 0.634, 0.085], [0.039, 0.277, 0.016], .porcelain)
        box([-0.814, 0.54, 0.068], [0.382, 0.622, 0.058], .wood, radius: 0.026)
        for x: Float in [-1.651, -0.732] {
            rod([x, 0.171, -0.754], [x, 0.171, 0.043], radius: 0.171, .rubber)
            rod([x, 0.171, 0.043], [x, 0.171, 0.063], radius: 0.087, .silver)
        }
        rod([-0.582, 0.272, -0.355], [-0.073, 0.198, -0.355], radius: 0.044, .slate)
        let walk = phase(t, 0.029, 0.518)
        group(visible: behind < 0.968) { d in
            d.resident([-0.864 + 2.109 * walk, 0, 0.481 - 0.44 * behind], .teal, scale: 0.84,
                       stride: sin(6 * .pi * walk))
        }
        let gust = phase(t, 0.713, 1)
        gustTree([0.031, 0, -0.641], bend: gust)
        for i in -1 ... 1 {
            let root = V3(-1.967 + gust * 0.811, 1.24 + Float(i) * 0.162, -0.173)
            rod(root, root + [0.127 + 0.957 * gust, 0, 0], radius: 0.021, .sky)
        }
    }

    mutating func roadCover(_ t: Float, alternate: Bool) {
        studyBase(4.283, 2.472, .sage)
        box([0, 0.01, -0.715], [4.244, 0.021, 0.937], .slate)
        for i in -3 ... 3 { box([Float(i) * 0.601, 0.024, -0.715], [0.34, 0.011, 0.031], .porcelain) }
        gustTree([-1.622, 0, 0.321], bend: 0.64 * t)
        utilityPole([-0.619, 0, -0.127])
        rod([-0.883, 1.605, -0.127], [-2.033, 1.327, -0.141], radius: 0.021, .ink)
        exclusion([-1.082, 0.211, 0.668], scale: 0.159)
        let move = phase(t, 0.061, 0.801)
        let position = V3(0.179 + 1.012 * move, 0, 0.789 - 0.352 * move)
        group(visible: alternate) { d in
            d.box([1.24, 0.444, 0.109], [1.51, 0.888, 0.169], .slate, radius: 0.024)
            d.box([1.24, 0.907, 0.534], [1.614, 0.144, 1.052], .silver, radius: 0.035)
            d.box([1.911, 0.432, 0.532], [0.136, 0.864, 0.856], .slate)
            d.resident(position, .blue, stride: sin(4 * .pi * move))
        }
        group(visible: !alternate) { d in
            d.box([1.247, 0.288, 0.327], [1.717, 0.312, 0.816], .teal, radius: 0.102)
            d.box([1.143, 0.557, 0.327], [1.042, 0.303, 0.739], .graphite, radius: 0.116)
            d.box([1.143, 0.723, 0.327], [0.93, 0.087, 0.747], .teal, radius: 0.041)
            for s: Float in [-1, 1] {
                let x = 1.247 + 0.528 * s
                d.rod([x, 0.174, -0.087], [x, 0.174, 0.738], radius: 0.174, .rubber)
                d.rod([x, 0.174, 0.741], [x, 0.174, 0.752], radius: 0.103, .silver)
            }
            let open = phase(t, 0, 0.283) - phase(t, 0.799, 1)
            d.panel([1.495, 0.241, 0.742], width: 0.567, height: 0.41, angle: -.pi + open * 1.307, window: true)
            d.group(visible: move < 0.979) { body in
                let enter = phase(t, 0.605, 0.798)
                body.resident([position.x, 0, 0.923 - 0.372 * enter], .blue, scale: 0.87, stride: sin(4 * .pi * move))
            }
        }
    }

    mutating func wheelGap(_ t: Float, alternate: Bool) {
        studyBase(4.221, 4.864, .sage)
        box([-0.433, 0.018, 0], [2.981, 0.036, 4.831], .slate)
        for i in -4 ... 3 {
            let z = Float(i) * 0.57 + 0.437 * (2 * t - t * t)
            box([-0.467, 0.041, z], [0.041, 0.01, 0.271], .porcelain)
        }
        let slow = phase(t, 0.023, 0.896)
        highVehicle([-0.886, 0.036, 0.296 - 1.939 * slow])
        group(visible: !alternate) { $0.brickHouse([1.482, 0, -1.416], width: 1.074) }
        group(visible: alternate) { d in
            d.box([1.502, 0.029, -1.167], [1.042, 0.058, 2.37], .sand)
            for x: Float in [1.109, 1.901] { d.box([x, 0.067, -1.184], [0.038, 0.017, 1.906], .porcelain) }
        }
        let hub = V3(0.224, 0.872, 1.77)
        box([0.193, 0.269, 1.669], [2.815, 0.421, 0.685], .graphite, radius: 0.157)
        rod(hub, hub - [0, 0.559, 0.337], radius: 0.172, .ink)
        let steer = simd_quatf(angle: -0.226 * phase(t, 0.609, 0.981), axis: [0, 0, 1])
        func rim(_ index: Int) -> V3 {
            let a = Float(index) * .pi / 16
            return hub + steer.act([0.597 * cos(a), 0.597 * sin(a), 0])
        }
        for i in 0 ..< 32 { rod(rim(i), rim(i + 1), radius: 0.047, .rubber) }
        for i in [0, 16, 24] { rod(hub, rim(i), radius: 0.061, .graphite) }
        ball(hub, [0.487, 0.346, 0.164], .slate, rotation: steer)
        for s: Float in [-1, 1] {
            let turn = simd_quatf(angle: s > 0 ? 0 : .pi, axis: [0, 1, 0])
            let grip = turn * simd_quatf(angle: -.pi / 2, axis: [1, 0, 0])
            workingHand(at: rim(s > 0 ? 0 : 16), .grip(radius: 0.047, open: 0),
                        rotation: steer * grip, side: s, scale: 0.448)
        }
        let gauge = V3(-0.834, 0.602, 1.401)
        rod(gauge, gauge + [0, 0, 0.047], radius: 0.274, .porcelain)
        let angle = -0.822 + 1.933 * slow
        rod(gauge + [0, 0, 0.064], gauge + [-0.211 * sin(angle), 0.211 * cos(angle), 0.064], radius: 0.018, .clay)
    }

    mutating func reportWire(_ t: Float) {
        // The figure is 0.43 high, so one metre is 0.253. The marks start under the nearest part of the wire.
        studyBase(4.9, 1.936, .sage)
        for i in 0 ... 10 {
            box([0.487 - 0.253 * Float(i), 0.008, 0.787], [0.026, 0.016, i.isMultiple(of: 5) ? 0.23 : 0.12], .porcelain)
        }
        utilityPole([1.63, 0, -0.456])
        let wire: [V3] = [[1.364, 1.607, -0.456], [1.17, 0.773, -0.436], [1.027, 0.243, -0.283],
                          [0.831, 0.032, -0.049], [0.556, 0.032, 0.13], [0.487, 0.032, 0.462],
                          [0.689, 0.032, 0.607], [1.04, 0.032, 0.589]]
        for i in 1 ..< wire.count { rod(wire[i - 1], wire[i], radius: 0.031, .ink) }
        let stop = phase(t, 0, 0.277)
        resident([-2.34 + 0.09 * stop, 0, 0.392], .teal, scale: 0.6, stride: sin(.pi * stop))
        exclusion([-1.93, 0.17, 0.392], scale: 0.13, shown: stop > 0.67)
        let alert = phase(t, 0.393, 0.703)
        let phone = V3(-0.764, 0.508 + 0.337 * alert, -0.118)
        box(phone, [0.601, 1.041, 0.115], .ink, radius: 0.056)
        box(phone + [0, 0, 0.062], [0.529, 0.902, 0.016], .sky)
        group(visible: alert > 0.51) { d in
            let pin = phone + V3(0, 0.123, 0.088)
            d.ball(pin, [0.28, 0.28, 0.044], .blue)
            d.ball(pin + [0, 0, 0.02], [0.119, 0.119, 0.031], .porcelain)
            for side: Float in [-1, 1] {
                d.rod(pin + [side * 0.102, -0.037, 0], pin + [0, -0.226, 0], radius: 0.03, .blue)
            }
            for i in 0 ... 1 {
                d.box(phone + [0, -0.209 - 0.094 * Float(i), 0.08], [0.364, 0.034, 0.016], .slate)
            }
        }
    }

    mutating func stormKit(_ t: Float) {
        studyBase(4.246, 2.141)
        box([-1.471, 0.007, 0], [1.272, 0.014, 2.097], .sage)
        for s: Float in [-1, 1] { box([-0.804, 0.616, 0.809 * s], [0.083, 1.232, 0.451], .porcelain) }
        box([-0.804, 1.274, 0], [0.116, 0.098, 2.094], .porcelain)
        let warn = phase(t, 0.02, 0.178), carry = phase(t, 0.187, 0.598)
        let chair = V3(-1.473 + 1.314 * carry, 0.014 + 0.118 * sin(.pi * carry), 0)
        box(chair + [0, 0.416, 0], [0.629, 0.074, 0.594], .teal, radius: 0.034)
        for s: Float in [-1, 1] {
            let foot = chair + V3(s * 0.253, 0, 0)
            rod(foot + [0, 0, -0.234], foot + [0, 0.924, -0.257], radius: 0.035, .wood)
            rod(foot + [0, 0, 0.234], foot + [0, 0.426, 0.234], radius: 0.035, .wood)
        }
        for y: Float in [0.681, 0.859] { box(chair + [0, y, -0.258], [0.568, 0.123, 0.057], .teal, radius: 0.022) }
        contact([chair.x, 0, chair.z], width: 0.836, depth: 0.833)
        bulletin([0.674, 0, -0.687], signal: warn)
        let phone = V3(1.543, 0.401, -0.717)
        box(phone, [0.447, 0.791, 0.092], .graphite, radius: 0.043)
        box(phone + [0, 0, 0.051], [0.391, 0.666, 0.016], .porcelain)
        let charge = phase(t, 0.182, 1)
        let height = 0.047 + charge * 0.407
        box(phone + [0, -0.21 + height / 2, 0.066], [0.215, height, 0.017], .teal)
        rod([1.543, 0.016, -0.69], [1.843, 0.016, -0.424], radius: 0.017, .ink)
        box([1.877, 0.071, -0.343], [0.25, 0.142, 0.326], .blue, radius: 0.063)
        box([1.091, 0.052, 0.433], [1.31, 0.104, 0.74], .slate, radius: 0.033)
        for i in 0 ... 2 {
            let u = phase(t, 0.426 + 0.093 * Float(i), 0.789 + 0.093 * Float(i))
            let p = V3(0.661 + 0.431 * Float(i), 0.997 - 0.893 * u, 0.414)
            if i == 0 {
                cylinder(p + [0, 0.299, 0], radius: 0.146, height: 0.598, .water)
                cylinder(p + [0, 0.631, 0], radius: 0.075, height: 0.063, .blue)
            } else if i == 1 {
                cylinder(p + [0, 0.179, 0], radius: 0.179, height: 0.358, .aluminum)
                cylinder(p + [0, 0.179, 0], radius: 0.184, height: 0.235, .wood)
            } else {
                box(p + [0, 0.241, 0], [0.364, 0.482, 0.261], .porcelain, radius: 0.042)
                box(p + [0, 0.241, 0.137], [0.213, 0.064, 0.015], .teal)
                box(p + [0, 0.241, 0.137], [0.064, 0.213, 0.015], .teal)
            }
        }
    }

    mutating func wetEquipment(_ t: Float, alternate: Bool) {
        studyBase(3.817, 1.828, .silver)
        let water = phase(t, 0.014, 0.441), blocked = phase(t, 0.357, 0.802)
        let flood: Float = alternate ? -1.146 : 1.05
        ball([flood, 0.008, 0.105], [0.889 + 0.541 * water, 0.074, 0.709 + 0.397 * water], .water)
        resident([-1.146, 0.019, 0.191], .teal, scale: 1.756)
        for i in -2 ... 2 {
            let a = Float(i)
            box([0.173 * a, 0.041, -0.522 + 0.101 * cos(a)], [0.122, 0.078, 0.476], .wood,
                rotation: simd_quatf(angle: 0.622 * a, axis: [0, 1, 0]))
        }
        let appliance = V3(1.093, 0.507, 0.014)
        box(appliance, [0.993, 1.014, 0.815], .porcelain, radius: 0.052)
        let front = appliance + V3(0, -0.096, 0.391)
        rod(front, front + [0, 0, 0.072], radius: 0.32, .graphite)
        rod(front + [0, 0, 0.071], front + [0, 0, 0.079], radius: 0.245, .glass)
        box(appliance + [-0.177, 0.341, 0.418], [0.452, 0.118, 0.033], .slate, radius: 0.014)
        rod(appliance + [0.313, 0.35, 0.398], appliance + [0.313, 0.35, 0.461], radius: 0.074, .ink)
        group(visible: !alternate) { d in
            for i in -2 ... 2 {
                let x = 0.163 * Float(i)
                let top = appliance + V3(x, 0.51, 0.22)
                d.ball(top, [0.144, 0.035, 0.349], .water)
                d.ball(top + [0, -0.137 - 0.298 * water + 0.07 * sin(Float(i)), 0.259],
                       [0.052, 0.173, 0.047], .water)
            }
        }
        exclusion([-0.166, 0.693, 0.377], scale: 0.136 + 0.173 * blocked)
    }
}
#endif
