#if DEBUG
import Foundation
import simd

private let campUp = V3(0, 1, 0)
private let campRight = V3(1, 0, 0)
private let campFront = V3(0, 0, 1)

private extension SceneProfile {
    static let firTier = SceneProfile([[0, 0.94], [0.06, 1], [0.27, 0.73], [1, 0.032]])
    static let campFlare = SceneProfile([[0, 0.36], [0.18, 0.96], [0.36, 1], [0.68, 0.53], [1, 0.041]])
    static let campPail = SceneProfile([[0, 0.73], [0.94, 0.96], [0.96, 1], [1, 1],
                                       [1, 0.9], [0.08, 0.67], [0, 0.65]], hollow: true)
}

// These terrain sections are diagrams. A dimension line identifies the points to compare in the guide.
extension SceneDrawing {
    mutating func campPlot(_ surface: SceneTint = .sage, width: Float = 4.4, depth: Float = 3.08) {
        box([0, -0.154, 0], [width, 0.256, depth], .wood, radius: 0.084)
        box([0, -0.047, 0], [width + 0.012, 0.094, depth + 0.012], surface, radius: 0.041)
        contact([0, -0.282, 0], width: width + 0.5, depth: depth + 0.6)
    }

    mutating func campFir(_ p: V3, _ h: Float, bare: Bool = false) {
        cylinder(p + campUp * (0.43 * h), radius: 0.052 * h, height: 0.86 * h, .wood)
        for j in 0 ..< 3 {
            let f = Float(j)
            let w = (0.66 - 0.11 * f) * h
            let crown = p + campUp * ((0.463 + f * 0.151) * h)
            group(visible: !bare) { d in
                d.turned(crown, [w, 0.47 * h, w], .firTier, j == 1 ? .sage : .teal)
            }
            let arm = V3((j == 1 ? 0.225 : -0.194) * h, 0.104 * h, (0.12 - 0.098 * f) * h)
            rod(crown, crown + arm, radius: h * 0.026, .wood)
            rod(crown + arm * 0.68, crown + arm * 0.84 + campUp * h * 0.09, radius: h * 0.015, .wood)
        }
    }

    /// The fly pivots about its lower seams and stays joined at the ridge.
    mutating func campTent(_ foot: V3, _ scale: Float, yaw: Float = 0, rise: Float = 1) {
        let q = simd_quatf(angle: yaw, axis: campUp)
        func local(_ v: V3) -> V3 { foot + q.act(v * scale) }
        let h = 0.08 + rise * 0.721
        let angle = atan2(h, 0.635)
        box(local([0, 0.029, 0]), V3(1.24, 0.058, 1.39) * scale, .graphite, radius: 0.01, rotation: q)
        for s: Float in [-1, 1] {
            let size = V3(hypot(h, 0.635) + 0.029, 0.053, 1.45) * scale
            box(local([s * 0.3175, 0.042 + h * 0.5, 0]), size, .blue, radius: 0.009,
                rotation: q * simd_quatf(angle: -s * angle, axis: campFront))
            for z: Float in [-0.714, 0.714] {
                rod(local([s * 0.635, 0.04, z]), local([0, h + 0.04, z]), radius: 0.027 * scale, .amber)
                rod(local([s * 0.319, 0.058 + h / 2, z * 0.6]), local([s * 0.82, 0.021, z * 0.75]),
                    radius: 0.01 * scale, .sand)
                ball(local([s * 0.82, 0.021, z * 0.75]), V3(repeating: 0.064 * scale), .graphite)
            }
        }
        for i in 0 ..< 9 {
            let u = (Float(i) + 0.5) / 9
            box(local([0, 0.043 + h * u, -0.677]), V3(1.245 * (1 - u), h / 9 + 0.002, 0.038) * scale,
                .fabric, rotation: q)
        }
        rod(local([0, h + 0.043, -0.729]), local([0, h + 0.043, 0.729]), radius: 0.03 * scale, .sky)
        box(local([0, 0.067, 0.624]), V3(0.625, 0.017, 0.368) * scale, .sand, rotation: q)
    }

    mutating func campMeasure(_ a: V3, _ b: V3, _ normal: V3, _ progress: Float, tint: SceneTint = .gold) {
        let tip = a + (b - a) * max(progress, 0.001)
        rod(a, tip, radius: 0.024, tint)
        for p in [a, tip] {
            rod(p - normal * 0.094, p + normal * 0.094, radius: 0.024, .graphite)
        }
    }

    mutating func campWind(_ p: V3, stretch: Float) {
        cylinder(p + [0, 0.558, 0], radius: 0.028, height: 1.116, .aluminum)
        ball(p + [0, 1.138, 0], V3(repeating: 0.08), .brass)
        let tilt = 1.36 * (1 - stretch)
        var root = p + [0, 0.966, 0]
        for i in 0 ..< 5 {
            let theta = tilt + 0.13 * sin(stretch * 12 + Float(i) * 0.8)
            let tip = root + V3(cos(theta), -sin(theta), 0) * 0.122
            rod(root, tip, radius: 0.129 - 0.017 * Float(i), i.isMultiple(of: 2) ? .clay : .porcelain)
            root = tip
        }
    }
}

private extension SceneDrawing {
    mutating func campFood(_ p: V3, shut: Float) {
        cylinder(p + [0, 0.221, 0], radius: 0.211, height: 0.442, .blue)
        for y: Float in [0.04, 0.38] {
            cylinder(p + [0, y, 0], radius: 0.22, height: 0.042, .ink)
        }
        let y = 0.478 + (1 - shut) * 0.337
        cylinder(p + [0, y, 0], radius: 0.23, height: 0.071, .aluminum)
        box(p + [0, y + 0.051, 0], [0.226, 0.052, 0.068], .graphite, radius: 0.012,
            rotation: simd_quatf(angle: phase(shut, 0.8, 1) * 1.55, axis: campUp))
    }

    mutating func campPot(_ p: V3) {
        cylinder(p + [0, 0.089, 0], radius: 0.19, height: 0.178, .graphite)
        cylinder(p + [0, 0.264, 0], radius: 0.264, height: 0.172, .aluminum)
        cylinder(p + [0, 0.363, 0], radius: 0.278, height: 0.036, .slate)
        cylinder(p + [0, 0.407, 0], radius: 0.075, height: 0.052, .rubber)
        rod(p + [0.228, 0.306, 0], p + [0.529, 0.306, 0], radius: 0.034, .graphite)
    }

