#if DEBUG
import Foundation
import simd

private let alpineUp = V3(0, 1, 0)
private let alpineX = V3(1, 0, 0)
private let alpineZ = V3(0, 0, 1)

private extension SceneDrawing {
    func bendPoint(_ a: V3, _ b: V3, length: Float, pole: V3) -> V3 {
        let axis = simd_normalize(b - a)
        let reach = simd_length_squared(b - a) * 0.25
        let direction = simd_normalize(pole - axis * simd_dot(axis, pole))
        return (a + b) * 0.5 + direction * sqrt(max(0, length * length - reach))
    }

    mutating func mountainLink(_ a: V3, _ b: V3, _ width: Float, _ profile: SceneProfile, _ tint: SceneTint) {
        let q = simd_quatf(from: alpineUp, to: simd_normalize(b - a))
        turned((a + b) / 2, [width, simd_distance(a, b), width], profile, tint, rotation: q)
    }
}

extension SceneDrawing {
    /// Footfalls are in terrain coordinates. One boot is planted while the other advances.
    /// The two ends of the path lie on one plane, which also supplies the angle of each sole.
    mutating func hiker(_ a: V3, to b: V3? = nil, progress: Float = 0, size s: Float = 0.8,
                        facing: Float = 0, coat: SceneTint = .amber, squat: Float = 0,
                        phone: Float? = nil, point: Float = 0, helmet: Bool = false) {
        let path = (b ?? a) - a
        let distance = simd_length(path)
        let yaw = distance > 0 ? atan2(path.x, path.z) : facing
        let pitch = distance > 0 ? asin(path.y / distance) : 0
        let look = simd_quatf(angle: yaw, axis: alpineUp)
        let foot = look * simd_quatf(angle: -pitch, axis: alpineX)
        let right = look.act(alpineX)
        let forward = look.act(alpineZ)
        let count = max(2, Int(ceil(distance / (0.185 * s))))
        let beat = Float(count) * progress
        let step = min(count - 1, Int(beat))
        let f = beat - Float(step)
        let swing: Float = step.isMultiple(of: 2) ? 1 : -1
        let moving = distance > 0 && progress > 0 && progress < 1
        let lift: Float = moving ? pow(sin(.pi * f), 2) : 0
        let center = a + path * progress
        let stanceHeight = 0.462 + 0.018 * lift - 0.255 * squat - 0.098 * abs(sin(pitch))
        let pelvis = center + look.act(V3(-swing * 0.023 * lift, stanceHeight,
                                         -0.123 * squat) * s)
        let lean = 0.075 + 0.89 * squat + max(0, pitch) * 0.25
        let trunk = look * simd_quatf(angle: lean, axis: alpineX)
        func body(_ p: V3) -> V3 { pelvis + trunk.act(p * s) }
        turned(body([0, 0.143, 0]), V3(0.303, 0.371, 0.193) * s, .jacket, coat, rotation: trunk)
        ball(pelvis, V3(0.265, 0.155, 0.181) * s, .graphite, rotation: look)
        rod(body([0, 0.272, 0]), body([0, 0.374, 0]), radius: 0.057 * s, .fabric)
        let head = body([0, 0.416, 0.012])
        turned(head, V3(0.175, 0.207, 0.188) * s, .face, .skin, rotation: trunk)
        turned(body([0, 0.46, -0.005]), V3(0.189, 0.124, 0.204) * s, .hair, .ink, rotation: trunk)
        ball(body([0, 0.412, 0.103]), V3(0.034, 0.038, 0.034) * s, .skin)
        if helmet {
            turned(body([0, 0.486, -0.003]), V3(0.218, 0.148, 0.235) * s, .hair, .gold, rotation: trunk)
            ball(body([0, 0.433, 0.076]), V3(0.19, 0.062, 0.085) * s, .blue, rotation: trunk)
        }
        for side: Float in [-1, 1] {
            let from = Float(max(0, step - 1))
            let to = Float(min(count, step + 1))
            let stance = side == swing ? from + (to - from) * phase(f, 0, 1) : Float(step)
            let rise: Float = side == swing ? lift * 0.085 : 0
            let sole = a + path * (stance / Float(count)) + right * (side * 0.081 * s) + alpineUp * (rise * s)
            let ankle = sole + foot.act(V3(0, 0.06, 0) * s)
            let hip = pelvis + right * (side * 0.071 * s)
            let knee = bendPoint(hip, ankle, length: 0.257 * s, pole: forward)
            mountainLink(hip, knee, 0.14 * s, .trousers, .graphite)
            ball(knee, V3(repeating: 0.097 * s), .graphite)
            mountainLink(knee, ankle, 0.103 * s, .shin, .slate)
            box(sole + foot.act(V3(0, 0.036, 0.026) * s), V3(0.105, 0.072, 0.187) * s,
                .rubber, radius: 0.021 * s, rotation: foot)

            let shoulder = body([0.135 * side, 0.251, 0])
            let sweep = min(0.151, max(-0.151, (progress - stance / Float(count)) * distance / s))
            var wrist = shoulder + look.act(V3(side * 0.038, -0.291 + 0.12 * squat, 0.062 + sweep) * s)
            if side > 0, let phone {
                wrist += (body([0.124, 0.386, 0.036]) - wrist) * phone
                let device = wrist - right * (0.024 * s) + alpineUp * (0.026 * s)
                box(device, V3(0.028, 0.156, 0.084) * s, .ink, radius: 0.012 * s, rotation: look)
                box(device - right * (0.015 * s), V3(0.006, 0.134, 0.077) * s, .sky, rotation: look)
            }
            if side < 0 {
                wrist += (shoulder + forward * (0.374 * s) - wrist) * point
            }
            let elbow = bendPoint(shoulder, wrist, length: 0.194 * s, pole: right * side - alpineUp - forward)
            mountainLink(shoulder, elbow, 0.105 * s, .sleeve, coat)
            ball(elbow, V3(repeating: 0.084 * s), coat)
            mountainLink(elbow, wrist, 0.084 * s, .forearm, coat)
            ball(wrist, V3(0.066, 0.087, 0.069) * s, .skin, rotation: look)
        }
    }
}

private extension SceneDrawing {
    mutating func alpineBase(_ tint: SceneTint, y: Float = 0) {
        box([0, y - 0.118, 0], [4.56, 0.236, 3.16], tint, radius: 0.091)
        contact([0, y - 0.236, 0], width: 5.22, depth: 3.87)
    }

    mutating func ridgePine(_ root: V3, _ h: Float, tilt: Float = 0) {
        let q = simd_quatf(angle: tilt, axis: alpineZ)
        let axis = q.act(alpineUp)
        rod(root, root + axis * (h * 0.87), radius: h * 0.042, .wood)
        for i in 0 ..< 3 {
            let r = (0.45 - Float(i) * 0.085) * h
            let center = root + axis * (h * (0.426 + Float(i) * 0.18))
            turned(center, [r, h * 0.448, r], SceneProfile([[0, 0.89], [0.08, 1], [1, 0.034]]),
                   i == 1 ? .teal : .sage, rotation: q)
        }
    }

    mutating func alpineTent(_ p: V3, size s: Float) {
        for side: Float in [-1, 1] {
            let q = simd_quatf(angle: side * 0.675, axis: alpineZ)
            box(p + V3(0.245 * side, 0.31, 0) * s, V3(0.052, 0.787, 0.895) * s,
                .gold, rotation: q)
            rod(p + V3(side * 0.49, 0, 0.45) * s, p + V3(0, 0.62, 0.45) * s, radius: 0.021 * s, .ink)
        }
        box(p + V3(0, 0.02, 0) * s, V3(0.966, 0.04, 0.887) * s, .fabric)
    }

