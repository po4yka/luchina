#if DEBUG
import simd

/// Illustrations for the source comparison gallery. The display has no distance scale.
extension SceneDrawing {
    private mutating func outageHouse(_ x: Float) {
        contact([x, 0, 0], width: 1, depth: 1)
        box([x, 0.45, 0], [0.88, 0.9, 0.85], .sand, radius: 0.02)
        for side: Float in [-1, 1] {
            box([x + side * 0.245, 1.02, 0], [0.6, 0.06, 1], .slate,
                rotation: simd_quatf(angle: -side * 0.55, axis: [0, 0, 1]))
            box([x + side * 0.21, 0.58, 0.43], [0.29, 0.32, 0.03], .porcelain)
            for pane: Float in [-1, 1] {
                box([x + side * 0.21 + pane * 0.063, 0.58, 0.45], [0.112, 0.28, 0.02], .blue)
            }
        }
    }

    mutating func groundGradient(_ t: Float) {
        // Partial contours. No outer ring designates a safe boundary.
        floorSlab(width: 2.8, depth: 2.4)
        rod([-1.26, 1.19, -0.81], [-1, 0.045, 0], radius: 0.045, .ink)
        for band in 1 ... 7 {
            let r = Float(band) * 0.31
            func point(_ i: Int) -> V3 {
                let a = Float(i) * 0.064
                return [-1 + r * cos(a), 0.015, r * sin(a)]
            }
            for i in -8 ..< 8 {
                rod(point(i), point(i + 1), radius: 0.013, band.isMultiple(of: 2) ? .clay : .amber)
            }
        }
        for side: Float in [-1, 1] {
            let x = 0.58 + side * 0.48 * (1 - t)
            cylinder([x, 0.06, side * 0.115], radius: 0.08, height: 0.12, .graphite)
            let height = 0.96 - x * 0.54
            cylinder([x, 0.12 + height / 2, side * 0.115], radius: 0.045, height: height, .gold)
        }
    }

    mutating func reverseSupply(_ t: Float) {
        outageHouse(-0.81)
        cylinder([0.93, 0.8, 0], radius: 0.056, height: 1.6, .wood)
        box([0.93, 1.46, 0], [0.092, 0.074, 0.99], .wood)
        for z: Float in [-0.36, 0.36] {
            cylinder([0.93, 1.56, z], radius: 0.046, height: 0.13, .porcelain)
            let a = V3(-0.55, 1.02, z), b = V3(0.93, 1.63, z)
            rod(a, b, radius: 0.021, .rubber)
            for offset: Float in [0, 0.09, 0.18] {
                ball(a + (b - a) * (0.82 * t + offset), [0.1, 0.1, 0.1], .amber)
            }
        }
    }

    mutating func wetPanel(_ t: Float) {
        floorSlab(width: 2.3, depth: 1.9)
        box([0, 0.96, -0.79], [2.3, 1.92, 0.12], .sand)
        box([0, 1.23, -0.65], [1.08, 0.96, 0.16], .slate, radius: 0.03)
        for i in -2 ... 2 {
            let x = Float(i) * 0.19
            box([x, 1.27, -0.54], [0.17, 0.53, 0.08], .porcelain)
            box([x, 1.25, -0.47], [0.13, 0.14, 0.07], .ink)
            cylinder([x, 0.38, -0.66], radius: 0.04, height: 0.76, .graphite)
        }
        let level = 0.055 + 0.64 * t
        box([0, level / 2, 0.1], [2.3, level, 1.67], .water)
        for i in -3 ... 3 {
            let z = Float(i) * 0.22
            ball([0.55 * sin(5 * z + t), level, z], [0.57, 0.018, 0.043], .sky)
        }
    }

    mutating func exhaustPath(_ t: Float) {
        outageHouse(-1.12)
        contact([0.76, 0, 0], width: 0.8, depth: 0.65)
        box([0.76, 0.29, 0], [0.64, 0.44, 0.46], .graphite, radius: 0.06)
        box([0.76, 0.52, 0], [0.7, 0.13, 0.51], .amber, radius: 0.04)
        cylinder([0.77, 0.6, 0], radius: 0.09, height: 0.045, .rubber)
        for x: Float in [0.41, 1.11] {
            for z: Float in [-0.27, 0.27] { cylinder([x, 0.31, z], radius: 0.03, height: 0.62, .ink) }
            rod([x, 0.62, -0.27], [x, 0.62, 0.27], radius: 0.03, .ink)
        }
        rod([1.07, 0.34, 0], [1.23, 0.34, 0], radius: 0.06, .aluminum)
        for i in 0 ... 5 {
            let x = Float(i) * 0.075 + t * 0.38
            ball([1.27 + x, 0.34 + x * x, 0], [0.05, 0.05, 0.05], .gold)
        }
    }