    mutating func campRing(_ p: V3, radius r: Float) {
        cylinder(p + [0, 0.023, 0], radius: r, height: 0.046, .slate)
        for j in 0 ..< 14 {
            let q = simd_quatf(angle: Float(j) * .pi / 7, axis: campUp)
            let stone = p + q.act([0, 0.102 * r, r])
            box(stone, V3(0.436, 0.204, 0.219) * r, j.isMultiple(of: 3) ? .silver : .grayHair,
                radius: 0.069 * r, rotation: q)
        }
    }
}

extension SceneDrawing {
    mutating func campFire(_ p: V3, height: Float, time: Float) {
        group(visible: height > 0.003) { d in
            for i in -2 ... 2 {
                let u = Float(i)
                let flicker = sin(12 * time + 3 * u)
                let h = max(0.003, height * (1 - 0.257 * abs(u) + (i == 0 ? 0 : 0.058 * flicker)))
                let w = max(0.012, 0.31 * height)
                let base = p + V3(u * height * 0.133, 0, i.isMultiple(of: 2) ? 0 : 0.075 * height)
                let turn = simd_quatf(angle: i == 0 ? 0 : 0.115 * flicker, axis: campFront)
                let v = base + turn.act([0, h / 2, 0])
                d.turned(v, [w, h, w], .campFlare, i.isMultiple(of: 2) ? .amber : .clay, rotation: turn)
                d.turned(base + [0, h * 0.206, w * 0.26], [w * 0.69, h * 0.438, w * 0.69], .campFlare, .gold)
            }
        }
    }
}

extension SceneDrawing {
    mutating func campDaylight(_ t: Float) {
        campPlot()
        let check = phase(t, 0.041, 0.422)
        let rise = phase(t, 0.469, 0.838)
        let disc = V3(-1.566 + 2.956 * t, 2.089 - 1.41 * t * t, -1.18)
        ball(disc, V3(repeating: 0.382), .gold)
        for i in 0 ..< 8 {
            let a = Float(i) * .pi / 4
            let radial = V3(cos(a), sin(a), 0)
            rod(disc + radial * 0.235, disc + radial * 0.316, radius: 0.025, .amber)
        }
        campFir([-1.628, 0, -0.802], 1.304)
        campFir([1.734, 0, 0.549], 1.021)
        box([0, 0.014, 0.163], [2.37, 0.028, 2.21], .sand, radius: 0.013)
        let x = -1.14 + check * 2.28
        rod([x, 0.066, -0.91], [x, 0.066, 1.238], radius: 0.029, .gold)
        for z: Float in [-0.91, 1.238] { ball([x, 0.066, z], V3(repeating: 0.088), .amber) }
        group(visible: check >= 1) { d in d.campTent([0, 0.028, 0.163], 1.277, rise: rise) }
    }

    mutating func creekRise(_ t: Float) {
        campPlot(.sand)
        for side: Float in [-1, 1] {
            box([1.844 * side, 0.53, 0], [0.712, 1.06, 3.076], .clay, radius: 0.074)
            box([1.844 * side, 1.062, 0], [0.712, 0.08, 3.076], .sage, radius: 0.036)
            campFir([1.87 * side, 1.102, -0.923], 0.831)
            box([1.226 * side, 0.321, -0.428], [0.532, 0.642, 2.215], .wood, radius: 0.04)
            for i in 0 ..< 4 {
                let z = -0.74 + Float(i) * 0.311
                rod([side * 1.16, 0.669, z], [side * 1.348, 0.669, z + 0.32], radius: 0.027, .sand)
            }
        }
        ball([-0.117, 0.138, 0.304], [1.127, 0.672, 1.461], .sage)
        let level = 0.137 + 0.693 * phase(t, 0.071, 0.928)
        box([0, level / 2, 0], [2.98, level, 3.074], .water, radius: 0.031)
        for i in 0 ..< 4 {
            let z = Float(i) * 0.534 - 1.29 + t * 0.74
            for s: Float in [-1, 1] {
                ball([s * 0.742, level, z], [0.081, 0.033, 0.378], .porcelain)
            }
        }
        // Two separate breaks in the gorge sides. Both start above the illustrated high water.
        for s: Float in [-1, 1] {
            for i in 0 ..< 5 {
                let x = 1.143 + 0.199 * Float(i)
                let h: Float = i < 2 ? 0.849 + 0.103 * Float(i) : 1.121
                box([s * x, h / 2, 1.106], [0.204, h, 0.382], .sand, radius: 0.014)
            }
        }
    }

    mutating func deadLimb(_ t: Float) {
        campPlot()
        campFir([-1.269, 0, -0.179], 2.319, bare: true)
        campFir([1.309, 0, -0.367], 2.382)
        let joint = V3(1.309, 1.169, -0.36)
        let tip = V3(0.231, 1.073, 0.664)
        rod(joint, tip, radius: 0.07, .leather)
        rod(tip, tip + [-0.431, 0.117, -0.055], radius: 0.046, .wood)
        rod(tip, tip + [0.13, -0.054, 0.342], radius: 0.049, .wood)
        for p in [V3(-1.269, 1.946, -0.179), tip] {
            let u = phase(t, 0.057, 0.758)
            let base = V3(p.x, 0.02, p.z)
            rod(p, p + (base - p) * max(0.001, u), radius: 0.024, .gold)
            let spread = phase(t, 0.59, 0.938)
            ball(base, [0.094 + 1.308 * spread, 0.033, 0.101 + 0.907 * spread], .amber)
        }
    }

