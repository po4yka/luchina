import Foundation
import simd

private let heatUp = V3(0, 1, 0)
private let heatFront = V3(0, 0, 1)
private let heatRight = V3(1, 0, 0)
private let heatAxle = simd_quatf(angle: .pi / 2, axis: heatFront)

extension SceneDrawing {
    private func heatMix(_ a: V3, _ b: V3, _ u: Float) -> V3 {
        a + (b - a) * u
    }

    mutating func heatBase(_ width: Float, _ depth: Float, _ tint: SceneTint = .sand) {
        box([0, -0.073, 0], [width, 0.146, depth], tint, radius: 0.064)
        contact([0, -0.146, 0], width: width + 0.29, depth: depth + 0.29)
    }

    /// A pawn marks one person on a plan. Its foot and shadow stay on the map.
    mutating func heatPawn(_ p: V3, _ tint: SceneTint) {
        cylinder(p + [0, 0.025, 0], radius: 0.126, height: 0.05, .graphite)
        ball(p + [0, 0.144, 0], [0.212, 0.255, 0.212], tint)
        ball(p + [0, 0.308, 0], V3(repeating: 0.171), .skin)
        contact(p, width: 0.39, depth: 0.39)
    }

    private mutating func heatCall(_ p: V3, _ amount: Float) {
        box(p + [0, 0.049, 0], [0.555, 0.098, 0.882], .ink, radius: 0.048)
        box(p + [0, 0.102, 0], [0.487, 0.023, 0.753], .sky, radius: 0.011)
        for i in 0 ..< 3 {
            box(p + V3(-0.128 + Float(i) * 0.125, 0.118, -0.174), [0.09, 0.021, 0.09], .slate, radius: 0.01)
        }
        let ring = p + V3(0, 0.141, 0.117)
        cylinder(ring, radius: 0.083 + amount * 0.095, height: 0.041, .amber)
        box(ring + [0, 0.03, 0], [0.213, 0.033, 0.048], .porcelain, radius: 0.016)
        for x: Float in [-0.095, 0.095] {
            ball(ring + [x, 0.032, 0.03], [0.062, 0.031, 0.094], .porcelain)
        }
    }
}

extension SceneDrawing {
    /// Horizontal tent ridge. The front panels fold outwards about vertical poles.
    mutating func heatTent(_ p: V3, scale s: Float, opening: Float) {
        func at(_ x: Float, _ y: Float, _ z: Float) -> V3 { p + V3(x, y, z) * s }
        box(at(0, 0.016, 0), V3(1.77, 0.032, 1.337) * s, .slate)
        for sign: Float in [-1, 1] {
            let pitch = simd_quatf(angle: -sign * 1.014, axis: heatFront)
            box(at(sign * 0.438, 0.716, 0), V3(1.685, 0.058, 1.386) * s, .teal, rotation: pitch)
            for end: Float in [-0.663, 0.663] {
                rod(at(sign * 0.877, 0, end), at(0, 1.431, end), radius: 0.032 * s, .aluminum)
            }
            // The upper canvas stays attached to the ridge as the two lower flaps part.
            for i in 0 ..< 7 {
                let y = 0.104 + Float(i) * 0.203
                let width = (1.45 - y) * 0.614
                let panel = simd_quatf(angle: sign * 1.525 * opening, axis: heatUp)
                let edge = at(sign * width, y, 0.676)
                let center = edge + panel.act(V3(-sign * width * 0.5, 0, 0) * s)
                box(center, V3(width + 0.011, 0.202, 0.036) * s, .sage, rotation: panel)
            }
        }
        rod(at(0, 1.432, -0.726), at(0, 1.432, 0.725), radius: 0.041 * s, .graphite)
    }
}

private extension SceneDrawing {
    mutating func heatTrailer(_ p: V3, scale s: Float) {
        func pt(_ x: Float, _ y: Float, _ z: Float) -> V3 { p + V3(x, y, z) * s }
        box(pt(0, 0.125, 0), V3(1.84, 0.1, 1.23) * s, .graphite)
        box(pt(0, 0.764, -0.572), V3(1.834, 1.22, 0.08) * s, .bone)
        box(pt(0, 1.348, 0), V3(1.907, 0.143, 1.295) * s, .silver, radius: 0.058 * s)
        for side: Float in [-1, 1] {
            box(pt(side * 0.868, 0.728, 0), V3(0.083, 1.151, 1.18) * s, .porcelain)
            box(pt(side * 0.661, 0.732, 0.59), V3(0.48, 1.14, 0.05) * s, .bone)
            box(pt(side * 0.661, 0.875, 0.622), V3(0.353, 0.409, 0.052) * s, .blue)
            box(pt(side * 0.661, 0.365, 0.623), V3(0.475, 0.12, 0.058) * s, .teal)
            cylinder(pt(side * 0.838, 0.183, 0.065), radius: 0.183 * s, height: 0.261 * s, .rubber, rotation: heatAxle)
            cylinder(pt(side * 0.974, 0.183, 0.065), radius: 0.094 * s, height: 0.027 * s, .silver, rotation: heatAxle)
        }
        for i in 0 ..< 2 {
            box(pt(0, 0.042 + 0.081 * Float(i), 0.961 - 0.215 * Float(i)), V3(0.891, 0.084, 0.216) * s, .slate)
        }
    }
}

extension SceneDrawing {
    mutating func heatGrill(_ p: V3, scale s: Float, glow: Float) {
        func pt(_ x: Float, _ y: Float, _ z: Float) -> V3 { p + V3(x, y, z) * s }
        for x: Float in [-0.435, 0.435] {
            for z: Float in [-0.235, 0.235] {
                rod(pt(x, 0.02, z), pt(x * 0.8, 0.554, z * 0.89), radius: 0.033 * s, .slate)
                cylinder(pt(x, 0.021, z), radius: 0.062 * s, height: 0.042 * s, .rubber)
            }
            rod(pt(x, 0.799, -0.244), pt(x, 0.799, 0.244), radius: 0.039 * s, .aluminum)
        }
        box(pt(0, 0.563, 0), V3(1.12, 0.137, 0.676) * s, .graphite, radius: 0.045 * s)
        for side: Float in [-1, 1] {
            box(pt(0, 0.697, side * 0.307), V3(1.1, 0.197, 0.068) * s, .slate)
            box(pt(side * 0.523, 0.697, 0), V3(0.066, 0.197, 0.573) * s, .slate)
        }
        for i in 0 ..< 5 {
            let x = -0.371 + 0.185 * Float(i)
            box(pt(x, 0.688, 0), V3(0.162, 0.119, 0.466) * s, .ink, radius: 0.041 * s)
            group(visible: glow > 0) { d in
                d.ball(pt(x, 0.732, 0), V3(0.119, 0.025 + 0.097 * glow, 0.337) * s, .amber)
            }
        }
        for i in 0 ..< 6 {
            let z = -0.239 + Float(i) * 0.095
            rod(pt(-0.458, 0.824, z), pt(0.458, 0.824, z), radius: 0.014 * s, .aluminum)
        }
    }
}

private extension SceneDrawing {
    mutating func heatCylinder(_ p: V3, scale s: Float, closure: Float, tint: SceneTint) {
        func at(_ y: Float) -> V3 { p + heatUp * (y * s) }
        cylinder(at(0.047), radius: 0.315 * s, height: 0.094 * s, .slate)
        cylinder(at(0.559), radius: 0.381 * s, height: 0.916 * s, tint)
        for y: Float in [0.213, 0.993] {
            ball(at(y), V3(0.76, 0.384, 0.76) * s, tint)
        }
        cylinder(at(1.207), radius: 0.113 * s, height: 0.166 * s, .brass)
        let axis = simd_quatf(angle: .pi / 2 * closure, axis: heatUp)
        box(at(1.323), V3(0.509, 0.088, 0.124) * s, .amber, radius: 0.036 * s, rotation: axis)
        cylinder(at(1.37), radius: 0.047 * s, height: 0.026 * s, .silver)
    }

