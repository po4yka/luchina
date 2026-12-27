import Foundation
import simd

extension SceneDrawing {
    /// The phone turns around a fixed point on its long edge. The line extends that same edge.
    mutating func height(_ t: Float) {
        let origin: V3 = [-1.39, 1.05, 0]
        let tower: Float = 1.32
        let destination: V3 = [tower, 0.15 + 2.25 * t, 0]
        let axis = simd_normalize(destination - origin)
        let tilt = simd_quatf(from: [1, 0, 0], to: axis)
        func point(_ x: Float, _ y: Float, _ z: Float = 0) -> V3 {
            origin + tilt.act([x, y, z])
        }
        box([0, 0.025, 0], [4.12, 0.12, 1.21], .water, radius: 0.05)
        for side: Float in [-1, 1] {
            box([1.38 * side, 0.11, 0], [1.32, 0.08, 1.19], .sand, radius: 0.035)
        }
        for index in 0 ..< 8 {
            let z = Float(index) * 0.135 - 0.48
            box([0.34 * sin(3.1 * Float(index) + 1), 0.088, z], [0.3, 0.008, 0.022], .porcelain)
        }

        // The two marked angles share the same origin, even when the camera moves.
        for y: Float in [0.15, 2.4] {
            let end = V3(tower, y, 0)
            for index in 5 ..< 19 {
                let p = origin + (end - origin) * (Float(index) / 19)
                ball(p, [0.022, 0.022, 0.022], .slate)
            }
        }
        cylinder([tower, 0.21, 0], radius: 0.441, height: 0.12, .slate)
        for index in 0 ..< 5 {
            let y = 0.414 + 0.288 * Float(index)
            cylinder([tower, y, 0], radius: 0.347 - 0.024 * Float(index), height: 0.288,
                     index.isMultiple(of: 2) ? .porcelain : .blue)
        }
        box([tower, 0.44, 0.343], [0.17, 0.34, 0.04], .graphite, radius: 0.015)
        box([tower, 0.99, 0.298], [0.094, 0.15, 0.031], .slate, radius: 0.014)
        cylinder([tower, 1.75, 0], radius: 0.371, height: 0.08, .graphite)
        cylinder([tower, 1.965, 0], radius: 0.199, height: 0.35, .gold)
        for index in 0 ..< 12 {
            let angle = Float(index) * .pi / 6
            let x = cos(angle), z = sin(angle)
            cylinder([tower + 0.34 * x, 1.87, 0.34 * z], radius: 0.009, height: 0.17, .slate)
            let next = angle + .pi / 6
            rod([tower + 0.34 * x, 1.95, 0.34 * z], [tower + 0.34 * cos(next), 1.95, 0.34 * sin(next)],
                radius: 0.011, .slate)
            if index.isMultiple(of: 2) {
                cylinder([tower + 0.2 * x, 1.97, 0.2 * z], radius: 0.014, height: 0.36, .graphite)
            }
        }
        ball([tower, 2.14, 0], [0.61, 0.252, 0.61], .slate)
        cylinder([tower, 2.31, 0], radius: 0.015, height: 0.18, .ink)

        box(point(0, -0.275, -0.038), [1.16, 0.55, 0.076], .silver, radius: 0.035, rotation: tilt)
        box(point(0, -0.275), [1.145, 0.536, 0.015], .ink, radius: 0.006, rotation: tilt)
        box(point(0, -0.275, 0.011), [1.07, 0.465, 0.012], .slate, rotation: tilt)
        box(point(0.484, -0.275, 0.024), [0.054, 0.155, 0.019], .ink, radius: 0.009, rotation: tilt)
        for index in 0 ..< 24 {
            let a = Float(index) * .pi / 12
            let tick: Float = index.isMultiple(of: 3) ? 0.14 : 0.162
            rod(point(tick * cos(a), -0.275 + tick * sin(a), 0.022),
                point(0.18 * cos(a), -0.275 + 0.18 * sin(a), 0.022), radius: 0.005, .porcelain)
        }
        let dial = point(0, -0.275, 0.024)
        rod(dial - V3(0.12, 0, 0), dial + V3(0.12, 0, 0), radius: 0.01, .gold)
        rod(point(-0.51, 0), point(0.51, 0), radius: 0.019, .amber)
        rod(point(0.51, 0), destination, radius: 0.012, .amber)
        ball(destination, [0.12, 0.12, 0.12], .amber)
    }