    mutating func fallPaths(_ t: Float) {
        campPlot(.sand)
        for j in 0 ..< 4 {
            let x = -1.81 + Float(j) * 0.464
            let h: Float = j.isMultiple(of: 2) ? 1.85 : 1.592
            box([x, h / 2, -0.928], [0.483, h, 1.195], .slate, radius: 0.122)
            box([x, h - 0.144, -0.347], [0.473, 0.219, 0.241], .grayHair, radius: 0.085)
        }
        let q = simd_quatf(angle: 0.69, axis: campRight)
        for i in 0 ..< 7 {
            let z = -1.377 + 0.282 * Float(i)
            let h = max(0.056, 0.65 - (z + 0.478) * tan(Float(0.69)))
            box([1.075, h / 2, z], [1.906, h, 0.29], .slate, radius: 0.021)
        }
        box([1.075, 0.711, -0.478], [1.961, 0.289, 2.757], .silver, radius: 0.083, rotation: q)
        box([1.075, 0.852, -0.371], [1.96, 0.142, 2.756], .porcelain, radius: 0.056, rotation: q)
        for j in 0 ..< 5 {
            let a = Float(j)
            let u = phase(t, 0.055 + 0.039 * a, 0.636 + a * 0.045)
            let y = max(0.134, 1.714 - 2.53 * u * u) + 0.17 * sin(phase(u, 0.79, 1) * .pi)
            ball([-1.648 + a * 0.272, y, -0.172 + (1.42 - a * 0.099) * u], [0.287, 0.278, 0.249], .graphite)
            let v = phase(t, 0.271 + 0.034 * a, 0.862 + 0.021 * a)
            let z = -1.122 + 2.445 * v
            let drift = V3(0.416 + 0.307 * a, max(0.119, 1.004 - (z + 0.371) * tan(0.69)), z)
            ball(drift, [0.482, 0.255, 0.57], .porcelain)
        }
    }

    mutating func ridgeExposure(_ t: Float) {
        campPlot()
        box([-1.237, 0.661, -0.287], [1.56, 1.322, 2.319], .slate, radius: 0.119)
        box([-1.237, 1.361, -0.287], [1.537, 0.098, 2.281], .sage, radius: 0.04)
        box([-0.591, 0.372, 0.484], [1.223, 0.744, 1.439], .grayHair, radius: 0.087)
        campWind([-1.653, 1.41, 0.142], stretch: phase(t, 0, 0.537))
        for i in 0 ..< 4 {
            ball([0.214 + Float(i) * 0.467, 2.09 + (i.isMultiple(of: 2) ? 0.15 : 0), -0.433],
                 [1.073, 0.536, 0.804], .silver)
        }
        let flash = phase(t, 0.46, 0.817)
        let a = V3(1.18, 1.936, -0.371)
        let b = V3(0.715, 1.466, 0.146)
        let c = V3(1.256, 1.552, 0.324)
        let d = V3(0.84, 0.97, 0.777)
        campFir([0.84, 0, 0.777], 0.97)
        for (i, pair) in [(a, b), (b, c), (c, d)].enumerated() {
            let u = max(0.001, min(1, 3 * flash - Float(i)))
            group(visible: flash * 3 > Float(i)) { draw in
                draw.rod(pair.0, pair.0 + u * (pair.1 - pair.0), radius: 0.049, .gold)
            }
        }
    }

    mutating func tentAspect(_ t: Float) {
        campPlot(depth: 4.352)
        // The channel feeds the hollow below the pitch. Driftwood stays below the top of the bank.
        box([-0.637, 0.189, 0.249], [2.124, 0.378, 2.143], .clay, radius: 0.076)
        box([-0.637, 0.396, 0.249], [2.124, 0.036, 2.143], .sand, radius: 0.017)
        box([-1.911, 0.062, -0.192], [0.397, 0.124, 3.706], .water, radius: 0.054)
        for i in 0 ..< 5 {
            let u = (0.2 * Float(i) + t * 1.286).truncatingRemainder(dividingBy: 1)
            ball([-1.908, 0.124, -1.833 + 3.416 * u], [0.078, 0.035, 0.242], .sky)
        }
        let pool = phase(t, 0.026, 0.342)
        ball([-1.132, 0.041, 1.708], [1.809, 0.112 + 0.145 * pool, 0.682], .water)
        for i in 0 ..< 4 {
            let x = -1.519 + 0.344 * Float(i)
            rod([x, 0.201, 1.321], [x + 0.306, 0.231, 1.324], radius: 0.025, .wood)
        }
        campWind([-1.348, 0, -1.341], stretch: 0.76 + 0.19 * t)
        let clear = phase(t, 0.014, 0.338)
        for i in 0 ..< 4 {
            let lift = 0.395 * sin(clear * .pi) - 0.414 * phase(clear, 0.842, 1)
            let z = -0.25 + Float(i) * 0.226 + (1.851 - 0.23 * Float(i)) * clear
            let p = V3(-0.994 + Float(i) * 0.258 + 0.981 * clear, 0.492 + lift, z)
            if i.isMultiple(of: 2) {
                ball(p, [0.242, 0.163, 0.178], .slate)
            } else {
                rod(p, p + [0.427, 0, 0.044], radius: 0.048, .wood)
            }
        }
        group(visible: clear == 1) { d in
            d.campTent([-0.637, 0.414, 0.249], 1.108, yaw: 1.125, rise: phase(t, 0.342, 0.713))
        }
        let tilt = simd_quatf(angle: 0.375, axis: campRight)
        let c = V3(1.314, 0.374, 0.011)
        for i in 0 ..< 7 {
            let z = -0.936 + 0.289 * Float(i)
            let h = max(0.042, 0.335 - z * tan(Float(0.375)))
            box([1.314, h / 2, z], [1.206, h, 0.303], .wood, radius: 0.02)
        }
        box(c, [1.262, 0.217, 2.396], .wood, radius: 0.086, rotation: tilt)
        let bed = c + tilt.act([0, 0.177, 0])
        box(bed, [0.865, 0.137, 1.966], .teal, radius: 0.059, rotation: tilt)
        box(bed + tilt.act([0, 0.157 + (1 - phase(t, 0.68, 0.97)) * 0.455, -0.671]),
            [0.669, 0.183, 0.465], .porcelain, radius: 0.084, rotation: tilt)
    }