    mutating func heatSounder(_ p: V3, scale s: Float, push: Float, sound: Float) {
        func at(_ x: Float, _ y: Float, _ z: Float) -> V3 { p + V3(x, y, z) * s }
        box(at(0, 0, 0.085), V3(1.118, 0.749, 0.17) * s, .silver, radius: 0.08 * s)
        box(at(0, 0, 0.181), V3(1.072, 0.712, 0.132) * s, .porcelain, radius: 0.062 * s)
        for i in 0 ..< 5 {
            box(at(-0.21, 0.192 - Float(i) * 0.093, 0.247), V3(0.403, 0.042, 0.02) * s, .slate)
        }
        let normal = simd_quatf(angle: .pi / 2, axis: heatRight)
        cylinder(at(0.249, 0, 0.275), radius: 0.176 * s, height: 0.062 * s, .graphite, rotation: normal)
        cylinder(at(0.249, 0, 0.339 - 0.059 * push), radius: 0.137 * s, height: 0.084 * s, .teal, rotation: normal)
        for i in 0 ..< 3 {
            let r = 0.344 + Float(i) * 0.173 + 0.069 * sound
            func arc(_ k: Int) -> V3 {
                let a = Float(k) * 0.217
                return at(-0.324 - r * cos(a), r * sin(a), 0.451)
            }
            group(visible: sound > Float(i) * 0.31 + 0.02) { d in
                for k in -3 ..< 3 { d.rod(arc(k), arc(k + 1), radius: 0.023 * s, .amber) }
            }
        }
    }
}

extension SceneDrawing {
    mutating func tentExit(_ t: Float, alternate: Bool) {
        heatBase(3.87, 3.24, .sage)
        let p = V3(-0.539, 0, -0.629)
        group(visible: !alternate) { $0.heatTent(p, scale: 1.16, opening: 1) }
        group(visible: alternate) { $0.heatTrailer(p, scale: 1.16) }
        heatGrill([1.248, 0, -0.871], scale: 0.86, glow: 0)
        for i in 0 ..< 2 {
            let u = phase(t, 0.012 + Float(i) * 0.15, 0.764 + Float(i) * 0.15)
            let z = -0.318 + u * 1.544
            let ground: Float = alternate ? 0.203 : 0.037
            let level = ground * (1 - phase(z, 0.016, 0.647))
            let side: Float = i == 0 ? -1 : 1
            let x = p.x + side * (0.176 + 0.364 * phase(z, 0.54, 1.22))
            // The marker follows the threshold. Its shadow stays on the campsite.
            cylinder([x, level + 0.029, z], radius: 0.117, height: 0.058, .ink)
            ball([x, level + 0.153, z], [0.21, 0.239, 0.21], i == 0 ? .blue : .amber)
            ball([x, level + 0.315, z], V3(repeating: 0.17), .skin)
            contact([x, 0, z], width: 0.36, depth: 0.36)
        }
    }

    mutating func passengerHelp(_ t: Float) {
        heatBase(3.79, 2.625, .silver)
        heatCall([-1.384, 0, 0.134], phase(t, 0.036, 0.253))
        // Section through the cabin. Only the driver's side has a steering column.
        box([0.538, 0.123, 0], [2.107, 0.246, 2.404], .blue, radius: 0.114)
        box([0.538, 0.398, -0.924], [2.01, 0.373, 0.426], .graphite, radius: 0.083)
        for x: Float in [0.064, 1.018] {
            box([x, 0.327, 0.331], [0.733, 0.166, 0.786], .fabric, radius: 0.078)
            box([x, 0.631, 0.727], [0.744, 0.77, 0.18], .slate, radius: 0.079)
            box([x, 1.073, 0.728], [0.429, 0.226, 0.167], .fabric, radius: 0.076)
        }
        rod([0.064, 0.46, -0.727], [0.064, 0.715, -0.472], radius: 0.044, .ink)
        func wheel(_ k: Int) -> V3 {
            let a = Float(k) * .pi / 8
            return V3(0.064 + 0.256 * cos(a), 0.715 + 0.183 * sin(a), -0.472 - 0.183 * sin(a))
        }
        for k in 0 ..< 16 { rod(wheel(k), wheel(k + 1), radius: 0.026, .rubber) }
        rod(wheel(0), wheel(8), radius: 0.025, .rubber)
        heatPawn([0.064, 0.41, 0.308], .teal)
        let move = phase(t, 0.32, 0.918)
        let x = 1.717 - 0.699 * move
        let y = 0.41 + 0.458 * (1 - move)
        cylinder([x, y + 0.025, 0.308], radius: 0.128, height: 0.05, .graphite)
        ball([x, y + 0.166, 0.308], [0.236, 0.271, 0.236], .amber)
        ball([x, y + 0.349, 0.308], V3(repeating: 0.191), .skin)
        contact([1.018, 0.41, 0.308], width: 0.39, depth: 0.39, strength: move * 0.4)
    }

    mutating func tentFlap(_ t: Float) {
        heatBase(4.126, 2.724, .sage)
        heatTent([-0.967, 0, -0.396], scale: 1, opening: phase(t, 0.059, 0.908))
        // No appliance moves toward the changing opening.
        heatGrill([1.339, 0, -0.712], scale: 0.86, glow: 0)
        heatCylinder([0.403, 0, -0.763], scale: 0.591, closure: 1, tint: .blue)
        box([0.702, 0.362, 0.521], [0.61, 0.724, 0.368], .graphite, radius: 0.074)
        for i in 0 ..< 5 {
            box([0.702, 0.171 + Float(i) * 0.097, 0.712], [0.504, 0.036, 0.037], .silver)
        }
        cylinder([1.55, 0.116, 0.434], radius: 0.241, height: 0.232, .teal)
        cylinder([1.55, 0.442, 0.434], radius: 0.192, height: 0.419, .glass)
        cylinder([1.55, 0.683, 0.434], radius: 0.224, height: 0.064, .graphite)
        for x: Float in [1.373, 1.727] {
            rod([x, 0.208, 0.504], [x, 0.681, 0.504], radius: 0.014, .aluminum)
        }
    }

    mutating func coolingGrill(_ t: Float) {
        heatBase(3.78, 2.01, .sage)
        let fade = phase(t, 0.035, 0.43)
        heatGrill([-0.706, 0, 0.028], scale: 1.647, glow: 1 - fade)
        // An untimed dial keeps moving after the last visible glow. No gas plume or safe endpoint.
        let q = V3(1.048, 0.82, -0.236)
        let face = simd_quatf(angle: .pi / 2, axis: heatRight)
        box([1.048, 0.139, -0.236], [0.989, 0.278, 0.434], .graphite, radius: 0.066)
        cylinder(q, radius: 0.698, height: 0.118, .slate, rotation: face)
        cylinder(q + [0, 0, 0.065], radius: 0.621, height: 0.042, .bone, rotation: face)
        for i in 0 ..< 12 {
            let spin = simd_quatf(angle: Float(i) * .pi / 6, axis: heatFront)
            box(q + spin.act([0, 0.541, 0.09]), [0.036, 0.084, 0.022], .slate, rotation: spin)
        }
        let hand = simd_quatf(angle: -4.541 * t, axis: heatFront)
        rod(q + [0, 0, 0.115], q + hand.act([0, 0.445, 0.115]), radius: 0.034, .amber)
        ball(q + [0, 0, 0.121], V3(repeating: 0.118), .graphite)
    }