    mutating func cableHeating(_ t: Float) {
        contact(.zero, width: 1.7, depth: 1.2)
        let turn = simd_quatf(angle: .pi / 2, axis: [1, 0, 0])
        for z: Float in [-0.47, 0.47] {
            cylinder([0, 0.92, z], radius: 0.86, height: 0.05, .slate, rotation: turn)
            rod([-0.74, 0.04, z], [0, 0.92, z], radius: 0.04, .ink)
            rod([0.74, 0.04, z], [0, 0.92, z], radius: 0.04, .ink)
        }
        for i in -4 ... 4 {
            cylinder([0, 0.92, Float(i) * 0.095], radius: 0.73, height: 0.089, .rubber, rotation: turn)
        }
        for i in -3 ... 3 {
            let x = Float(i) * 0.145
            let y = 0.92 + sqrt(0.73 * 0.73 - x * x)
            rod([x, y, 0], [x + 0.032, y + 0.09 + 0.4 * t, 0], radius: 0.021, .amber)
        }
    }

    mutating func swollenCell(_ t: Float) {
        contact(.zero, width: 1.45, depth: 2.2)
        box([0, 0.105, 0], [1.28, 0.21, 2.13], .graphite, radius: 0.092)
        box([0, 0.218, 0], [1.15, 0.018, 2], .teal)
        for i in -3 ... 3 {
            let x = Float(i) * 0.142
            box([x, 0.25, -0.79], [0.11, 0.045, 0.22], .ink)
            box([x, 0.25, 0.88], [0.095, 0.04, 0.075], .brass)
        }
        box([0, 0.295, 0.08], [1.06, 0.13, 1.3], .aluminum, radius: 0.046)
        ball([0, 0.315 + 0.16 * t, 0.08], [1.04, 0.09 + 0.32 * t, 1.28], .silver)
        let tilt = simd_quatf(angle: 0.28 * t, axis: [0, 0, 1])
        for (y, tint): (Float, SceneTint) in [(0.05, .slate), (0.105, .glass)] {
            box(V3(-0.61, 0.36, 0) + tilt.act([0.61, y, 0]), [1.24, y < 0.1 ? 0.1 : 0.013, 2.06], tint, rotation: tilt)
        }
    }

    mutating func usableCharge(_ t: Float) {
        for i in 0 ... 1 {
            let x = Float(i) * 1.16 - 0.58
            contact([x, 0, 0], width: 1, depth: 0.6)
            box([x, 0.9, 0], [0.86, 1.8, 0.4], .graphite, radius: 0.06)
            box([x, 1.86, 0], [0.32, 0.12, 0.28], .aluminum)
            for j in 0 ... 8 {
                box([x, 0.18 + Float(j) * 0.18, 0.208], [0.64, 0.139, 0.015], j < 2 ? .amber : .rubber)
            }
            let h = 1.21 * (1 - (i == 0 ? 0.5 : 0.96) * t)
            box([x, 0.46 + h / 2, 0.234], [0.64, h, 0.035], .teal)
        }
    }

    mutating func daylightArray(_ t: Float) {
        outageHouse(-0.84)
        let tilt = simd_quatf(angle: -0.47, axis: [1, 0, 0])
        for x: Float in [0.36, 1.08] {
            cylinder([x, 0.33, 0], radius: 0.045, height: 0.66, .slate)
        }
        let origin = V3(0.72, 0.68, 0)
        box(origin, [1.29, 0.08, 1.58], .silver, rotation: tilt)
        for i in -1 ... 1 {
            for j in -2 ... 2 {
                let p = V3(0.405 * Float(i), 0.06, Float(j) * 0.3)
                box(origin + tilt.act(p), [0.383, 0.04, 0.28], .blue, rotation: tilt)
            }
        }
        let sun = V3(0.2 + t, 1.85 + 0.15 * sin(t * .pi), 0.34)
        ball(sun, [0.31, 0.31, 0.31], .gold)
        for x: Float in [-0.42, 0, 0.42] {
            rod(sun, origin + tilt.act([x, 0.09, 0]), radius: 0.012, .amber)
        }
    }

    mutating func coolerSeal(_ t: Float) {
        contact(.zero, width: 1.4, depth: 1.1)
        box([0, 0.92, -0.44], [1.22, 1.84, 0.08], .aluminum)
        for x: Float in [-0.57, 0.57] { box([x, 0.92, 0], [0.08, 1.84, 0.9], .porcelain) }
        for i in 0 ... 4 {
            let y = 0.04 + Float(i) * 0.44
            box([0, y, 0], [1.06, 0.06, 0.88], .silver)
            if i < 4 {
                for x: Float in [-0.29, 0, 0.29] {
                    cylinder([x, y + 0.175, 0.12], radius: 0.118, height: 0.29, .sky)
                    cylinder([x, y + 0.33, 0.12], radius: 0.12, height: 0.02, .teal)
                }
            }
        }
        let hinge = V3(-0.61, 0.92, 0.45)
        let turn = simd_quatf(angle: -1.48 * (1 - phase(t, 0, 0.78)), axis: [0, 1, 0])
        box(hinge + turn.act([0.61, 0, 0.074]), [1.22, 1.84, 0.148], .porcelain, radius: 0.035, rotation: turn)
        box(hinge + turn.act([1.08, 0, 0.2]), [0.056, 0.55, 0.103], .slate, radius: 0.02, rotation: turn)
    }
}
#endif