    mutating func alpineCabin(_ p: V3, s: Float) {
        box(p + V3(0, 0.4, 0) * s, V3(1.26, 0.8, 0.92) * s, .porcelain, radius: 0.018 * s)
        box(p + V3(-0.252, 0.282, 0.47) * s, V3(0.324, 0.564, 0.03) * s, .wood)
        box(p + V3(0.281, 0.423, 0.47) * s, V3(0.379, 0.326, 0.03) * s, .blue)
        for side: Float in [-1, 1] {
            box(p + V3(side * 0.353, 0.91, 0) * s, V3(0.784, 0.089, 1.021) * s, .slate,
                radius: 0.017 * s, rotation: simd_quatf(angle: -0.411 * side, axis: alpineZ))
        }
    }

    mutating func signalArcs(_ p: V3, strength: Float, tint: SceneTint = .teal) {
        for i in 0 ..< 3 {
            let r = (0.108 + Float(i) * 0.094) * (0.71 + strength * 0.29)
            func arc(_ j: Int) -> V3 {
                let angle = (Float(j) - 2) * 0.35
                return p + V3(cos(angle) * r, sin(angle) * r, 0)
            }
            group(visible: strength > 0.02 + Float(i) * 0.25) { d in
                for j in 0 ..< 4 { d.rod(arc(j), arc(j + 1), radius: 0.02, tint) }
            }
        }
    }
}

// MARK: - Avalanche

private extension SceneDrawing {
    /// Positive Z is downhill. The snow layer lies on a separate rock bed.
    mutating func releaseBowl(_ t: Float, slide: Bool) {
        alpineBase(.porcelain)
        let angle: Float = 0.646
        let q = simd_quatf(angle: angle, axis: alpineX)
        let incline = tan(angle)
        let normal = q.act(alpineUp)
        let midpoint = V3(0, 0.77 * incline, -0.77)
        box(midpoint - normal * 0.154, [4.34, 0.308, 1.93], .silver, radius: 0.037, rotation: q)
        box(midpoint - normal * 0.033, [4.36, 0.068, 1.93], .porcelain, radius: 0.02, rotation: q)
        for i in 0 ..< 9 {
            let z = -1.47 + 0.159 * Float(i)
            let h = -z * incline
            box([0, h * 0.5 - 0.059, z], [4.19, h + 0.07, 0.164], .slate)
        }
        for side: Float in [-1, 1] {
            ridgePine([side * 1.79, 0.74 * incline, -0.74], 0.986)
            ridgePine([side * 1.49, 1.17 * incline, -1.17], 0.664)
        }
        let fracture = phase(t, 0.06, 0.21)
        group(visible: slide) { d in
            for j in 0 ..< 8 {
                let x = -1.016 + Float(j) * 0.254
                let dz: Float = j.isMultiple(of: 2) ? -0.067 : 0.067
                let z: Float = j.isMultiple(of: 2) ? -1.387 : -1.454
                let a = V3(x, -z * incline + 0.015, z)
                let b = V3(x + 0.254, -(z + dz) * incline + 0.015, z + dz)
                d.rod(a, b, radius: 0.008 + 0.023 * fracture, .graphite)
            }
            for i in 0 ..< 24 {
                let lane = Float(i % 6) - 2.5
                let row = Float(i / 6)
                let delay = 0.014 * abs(lane) + 0.013 * row
                let move = phase(t, 0.16 + delay, 0.89 + delay)
                let spread = phase(move, 0.48, 0.98)
                let x = lane * (0.331 + spread * 0.093)
                let z = -1.244 + row * 0.246 + (1.595 + row * 0.029) * move
                let y = max(0, -z * incline) + 0.076
                let roll = simd_quatf(angle: sin(Float(i)) * spread, axis: alpineUp)
                let turn = simd_quatf(angle: angle * (1 - phase(z, -0.12, 0.12)), axis: alpineX)
                d.box([x, y, z], [0.327, 0.131, 0.302], i.isMultiple(of: 4) ? .silver : .porcelain,
                      radius: 0.036, rotation: roll * turn)
                d.ball([x + 0.11, y + 0.031, z + 0.065], [0.228, 0.162, 0.218], .porcelain)
            }
        }
    }
}

extension SceneDrawing {
    mutating func secondSlab(_ t: Float, alternate: Bool) {
        releaseBowl(t, slide: !alternate)
        for i in 0 ..< 12 {
            let x = -0.648 + Float(i % 6) * 0.248
            ball([x, 0.071, 0.776 + 0.272 * Float(i / 6)], [0.444, 0.26 + 0.082 * cos(Float(i)), 0.407], .silver)
        }
        rod([0, 0.116, 0.918], [0, 0.716, 0.918], radius: 0.018, .ink)
        box([0.108, 0.657, 0.918], [0.215, 0.123, 0.027], .amber)
        let p: Float = alternate ? phase(t, 0.06, 0.78) : 0
        hiker([1.88, 0, 1.071], to: [0.854, 0, 1.071], progress: p, helmet: true)
        contact([1.88 - 1.026 * p, 0, 1.071], width: 0.54, depth: 0.29)
    }

    mutating func snowRunout(_ t: Float) {
        releaseBowl(t, slide: true)
        // Continue the two edges of the exposed area onto the flat valley floor.
        for side: Float in [-1, 1] {
            rod([1.09 * side, 1.058, -1.385], [1.275 * side, 0.016, 0], radius: 0.022, .amber)
            rod([1.275 * side, 0.016, 0], [1.455 * side, 0.016, 1.42], radius: 0.022, .amber)
        }
    }

    mutating func snowSearchTeam(_ t: Float, alternate: Bool) {
        alpineBase(.porcelain)
        for i in 0 ..< 22 {
            let x = -1.04 + Float(i % 6) * 0.54
            let z = -1.1 + Float(i / 6) * 0.691
            ball([x, 0, z], [0.49, 0.09 + 0.132 * abs(sin(Float(i))), 0.464], .silver)
        }
        let p = phase(t, 0, 0.94)
        hiker([-0.777, 0, -1.31], to: [-0.777, 0, 1.246], progress: p, coat: .teal, helmet: true)
        contact([-0.777, 0, -1.31 + 2.556 * p], width: 0.391, depth: 0.465)
        group(visible: !alternate) { d in
            d.hiker([0.831, 0, -1.31], to: [0.831, 0, 1.246], progress: p, coat: .blue, helmet: true)
            // Separate inset. The distance in the guide cannot be read from this cutaway.
            d.box([-3.427, -0.118, -0.76], [1.234, 0.236, 1.349], .porcelain, radius: 0.091)
            d.hiker([-3.427, 0, -0.76], size: 1.054, facing: 0.24, phone: phase(t, 0, 0.26), helmet: true)
            d.signalArcs([-3.266, 0.948, -0.626], strength: phase(t, 0.18, 0.42))
        }
        for i in 0 ..< 10 {
            let z = -1.283 + Float(i) * 0.256
            let side: Float = i.isMultiple(of: 2) ? 1 : -1
            group(visible: z < -1.39 + 2.556 * p) { d in
                d.ball([-0.777 + side * 0.063, 0.004, z], [0.09, 0.012, 0.158], .slate)
            }
        }
    }