    mutating func levelCooksite(_ t: Float) {
        heatBase(4.996, 3.27, .sage)
        // Six equal intervals join the nearest canvas and caravan edges. The cooking area is separate.
        let x: Float = 0.946
        heatTent([-x - 0.598, 0, -0.877], scale: 0.66, opening: 1)
        heatTrailer([x + 0.652, 0, -0.935], scale: 0.66)
        let span = -x + 2 * x * phase(t, 0.027, 0.612)
        rod([-x, 0.04, -0.627], [span, 0.04, -0.627], radius: 0.021, .amber)
        for i in 0 ... 6 {
            let edge = -x + Float(i) * (x / 3)
            box([edge, 0.027, -0.627], [0.038, 0.054, 0.212], .graphite)
        }
        box([-0.633, 0.039, 0.919], [1.887, 0.078, 1.003], .silver, radius: 0.034)
        heatGrill([-0.837, 0.078, 0.932], scale: 0.858, glow: 1)
        heatPawn([-0.071, 0.078, 0.917], .teal)
        for i in 0 ..< 5 {
            let u = phase(t, 0.055 * Float(i), 0.702 + 0.064 * Float(i))
            let p = V3(-0.951 + Float(i) * 0.064, 0.924, 0.991) + V3(1.163, 0.466, 0.497) * u
            ball(p, [0.132, 0.081, 0.114], .silver)
        }
    }

    mutating func outsideCylinder(_ t: Float) {
        heatBase(3.878, 2.649, .sage)
        heatTent([-1.208, 0, -0.689], scale: 0.642, opening: 1)
        let close = phase(t, 0.018, 0.351)
        let out = phase(t, 0.427, 0.709)
        let replace = phase(t, 0.717, 0.967)
        let anchor = V3(0.166, 0.065, 0.314)
        box(anchor - [0, 0.0325, 0], [0.965, 0.065, 0.935], .silver, radius: 0.026)
        let old = anchor + V3(-1.207 * out, 0.157 * sin(out * .pi) - 0.065 * out, 0.406 * out)
        let new = anchor + V3(1.172 * (1 - replace), 0.157 * sin(replace * .pi) - 0.065 * (1 - replace), 0)
        heatCylinder(old, scale: 1, closure: close, tint: .teal)
        heatCylinder(new, scale: 1, closure: 1, tint: .blue)
        contact([old.x, 0, old.z], width: 1.03, depth: 0.951)
        contact([new.x, 0, new.z], width: 1.03, depth: 0.951)
    }

    mutating func cabinAlarm(_ t: Float, alternate: Bool) {
        heatBase(3.061, 1.277)
        box([0, 0.982, -0.413], [2.965, 1.964, 0.168], .wood, radius: 0.052)
        for y: Float in [0.244, 1.786] {
            box([0, y, -0.314], [2.923, 0.028, 0.04], .leather)
        }
        let press = phase(t, 0.09, 0.337) - 0.815 * phase(t, 0.758, 0.937)
        let sound: Float = alternate ? 0 : phase(t, 0.361, 0.793)
        heatSounder([0.314, 1.009, -0.329], scale: 1.451, push: press, sound: sound)
    }
}

private extension SceneDrawing {
    /// Open front section. Coordinates are relative to the hearth, with the sill at 0.37.
    mutating func heatStove(_ p: V3, opening: Float, flame: Float, section: Bool = false) {
        box(p + [0, 0.055, 0], [1.506, 0.11, 1.074], .silver, radius: 0.036)
        for side: Float in [-1, 1] {
            for front: Float in [-1, 1] {
                cylinder(p + V3(side * 0.451, 0.18, front * 0.32), radius: 0.061, height: 0.14, .graphite)
            }
            box(p + V3(side * 0.564, 0.686, 0), [0.102, 0.873, 0.82], .slate, radius: 0.037)
        }
        box(p + [0, 0.31, 0], [1.187, 0.12, 0.819], .graphite, radius: 0.031)
        box(p + [0, 0.681, -0.362], [1.091, 0.658, 0.076], .ink, radius: 0.023)
        box(p + [0, 1.069, 0], [1.298, 0.138, 0.902], .graphite, radius: 0.049)
        group(visible: flame > 0) { d in
            for x: Float in [-0.315, 0, 0.315] {
                let h: Float = 0.023 + (x == 0 ? 0.489 : 0.297) * flame
                d.ball(p + V3(x, 0.371 + h * 0.5, -0.182), [0.174, h, 0.097], .amber)
                d.ball(p + V3(x, 0.372 + h * 0.29, -0.147), [0.103, h * 0.57, 0.076], .gold)
            }
        }
        let hinge = p + V3(-0.557, 0.684, 0.467)
        let q = simd_quatf(angle: -1.707 * opening, axis: heatUp)
        func onDoor(_ local: V3) -> V3 { hinge + q.act(local) }
        cylinder(hinge, radius: 0.041, height: 0.843, .brass)
        for x: Float in [0.041, 1.069] {
            box(onDoor([x, 0, 0]), [0.086, 0.769, 0.078], .graphite, radius: 0.024, rotation: q)
        }
        for y: Float in [-0.342, 0.342] {
            box(onDoor([0.554, y, 0]), [1.071, 0.087, 0.081], .graphite, radius: 0.019, rotation: q)
        }
        box(onDoor([0.55, 0, 0]), [0.961, 0.622, 0.024], .glass, rotation: q)
        rod(onDoor([1.065, 0, 0.025]), onDoor([1.065, 0, 0.132]), radius: 0.036, .brass)
        rod(onDoor([1.065, -0.131, 0.132]), onDoor([1.065, 0.128, 0.132]), radius: 0.041, .leather)
        let pipe = p + V3(0, 1.683, -0.087)
        if section {
            box(pipe + [0, 0, -0.165], [0.413, 1.09, 0.061], .ink)
            for x: Float in [-0.188, 0.188] {
                box(pipe + [x, 0, 0], [0.053, 1.09, 0.319], .slate)
            }
            cylinder(pipe, radius: 0.022, height: 0.603, .brass, rotation: heatAxle)
            box(pipe, [0.047, 0.328, 0.22], .aluminum, radius: 0.018)
            box(pipe + [0.284, 0, 0], [0.052, 0.22, 0.066], .brass, radius: 0.021)
        } else {
            cylinder(pipe, radius: 0.166, height: 1.09, .graphite)
            for y: Float in [-0.409, 0.197, 0.465] {
                cylinder(pipe + V3(0, y, 0), radius: 0.191, height: 0.062, .slate)
            }
        }
        contact(p, width: 1.767, depth: 1.363)
    }

    mutating func heatWindow(_ p: V3, open: Float) {
        for x: Float in [-0.438, 0.438] {
            box(p + V3(x, 0, 0), [0.061, 1.113, 0.09], .wood, radius: 0.019)
        }
        for y: Float in [-0.525, 0.525] {
            box(p + V3(0, y, 0), [0.894, 0.063, 0.095], .wood, radius: 0.019)
        }
        let hinge = p + V3(0.405, 0, 0.061)
        let yaw = simd_quatf(angle: open * 1.386, axis: heatUp)
        box(hinge + yaw.act([-0.404, 0, 0]), [0.804, 0.971, 0.052], .sky, radius: 0.02, rotation: yaw)
        for x: Float in [-0.764, -0.402, -0.041] {
            box(hinge + yaw.act([x, 0, 0.023]), [0.047, 0.969, 0.049], .porcelain, rotation: yaw)
        }
        ball(hinge + yaw.act([-0.761, 0, 0.092]), V3(repeating: 0.084), .brass)
    }

    mutating func heatLog(_ p: V3, _ half: Float, _ tint: SceneTint) {
        box(p, [2 * half, 0.17, 0.247], tint, radius: 0.053)
        box(p + [0, -0.054, 0], [2 * half, 0.094, 0.258], .leather, radius: 0.036)
        for side: Float in [-1, 1] {
            box(p + V3(side * half, 0, 0), [0.022, 0.157, 0.227], .sand, radius: 0.009)
        }
        for i in 0 ..< 2 {
            let z = Float(i) * 0.065 - 0.036
            rod(p + V3(-half * 0.73, 0.084, z), p + V3(half * 0.63, 0.084, z + 0.024), radius: 0.008, .brass)
        }
    }
}