    mutating func sparkGap(_ t: Float) {
        campPlot()
        campTent([-1.353, 0, -0.437], 0.85, yaw: -0.47)
        campPot([1.228, 0, -0.948])
        campFood([-0.78, 0, 1.001], shut: phase(t, 0.012, 0.324))
        let p = V3(1.198, 0, 0.624)
        campRing(p, radius: 0.476)
        campFire(p + [0, 0.054, 0], height: 0.639, time: t)
        for i in 0 ..< 4 {
            let u = phase(t, 0.149 + Float(i) * 0.081, 0.682 + Float(i) * 0.099)
            let path = V3(-1.013 * u, 0.56 * (1 - u) + 0.824 * sin(u * .pi), -0.498 * u)
            group(visible: u < 1) { d in d.ball(p + path + V3(0.11 * Float(i), 0, 0), V3(repeating: 0.063), .gold) }
        }
    }

    mutating func bearSpacing(_ t: Float) {
        campPlot()
        let start = V3(-1.032, 0.049, -0.095)
        campTent([-1.546, 0, -0.104], 0.725, yaw: 1.2)
        campPot([1.114, 0, -0.838])
        campFood([1.228, 0, 0.933], shut: 1)
        campMeasure(start, [0.776, 0.049, -0.812], campFront, phase(t, 0.04, 0.48))
        campMeasure(start, [0.897, 0.049, 0.92], campFront, phase(t, 0.483, 0.941), tint: .porcelain)
        let p = V3(1.864, 0.035, -0.359)
        box(p, [0.357, 0.069, 0.487], .fabric, radius: 0.027)
        for side: Float in [-1, 1] {
            box(p + [side * 0.166, 0.04, -0.086], [0.146, 0.078, 0.304], .blue, radius: 0.034)
        }
        box(p + [0, 0.043, -0.207], [0.132, 0.041, 0.073], .slate, radius: 0.009)
    }
}

private extension SceneDrawing {
    mutating func campLog(_ a: V3, _ b: V3, _ r: Float, charred: Bool = false) {
        let axis = simd_normalize(b - a)
        rod(a, b, radius: r, charred ? .ink : .wood)
        for (end, dir) in [(a, -axis), (b, axis)] {
            rod(end, end + dir * 0.008, radius: r * 0.831, charred ? .graphite : .sand)
            rod(end + dir * 0.008, end + dir * 0.013, radius: r * 0.452, charred ? .grayHair : .leather)
        }
    }

    mutating func campAsh(_ p: V3, stirred: Float = 0) {
        for j in 0 ..< 12 {
            let u = Float(j)
            let a = 2.399 * u + stirred * (1.347 - 0.039 * u)
            let r = 0.072 + 0.205 * sqrt(u)
            let v = V3(cos(a) * r, 0.11 + 0.027 * sin(u + 7 * stirred), sin(a) * r)
            ball(p + v, [0.274, 0.126, 0.202], j.isMultiple(of: 3) ? .grayHair : .graphite,
                 rotation: simd_quatf(angle: -a, axis: campUp))
        }
    }

    mutating func campWarmth(_ p: V3, _ t: Float) {
        for j in -1 ... 1 {
            func point(_ k: Int) -> V3 {
                let u = Float(k) / 7
                return p + V3(0.217 * Float(j) + 0.056 * sin(u * 6.28 + 5 * t), 0.578 * u, 0)
            }
            for i in 0 ..< 7 {
                rod(point(i), point(i + 1), radius: 0.024, .amber)
            }
        }
    }

    mutating func campBucket(_ foot: V3, tilt: Float = 0) {
        let q = simd_quatf(angle: tilt, axis: campRight)
        func at(_ pos: V3) -> V3 { foot + q.act(pos) }
        turned(at([0, 0.306, 0]), [0.613, 0.612, 0.613], .campPail, .blue, rotation: q)
        cylinder(at([0, 0.016, 0]), radius: 0.225, height: 0.033, .aluminum, rotation: q)
        cylinder(at([0, 0.511, 0]), radius: 0.249, height: 0.027, .water, rotation: q)
        for s: Float in [-1, 1] {
            let pin = at([s * 0.292, 0.524, 0])
            ball(pin, V3(repeating: 0.063), .silver)
            rod(pin, at([s * 0.15, 0.702, -0.166]), radius: 0.017, .aluminum)
        }
        rod(at([-0.15, 0.702, -0.166]), at([0.15, 0.702, -0.166]), radius: 0.032, .rubber)
    }

    /// The anchor is the leading edge, with shaft and handle rigid in the blade frame.
    mutating func campSpade(_ edge: V3, yaw: Float = 0, pitch: Float = 0) {
        let q = simd_quatf(angle: yaw, axis: campUp) * simd_quatf(angle: pitch, axis: campRight)
        func point(_ p: V3) -> V3 { edge + q.act(p) }
        box(point([0, 0.016, -0.24]), [0.445, 0.032, 0.48], .aluminum, radius: 0.014, rotation: q)
        box(point([0, 0.02, -0.029]), [0.446, 0.036, 0.057], .silver, radius: 0.014, rotation: q)
        rod(point([0, 0.027, -0.331]), point([0, 0.095, -1.468]), radius: 0.049, .wood)
        for side: Float in [-1, 1] {
            rod(point([0, 0.095, -1.468]), point([side * 0.143, 0.107, -1.639]), radius: 0.026, .graphite)
        }
        rod(point([-0.143, 0.107, -1.639]), point([0.143, 0.107, -1.639]), radius: 0.042, .amber)
    }

    mutating func campStop(_ center: V3, radius: Float, progress: Float) {
        let q = simd_quatf(angle: (1 - progress) * 1.48, axis: campUp)
        func ring(_ i: Int) -> V3 {
            let a = Float(i) * .pi / 10
            return center + q.act(V3(cos(a), sin(a), 0) * radius)
        }
        for i in 0 ..< 20 { rod(ring(i), ring(i + 1), radius: radius * 0.091, .clay) }
        rod(ring(8), ring(18), radius: radius * 0.099, .clay)
    }
}

extension SceneDrawing {
    mutating func campPack(_ p: V3, tilt: Float = 0) {
        let turn = simd_quatf(angle: -tilt, axis: campRight)
        func at(_ v: V3) -> V3 { p + turn.act(v) }
        box(at([0, 0.388, 0]), [0.578, 0.776, 0.38], .blue, radius: 0.146, rotation: turn)
        box(at([0, 0.72, 0.037]), [0.607, 0.228, 0.437], .teal, radius: 0.106, rotation: turn)
        box(at([0, 0.29, 0.168]), [0.428, 0.379, 0.163], .sky, radius: 0.065, rotation: turn)
        for s: Float in [-1, 1] {
            box(at([s * 0.157, 0.561, 0.231]), [0.057, 0.356, 0.064], .graphite, radius: 0.019, rotation: turn)
            box(at([s * 0.157, 0.545, 0.25]), [0.106, 0.09, 0.067], .silver, radius: 0.013, rotation: turn)
        }
    }
}