    mutating func partnerSnowKit(_ t: Float, alternate: Bool) {
        alpineBase(.porcelain)
        for side: Float in [-1, 1] {
            let x = side * 1.083
            hiker([x, 0, -0.39], size: 1.604, coat: side < 0 ? .teal : .blue, helmet: true)
            contact([x, 0, -0.39], width: 0.83, depth: 0.618)
            let beacon = V3(x, 1.01, -0.197)
            rod([x - 0.174, 1.24, -0.28], beacon, radius: 0.027, .graphite)
            box(beacon, [0.18, 0.237, 0.081], .amber, radius: 0.032)
            box(beacon + [0, 0.044, 0.043], [0.116, 0.069, 0.011], .ink)
            signalArcs(beacon + [0.11, 0, 0.04], strength: phase(t, 0.04, 0.49))
            let bag = V3(x, 0.327, 0.671)
            box(bag, [0.552, 0.654, 0.299], .leather, radius: 0.118)
            box(bag + [0, 0, 0.11], [0.458, 0.534, 0.121], .ink, radius: 0.056)
            let deploy = phase(t, 0.21, 0.89)
            let blade = bag + V3(-0.093 - 0.489 * deploy, -0.143, 0.184)
            box(blade, [0.314, 0.322, 0.051], .aluminum, radius: 0.023)
            for sign: Float in [-1, 1] {
                box(blade + [sign * 0.142, 0, 0.029], [0.026, 0.306, 0.073], .slate, radius: 0.009)
            }
            let top = blade + [0, 0.699 + 0.35 * deploy, 0]
            rod(blade, top, radius: 0.029, .graphite)
            rod(top - [0.101, 0, 0], top + [0.101, 0, 0], radius: 0.041, .gold)
            group(visible: !alternate || side < 0) { d in
                for j in 0 ..< 3 {
                    let dx = 0.064 * Float(j - 1) * (1 - deploy)
                    let dy = 0.467 * Float(j) * deploy
                    let end = bag + V3(0.14 + 0.438 * deploy + dx, -0.28 + dy, 0.194)
                    d.rod(end, end + [0, 0.468, 0], radius: 0.025, .blue)
                    d.rod(end, end + [0, 0.08, 0], radius: 0.026, .gold)
                }
            }
            contact([x, 0, 0.69], width: 1.21, depth: 0.56)
        }
    }
}

private extension SceneDrawing {
    /// Supine patient. The infant has a rounder skull, shorter limbs and a narrower chest.
    mutating func snowPatient(infant: Bool) {
        let crown: Float = infant ? 0.504 : 0.416
        let chest: Float = infant ? 0.685 : 1.155
        let hipX: Float = -0.892 + chest
        let limb: Float = infant ? 0.282 : 0.583
        let width: Float = infant ? 0.435 : 0.669
        let h: Float = infant ? 0.217 : 0.258
        let head = V3(-1.135, crown / 2, 0)
        let up = simd_quatf(angle: .pi / 2, axis: alpineZ)
        ball(head, [crown, crown, crown * 0.94], .skin)
        ball(head + [-0.139, 0, 0], [crown * 0.52, crown * 0.98, crown * 0.962], .fabric)
        ball(head + [0.033, crown * 0.49, 0], [0.079, 0.064, 0.066], .skin)
        for side: Float in [-1, 1] {
            ball(head + [-0.023, crown * 0.46, 0.079 * side], [0.023, 0.021, 0.044], .graphite)
            let shoulder = V3(-0.723, h, width * 0.422 * side)
            let elbow = shoulder + [limb * 0.67, -0.062, side * 0.128]
            let hand = elbow + [limb * 0.68, -0.031, -side * 0.056]
            mountainLink(shoulder, elbow, width * 0.389, .sleeve, .blue)
            mountainLink(elbow, hand, width * 0.326, .forearm, .blue)
            ball(hand, [0.173, 0.136, 0.12], .fabric)
            let hip = V3(hipX, 0.156, width * 0.223 * side)
            let knee = hip + [limb, infant ? 0.119 : 0.043, side * 0.049]
            let ankle = hip + [2 * limb, -0.014, 0]
            mountainLink(hip, knee, width * 0.513, .trousers, .slate)
            mountainLink(knee, ankle, width * 0.413, .shin, .slate)
            ball(ankle + [0, 0.06, 0], [width * 0.376, width * 0.591, width * 0.335], .ink)
        }
        rod([-1.041, h, 0], [-0.659, h, 0], radius: 0.126, .fabric)
        turned([-0.892 + chest / 2, h, 0], [1.72 * h, chest, width], .jacket, .blue, rotation: up)
        ball([hipX, 0.166, 0], [0.361, 0.313, width], .slate)
        contact([-1.11, 0, 0], width: 0.775, depth: 0.731)
        contact([-0.373, 0, 0], width: 1.86, depth: 1.18)
    }
}

extension SceneDrawing {
    mutating func breathingAccess(_ t: Float, alternate: Bool) {
        alpineBase(.porcelain)
        snowPatient(infant: alternate)
        for i in 0 ..< 7 {
            let x = -1.88 + Float(i) * 0.618
            ball([x, 0.099, 1.092], [0.949, 0.504, 0.752], .silver)
        }
        // The helper leans from the near hip. The head turns sideways, clear of the face.
        let lean = phase(t, 0.03, 0.86)
        let hip = V3(-1.094, 0.441, -1.093)
        let angle: Float = 0.235 + (alternate ? 0.995 : 1.078) * lean
        let tilt = simd_quatf(angle: angle, axis: alpineX)
        func torso(_ v: V3) -> V3 { hip + tilt.act(v) }
        turned(torso([0, 0.442, 0]), [0.797, 0.933, 0.465], .jacket, .teal, rotation: tilt)
        for side: Float in [-1, 1] {
            let knee = hip + [side * 0.41, -0.298, 0.297]
            let support = V3(-1.094 + side * 0.64, 0.08, -0.27)
            let shoulder = torso([side * 0.338, 0.696, 0])
            let elbow = bendPoint(shoulder, support, length: 0.641, pole: [side, 0, -1])
            mountainLink(hip + [side * 0.158, 0, 0], knee, 0.364, .trousers, .graphite)
            mountainLink(knee, knee - [0, 0, 0.667], 0.26, .shin, .slate)
            mountainLink(shoulder, elbow, 0.24, .sleeve, .teal)
            mountainLink(elbow, support, 0.191, .forearm, .teal)
            ball(support, [0.187, 0.162, 0.312], .fabric)
        }
        let head = torso([0, 1.082, 0])
        let turn = tilt * simd_quatf(angle: 1.421, axis: alpineUp)
        rod(torso([0, 0.762, 0]), head, radius: 0.128, .fabric)
        turned(head, [0.434, 0.528, 0.454], .face, .skin, rotation: turn)
        turned(head + turn.act([0, 0.111, -0.024]), [0.467, 0.363, 0.473], .hair, .wood, rotation: turn)
        ball(head + turn.act([0, -0.045, 0.208]), [0.093, 0.111, 0.083], .skin)
        ball(head + turn.act([-0.198, -0.021, 0]), [0.069, 0.124, 0.093], .skin, rotation: turn)
    }