extension SceneDrawing {
    mutating func stoveExit(_ t: Float, alternate: Bool) {
        heatBase(3.988, 3.238, .sage)
        box([0, 0.018, -0.697], [3.814, 0.036, 1.74], .bone)
        box([0, 1.155, -1.549], [3.853, 2.294, 0.084], .silver)
        heatStove([-1.005, 0.036, -0.779], opening: 0, flame: 0.684)
        for x: Float in [0.064, 1.262] {
            box([x, 0.591, 0.096], [0.108, 1.139, 0.111], .wood, radius: 0.018)
        }
        box([0.664, 1.196, 0.096], [1.317, 0.086, 0.12], .wood)
        for i in 0 ..< 2 {
            let move = phase(t, 0.025 + Float(i) * 0.076, 0.689 + Float(i) * 0.127)
            let x: Float = i == 0 ? 0.379 : 0.914
            let start = V3(x, 0.036, -0.819)
            let step = V3(x, 0, 1.038)
            let p = heatMix(start, step, move)
            cylinder(p + [0, 0.024, 0], radius: 0.138, height: 0.048, .ink)
            ball(p + [0, 0.174, 0], [0.225, 0.302, 0.225], i == 0 ? .amber : .teal)
            ball(p + [0, 0.369, 0], V3(repeating: 0.189), .skin)
            contact([x, 0, p.z], width: 0.43, depth: 0.43)
        }
        // Symptoms or an alarm have the same result: everyone goes out and calls.
        heatSounder([0.42, 1.78, -1.499], scale: 0.55, push: 0, sound: alternate ? phase(t, 0, 0.13) : 0)
        group(visible: t > 0.82) { $0.heatCall([-0.968, 0, 0.949], phase(t, 0.82, 0.98)) }
    }

    // The call appears only once both people have left. No valve or switch moves.
    mutating func heatingEscape(_ scene: VisualScene, _ t: Float) {
        heatBase(4.8, 3.5, .sage)
        box([-1.1, 0.025, -0.55], [2.53, 0.05, 2.24], .bone)
        box([1.28, 0.025, 0], [2.23, 0.05, 3.46], .sage)
        box([-1.1, 1.17, -1.62], [2.53, 2.34, 0.08], .silver)
        let stove = V3(-1.49, 0.05, -0.72)
        switch scene {
        case .chimneySparks, .fluePath, .smokeRetreat:
            heatStove(stove, opening: 0, flame: 0.68)
            if scene == .chimneySparks {
                for i in 0 ..< 6 {
                    let u = phase(t, Float(i) * 0.033, 0.78 + Float(i) * 0.04)
                    let x = Float(i) * 0.16 - 0.4
                    let p = stove + V3(x * u, 2.23 + u * (1.32 - u), -0.087 + u * 0.15)
                    rod(p, p + [x * 0.1, 0.072, 0], radius: 0.024, .amber)
                }
            } else {
                // Smoke comes into the room. Do not depict invisible CO as smoke.
                for i in 0 ..< 5 {
                    // Each puff stops at its own height. At one point they look like a ball.
                    let u = phase(t, Float(i) * 0.05, 0.8 + Float(i) * 0.05) * (0.28 + Float(i) * 0.18)
                    let p = stove + V3(u * 0.56, 1.04 + 0.86 * u, 0.47 + 0.19 * u)
                    ball(p, V3(repeating: 0.12 + u * 0.25), .grayHair)
                }
            }
        case .cylinderRetreat, .cylinderHeat:
            heatCylinder(stove, scale: 1, closure: 0, tint: .blue)
            if scene == .cylinderHeat {
                for x: Float in [-2.22, -2.09, -1.97] {
                    let h: Float = 0.45 + 0.29 * sin(7 * t + 6 * x)
                    ball([x, 0.05 + h / 2, -0.67], [0.18, h, 0.21], .amber)
                }
            }
        case .stairwellExit:
            box([-1.49, 0.92, -1.54], [1.09, 1.84, 0.086], .wood)
            ball([-1.09, 0.93, -1.46], V3(repeating: 0.1), .brass)
        default:
            heatSounder([-0.84, 1.48, -1.58], scale: 0.79, push: 0, sound: phase(t, 0, 0.16))
            if scene == .coEscape {
                box([-1.47, 0.27, -0.75], [1.22, 0.44, 0.76], .wood, radius: 0.04)
                box([-1.47, 0.55, -0.75], [1.24, 0.15, 0.77], .fabric, radius: 0.06)
                box([-1.88, 0.67, -0.75], [0.35, 0.11, 0.56], .porcelain, radius: 0.05)
            }
        }
        for i in 0 ..< 2 {
            let u = phase(t, 0.04 + Float(i) * 0.08, 0.68 + Float(i) * 0.1)
            let z = Float(i) * 0.44 - 0.28
            heatPawn([-0.32 + u * 1.94, 0.05, z + u * 0.54], i == 0 ? .amber : .teal)
        }
        group(visible: t > 0.81) { $0.heatCall([1.57, 0.05, -0.7], phase(t, 0.81, 1)) }
    }

    mutating func heatingEquipment(_ scene: VisualScene, _ t: Float) {
        if scene == .alarmCheck { cabinAlarm(t, alternate: false); return }
        let u = phase(t, 0.04, 0.96)
        heatBase(scene == .generatorExhaust ? 5.8 : 4.3, 2.5)
        switch scene {
        case .generatorExhaust:
            // The gap is two widths of the house, because a generator near the wall looks permitted. Distances are in the step.
            box([-2.24, 0.83, -0.47], [1.23, 1.66, 1.17], .bone)
            box([-2.22, 0.99, 0.13], [0.71, 0.54, 0.05], .sky)
            box([1.38, 0.43, 0.18], [1.04, 0.78, 0.69], .slate, radius: 0.09)
            box([1.38, 0.81, 0.18], [1.11, 0.14, 0.74], .amber, radius: 0.04)
            for x: Float in [1, 1.76] {
                rod([x, 0.05, 0.6], [x, 0.97, 0.6], radius: 0.046, .ink)
            }
            rod([1.86, 0.52, 0.2], [2.14, 0.52, 0.2], radius: 0.081, .ink)
            let end = V3(2.33 + 0.45 * u, 0.52, 0.2)
            rod([2.15, 0.52, 0.2], end, radius: 0.029, .amber)
            for side: Float in [-1, 1] {
                rod(end, end + [-0.13, side * 0.11, 0], radius: 0.029, .amber)
            }
        case .uprightBottle:
            heatCylinder([0, 0, 0], scale: 1.4, closure: 1, tint: .teal)
            for x: Float in [-0.66, 0.66] {
                box([x, 0.79, -0.61], [0.09, 1.58, 0.11], .graphite)
                rod([x, 0.91, -0.6], [x, 0.91, 0.56], radius: 0.045, .leather)
            }
            box([-0.66 + 0.33 * u, 0.91, 0.56], [0.03 + 0.66 * u, 0.12, 0.05], .leather)
            box([0.66 - 0.33 * u, 0.91, 0.56], [0.03 + 0.66 * u, 0.12, 0.05], .leather)
        case .boilerSoot:
            box([0, 1.26, -0.44], [2.84, 2.52, 0.18], .bone)
            box([0, 1.03, -0.02], [1.41, 1.61, 0.64], .porcelain, radius: 0.071)
            cylinder([0, 2.17, -0.03], radius: 0.164, height: 0.68, .silver)
            for i in 0 ..< 6 {
                let h = Float(i) * 0.04
                ball([0.24 + h, 1.87 + h, -0.34], [0.26 + h, 0.14, 0.035], .graphite)
            }
            let y = 1.26 + 0.7 * u
            rod([0.87, y, 0.32], [0.49, y, -0.27], radius: 0.029, .amber)
        case .winterFlue:
            heatStove([0, 0, 0], opening: 0, flame: 0, section: true)
            let y = 2.2 - 0.39 * u
            rod([0, y, -0.087], [0, y + 0.76, -0.087], radius: 0.022, .wood)
            for i in 0 ..< 4 {
                cylinder([0, y + Float(i) * 0.04, -0.087], radius: 0.157, height: 0.019, .ink)
            }
        default: assertionFailure("Unknown heating equipment")
        }
    }