    /// The head opens to the left. The cell and rear cap move out along the same axis.
    mutating func flashlight(_ t: Float) {
        let horizontal = simd_quatf(angle: -.pi / 2, axis: [0, 0, 1])
        func center(_ x: Float) -> V3 { [x, 1.35, 0] }
        let cell: Float = 1.03 * t
        let cap: Float = 0.55 + 1.34 * t
        let reflector: Float = -0.74 - 0.39 * t
        let lens = -0.97 - 0.94 * t
        // The sleeve is hollow, so the cell clears its inner wall.
        for index in 0 ..< 28 {
            let a = Float(index) * .pi / 14
            let q = simd_quatf(angle: a, axis: [1, 0, 0])
            let n = V3(0, cos(a), sin(a))
            box(center(-0.04) + 0.273 * n, [1.04, 0.07, 0.064], .graphite, radius: 0.008, rotation: q)
            if index.isMultiple(of: 2) {
                box(center(0.095) + 0.313 * n, [0.64, 0.032, 0.043], .slate, radius: 0.013, rotation: q)
            }
        }
        cylinder([-0.35, 1.675, 0], radius: 0.113, height: 0.074, .ink)
        cylinder([-0.35, 1.726, 0], radius: 0.082, height: 0.037, .amber)
        cylinder(center(cell), radius: 0.208, height: 0.836, .blue, rotation: horizontal)
        cylinder(center(cell - 0.329), radius: 0.211, height: 0.155, .gold, rotation: horizontal)
        cylinder(center(cell - 0.435), radius: 0.074, height: 0.039, .silver, rotation: horizontal)
        cylinder(center(cap), radius: 0.337, height: 0.14, .graphite, rotation: horizontal)
        cylinder(center(cap + 0.071), radius: 0.278, height: 0.03, .slate, rotation: horizontal)
        for i in 0 ..< 6 {
            cylinder(center(reflector + 0.15 - 0.06 * Float(i)), radius: 0.318 + Float(i) * 0.034,
                     height: 0.06, i.isMultiple(of: 2) ? .slate : .graphite, rotation: horizontal)
        }
        cylinder(center(reflector - 0.188), radius: 0.427, height: 0.02, .silver, rotation: horizontal)
        cylinder(center(reflector - 0.205), radius: 0.117, height: 0.025, .gold, rotation: horizontal)
        cylinder(center(lens), radius: 0.493, height: 0.081, .ink, rotation: horizontal)
        cylinder(center(lens - 0.045), radius: 0.441, height: 0.03, .sky, rotation: horizontal)
        ball(center(lens - 0.061), [0.055, 0.735, 0.735], .water)
    }

    mutating func compass(_ t: Float) {
        let turn = t * .pi * 0.75
        let axis: V3 = [0, 1, 0]
        let rotation = simd_quatf(angle: turn, axis: axis)
        cylinder([0, 0.31, 0], radius: 1.16, height: 0.31, .graphite)
        cylinder([0, 0.47, 0], radius: 1.129, height: 0.06, .silver)
        cylinder([0, 0.511, 0], radius: 1.05, height: 0.037, .porcelain)
        box(rotation.act([0, 0.33, 1.228]), [0.31, 0.22, 0.32], .amber, radius: 0.07, rotation: rotation)
        for index in 0 ..< 60 {
            let q = simd_quatf(angle: turn + Float(index) * .pi / 30, axis: axis)
            let major = index.isMultiple(of: 5)
            box(q.act([0, 0.544, major ? -0.901 : -0.96]),
                [major ? 0.034 : 0.016, 0.019, major ? 0.197 : 0.078], index == 0 ? .amber : .slate, rotation: q)
        }
        // The pointer and the reference mark stay in world space.
        for side: Float in [-1, 1] {
            let tint: SceneTint = side < 0 ? .amber : .slate
            rod([0, 0.609, 0], [0, 0.609, 0.751 * side], radius: 0.049, tint)
            for x: Float in [-0.156, 0.156] {
                rod([0, 0.609, 0.74 * side], [x, 0.609, 0.44 * side], radius: 0.037, tint)
            }
        }
        cylinder([0, 0.612, 0], radius: 0.137, height: 0.15, .ink)
        cylinder([0, 0.705, 0], radius: 0.079, height: 0.045, .gold)
        // N is the international compass mark.
        for x: Float in [-0.094, 0.094] {
            rod([x, 0.546, -1.23], [x, 0.546, -1.49], radius: 0.024, .slate)
        }
        rod([-0.094, 0.546, -1.49], [0.094, 0.546, -1.23], radius: 0.024, .slate)
    }

    /// A cutaway for the design review. The drops keep their color throughout the example.
    mutating func filter(_ t: Float) {
        for side: Float in [-1, 1] {
            box([side * 0.679, 1.4, 0], [0.103, 1.59, 0.697], .slate, radius: 0.047)
        }
        box([0, 1.4, -0.31], [1.31, 1.56, 0.104], .sky, radius: 0.022)
        for y: Float in [0.61, 2.18] {
            box([0, y, 0], [1.55, 0.143, 0.813], .graphite, radius: 0.062)
        }
        for y: Float in [0.45, 2.34] {
            cylinder([0, y, 0], radius: 0.22, height: 0.195, .silver)
        }
        for row in 0 ..< 6 {
            let y = 0.813 + 0.23 * Float(row)
            for item in 0 ..< 8 {
                let x = Float(item) * 0.155 - 0.541
                let tint: SceneTint = row < 2 ? .slate : row < 4 ? .sand : .porcelain
                ball([x, y, 0.009], [0.142, 0.19, 0.44], tint)
            }
        }
        for slot in 0 ..< 5 {
            let f = min(1, max(0, (t - Float(slot) * 0.101) / 0.596))
            let spread = sin(.pi * f)
            let x = (0.069 + 0.157 * spread) * Float(slot - 2)
            let y = 2.68 - 2.552 * f + (slot.isMultiple(of: 2) ? -0.059 : 0.059)
            let z = 0.497 * min(1, spread * 2.7)
            ball([x, y, z], [0.111, 0.159, 0.111], .blue)
        }
    }
}