    mutating func snowInsulation(_ t: Float) {
        alpineBase(.porcelain)
        box([0, 0.018, 0], [3.688, 0.036, 1.392], .sage, radius: 0.016)
        snowPatient(infant: false)
        let open = phase(t, 0.06, 0.641)
        let width = 0.129 + open * 1.167
        let z = -0.648 + width / 2
        box([0.436, 0.521, z], [2.619, 0.117, width], .teal, radius: 0.042)
        for i in 0 ..< 8 {
            let x = -0.703 + Float(i) * 0.325
            ball([x, 0.565, z], [0.332, 0.143, width], .sage)
        }
        for side: Float in [-1, 1] {
            let edge: Float = side < 0 ? 1 : phase(t, 0.613, 0.821)
            let drop = 0.041 + 0.473 * edge
            group(visible: edge > 0) { d in
                d.box([0.436, 0.554 - drop / 2, 0.619 * side], [2.614, drop, 0.103], .teal, radius: 0.015)
            }
            let hood = phase(t, 0.481, 0.96)
            ball([-1.219, 0.162, side * (0.606 - hood * 0.343)], [0.591, 0.367, 0.204], .gold)
        }
        let wrap = phase(t, 0.567, 0.963)
        ball([-1.541 + 0.138 * wrap, 0.206, 0], [0.245, 0.414, 0.624], .gold)
        ball([-0.866, 0.392, -0.472 * (1 - wrap)], [0.155, 0.155, 0.662], .gold)
    }

    mutating func shovelRamp(_ t: Float) {
        alpineBase(.silver)
        // A cutaway along the fall line. The roof above the head never moves.
        box([0, 0.127, -0.542], [4.458, 0.254, 1.727], .porcelain, radius: 0.041)
        box([-1.614, 0.584, -0.542], [1.196, 0.681, 1.72], .porcelain, radius: 0.041)
        box([-1.376, 0.985, -0.539], [1.697, 0.174, 1.72], .porcelain, radius: 0.042)
        ball([-0.819, 0.458, 0.204], [0.434, 0.418, 0.406], .skin)
        ball([-0.98, 0.479, 0.197], [0.21, 0.451, 0.425], .blue)
        rod([-0.747, 0.736, -0.091], [-0.747, 1.632, -0.091], radius: 0.033, .graphite)
        rod([-0.747, 1.49, -0.091], [-0.747, 1.632, -0.091], radius: 0.045, .amber)
        box([0.626, 0.426, -0.937], [3.261, 0.617, 0.909], .porcelain, radius: 0.056)
        for i in 0 ..< 3 {
            let start = Float(i) / 3
            let local = max(0, min(1, (t - start) * 3))
            let sweep = phase(local, 0.17, 0.79)
            let x = 0.903 - Float(i) * 0.574
            let h = 0.217 + Float(i) * 0.127
            let z: Float = i == 0 ? 1.068 : (i == 1 ? -1.058 : 0)
            let dx: Float = i == 2 ? 2.046 : 0.252
            let target: Float = i == 0 ? h / 2 : (i == 1 ? 0.736 + h / 2 : 0.255 + h / 2)
            let center = V3(x + dx * sweep, 0.254 + h / 2, -0.073 + z * sweep)
            let arc = 0.532 * sin(sweep * .pi)
            let snow = center + alpineUp * (arc + (target - center.y) * sweep)
            box(snow, [0.572, h, 0.687], .porcelain, radius: 0.079)
            let blade = snow - alpineUp * (h / 2 - 0.013)
            group(visible: i == 2 ? t >= start : t >= start && t < start + 1 / 3) { d in
                let tool = blade + alpineX * (0.771 * (1 - phase(local, 0, 0.17)))
                let handle = tool + V3(1.02 - 0.627 * sweep, 0.761, -z * 0.411)
                d.box(tool, [0.623, 0.042, 0.717], .slate, radius: 0.019)
                d.box(tool + [0.281, 0.076, 0], [0.056, 0.165, 0.706], .amber, radius: 0.021)
                d.rod(tool + [0.243, 0.131, 0], handle, radius: 0.047, .aluminum)
                d.rod(handle - [0, 0, 0.171], handle + [0, 0, 0.171], radius: 0.059, .amber)
            }
        }
    }
}

// MARK: - Landslides and debris flows

private extension SceneDrawing {
    /// The front advances down a fixed channel. The coarse particles ride in the front.
    mutating func debrisTongue(_ x: Float, from a: Float, to b: Float, y: Float = 0,
                               grade: Float = 0, water: Bool = false) {
        let length = (b - a) * sqrt(1 + grade * grade)
        let q = simd_quatf(angle: atan(grade), axis: alpineX)
        let z = (a + b) / 2
        box([x, y + 0.078 - grade * z, z], [1.183, 0.156, length], water ? .water : .clay,
            radius: 0.031, rotation: q)
        for i in 0 ..< 16 {
            let lane = Float(i % 4) - 1.5
            let depth = Float(i / 4) * 0.215
            let z = b - (b - a) * depth - 0.047 * sin(Float(i))
            let center = V3(x + 0.274 * lane, y + 0.143 - grade * z, z)
            if water {
                ball(center, [0.252, 0.057, 0.181], i.isMultiple(of: 3) ? .sky : .porcelain, rotation: q)
            } else {
                let turn = simd_quatf(angle: 3 * z + Float(i), axis: alpineX)
                let size: Float = i.isMultiple(of: 3) ? 0.236 : 0.179
                box(center, [size, size * 0.81, size], i.isMultiple(of: 3) ? .wood : .slate,
                    radius: 0.058, rotation: turn)
            }
        }
    }

    mutating func valley(_ t: Float) {
        alpineBase(.sand)
        for i in 0 ..< 3 {
            ridgePine([-1.896, 0, 0.766 - 0.911 * Float(i)], 0.928 - 0.159 * Float(i))
        }
        let end = -1.123 + 2.363 * phase(t, 0.016, 0.948)
        debrisTongue(-0.985, from: -1.486, to: end)
    }

    mutating func mountainCar(_ anchor: V3, s: Float, window: Float = 1) {
        func local(_ p: V3) -> V3 { anchor + p * s }
        box(local([0, 0.349, 0]), V3(1.792, 0.373, 0.828) * s, .blue, radius: 0.087 * s)
        box(local([-0.074, 0.928, 0]), V3(1.018, 0.071, 0.82) * s, .aluminum, radius: 0.029 * s)
        for side: Float in [-1, 1] {
            for end: Float in [-1, 1] {
                let axis = simd_quatf(angle: .pi / 2, axis: alpineX)
                let hub = local([0.571 * end, 0.183, side * 0.388])
                cylinder(hub, radius: 0.183 * s, height: 0.136 * s, .rubber, rotation: axis)
                cylinder(hub + alpineZ * (0.069 * side * s), radius: 0.086 * s,
                         height: 0.012 * s, .silver, rotation: axis)
                rod(local([-0.074 + end * 0.693, 0.48, side * 0.369]),
                    local([-0.074 + end * 0.468, 0.917, side * 0.369]), radius: 0.042 * s, .aluminum)
            }
            box(local([-0.074, 0.315 + 0.398 * window, side * 0.367]), V3(1.043, 0.39, 0.031) * s, .glass)
            box(local([0.871, 0.396, side * 0.269]), V3(0.064, 0.119, 0.17) * s, .gold, radius: 0.019 * s)
        }
    }
}