private extension SceneDrawing {
    /// Screen glyph only. There is no dial action, connection state or confirmation.
    mutating func campCall(_ p: V3, reveal: Float) {
        let q = simd_quatf(angle: -0.73, axis: campRight)
        func at(_ point: V3) -> V3 { p + q.act(point) }
        box(p, [0.761, 1.339, 0.122], .ink, radius: 0.056, rotation: q)
        box(at([0, 0, 0.067]), [0.689, 1.223, 0.021], .porcelain, radius: 0.009, rotation: q)
        box(at([0, 0.532, 0.084]), [0.198, 0.057, 0.021], .ink, radius: 0.01, rotation: q)
        group(visible: reveal > 0) { d in
            let r = 0.218 + 0.062 * reveal
            d.rod(at([0, 0, 0.075]), at([0, 0, 0.092]), radius: r, .clay)
            d.rod(at([-0.115, 0.104, 0.107]), at([0.114, -0.112, 0.107]), radius: 0.035, .porcelain)
            for s: Float in [-1, 1] {
                d.rod(at([s * 0.109, -s * 0.104, 0.114]), at([s * 0.056, -s * 0.161, 0.114]),
                      radius: 0.055, .porcelain)
            }
        }
    }
}

extension SceneDrawing {
    mutating func fireVeto(_ t: Float, alternate: Bool) {
        campPlot(.sand)
        campWind([-1.291, 0, -0.854], stretch: alternate ? 0.1 + 0.883 * phase(t, 0, 0.67) : 0)
        box([0.946, 0.42, -0.746], [0.101, 0.842, 0.115], .wood, radius: 0.03)
        box([0.946, 1.135, -0.681], [1.207, 1.119, 0.097], .porcelain, radius: 0.044)
        campSpade([1.156, 0.013, 1.235], yaw: 1.57)
        box([-1.116, 0.102, 0.884], [0.872, 0.204, 0.525], .clay, radius: 0.039)
        box([-1.116, 0.102, 1.141], [0.792, 0.136, 0.017], .leather, radius: 0.006)
        for x: Float in [-1.376, -1.116, -0.856] {
            rod([x, 0.209, 0.726], [x, 0.209, 1.019], radius: 0.022, .sand)
            ball([x, 0.212, 0.712], V3(repeating: 0.073), .graphite)
        }
        let p = phase(t, 0.08, 0.86)
        let center = alternate ? V3(-1.124, 0.554, 0.827) : V3(0.946, 1.135, -0.622)
        campStop(center + [0, (1 - p) * 0.407, 0.024], radius: 0.443, progress: p)
    }

    mutating func coveredAir(_ t: Float) {
        campPlot()
        campTent([-1.12, 0, 0], 1.162)
        for x: Float in [0.324, 1.831] {
            box([x, 0.569, 0], [0.094, 1.138, 1.585], .wood, radius: 0.029)
        }
        box([1.077, 0.569, -0.745], [1.509, 1.138, 0.095], .sand, radius: 0.029)
        box([1.077, 1.172, 0], [1.815, 0.12, 1.813], .teal, radius: 0.039)
        for x: Float in [-1.12, 1.077] {
            let u = x > 0 ? phase(t, 0.41, 0.898) : phase(t, 0.025, 0.497)
            let p = V3(x, 0.629, 1.028)
            group(visible: u > 0.01) { d in
                d.campStop(p, radius: 0.487, progress: u)
                // A crossed match identifies the exclusion without depicting a fire indoors.
                d.rod(p + [-0.205, -0.247, -0.094], p + [0.209, 0.256, -0.094], radius: 0.034, .wood)
                d.ball(p + [0.209, 0.256, -0.094], [0.134, 0.155, 0.12], .graphite)
            }
        }
    }

    mutating func fireClearance(_ t: Float) {
        campPlot(.sand)
        campFir([-1.734, 0, -0.759], 1.494)
        campTent([-1.409, 0, 0.702], 0.69, yaw: 0.345)
        let p = V3(1.046, 0, 0.04)
        campRing(p, radius: 0.442)
        let h = 0.336 + 0.366 * phase(t, 0.254, 0.958)
        let foot = p + [0, 0.049, 0]
        campFire(foot, height: h, time: t)
        campMeasure([-0.903, 0.048, 0.458], [0.572, 0.048, 0.458], campFront, phase(t, 0.012, 0.332))
        // Adjacent lengths share a single tick at each division.
        for i in 0 ... 3 {
            let tick = foot + V3(0.613, h * Float(i), 0)
            rod(tick - campRight * 0.094, tick + campRight * 0.094, radius: 0.024, .graphite)
            if i < 3 {
                rod(tick, tick + campUp * h, radius: 0.024, i == 1 ? .blue : .amber)
            }
        }
    }

    mutating func clearRing(_ t: Float, alternate: Bool) {
        campPlot(.sage, width: 4.14, depth: 4.14)
        cylinder([0, 0.035, 0], radius: 1.679, height: 0.07, .sand)
        let clear = phase(t, 0.041, 0.561)
        for j in 0 ..< 13 {
            let q = simd_quatf(angle: Float(j) * .pi * 2 / 13, axis: campUp)
            let r: Float = j.isMultiple(of: 2) ? 1.227 : 0.926
            let p = q.act([0, 0.122 + sin(clear * .pi) * 0.242, r + (1.874 - r) * clear])
            rod(p - q.act([0.191, 0, 0]), p + q.act([0.183, 0, 0]), radius: 0.045, .wood)
            ball(p + q.act([0.196, 0.024, 0]), [0.194, 0.058, 0.137], .sage, rotation: q)
        }
        // The clear strip starts at the outer face of the stones, not at the centre of the pit.
        campMeasure([0.751, 0.081, 0], [1.679, 0.081, 0], campFront, clear)
        // Cutaway. The near sector is omitted to expose the floor at both depths.
        let dug = alternate ? phase(t, 0.533, 0.862) : 0
        let floor = 0.403 - 0.327 * dug
        cylinder([0, (floor + 0.07) / 2, 0], radius: 0.612, height: floor - 0.07, .slate)
        for j in -5 ... 5 {
            let q = simd_quatf(angle: Float(j) * 0.404, axis: campUp)
            box(q.act([0, 0.249, -0.68]), [0.286, 0.352, 0.126], .wood, radius: 0.031, rotation: q)
            let seat = alternate ? phase(t, 0.869, 0.987) : 1
            group(visible: seat > 0) { d in
                let center = q.act([0, 0.515 + 0.425 * (1 - seat), -0.676])
                d.box(center, [0.296, 0.196, 0.15], .aluminum, radius: 0.044, rotation: q)
            }
        }
    }