    mutating func stoveSurvey(_ t: Float) {
        heatBase(4.299, 2.168)
        box([0, 1.37, -0.943], [4.264, 2.74, 0.139], .bone, radius: 0.039)
        box([0, 1.32, -0.221], [0.098, 2.64, 1.371], .silver, radius: 0.026)
        for i in 0 ..< 2 {
            let side: Float = i == 0 ? -1 : 1
            let x = 0.937 * side
            heatStove([x, 0, -0.197], opening: 0, flame: 0)
            let installed = phase(t, 0.026 + Float(i) * 0.213, 0.282 + Float(i) * 0.219)
            heatSounder([side * 1.631, 1.976, 0.564 - 1.435 * installed], scale: 0.629, push: 0, sound: 0)
        }
        // A split on the flue stays in place as the inspection lens crosses it.
        let crack = V3(0.937, 1.711, -0.118)
        rod(crack + [-0.081, 0.099, 0], crack, radius: 0.015, .amber)
        rod(crack, crack + [-0.036, -0.11, 0], radius: 0.015, .amber)
        let center = crack + V3(0, 0.669 * (1 - phase(t, 0.532, 0.949)), 0.244)
        func ring(_ k: Int) -> V3 {
            let a = Float(k) * .pi / 9
            return center + V3(cos(a), sin(a), 0) * 0.281
        }
        for k in 0 ..< 18 { rod(ring(k), ring(k + 1), radius: 0.027, .brass) }
        rod(ring(16), ring(16) + [0.292, -0.314, 0], radius: 0.047, .slate)
    }

    mutating func stoveGap(_ t: Float) {
        heatBase(4.881, 2.808, .bone)
        heatStove([-1.549, 0, -0.199], opening: 0, flame: 0)
        // One metre starts at the widest part of the casing, not its centre.
        let edge: Float = -0.9
        let move = phase(t, 0.027, 0.737)
        let span = 0.01 + phase(t, 0.23, 0.932) * 1.49
        box([edge + span / 2, 0.017, 0.218], [span, 0.034, 0.067], .amber)
        for i in 0 ... 1 {
            box([edge + Float(i) * 1.5, 0.018, 0.218], [0.034, 0.036, 0.259], .graphite)
        }
        let x = -0.075 + 1.231 * move
        for leg: Float in [-0.313, 0.313] {
            for z: Float in [0.071, 0.697] {
                box([x + leg, 0.278, z], [0.079, 0.556, 0.079], .wood, radius: 0.017)
            }
        }
        box([x, 0.597, 0.384], [0.867, 0.138, 0.85], .fabric, radius: 0.058)
        box([x, 1.033, 0.021], [0.775, 0.936, 0.107], .wood, radius: 0.049)
        for i in 0 ..< 2 {
            box([x, 0.716 + Float(i) * 0.1, 0.437], [0.512, 0.1, 0.362], i == 0 ? .teal : .sand, radius: 0.019)
        }
        contact([x, 0, 0.384], width: 1.092, depth: 1.094)
        for i in 0 ..< 8 {
            let z: Float = i.isMultiple(of: 2) ? -1.03 : -0.931
            cylinder([x - 0.308 + Float(i) * 0.141, 1.107, z], radius: 0.099, height: 1.991, .teal)
        }
        rod([-0.68, 2.146, -0.975], [2.023, 2.146, -0.975], radius: 0.044, .brass)
        cylinder([2.026, 0.454, 0.868], radius: 0.188, height: 0.908, .clay)
        cylinder([2.026, 0.968, 0.868], radius: 0.069, height: 0.128, .brass)
        rod([1.879, 1.045, 0.868], [2.185, 1.045, 0.868], radius: 0.038, .graphite)
        rod([1.87, 1.045, 0.868], [1.793, 0.699, 0.868], radius: 0.027, .rubber)
    }

    mutating func stoveStarters(_ t: Float, alternate: Bool) {
        heatBase(2.744, 2.949, .bone)
        heatStove([0, 0, -0.637], opening: 1, flame: 0)
        let lift = phase(t, 0.035, 0.285)
        let feed = phase(t, 0.308, 0.761)
        let lower = phase(t, 0.787, 0.958)
        let p = V3(0, 0.033 + 0.585 * lift - 0.215 * lower, 0.932 - 1.52 * feed)
        group(visible: !alternate) { draw in
            for i in 0 ..< 5 {
                let z = 0.068 * Float(i - 2)
                draw.box(p + V3(0, 0, z), [0.663, 0.066, 0.057], .wood, radius: 0.014)
            }
        }
        group(visible: alternate) { draw in
            for i in 0 ..< 3 {
                let sheet = p + V3(0, Float(i) * 0.022 - 0.022, 0)
                draw.box(sheet, [0.636, 0.022, 0.366], .porcelain, radius: 0.008)
            }
            for i in 0 ..< 4 {
                draw.box(p + V3(0, 0.036, Float(i) * 0.061 - 0.083), [0.481, 0.008, 0.023], .grayHair)
            }
        }
        box([0.934, 0.104, 0.435], [0.437, 0.208, 0.417], .sand, radius: 0.061)
        for i in 0 ..< 6 {
            rod([0.752, 0.207, 0.28 + 0.053 * Float(i)], [1.137, 0.207, 0.34 + 0.053 * Float(i)], radius: 0.014, .wood)
        }
    }

    mutating func fuelBasket(_ t: Float) {
        heatBase(3.906, 2.503, .silver)
        let basket = V3(0.964, 0, 0.316)
        box(basket + [0, 0.051, 0], [1.475, 0.102, 1.078], .wood, radius: 0.034)
        for side: Float in [-1, 1] {
            box(basket + V3(side * 0.691, 0.381, 0), [0.089, 0.753, 1.069], .leather, radius: 0.032)
            for j in 0 ..< 3 {
                box(basket + V3(0, 0.153 + 0.218 * Float(j), side * 0.502), [1.388, 0.105, 0.067], .wood, radius: 0.021)
            }
        }
        for i in 0 ..< 3 {
            let delay = Float(i) * 0.17
            let lift = phase(t, 0.012 + delay, 0.179 + delay)
            let transfer = phase(t, 0.192 + delay, 0.428 + delay)
            let rest = phase(t, 0.443 + delay, 0.641 + delay)
            let p = V3(-0.971 + 1.935 * transfer, 0.101 + 1.018 * lift - 0.916 * rest, 0.316 + 0.296 * Float(i - 1))
            heatLog(p, 0.528, .wood)
            contact([p.x, 0, p.z], width: 1.329, depth: 0.411, strength: 0.324 - 0.273 * lift)
        }
        // A separate fixed tray holds a painted board, a tyre and wet, uncut wood.
        box([-0.216, 0.062, -0.815], [3.043, 0.124, 0.524], .slate, radius: 0.041)
        box([-1.062, 0.193, -0.815], [1.064, 0.138, 0.352], .teal, radius: 0.027)
        cylinder([-0.082, 0.208, -0.815], radius: 0.239, height: 0.168, .rubber)
        cylinder([-0.082, 0.277, -0.815], radius: 0.134, height: 0.042, .grayHair)
        cylinder([0.756, 0.282, -0.815], radius: 0.158, height: 0.841, .leather, rotation: heatAxle)
        ball([0.669, 0.451, -0.815], [0.089, 0.08, 0.091], .water)
    }

    mutating func stoveService(_ t: Float) {
        heatBase(2.794, 3.052, .bone)
        let open = phase(t, 0.036, 0.263) - phase(t, 0.724, 0.955)
        heatStove([0, 0, -0.652], opening: open, flame: 0.815)
        // The door has cleared the log before the leading edge crosses the frame.
        let feed = phase(t, 0.282, 0.608)
        let lower = phase(t, 0.608, 0.697)
        heatLog([0, 0.684 - 0.213 * lower, 1.139 - 1.625 * feed], 0.382, .wood)
    }