extension SceneDrawing {
    mutating func slideDeparture(_ t: Float, alternate: Bool) {
        alpineBase(.sand)
        ridgePine([-1.909, 0, -0.78], 1.336)
        group(visible: !alternate) { d in
            d.debrisTongue(-1.059, from: -1.49, to: -1.027 + 2.306 * phase(t, 0.089, 0.906))
        }
        group(visible: alternate) { d in
            d.rod([-0.922, 0, -0.886], [-0.922, 1.116, -0.886], radius: 0.052, .graphite)
            let q = simd_quatf(angle: -.pi / 2, axis: alpineZ)
            d.turned([-0.801, 1.067, -0.882], [0.406, 0.469, 0.406],
                     SceneProfile([[0, 0.416], [0.39, 0.46], [1, 1]]), .amber, rotation: q)
            d.signalArcs([-0.553, 1.067, -0.882], strength: 0.54 + 0.46 * t, tint: .amber)
        }
        let p = phase(t, 0, 0.943)
        hiker([0, 0, 0.481], to: [1.852, 0, 0.481], progress: p, size: 1.07)
        contact([p * 1.852, 0, 0.481], width: 0.772, depth: 0.39)
        box([-0.149, 0.176, 0.938], [0.491, 0.352, 0.251], .leather, radius: 0.061)
        for side: Float in [-1, 1] {
            rod([-0.149 + 0.088 * side, 0.302, 0.938], [-0.149 + 0.088 * side, 0.443, 0.938],
                radius: 0.019, .graphite)
        }
        rod([-0.237, 0.443, 0.938], [-0.061, 0.443, 0.938], radius: 0.021, .graphite)
    }

    mutating func debrisAscent(_ t: Float) {
        alpineBase(.clay, y: -0.392)
        let q = simd_quatf(angle: atan(0.229), axis: alpineX)
        box([-1.106, -0.144, 0], [2.332, 0.284, 3.061], .sand, rotation: q)
        let bank = simd_quatf(angle: atan(0.571), axis: alpineZ)
        box([1.151, 0.482, 0], [2.583, 0.288, 3.028], .sage, radius: 0.023, rotation: bank)
        for i in 0 ..< 9 {
            let x = 0.111 + 0.243 * Float(i)
            let h = 0.315 + x * 0.571
            box([x, -0.392 + h / 2, 0], [0.247, h, 2.972], .sand)
        }
        for i in 0 ..< 5 {
            let x = 0.443 * Float(i)
            rod([x, 0.571 * x + 0.002, -1.482], [x, 0.571 * x + 0.002, 1.486], radius: 0.017, .fabric)
        }
        ridgePine([1.758, 1.004, -0.971], 0.879)
        let p = phase(t, 0, 0.918)
        hiker([0, 0, 0], to: [1.849, 1.056, 0], progress: p, size: 0.871)
        debrisTongue(-0.526, from: -1.451, to: -1.033 + 2.368 * phase(t, 0.211, 0.992), grade: 0.229)
    }

    mutating func debrisBridge(_ t: Float, alternate: Bool) {
        alpineBase(.clay, y: -0.332)
        let y: Float = alternate ? -0.013 : 0.317
        for side: Float in [-1, 1] {
            box([1.497 * side, y / 2 - 0.207, 0], [1.49, y + 0.252, 3.09], .sand, radius: 0.044)
            box([1.5 * side, y - 0.037, 0.461], [1.488, 0.074, 0.79], .slate, radius: 0.013)
            for j in 0 ..< 3 {
                let x = (0.962 + Float(j) * 0.542) * side
                box([x, y + 0.004, 0.46], [0.246, 0.01, 0.026], .porcelain)
            }
        }
        box([0, y - 0.062, 0.461], [1.524, 0.124, 0.79], .slate)
        group(visible: !alternate) { d in
            for side: Float in [-1, 1] {
                let z = 0.461 + side * 0.375
                d.rod([-0.786, y + 0.143, z], [0.786, y + 0.143, z], radius: 0.019, .silver)
                for j in -2 ... 2 {
                    let x = 0.385 * Float(j)
                    d.rod([x, y, z], [x, y + 0.143, z], radius: 0.016, .silver)
                }
            }
        }
        mountainCar([-1.673, y, 0.481], s: 0.548)
        let p = phase(t, 0, 0.955)
        let z: Float = alternate ? 0.59 + 0.734 * p : -1.153 + 1.036 * p
        debrisTongue(0, from: -1.469, to: z, y: alternate ? -0.042 : -0.33)
    }

    mutating func bankWarning(_ t: Float, alternate: Bool) {
        alpineBase(.sand, y: -0.528)
        box([0.531, -0.266, 0], [3.452, 0.532, 3.068], .sage, radius: 0.038)
        let p = phase(t, 0, 0.491)
        let drop: Float = alternate ? 0.342 * p : 0
        box([-1.735, -0.303 - drop / 2, 0], [1.057, 0.45 - drop, 3.023], .water, radius: 0.023)
        for i in 0 ..< 5 {
            let z = -1.121 + 0.491 * Float(i) + 0.247 * t
            ball([-1.78 + 0.226 * sin(Float(i)), -0.076 - drop, z], [0.085, 0.022, 0.248], .sky)
        }
        ridgePine([-0.671, 0, -0.655], 1.421, tilt: alternate ? 0 : p * 0.49)
        group(visible: !alternate) { d in
            for i in 0 ..< 6 {
                let z = Float(i) * 0.429 - 1.293
                let dx: Float = i.isMultiple(of: 2) ? 0.165 : 0
                d.rod([-0.587 + dx, 0.006, z], [-0.422 - dx, 0.006, z + 0.429],
                      radius: 0.009 + 0.048 * p, .ink)
            }
        }
        hiker([0.029, 0, 0.664], to: [1.882, 0, 0.664], progress: phase(t, 0.054, 0.98), size: 0.978)
    }

    mutating func slideCall(_ t: Float) {
        valley(t)
        alpineCabin([1.524, 0, -0.917], s: 0.992)
        let walk = phase(t, 0, 0.432)
        let call = phase(t, 0.442, 0.637)
        let warn = phase(t, 0.711, 1)
        hiker([-0.144, 0, 0.641], to: [0.859, 0, 0.641], progress: walk, size: 1.066, phone: call, point: warn)
        hiker([1.837, 0, 0.409], facing: -1.347, coat: .teal)
        signalArcs([0.94, 1.066, 0.594], strength: phase(t, 0.591, 0.745))
        signalArcs([1.076, 0.841, 0.641], strength: warn, tint: .gold)
    }

    mutating func slideWitness(_ t: Float, alternate: Bool) {
        // Both possible second events cross the deposit. The witness and responder remain outside.
        alpineBase(.sand)
        box([-0.991, 0.058, 0], [1.637, 0.116, 2.966], .clay, radius: 0.05)
        for i in 0 ..< 12 {
            let z = -1.133 + 0.72 * Float(i / 3)
            ball([-1.48 + 0.487 * Float(i % 3), 0.118, z], [0.465, 0.307, 0.351], .wood)
        }
        let end = -1.031 + 2.312 * phase(t, 0.131, 0.941)
        group(visible: alternate) { d in d.debrisTongue(-1.034, from: -1.49, to: end, y: 0.11, water: true) }
        group(visible: !alternate) { d in d.debrisTongue(-1.034, from: -1.49, to: end, y: 0.11) }
        let report = phase(t, 0.023, 0.447)
        hiker([1.057, 0, 0.494], size: 1.088, facing: -.pi / 2, point: report)
        hiker([1.582, 0, -0.367], size: 1.133, facing: -1.247, coat: .teal, helmet: true)
        for i in 0 ..< 6 {
            let x = 0.433 - Float(i) * 0.159
            group(visible: report > 0.86) { d in
                d.ball([x, 0.645 + 0.36 * x, 0.612], [0.076, 0.076, 0.076], .gold)
            }
        }
        rod([-0.524, 0.151, 0.611], [-0.524, 0.532, 0.611], radius: 0.018, .ink)
        box([-0.626, 0.465, 0.611], [0.205, 0.131, 0.021], .gold)
    }