    mutating func toolsFirst(_ t: Float) {
        campPlot(.sand)
        campRing([0, 0, 0.275], radius: 0.675)
        let prep = phase(t, 0.044, 0.391)
        campBucket([-1.425, 0.93 * (1 - prep), 0.386])
        let shovel = phase(t, 0.278, 0.641)
        campSpade([1.423, 0.018 + 1.089 * (1 - shovel), 1.101])
        // A fixed, schematic adult stays in view throughout setup and ignition.
        let p = V3(-0.707, 0, -1.083)
        for side: Float in [-1, 1] {
            let leg = p + [side * 0.111, 0, 0]
            box(leg + [0, 0.06, 0.054], [0.167, 0.12, 0.248], .ink, radius: 0.049)
            rod(leg + [0, 0.075, 0], leg + [0, 0.688, 0], radius: 0.089, .slate)
            let elbow = p + [side * 0.264, 0.842, 0.053]
            rod(p + [side * 0.182, 1.056, 0], elbow, radius: 0.082, .teal)
            rod(elbow, p + [side * 0.215, 0.648, 0.11], radius: 0.063, .skin)
        }
        box(p + [0, 0.859, 0], [0.443, 0.568, 0.289], .teal, radius: 0.123)
        cylinder(p + [0, 1.169, 0], radius: 0.078, height: 0.165, .skin)
        face(at: p + [0, 1.374, 0], look: simd_quatf(angle: 0.392, axis: campUp), tiedHair: false)
        campFire([0, 0.054, 0.275], height: 0.698 * phase(t, 0.712, 0.967), time: t)
    }

    mutating func woodLayers(_ t: Float) {
        campPlot(.sand)
        let p = V3(0.665, 0, 0.057)
        campRing(p, radius: 1.084)
        for i in 0 ..< 3 {
            let u = phase(t, Float(i) * 0.238, Float(i) * 0.238 + 0.231)
            let r = V3(0.022, 0.052, 0.103)[i]
            let level = V3(0.046, 0.09, 0.194)[i]
            let z = (Float(i) - 1) * (1 - u) * 0.763
            for j in -1 ... 1 {
                let k = Float(j)
                let off = (0.213 - 0.061 * u) * k
                let angle = (i == 1 ? Float.pi / 2 : 0) * u + k * (0.093 - 0.025 * Float(i)) * u
                let q = simd_quatf(angle: angle, axis: campUp)
                let length = 0.344 + 0.144 * Float(i)
                let center = V3(-1.362 + 2.027 * u, r + level * u + 0.799 * sin(.pi * u), z + p.z)
                let offset = q.act([0, 0, i == 2 ? k * 0.333 : off])
                let end = q.act([length, 0, 0])
                group(visible: i == 0 || j != 0) { d in
                    d.campLog(center + offset - end, center + offset + end, r)
                }
            }
        }
        // Leave a central gap through the two upper layers for the match.
        let strike = phase(t, 0.724, 0.864) - phase(t, 0.927, 0.998)
        let tip = p + V3(1.223 * (1 - strike), 0.134 + 0.898 * (1 - strike), 0)
        rod(tip, tip + [0.671, 0.689, 0], radius: 0.021, .wood)
        ball(tip, [0.081, 0.094, 0.079], .clay)
        campFire(p + [0, 0.098, 0], height: 0.514 * phase(t, 0.887, 0.998), time: t)
    }

    mutating func flameLimits(_ t: Float) {
        campPlot(.sand)
        let p = V3(-0.707, 0, 0.039)
        campRing(p, radius: 0.963)
        campFire(p + [0, 0.054, 0], height: 0.704 + 0.631 * phase(t, 0.035, 0.849), time: t)
        campMeasure([-1.576, 0.052, 1.231], [0.162, 0.052, 1.231], campFront, phase(t, 0.027, 0.436))
        campMeasure([-1.879, 0.053, 0.11], [-1.879, 1.791, 0.11], campRight, phase(t, 0.349, 0.823))
        box([1.349, 0.065, 0], [1.194, 0.13, 1.797], .slate, radius: 0.049)
        cylinder([1.166, 0.487, -0.326], radius: 0.159, height: 0.714, .silver)
        cylinder([1.166, 0.869, -0.326], radius: 0.075, height: 0.053, .graphite)
        cylinder([1.593, 0.363, -0.28], radius: 0.131, height: 0.466, .glass)
        cylinder([1.593, 0.668, -0.28], radius: 0.068, height: 0.157, .glass)
        for x: Float in [1.119, 1.417] {
            cylinder([x, 0.322, 0.372], radius: 0.107, height: 0.384, .ink)
            cylinder([x, 0.524, 0.372], radius: 0.066, height: 0.021, .brass)
        }
        campStop([1.364, 0.608, 0.794], radius: 0.418, progress: phase(t, 0.049, 0.766))
    }

    mutating func brushAlarm(_ t: Float, alternate: Bool) {
        campEscape(t, ember: alternate, wet: false)
    }

    mutating func fireToWater(_ t: Float, alternate: Bool) {
        campPlot(.sand)
        campPack([-1.671, 0, -0.673])
        campRing(.zero, radius: 0.847)
        campAsh(.zero)
        campFire([0, 0.146, 0], height: alternate ? 0 : 0.717, time: t)
        group(visible: alternate) { d in d.campWarmth([0, 0.231, 0], t) }
        let advance = phase(t, 0.075, 0.858)
        campBucket([1.347 + 0.979 * (1 - advance), 0.514 * (1 - advance), -0.648])
        campSpade([2.388 - 0.919 * advance, 0.014 + 0.274 * (1 - advance), 1.257], yaw: 0.125)
        campStop([-1.636, 0.528, -0.281], radius: 0.411, progress: phase(t, 0, 0.433))
    }
}