    mutating func ashLid(_ t: Float) {
        heatBase(4.078, 2.252, .sage)
        let bin = V3(0.374, 0.129, 0.16)
        box(bin - [0, 0.0645, 0], [1.709, 0.129, 1.517], .slate, radius: 0.033)
        let wall = V3(-1.834, 0.948, -0.053)
        box(wall, [0.12, 1.896, 1.989], .wood, radius: 0.019)
        let rim = SceneProfile([[0, 0.79], [0.029, 0.83], [0.91, 0.963], [0.934, 1], [0.984, 1], [1, 0.967],
                                [1, 0.919], [0.939, 0.917], [0.051, 0.761], [0, 0.743]], hollow: true)
        turned(bin + [0, 0.531, 0], [1.123, 1.062, 1.123], rim, .aluminum)
        cylinder(bin + [0, 0.035, 0], radius: 0.441, height: 0.069, .slate)
        let tip = bin + [-0.351, 1.469, 0]
        let lift = phase(t, 0.034, 0.283)
        let tipAngle = phase(t, 0.282, 0.428)
        let back = phase(t, 0.525, 0.684)
        let pivot = tip - heatRight * (0.426 * (1 - lift) + 0.677 * back)
        let tilt = simd_quatf(angle: -1.061 * tipAngle + 1.061 * back, axis: heatFront)
        box(pivot + tilt.act([-0.251, 0, 0]), [0.502, 0.064, 0.457], .graphite, rotation: tilt)
        rod(pivot + tilt.act([-0.483, 0, 0]), pivot + tilt.act([-1.031, 0, 0]), radius: 0.041, .wood)
        for i in 0 ..< 9 {
            let fall = phase(t, 0.328 + Float(i) * 0.015, 0.545 + Float(i) * 0.015)
            let row = Float(i % 3 - 1)
            let col = Float(i / 3 - 1)
            let rest = bin + V3(row * 0.139, 0.131, col * 0.139)
            let start = pivot + tilt.act([-0.218 + 0.119 * row, 0.086, col * 0.136])
            let lip = tip + V3(0.122, 0.07, col * 0.136)
            let slide = heatMix(start, lip, min(1, 3 * fall))
            ball(heatMix(slide, rest, max(0, (fall - 0.333) * 1.5)), [0.143, 0.124, 0.143], .grayHair)
        }
        let center = bin + V3(1.019 * (1 - phase(t, 0.601, 0.792)), 1.104 + 0.797 * (1 - phase(t, 0.791, 0.971)), 0)
        cylinder(center, radius: 0.588, height: 0.084, .silver)
        box(center + [0, 0.092, 0], [0.338, 0.102, 0.095], .graphite, radius: 0.037)
    }
}

private extension SceneDrawing {
    mutating func heatHouse(_ p: V3, scale s: Float, lit: Float = 0) {
        func at(_ x: Float, _ y: Float, _ z: Float) -> V3 { p + V3(x, y, z) * s }
        box(at(0, 0.341, 0), V3(1.489, 0.682, 0.958) * s, .bone, radius: 0.039 * s)
        box(at(0, 0.233, 0.481), V3(0.31, 0.466, 0.042) * s, .wood)
        ball(at(0.094, 0.221, 0.507), V3(repeating: 0.053) * s, .brass)
        for side: Float in [-1, 1] {
            let tilt = simd_quatf(angle: side * 0.516, axis: heatRight)
            box(at(0, 0.794, side * 0.291), V3(1.608, 0.086, 0.719) * s, .teal, radius: 0.027 * s, rotation: tilt)
            box(at(side * 0.449, 0.367, 0.483), V3(0.402, 0.354, 0.037) * s, .slate)
            group(visible: lit > 0) { d in
                d.box(at(side * 0.449, 0.367, 0.506), V3(0.372, 0.331 * lit + 0.001, 0.022) * s, .gold)
            }
            box(at(side * 0.449, 0.367, 0.517), V3(0.031, 0.354, 0.028) * s, .porcelain)
        }
        contact(p, width: 1.92 * s, depth: 1.34 * s)
    }

    /// The people, ready bag and pet keep the same positions relative to one another on the plan.
    mutating func heatFamily(_ p: V3, bag: V3) {
        heatPawn(p + [-0.18, 0, 0], .teal)
        heatPawn(p + [0.128, 0, 0], .blue)
        box(bag + [0, 0.144, 0], [0.221, 0.288, 0.169], .amber, radius: 0.052)
        box(bag + [0, 0.115, 0.079], [0.186, 0.151, 0.064], .wood, radius: 0.03)
        box(bag + [0, 0.22, 0.087], [0.147, 0.109, 0.025], .porcelain)
        rod(bag + [-0.056, 0.286, 0], bag + [0.056, 0.286, 0], radius: 0.028, .leather)
        let pet = p + V3(-0.461, 0, 0)
        ball(pet + [0, 0.125, 0], [0.162, 0.14, 0.262], .wood)
        ball(pet + [0, 0.197, 0.104], [0.154, 0.151, 0.159], .sand)
        rod(pet + [0, 0.126, -0.105], pet + [0, 0.209, -0.177], radius: 0.021, .wood)
        for s: Float in [-1, 1] {
            cylinder(pet + [0, 0.051, s * 0.076], radius: 0.047, height: 0.102, .leather)
            ball(pet + [s * 0.067, 0.221, 0.072], [0.059, 0.102, 0.081], .leather)
        }
    }

    mutating func heatHall(_ p: V3, scale s: Float) {
        for i in 0 ..< 4 {
            cylinder(p + V3(Float(i) * 0.274 - 0.411, 0.297, 0.028) * s, radius: 0.077 * s, height: 0.538 * s, .bone)
        }
        box(p + V3(0, 0.331, -0.159) * s, V3(0.971, 0.566, 0.227) * s, .blue)
        for y: Float in [0.042, 0.608] {
            box(p + V3(0, y, 0) * s, V3(1.162, 0.084, 0.551) * s, .porcelain, radius: 0.019 * s)
        }
        box(p + V3(0, 0.671, 0) * s, V3(0.782, 0.054, 0.481) * s, .blue)
    }
}

extension SceneDrawing {
    mutating func wildfireLeave(_ t: Float, alternate: Bool) {
        heatBase(3.515, 3.237, .sage)
        heatHouse([0, 0, -0.964], scale: 1.125)
        box([0, 0.008, 0.587], [1.385, 0.016, 2.013], .sand)
        let p = V3(0.058, 0.016, -0.214 + 1.519 * phase(t, 0, 0.915))
        let bag: V3 = alternate ? [-1.319, 0, -0.859] : p + [0.396, 0, 0]
        heatFamily(p, bag: bag)
        for side: Float in [-1, 1] {
            rod([side * 0.544, 0.025, 0.605], [side * 0.544, 0.025, 1.403], radius: 0.023, .slate)
            for x: Float in [-0.079, 0.079] {
                rod([side * 0.544 + x, 0.025, 1.271], [side * 0.544, 0.025, 1.403], radius: 0.023, .slate)
            }
        }
    }

    mutating func wildfireLights(_ t: Float) {
        heatBase(3.587, 2.193, .sage)
        let call = phase(t, 0.024, 0.393)
        let light = phase(t, 0.539, 0.823)
        box([-0.356, 0.005, 0.516], [1.431, 0.01, 1.12], .sand)
        heatHouse([-0.363, 0, -0.469], scale: 1.037, lit: light)
        let flame = SceneProfile([[0, 0.68], [0.12, 0.94], [0.25, 1], [0.48, 0.76], [0.8, 0.26], [1, 0.02]])
        for i in 0 ..< 6 {
            let x = -1.45 + Float(i) * 0.38
            let height: Float = (i.isMultiple(of: 2) ? 0.731 : 0.476) + 0.063 * sin(12 * t + Float(i) * 4)
            turned([x, 0.01 + height * 0.5, 0.833], [0.396, height, 0.272], flame, .clay)
            turned([x, 0.01 + height * 0.323, 0.92], [0.269, height * 0.646, 0.192], flame, .amber)
        }
        let phone = V3(1.106, 0, 0.043)
        heatCall(phone, call)
        // The same roof and both windows identify the isolated house on the call diagram.
        group(visible: call > 0.52) { d in
            d.heatHouse(phone + [0, 0.128, -0.212], scale: 0.257, lit: light)
        }
    }