    mutating func slideDamage(_ t: Float) {
        let displacement = phase(t, 0.078, 0.879)
        let shift = V3(0.262, -0.29, 0.155) * displacement
        contact([0, -0.924, 0], width: 5.437, depth: 3.741)
        for side: Float in [-1, 1] {
            let offset: V3 = side < 0 ? .zero : shift
            box(offset + [1.047 * side, -0.306, 0], [2.094, 0.612, 2.791], .sand, radius: 0.023)
            box(offset + [1.047 * side, 0.029, 0.805], [2.094, 0.058, 0.779], .slate)
            let pipe = offset + [0, -0.331, 1.409]
            rod(pipe, pipe + [side * 2.06, 0, 0], radius: 0.119, .blue)
            rod(pipe, pipe + [side * 0.107, 0, 0], radius: 0.137, .aluminum)
            let post = offset + [side * 1.731, 0, 0.131]
            rod(post, post + [0, 1.328, 0], radius: 0.052, .wood)
            for wire: Float in [-1, 1] {
                let top = post + [0, 1.282, wire * 0.121]
                let mid = top - V3(side * 0.894, 0.116 + displacement * 0.113, 0)
                let tail = offset + V3(side * 0.226 * displacement, 1.117 - displacement * 0.685, wire * 0.121)
                rod(top, mid, radius: 0.021, .ink)
                rod(mid, tail, radius: 0.021, .ink)
            }
        }
        alpineCabin(shift + [0.782, 0, -0.68], s: 1.086)
        // The section has no room for 10 metres between a person and the torn wires.
        // The phone stands between the post and the cabin, so neither hides its screen.
        let phone = V3(-0.7, 0.38, -0.89)
        box(phone, [0.36, 0.66, 0.084], .ink, radius: 0.038)
        box(phone + [0, 0, 0.047], [0.31, 0.57, 0.016], .sky)
        group(visible: t > 0.88) { d in
            let pin = phone + V3(0, 0.08, 0.064)
            d.ball(pin, [0.17, 0.17, 0.03], .blue)
            d.ball(pin + [0, 0, 0.014], [0.072, 0.072, 0.02], .porcelain)
            for side: Float in [-1, 1] {
                d.rod(pin + [side * 0.062, -0.022, 0], pin + [0, -0.137, 0], radius: 0.018, .blue)
            }
            for i in 0 ... 1 {
                d.box(phone + [0, -0.13 - 0.06 * Float(i), 0.06], [0.21, 0.022, 0.012], .slate)
            }
        }
    }
}

// MARK: - Lightning

private extension SceneDrawing {
    mutating func thunderCloud(_ p: V3, flash: Float) {
        for i in -2 ... 2 {
            let h = 0.603 - 0.106 * abs(Float(i))
            ball(p + [0.268 * Float(i), h / 3, 0], [0.734, h, 0.623], .slate)
        }
        let a = p + [0.138, -0.376, 0.039]
        let b = p + [0.354, -0.351, 0.039]
        group(visible: flash < 0.233 || flash > 0.755) { d in
            d.rod(p + [0.381, 0, 0.039], a, radius: 0.042, .gold)
            d.rod(a, b, radius: 0.042, .gold)
            d.rod(b, p + [0.087, -0.828, 0.039], radius: 0.042, .gold)
        }
    }
}

extension SceneDrawing {
    mutating func thunderShelter(_ t: Float, alternate: Bool) {
        alpineBase(.sage)
        alpineTent([-1.481, 0, -0.418], size: 1.094)
        thunderCloud([-1.37, 1.723, -0.847], flash: t)
        let p = phase(t, 0, 0.697)
        group(visible: !alternate) { d in
            // Open front and side reveal the entrance, wiring and water supply.
            d.box([1.246, 0.766, -0.851], [1.883, 1.532, 0.086], .porcelain)
            d.box([2.147, 0.766, 0.053], [0.081, 1.532, 1.809], .porcelain)
            d.box([1.246, 1.573, 0.053], [2.019, 0.095, 1.93], .slate, radius: 0.044)
            d.box([0.347, 0.766, -0.431], [0.084, 1.532, 0.851], .silver)
            d.box([0.347, 1.367, 0.46], [0.084, 0.333, 0.934], .silver)
            d.box([0.347, 0.766, 0.914], [0.084, 1.532, 0.091], .silver)
            d.rod([1.911, 0, -0.663], [1.911, 0.79, -0.663], radius: 0.044, .blue)
            d.rod([1.911, 0.79, -0.663], [1.669, 0.79, -0.663], radius: 0.044, .aluminum)
            d.box([1.732, 0.541, -0.557], [0.55, 0.136, 0.414], .fabric, radius: 0.059)
            d.rod([0.773, 1.532, -0.773], [0.773, 0.636, -0.773], radius: 0.024, .ink)
            d.box([0.773, 0.637, -0.73], [0.208, 0.262, 0.089], .gold, radius: 0.026)
            d.hiker([-1.546, 0, 0.56], to: [1.338, 0, 0.56], progress: p, size: 1.041, coat: .teal)
        }
        group(visible: alternate) { d in
            d.mountainCar([1.094, 0, -0.171], s: 1.144, window: phase(t, 0.671, 0.978))
            d.group(visible: p < 1) { v in
                v.hiker([-1.546, 0, 0.56], to: [1.185, 0, 0.56], progress: p, size: 1.041,
                        coat: .teal, squat: phase(t, 0.561, 0.697))
            }
            d.group(visible: p >= 1) { v in
                v.ball([1.18, 0.617, 0.018], [0.28, 0.35, 0.243], .teal)
                v.ball([1.213, 0.845, 0.018], [0.177, 0.209, 0.175], .skin)
                v.ball([1.188, 0.906, 0.018], [0.184, 0.134, 0.188], .ink)
            }
        }
    }

    mutating func thunderRidge(_ t: Float) {
        alpineBase(.sage, y: -0.073)
        let q = simd_quatf(angle: -atan(0.329), axis: alpineZ)
        box([0, 0.566, 0], [4.635, 0.229, 3.048], .sage, radius: 0.029, rotation: q)
        for i in 0 ..< 12 {
            let x = -1.992 + 0.356 * Float(i)
            let h = 0.681 - x * 0.329
            box([x, h / 2 - 0.092, 0], [0.357, h, 2.989], .sand)
        }
        ridgePine([-1.765, 1.257, -0.906], 1.512)
        for i in 0 ..< 4 {
            let x = 0.124 + Float(i) * 0.389
            ridgePine([x, 0.684 - x * 0.329, -0.648 + 0.218 * sin(Float(i))], 0.783 + 0.139 * sin(Float(i)))
        }
        let p = phase(t, 0, 1)
        hiker([-1.832, 1.289, 0.366], to: [1.877, 0.069, 0.366], progress: p, size: 0.912)
        for i in 0 ..< 7 {
            let x = -1.471 + Float(i) * 0.575
            rod([x, 0.706 - x * 0.329, 0.796], [x + 0.31, 0.604 - x * 0.329, 0.796], radius: 0.021, .porcelain)
        }
    }