private extension SceneDrawing {
    mutating func campEscape(_ t: Float, ember: Bool, wet: Bool) {
        // The people walk near the rear edge, so the ground continues behind them.
        campPlot(.sand, depth: 3.9)
        let p = V3(-0.268, 0, 0.031)
        campRing(p, radius: 0.721)
        campAsh(p)
        group(visible: wet) { d in
            d.cylinder(p + [0, 0.056, 0], radius: 0.654, height: 0.079, .water)
            d.campSpade([0.881, 0.006, -1.066], yaw: 1.57)
        }
        group(visible: !wet) { d in
            for i in 0 ..< 13 {
                let a = Float(i)
                let start = V3(-1.742 + 0.201 * cos(a * 2.1), 0, -0.76 + 0.141 * a)
                let end = start + V3(0.149 * sin(a), 0.252 + 0.038 * cos(a), -0.12)
                d.rod(start, end, radius: 0.037, .sage)
                d.rod(start, end + [0.106, 0.133, 0.184], radius: 0.028, .teal)
            }
        }
        campFire(p + [0, 0.12, 0], height: wet ? 0.244 : 0.774, time: t)
        // Everyone is clear of the fire before the call.
        let leave = phase(t, 0.287, 0.587)
        let alarm = phase(t, 0.6, 0.76)
        let ignite = phase(t, 0.287, 0.682)
        let base = wet ? V3(-1.254, 0.023, 0.572) : V3(-1.72, 0.113, 0.174)
        campFire(base, height: ember ? 0 : 0.864 * ignite, time: t)
        for j in 0 ..< 3 {
            let delay = 0.138 * Float(j)
            let u = phase(t, 0.287 + delay, 0.951 + delay)
            let origin = p + V3(-0.274, wet ? 0.32 : 0.61, 0)
            let tip = origin + V3(-1.32 * u, 0.995 * sin(.pi * u) - origin.y * u, Float(j) * 0.369 * u)
            group(visible: ember && u > 0 && u < 1) { d in
                d.ball(tip, [0.156, 0.112, 0.108], .clay)
                d.ball(tip + [0.038, 0.014, 0.026], V3(repeating: 0.089), .gold)
            }
        }
        for (i, tint) in [SceneTint.blue, .amber].enumerated() {
            currentWalker([0.29 + 0.45 * Float(i), 0, -1.41], yaw: .pi / 2, travel: 1.14, t: leave, size: 0.8, tint: tint)
        }
        campCall([1.386, 0.575, 0.392], reveal: alarm)
    }

    mutating func campSteam(_ p: V3, _ t: Float, strength: Float) {
        group(visible: strength > 0.018) { d in
            for i in 0 ..< 5 {
                let u = (Float(i) * 0.2 + t * 1.239).truncatingRemainder(dividingBy: 1)
                let width = 0.065 + 0.167 * (1 - u) * strength
                let center = p + V3(0.353 * u + sin(7 * u) * 0.086, u * 1.197, 0.044 * cos(8 * u))
                d.ball(center, [width, width * 1.209, width], .silver)
            }
        }
    }

    /// Tilt the pail around its foot. The stream starts at the rim and curves down to the wet ash.
    mutating func campRinse(_ t: Float, _ stir: Float, initial: Float = 0) {
        let lift = phase(t, 0, 0.332) - phase(t, 0.626, 0.975)
        let tilt = 1.157 * (phase(t, 0.149, 0.394) - phase(t, 0.596, 0.849))
        let foot = V3(-1.534 + 1.229 * lift, 1.178 * lift, -0.886)
        campBucket(foot, tilt: tilt)
        let lip = foot + simd_quatf(angle: tilt, axis: campRight).act([0, 0.612, 0.3065])
        let target = V3(-0.209, 0.124, 0.217)
        let flow = phase(t, 0.289, 0.416)
        let cut = phase(t, 0.603, 0.728)
        func jet(_ i: Int) -> V3 {
            let u = cut + (flow - cut) * Float(i) / 7
            return V3(lip.x + (target.x - lip.x) * u, lip.y + (target.y - lip.y) * u * u,
                      lip.z + (target.z - lip.z) * u)
        }
        group(visible: flow > cut) { d in
            for i in 0 ..< 7 { d.rod(jet(i), jet(i + 1), radius: 0.069 - 0.003 * Float(i), .sky) }
        }
        let wet = initial + phase(t, 0.416, 0.761)
        cylinder([0, 0.061 + 0.011 * wet, 0], radius: 0.546 + 0.101 * wet, height: 0.073, .water)
        campAsh(.zero, stirred: initial + phase(stir, 0.189, 0.812))
        let approach = phase(stir, 0.001, 0.188) - phase(stir, 0.813, 1)
        let theta = phase(stir, 0.189, 0.812) * 5.329
        let arc = V3(cos(theta) * 0.382, 0.089, sin(theta) * 0.382)
        let rest = V3(1.486, 0.009, 0.889)
        let edge = rest + (arc - rest) * approach + campUp * 0.539 * sin(approach * .pi)
        campSpade(edge, yaw: -0.271 * approach, pitch: 0.965 * approach)
    }
}

extension SceneDrawing {
    mutating func lastHeat(_ t: Float) {
        campPlot(.sand)
        campPack([1.381, 0, -0.341])
        campStop([1.383, 0.524, 0.021], radius: 0.447, progress: phase(t, 0, 0.37))
        let p = V3(-0.49, 0, 0)
        campRing(p, radius: 1.118)
        campAsh(p)
        let fuel = 1 - phase(t, 0.082, 0.527)
        for z: Float in [-0.224, 0.224] {
            let mid = p + V3(0, 0.064 + 0.148 * fuel, z)
            let axis = V3(0.249 + 0.529 * fuel, 0, 0)
            campLog(mid - axis, mid + axis, 0.018 + 0.146 * fuel, charred: true)
        }
        campFire(p + [0, 0.168, 0], height: 1.097 * fuel, time: t)
        campSteam(p + [0.167, 0.21, -0.123], t, strength: 1 - phase(t, 0.451, 0.802))
        group(visible: fuel < 0.03) { d in d.campWarmth(p + [0, 0.206, 0.171], t) }
    }