    mutating func smokeRoom(_ t: Float, alternate: Bool) {
        heatBase(4.11, 2.882, .sand)
        let close = phase(t, 0.052, 0.502)
        let open: Float = alternate ? 1 : 1 - close
        heatWindow([-1.296, 0.985, -0.612], open: open)
        box([-1.296, 0.214, -0.612], [0.948, 0.428, 0.127], .bone)
        for x: Float in [-0.671, 0.524] {
            box([x, 0.808, -0.612], [0.262, 1.616, 0.127], .bone)
        }
        let hinge = V3(0.391, 0.803, -0.538)
        let q = simd_quatf(angle: open * 1.532, axis: heatUp)
        box(hinge + q.act([-0.461, 0, 0]), [0.922, 1.606, 0.076], .wood, radius: 0.029, rotation: q)
        ball(hinge + q.act([-0.816, 0, 0.095]), V3(repeating: 0.114), .brass)
        let exit: Float = alternate ? phase(t, 0, 0.888) : 0
        let person = V3(-0.076, 0, 0.85 - 1.83 * exit)
        heatPawn(person, .blue)
        let facing = simd_quatf(angle: -.pi * phase(exit, 0, 0.24), axis: heatUp)
        ball(person + facing.act([0, 0.291, 0.068]), [0.162, 0.091, 0.083], .porcelain, rotation: facing)
        // Smoke stays outside the window. Keep the doorway clear even in plan view.
        for i in 0 ..< 7 {
            let x = -1.77 + Float(i) * 0.163
            let y = 1.221 + 0.164 * Float(i % 3) + 0.28 * phase(t, 0.05, 0.88)
            ball([x, y, -1.107], [0.455, 0.267, 0.382], .grayHair)
        }
        group(visible: !alternate) { d in
            d.airCleaner([1.213, 0, 0.135], flow: phase(t, 0.51, 0.97))
        }
    }

    mutating func shelterBulletin(_ t: Float, alternate: Bool) {
        heatBase(3.293, 3.029, .sand)
        let phone = V3(-0.769, 0, -0.356)
        box(phone + [0, 0.079, 0], [1.148, 0.158, 1.869], .ink, radius: 0.078)
        box(phone + [0, 0.158, 0], [1.033, 0.026, 1.742], .sky, radius: 0.012)
        let notice = phase(t, 0.031, 0.298)
        heatHall([0.746, 0, -0.311], scale: 1.119)
        group(visible: !alternate && notice > 0.09) { d in
            d.heatHall(phone + [0, 0.171, -0.192], scale: 0.661)
            for p in [V3(0.737, 0, 0.258), phone + [0, 0.171, 0.204]] {
                d.rod(p + [-0.213, 0.03, 0], p + [-0.05, 0.03, 0.132], radius: 0.037, .teal)
                d.rod(p + [-0.05, 0.03, 0.132], p + [0.212, 0.03, -0.14], radius: 0.037, .teal)
            }
        }
        let insert = phase(t, 0.319, 0.603)
        let plug = phone + V3(0, 0.079, 1.111 + 0.39 * (1 - insert))
        box(plug, [0.268, 0.138, 0.353], .porcelain, radius: 0.052)
        box(plug + [0, 0, -0.235], [0.186, 0.068, 0.117], .aluminum, radius: 0.024)
        let bend = V3(plug.x, plug.y, 1.426)
        rod(plug + [0, 0, 0.174], bend, radius: 0.051, .porcelain)
        rod(bend, [1.538, bend.y, bend.z], radius: 0.051, .porcelain)
        let battery = phone + V3(-0.029, 0.188, -0.664)
        box(battery, [0.612, 0.039, 0.213], .graphite, radius: 0.017)
        box(battery + [0.33, 0, 0], [0.06, 0.039, 0.091], .graphite)
        let fill = phase(t, 0.641, 0.945)
        box(battery + V3(-0.222 + 0.181 * fill, 0.022, 0), [0.087 + 0.362 * fill, 0.021, 0.148], .gold)
    }

    mutating func clearLot(_ t: Float) {
        heatBase(4.048, 3.597, .sage)
        let scale: Float = 0.759
        let wall = 0.7445 * scale
        let front = 0.479 * scale
        let zone: Float = 0.964
        // The nearest strip is noncombustible. Low plants remain farther out after the dead leaves go.
        let border = zone * 0.15
        box([0, 0.004, 0], [2 * (wall + zone), 0.008, 2 * (front + zone)], .sand)
        box([0, 0.011, 0], [2 * (wall + border), 0.006, 2 * (front + border)], .silver)
        for x: Float in [-1.126, -0.484, 0.38, 1.082] {
            for offset: Float in [-0.076, 0, 0.076] {
                ball([x + offset, 0.062, -0.852 + offset], [0.164, 0.142, 0.194], .sage)
            }
        }
        heatHouse([0, 0.014, 0], scale: scale)
        // One mark per metre from the exterior wall. The tap stays fixed above the clear area.
        for i in 0 ... 10 {
            let z: Float = i.isMultiple(of: 5) ? 0.271 : 0.106
            box([wall + zone * Float(i) / 10, 0.027, -0.148], [0.013, 0.026, z], .graphite)
        }
        for i in 0 ..< 21 {
            let angle = Float(i) * 0.2992
            let distance = Float(i % 3) * 0.181
            let shift = phase(t, 0.012 + distance * 0.37, 0.197 + distance * 0.42)
            let x = (wall + 0.395 + distance + shift * 0.927) * cos(angle)
            let z = (front + 0.468 + distance + shift * 0.921) * sin(angle)
            group(visible: shift < 0.954) { draw in
                let yaw = simd_quatf(angle: angle * 1.7, axis: heatUp)
                draw.ball([x, 0.042 + 0.248 * shift, z], [0.187, 0.056, 0.102], .wood, rotation: yaw)
            }
        }
        let tap = V3(wall, 0.26, 0.296)
        let hub = tap + V3(0.39, 0, 0)
        rod(tap, hub, radius: 0.038, .brass)
        rod(tap + [0.112, 0, 0], tap + [0.112, 0.132, 0], radius: 0.027, .brass)
        box(tap + [0.112, 0.132, 0], [0.136, 0.044, 0.067], .clay, radius: 0.014)
        for side: Float in [-1, 1] {
            cylinder(hub + heatRight * (side * 0.156), radius: 0.238, height: 0.032, .graphite, rotation: heatAxle)
        }
        let payout = phase(t, 0.353, 0.971)
        // The cross-section of hose on the reel decreases with the length paid out.
        let radius = sqrt(0.22 * 0.22 - 0.039 * payout)
        cylinder(hub, radius: radius, height: 0.285, .blue, rotation: heatAxle)
        let outlet = hub + [0, -0.201, 0.289]
        rod(hub - heatUp * radius, outlet, radius: 0.039, .blue)
        lotHose(from: outlet, payout: payout)
    }

    /// Pay out the hose around the walls. Each length already on the ground stays in place.
    private mutating func lotHose(from outlet: V3, payout: Float) {
        let x: Float = 1.877, z: Float = 1.648
        let corners = [outlet, V3(x, outlet.y, z), V3(-x, outlet.y, z),
                       V3(-x, outlet.y, -z), V3(x, outlet.y, -z)]
        var path = [outlet]
        for i in 1 ... 3 {
            let corner = corners[i]
            let a = corner + simd_normalize(corners[i - 1] - corner) * 0.29
            let b = corner + simd_normalize(corners[i + 1] - corner) * 0.29
            for j in 0 ... 6 {
                let u = Float(j) / 6
                path.append(heatMix(heatMix(a, corner, u), heatMix(corner, b, u), u))
            }
        }
        path.append(corners[4])
        let lengths = zip(path, path.dropFirst()).map { simd_distance($0, $1) }
        let total = lengths.reduce(0, +)
        var remaining = 0.25 + (total - 0.25) * payout
        var tip = outlet
        var direction = heatFront
        for (i, length) in lengths.enumerated() {
            let heading = (path[i + 1] - path[i]) / length
            let amount = min(length, max(0, remaining))
            let end = path[i] + heading * amount
            group(visible: amount > 0) { d in
                d.rod(path[i], end, radius: 0.039, .blue)
                d.ball(path[i], V3(repeating: 0.078), .blue)
            }
            if amount > 0 {
                tip = end
                direction = heading
            }
            remaining -= length
        }
        rod(tip - direction * 0.107, tip, radius: 0.058, .brass)
        ball(tip, V3(repeating: 0.092), .graphite)
    }