    mutating func thunderSeparation(_ t: Float) {
        alpineBase(.sage)
        box([0, 0.029, -1.124], [4.489, 0.058, 0.824], .water, radius: 0.022)
        for i in 0 ..< 8 {
            let x = -1.876 + Float(i) * 0.528
            ball([x, 0.053, -0.82 - 0.072 * sin(6 * t + Float(i))], [0.367, 0.038, 0.054], .sky)
            let post = V3(x, 0, -0.61)
            rod(post, post + [0, 0.517, 0], radius: 0.029, .aluminum)
        }
        for y: Float in [0.167, 0.397] {
            rod([-1.876, y, -0.61], [1.826, y, -0.61], radius: 0.022, .silver)
        }
        rod([0, 0, -0.66], [0, 1.346, -0.66], radius: 0.051, .graphite)
        let p = phase(t, 0, 0.958)
        for side: Float in [-1, 0, 1] {
            let x = side * (0.345 + 1.299 * p)
            let z = -0.103 + (1.412 - abs(side) * 0.376) * p
            let coat: SceneTint = side < 0 ? .blue : (side > 0 ? .fabric : .amber)
            hiker([side * 0.345, 0, -0.103], to: [side * 1.644, 0, 1.309 - abs(side) * 0.376],
                  progress: p, size: 0.934, coat: coat)
            contact([x, 0, z], width: 0.448, depth: 0.411)
        }
    }

    mutating func thunderBoat(_ t: Float, alternate: Bool) {
        alpineBase(.sand, y: -1.012)
        // An open section at the bow keeps the anchor and line visible below the waterline.
        box([0, -0.509, -1.474], [4.474, 1.006, 0.094], .water, radius: 0.032)
        box([0, -0.048, -0.899], [4.474, 0.096, 1.242], .water, radius: 0.032)
        box([-0.349, -0.021, 0.617], [3.776, 0.042, 1.79], .glass, radius: 0.017)
        box([-2.207, -0.508, 0.617], [0.06, 1.008, 1.79], .water, radius: 0.026)
        box([-0.349, -0.504, 1.486], [3.776, 1.008, 0.048], .glass, radius: 0.016)
        for i in 0 ..< 8 {
            let x = Float(i) * 0.559 - 1.938
            let rise = 0.028 * sin(5 * t + Float(i))
            ball([x, rise, -0.852], [0.536, 0.083, 0.168], .sky)
            if i < 7 {
                ball([x - 0.061, -rise, 0.787], [0.481, 0.071, 0.106], .water)
            }
        }
        let lift = 0.029 * sin(t * 5)
        let deck = V3(-0.193, 0.031 + lift, 0)
        box(deck - [0, 0.106, 0], [2.828, 0.212, 1.067], .blue, radius: 0.098)
        for side: Float in [-1, 1] {
            box(deck + [0, 0.127, 0.506 * side], [2.864, 0.349, 0.104], .porcelain, radius: 0.047)
            let angle = simd_quatf(angle: side * 0.743, axis: alpineUp)
            box(deck + [1.657, 0.117, side * 0.251], [0.728, 0.369, 0.096], .silver, radius: 0.04, rotation: angle)
        }
        // Only the small open boat drops anchor.
        let bow = deck + [1.882, 0.261, 0]
        let depth: Float = alternate ? 0 : phase(t, 0.023, 0.581)
        let hook = V3(1.921, 0.115 - 0.986 * depth + lift * (1 - depth), 0)
        rod(bow, hook, radius: 0.021, .wood)
        rod(hook + [0, 0.199, 0], hook - [0, 0.116, 0], radius: 0.031, .graphite)
        for sign: Float in [-1, 1] {
            rod(hook - [0, 0.115, 0], hook + [sign * 0.146, 0.005, 0], radius: 0.027, .graphite)
        }
        group(visible: !alternate) { d in
            d.hiker(deck + [0.13, 0, 0], size: 1.137, facing: .pi / 2, squat: phase(t, 0.21, 0.927))
        }
        group(visible: alternate) { d in
            d.box(deck + [-0.452, 1.194, 0], [1.675, 0.099, 1.129], .porcelain, radius: 0.041)
            d.box(deck + [-1.224, 0.589, 0], [0.084, 1.149, 0.977], .silver)
            d.box(deck + [-0.452, 0.666, -0.445], [1.51, 0.993, 0.044], .glass)
            for side: Float in [-1, 1] {
                d.rod(deck + [0.297, 0.143, 0.456 * side], deck + [0.297, 1.151, 0.456 * side],
                      radius: 0.048, .graphite)
            }
            d.hiker(deck + [0.877, 0, 0], to: deck + [-0.49, 0, 0], progress: phase(t, 0, 0.844), size: 1.037)
        }
    }

    mutating func thunderRoom(_ t: Float) {
        alpineBase(.silver)
        box([0, 0.903, -1.423], [4.416, 1.806, 0.144], .porcelain)
        box([-2.148, 0.903, 0], [0.144, 1.806, 2.967], .silver)
        box([-1.046, 1.058, -1.308], [1.528, 1.065, 0.087], .sky, radius: 0.027)
        for x: Float in [-1.817, -1.046, -0.275] {
            box([x, 1.058, -1.234], [0.059, 1.151, 0.072], .fabric)
        }
        box([-1.046, 0.489, -1.217], [1.674, 0.077, 0.273], .fabric)
        box([1.022, 0.367, -0.962], [1.891, 0.734, 0.736], .wood, radius: 0.03)
        box([1.446, 0.762, -0.952], [0.785, 0.122, 0.59], .porcelain, radius: 0.046)
        box([1.446, 0.821, -0.952], [0.644, 0.012, 0.448], .slate)
        rod([1.687, 0.762, -1.209], [1.687, 1.183, -1.209], radius: 0.035, .aluminum)
        rod([1.687, 1.183, -1.209], [1.518, 1.183, -0.978], radius: 0.035, .aluminum)
        box([0.507, 0.819, -0.946], [0.526, 0.166, 0.407], .ink, radius: 0.045)
        rod([0.284, 0.945, -0.941], [0.716, 0.945, -0.941], radius: 0.057, .graphite)
        for x: Float in [0.284, 0.716] { ball([x, 0.927, -0.941], [0.153, 0.139, 0.181], .graphite) }
        box([0.386, 1.224, -1.317], [0.208, 0.201, 0.086], .silver, radius: 0.019)
        rod([0.386, 1.224, -1.224], [0.386, 1.224, -1.318], radius: 0.057, .ink)
        rod([0.386, 1.224, -1.224], [0.211, 0.948, -1.194], radius: 0.019, .ink)
        rod([0.211, 0.948, -1.194], [0.329, 0.822, -1.007], radius: 0.019, .ink)
        let p = phase(t, 0, 0.771)
        hiker([-1.026, 0, -0.579], to: [0.396, 0, 0.83], progress: p, size: 1.31, phone: phase(t, 0.69, 0.965))
        contact([-1.026 + 1.422 * p, 0, -0.579 + 1.409 * p], width: 0.662, depth: 0.561)
    }
}

// MARK: - Altitude