    mutating func buriedGlow(_ t: Float, alternate: Bool) {
        campPlot(.wood, width: 3.335, depth: 2.122)
        box([0, 0.407, -0.41], [3.315, 0.814, 1.302], .clay, radius: 0.064)
        for side: Float in [-1, 1] {
            box([side * 1.16, 0.407, 0.638], [0.994, 0.814, 0.811], .clay, radius: 0.055)
        }
        box([0, 0.862, 0], [3.329, 0.296, 2.105], .sand, radius: 0.068)
        for j in -2 ... 2 {
            let a = Float(j)
            let p = V3(0.217 * a, 0.202 + 0.044 * cos(a * 3), 0.742)
            ball(p, [0.359, 0.343, 0.398], .ink)
            let e = 0.111 + 0.121 * phase(t, 0.433, 0.917) + 0.016 * sin(a + 11 * t)
            ball(p + [0, 0.039, 0.141], [e, e * 0.845, 0.166], .clay)
            ball(p + [0, 0.039, 0.213], [e * 0.557, e * 0.46, 0.039], .amber)
        }
        let spread = 0.384 + 2.348 * phase(t, 0.072, 0.837)
        for j in 0 ..< 17 {
            let a = Float(j)
            let u = (0.381 * a + t * (alternate ? 0.753 : 1.891)).truncatingRemainder(dividingBy: 1)
            let v = V3(1.249 * cos(a * 2.764), 2.334 - 1.232 * u, 0.66 * sin(a))
            group(visible: !alternate) { d in d.rod(v, v + [0.024, 0.118, 0], radius: 0.024, .blue) }
            group(visible: alternate) { d in d.ball(v, V3(repeating: 0.089), .porcelain) }
        }
        group(visible: !alternate) { d in d.ball([0, 1.012, 0], [spread, 0.109, spread * 0.612], .water) }
        group(visible: alternate) { d in d.ball([0, 1.018, 0], [spread, 0.293, spread * 0.612], .porcelain) }
    }

    mutating func scrapeLogs(_ t: Float) {
        campPlot(.sand, width: 3.227, depth: 3.114)
        campRing(.zero, radius: 1.325)
        cylinder([0, 0.081, 0], radius: 1.137, height: 0.08, .water)
        let stir = phase(t, 0.069, 0.394)
        campAsh([0, 0, -0.247], stirred: stir)
        let z: Float = 0.578
        campLog([-0.866, 0.292, z], [0.866, 0.292, z], 0.171, charred: true)
        box([0, 0.303, z], [1.718, 0.32, 0.507], .wood, radius: 0.073)
        for offset: Float in [-0.112, -0.026, 0.082] {
            rod([-0.79, 0.462, z + offset], [0.799, 0.462, z + offset + 0.031], radius: 0.008, .leather)
        }
        // The edge advances along the tangent to the log. Loose fragments only move after contact.
        let transfer = phase(t, 0.398, 0.593)
        let scrape = phase(t, 0.597, 0.948)
        let theta = 5.08 * stir
        let arc = V3(0.473 * cos(theta), 0.107 + 0.493 * (1 - phase(t, 0, 0.069)), 0.376 * sin(theta) - 0.257)
        let x = -0.584 + 1.57 * scrape
        let edge = arc + (V3(x, 0.463, z) - arc) * transfer + campUp * 0.434 * sin(transfer * .pi)
        campSpade(edge, yaw: transfer * .pi / 2, pitch: 0.946 - 0.432 * transfer)
        for i in 0 ..< 5 {
            let start = -0.397 + Float(i) * 0.245
            let push = max(0, x + 0.054 - start)
            let fall = phase(start + push, 0.839, 1.019)
            let p = V3(start + push + 0.064 * fall, 0.518 - 0.347 * fall, z + (Float(i) - 2) * 0.088)
            ball(p, [0.111, 0.115, 0.119], .graphite)
            group(visible: fall < 0.993) { d in d.ball(p + [0, 0.049, 0], [0.073, 0.052, 0.081], .clay) }
        }
    }

    mutating func pourAgain(_ t: Float, alternate: Bool) {
        campPlot(.sand)
        campRing(.zero, radius: 0.941)
        let first = phase(t, 0.014, 0.291)
        let mix = phase(t, 0.296, 0.521)
        let second = alternate ? 0 : phase(t, 0.587, 0.782)
        let repeatMix = alternate ? 0 : phase(t, 0.784, 0.996)
        if second > 0 {
            campRinse(second, repeatMix, initial: 1)
        } else {
            campRinse(first, mix)
        }
        // The vapour clears in both examples. A second pass does not certify that the ash is cold.
        let vapour = 1 - phase(t, 0.278, 0.482)
        campSteam([0.094, 0.19, -0.352], t, strength: vapour)
        let heat = !alternate && ((t > 0.458 && t < 0.668) || t > 0.948)
        group(visible: heat) { d in d.campWarmth([0, 0.211, 0.402], t) }
    }

    mutating func ashHover(_ t: Float, alternate: Bool) {
        campPlot(.sand)
        campRing(.zero, radius: 0.913)
        let reach = phase(t, 0.023, 0.294) - phase(t, 0.431, 0.578)
        let x = 1.681 - 1.561 * reach
        let target = V3(x, 1.316 - 0.536 * reach, 0.188)
        group(visible: t < 0.593) { d in
            d.workingHand(at: target, .palm(curl: 0.113, spread: 0.103),
                          rotation: simd_quatf(angle: .pi, axis: campRight), scale: 1.121)
        }
        group(visible: !alternate && t > 0.266 && t < 0.631) { d in d.campWarmth([0, 0.202, -0.417], t) }
        let pour = alternate ? 0 : phase(t, 0.603, 0.797)
        let mix = alternate ? 0 : phase(t, 0.812, 0.995)
        campRinse(pour, mix)
    }

    mutating func rimAlarm(_ t: Float, alternate: Bool) {
        campEscape(t, ember: alternate, wet: true)
    }
}
#endif