    mutating func wildfireDrill(_ t: Float, alternate: Bool) {
        heatBase(4.182, 3.93, .sage)
        heatHouse([0, 0, -1.499], scale: 0.801)
        let start = V3(0, 0.016, -0.857), end = V3(0, 0.016, 1.479)
        for z in [start.z, end.z] {
            box([0, 0.008, z], [3.631, 0.016, 0.544], .bone)
        }
        for side: Float in [-1, 1] {
            box([side * 1.243, 0.008, 0.311], [1.146, 0.016, 1.799], .bone)
        }
        for i in 0 ..< 3 {
            let x = Float(i - 1) * 0.445
            cylinder([x, 0.199, 0.306], radius: 0.06, height: 0.398, .wood)
            ball([x, 0.534, 0.306], [0.467, 0.66, 0.432], .teal)
        }
        func destination(_ i: Int) -> V3 {
            let a = .pi * Float(i) / 12
            return end + V3(0.582 * cos(a), 0.006, 0.364 * sin(a))
        }
        for i in 0 ..< 24 {
            rod(destination(i), destination(i + 1), radius: 0.027, .gold)
        }
        let route: Float = alternate ? 1.243 : -1.243
        let across = phase(t, 0.015, 0.263) - phase(t, 0.73, 0.987)
        let p = heatMix(start, end, phase(t, 0.263, 0.73)) + V3(route * across, 0, 0)
        heatFamily(p, bag: p + [0.396, 0, 0])
    }

    mutating func buriedHeat(_ t: Float, alternate: Bool) {
        heatBase(3.795, 1.934, .wood)
        box([0, 0.237, 0], [3.781, 0.474, 1.908], .leather, radius: 0.024)
        box([0, 0.497, 0], [3.792, 0.046, 1.914], .grayHair, radius: 0.011)
        let stump = V3(0.972, 0.52, 0.054)
        cylinder(stump + [0, 0.693, 0], radius: 0.159, height: 1.386, .ink)
        for s: Float in [-1, 1] {
            rod(stump + [0, 0.781, 0], stump + [s * 0.474, 1.198, -0.036], radius: 0.067, .graphite)
            rod(stump + [0, 0.37, 0], stump + [s * 0.386, 0.037, 0.272], radius: 0.099, .ink)
        }
        for i in 0 ..< 7 {
            let x = Float(i) * 0.222
            let y = Float(i % 3) * 0.046
            ball([x - 0.178, 0.209 + y, 0.939], [0.308, 0.199, 0.111], .clay)
            ball([x - 0.188, 0.212 + y, 0.982], [0.167, 0.111, 0.069], .amber)
            ball([x - 0.176, 0.579, 0.603 - y], [0.237, 0.125, 0.206], .graphite)
            ball([x - 0.179, 0.613, 0.673 - y], [0.109, 0.069, 0.126], .gold)
            let rise = phase(t, 0.032 * Float(i), 0.548 + 0.047 * Float(i))
            group(visible: rise < 0.983) { d in
                let center = V3(x - 0.176 - 0.615 * rise, 0.796 + rise, 0.586 - y)
                d.ball(center, V3(0.291, 0.284, 0.254) * (1 - rise * 0.97), .silver)
            }
        }
        let axis = V3(-1.688, 1.028, 0.648)
        box(axis - [0, 0.216, 0], [0.185, 0.584, 0.182], .slate, radius: 0.025)
        cylinder(axis, radius: 0.105, height: 0.37, .brass, rotation: simd_quatf(angle: .pi / 2, axis: heatRight))
        let release: Float = alternate ? phase(t, 0.355, 0.944) : 0
        let hinge = simd_quatf(angle: release * 1.362, axis: heatFront)
        box(axis + hinge.act([0.621, 0, 0.119]), [1.393, 0.133, 0.071], .bone, radius: 0.023, rotation: hinge)
        for i in 0 ..< 4 {
            let point = V3(0.184 + 0.302 * Float(i), 0, 0.119)
            box(axis + hinge.act(point), [0.137, 0.136, 0.074], .clay, rotation: hinge)
        }
    }

    mutating func wetRubble(_ t: Float) {
        heatBase(3.898, 1.789, .sand)
        let turn = simd_quatf(angle: -0.637 + 1.054 * phase(t, 0.025, 0.393), axis: heatUp)
        let stand = V3(-0.992, 0, 0)
        func at(_ x: Float, _ y: Float, _ z: Float) -> V3 { stand + turn.act([x, y, z]) }
        contact(stand, width: 1.242, depth: 0.844)
        ball(at(0, 1.339, 0), [0.717, 0.954, 0.446], .teal, rotation: turn)
        box(at(0, 1.102, 0), [0.603, 0.421, 0.394], .teal, radius: 0.139, rotation: turn)
        ball(at(0, 1.985, 0), [0.461, 0.582, 0.475], .bone, rotation: turn)
        ball(at(0, 1.921, 0.178), [0.452, 0.276, 0.267], .porcelain, rotation: turn)
        for s: Float in [-1, 1] {
            rod(at(0.19 * s, 1.961, 0.21), at(0.218 * s, 2.029, -0.108), radius: 0.017, .silver)
            rod(at(0.244 * s, 1.613, 0), at(0.516 * s, 0.984, 0.084), radius: 0.129, .teal)
            ball(at(0.245 * s, 1.609, 0), [0.269, 0.255, 0.27], .teal, rotation: turn)
            ball(at(0.533 * s, 0.887, 0.103), [0.216, 0.324, 0.211], .gold, rotation: turn)
            ball(at(0.448 * s, 0.91, 0.169), [0.096, 0.166, 0.115], .gold, rotation: turn)
            rod(at(0.141 * s, 1.029, 0), at(0.174 * s, 0.185, 0), radius: 0.144, .blue)
            box(at(0.174 * s, 0.183, 0.069), [0.306, 0.252, 0.472], .leather, radius: 0.087, rotation: turn)
            box(at(0.174 * s, 0.046, 0.069), [0.322, 0.092, 0.503], .rubber, radius: 0.034, rotation: turn)
        }
        box(at(0, 2.083, 0.184), [0.442, 0.134, 0.112], .glass, radius: 0.043, rotation: turn)
        box(at(0, 2.148, 0.183), [0.468, 0.035, 0.13], .slate, radius: 0.016, rotation: turn)

        // A damp cloth crosses a thin deposit on an intact surface. No spray, rubble or airborne ash.
        box([0.867, 0.195, 0], [2.026, 0.39, 1.18], .porcelain, radius: 0.044)
        let wipe = phase(t, 0.44, 0.965)
        let edge = 0.052 + 1.627 * wipe
        let cloth = V3(edge, 0.436, 0)
        box(cloth, [0.319, 0.076, 0.879], .blue, radius: 0.033)
        box(cloth + [0, 0.041, 0], [0.303, 0.039, 0.818], .sky, radius: 0.019)
        for side: Float in [-1, 1] {
            box(cloth + [0, 0.062, side * 0.35], [0.256, 0.011, 0.038], .teal)
        }
        for column in 0 ..< 8 {
            for row in -1 ... 1 {
                let x = 0.27 + Float(column) * 0.182 + 0.028 * Float(row)
                let z = 0.242 * Float(row) + (column.isMultiple(of: 2) ? 0.038 : -0.039)
                group(visible: x > edge) { d in
                    d.ball([x, 0.394, z], [0.159, 0.008, 0.211], .grayHair)
                }
            }
        }
    }
}