private extension SceneDrawing {
    /// The bracket and the track use the same two elevations. Its length excludes horizontal travel.
    mutating func mountainTrack(_ travel: Float, blocked: Bool = false, ascending: Bool = false, call: Float? = nil) {
        alpineBase(.sand, y: -0.101)
        let slope: Float = 0.397
        let angle = simd_quatf(angle: atan(slope), axis: alpineZ)
        box([0, 0.707, 0], [4.638, 0.214, 2.959], .sage, radius: 0.025, rotation: angle)
        for i in 0 ..< 11 {
            let x = Float(i - 5) * 0.395
            let h = 0.804 + slope * x
            box([x, h / 2 - 0.109, 0], [0.398, h, 2.894], .sand)
        }
        ridgePine([-1.641, 0.171, -1.012], 0.751)
        ridgePine([-1.207, 0.338, -1.136], 0.579)
        let start = V3(1.634, 1.472, 0.402)
        let end = V3(-1.634, 0.174, 0.402)
        let low = V3(-1.91, end.y, 0.952)
        let high = V3(-1.91, start.y, 0.952)
        rod(low, high, radius: 0.025, .ink)
        for p in [low, high] {
            rod(p - [0.139, 0, 0], p + [0.139, 0, 0], radius: 0.027, .ink)
        }
        for i in 0 ..< 9 {
            let p = high + alpineX * (0.237 + 0.397 * Float(i))
            rod(p, p + [0.179, 0, 0], radius: 0.018, .slate)
        }
        let p: Float = blocked ? 0 : travel
        let origin = ascending ? low : high
        let tip = origin + ((ascending ? high : low) - origin) * p
        let routeStart = ascending ? end : start
        let routeEnd = ascending ? start : end
        ball(tip, [0.142, 0.142, 0.142], .amber)
        group(visible: p > 0) { d in
            d.rod(origin, tip, radius: 0.037, .teal)
            let a = routeStart + [0, 0.018, 0.216]
            d.rod(a, a + (routeEnd - routeStart) * p, radius: 0.033, .porcelain)
        }
        group(visible: blocked) { d in
            for i in 0 ..< 4 {
                let x = 0.573 + 0.131 * sin(Float(i))
                let y = 0.928 + slope * x
                d.ball([x, y, -0.616 + Float(i) * 0.541], [0.697, 0.613, 0.672], .graphite)
            }
        }
        hiker(routeStart, to: routeEnd, progress: p, size: 0.896, phone: call)
    }

    /// Separate dial for elapsed time. The marked arc runs from six to ten hours after arrival.
    mutating func highDial(_ p: V3, turns: Float, markOnset: Bool) {
        let q = simd_quatf(angle: .pi / 2, axis: alpineX)
        cylinder(p, radius: 0.614, height: 0.104, .graphite, rotation: q)
        cylinder(p + [0, 0, 0.06], radius: 0.557, height: 0.019, .porcelain, rotation: q)
        func dial(_ tick: Float, _ r: Float) -> V3 {
            let a = tick * .pi / 6
            return p + V3(r * sin(a), r * cos(a), 0.09)
        }
        for i in 0 ..< 12 {
            let tick = Float(i)
            rod(dial(tick, 0.441), dial(tick, 0.494), radius: 0.017, .slate)
        }
        if markOnset {
            for i in 12 ..< 20 {
                rod(dial(Float(i) * 0.5, 0.519), dial(Float(i + 1) * 0.5, 0.519), radius: 0.033, .amber)
            }
        } else {
            // The filled rim retains evidence of elapsed time after two revolutions.
            for i in 0 ..< 24 {
                group(visible: turns * 12 >= Float(i + 1)) { d in
                    d.rod(dial(Float(i) * 0.5, 0.509), dial(Float(i + 1) * 0.5, 0.509), radius: 0.031, .blue)
                }
            }
        }
        rod(p + [0, 0, 0.09], dial(12 * turns, 0.39), radius: 0.029, .ink)
        ball(p + [0, 0, 0.099], [0.124, 0.124, 0.099], .teal)
    }
}

extension SceneDrawing {
    mutating func urgentDrop(_ t: Float, alternate: Bool) {
        mountainTrack(phase(t, 0, 0.951), blocked: alternate, call: phase(t, 0, 0.293))
        // The request for help remains visible even when the route is blocked.
        let root = V3(1.636, 2.496, 0.451)
        box(root, [0.515, 0.173, 0.083], .teal, radius: 0.03)
        box(root, [0.173, 0.515, 0.083], .teal, radius: 0.03)
        signalArcs(root + [0.237, 0, 0], strength: phase(t, 0.071, 0.701))
    }

    mutating func highArrival(_ t: Float) {
        let climb = phase(t, 0, 0.38)
        mountainTrack(climb, ascending: true)
        highDial([-0.458, 1.891, -0.371], turns: 0.91 * max(0, (t - 0.38) / 0.62), markOnset: true)
        box([1.433, 1.461, -0.658], [0.704, 0.167, 0.701], .sand, radius: 0.031)
        alpineTent([1.428, 1.544, -0.658], size: 0.656)
    }

    mutating func contourRest(_ t: Float) {
        alpineBase(.sage)
        alpineTent([-1.291, 0, -0.751], size: 1.258)
        let q = simd_quatf(angle: 0.611, axis: alpineZ)
        box([1.209, 0.46, -0.776], [2.191, 0.319, 1.248], .sand, radius: 0.061, rotation: q)
        for i in 0 ..< 6 {
            let x = 0.319 + Float(i) * 0.326
            let h = x * 0.698 - 0.161
            box([x, h / 2, -0.776], [0.329, h, 1.18], .sand)
            rod([x, h - 0.028, -0.776], [x + 0.174, h + 0.093, -0.776], radius: 0.038, .fabric)
        }
        let speak = phase(t, 0, 0.321)
        let rest = phase(t, 0.401, 0.939)
        hiker([-0.817, 0, 0.647], size: 1.116, facing: 1.29, squat: rest, point: speak * (1 - rest))
        hiker([0.429, 0, 0.473], size: 1.108, facing: -1.318, coat: .teal, squat: rest)
        signalArcs([-0.653, 1.004 - 0.49 * rest, 0.726], strength: speak)
        for side: Float in [-1, 1] {
            rod([0.212 + side * 0.179, 0.169, -0.42], [0.212 - side * 0.179, 0.531, -0.42],
                radius: 0.039, .amber)
        }
        for x: Float in [-0.817, 0.429] { contact([x, 0, 0.561], width: 0.627, depth: 0.489) }
    }

    mutating func descentTiming(_ t: Float, alternate: Bool) {
        let travel = alternate ? phase(t, 0.476, 1) : phase(t, 0, 0.651)
        mountainTrack(travel)
        group(visible: alternate) { d in
            d.highDial([-0.521, 1.941, -0.477], turns: min(2, t / 0.238), markOnset: false)
        }
        group(visible: !alternate) { d in
            for i in 0 ..< 3 {
                let height = 0.201 + Float(i) * 0.222
                d.box([-0.891 + Float(i) * 0.278, 1.682 + height / 2, -0.439],
                      [0.184, height, 0.155], .amber, radius: 0.046)
            }
        }
    }

    mutating func overnightProfile(_ t: Float) {
        alpineBase(.sand)
        // The first nights share a low camp. The last pair share a rest level.
        let nights: [Float] = [0.14, 0.14, 0.14, 0.568, 0.944, 1.272, 1.272]
        for (i, h) in nights.enumerated() {
            let x = Float(i - 3) * 0.609
            box([x, h / 2, 0], [0.605, h, 1.933], .sage, radius: 0.033)
            box([x, h - 0.067, 0.97], [0.557, 0.052, 0.029], .porcelain)
            let start = Float(i) / 7
            let pitch = phase(t, start, start + 0.138)
            group(visible: pitch > 0) { d in
                d.alpineTent([x, h, 0.047], size: 0.532 * (0.1 + 0.9 * pitch))
                d.ball([x, h + 0.005, 0.542], [0.13, 0.039, 0.132], .gold)
            }
            if i > 0 {
                let prev = nights[i - 1]
                let a = V3(x - 0.609, prev + 0.102, 1.019)
                let rise = V3(0, h - prev, 0)
                group(visible: pitch > 0) { d in
                    d.rod(a, a + (rise + V3(0.609, 0, 0)) * pitch, radius: 0.023, .teal)
                }
            }
        }
        ridgePine([0.97, 0, -1.172], 1.751)
        ridgePine([-1.651, 0, -1.171], 0.968)
    }
}
#endif
