#if DEBUG
import simd

extension SceneDrawing {
    /// Show the connected fixture, never a valve operation or a drain sequence.
    mutating func waterCircuits(_ t: Float) {
        contact([0, -0.52, 0], width: 2.4, depth: 1.13)
        box([0, -0.49, 0], [2.1, 0.06, 0.83], .sand, radius: 0.02)
        for side: Float in [-1, 1] {
            let x = side * 0.73
            contact([x, -0.46, -0.08], width: 0.63, depth: 0.63)
            cylinder([x, 0, -0.08], radius: 0.21, height: 0.85, .porcelain)
            for y: Float in [-0.4, 0.39] {
                cylinder([x, y, -0.08], radius: 0.216, height: 0.055, .slate)
            }
            rod([x, 0.42, -0.08], [x, 0.57, -0.08], radius: 0.027, .brass)
            rod([x, 0.57, -0.08], [0.27 * side, 0.57, -0.08], radius: 0.027, .brass)
            rod([0.27 * side, 0.57, -0.08], [0.27 * side, 0.09, -0.08], radius: 0.027, .brass)
            // Trace the two separate pipe routes with a moving collar.
            let travel = min(t * 2, 1)
            ball([side * (0.73 - 0.46 * travel), 0.57 - 0.48 * max(2 * t - 1, 0), -0.08], V3(repeating: 0.096), .amber)
        }
        rod([-0.27, 0.09, -0.08], [-0.27, 0.09, 0.23], radius: 0.033, .silver)
        rod([-0.27, 0.09, 0.23], [-0.27, 0.02, 0.23], radius: 0.034, .silver)
        contact([-0.27, -0.46, 0.17], width: 0.6, depth: 0.6)
        basin([-0.27, -0.46, 0.17], height: 0.25, radius: 0.22, .porcelain)
        for i in 0 ... 5 {
            box([0.09 + Float(i) * 0.066, -0.18, -0.08], [0.061, 0.53, 0.15], .slate, radius: 0.022)
        }
        rod([0.39, -0.4, -0.08], [0.73, -0.4, -0.08], radius: 0.027, .brass)
    }

    private mutating func basin(_ base: V3, height: Float, radius: Float, _ tint: SceneTint) {
        let wall = SceneProfile([[0, 0.78], [0.95, 0.99], [1, 1], [1, 0.91], [0.09, 0.7]], hollow: true)
        turned(base + [0, height / 2, 0], [2 * radius, height, 2 * radius], wall, tint)
    }

    /// Clean water falls into the waste bucket. The spout never touches the bucket.
    mutating func washStation(_ t: Float) {
        contact([-0.24, 0, 0], width: 0.75, depth: 0.71)
        contact([0.29, -0.7, 0], width: 0.58, depth: 0.58)
        box([-0.35, -0.04, 0], [0.83, 0.08, 0.75], .wood, radius: 0.02)
        for x: Float in [-0.67, -0.04] {
            for z: Float in [-0.27, 0.27] {
                contact([x, -0.7, z], width: 0.21, depth: 0.21)
                box([x, -0.39, z], [0.07, 0.62, 0.07], .wood)
            }
        }
        box([-0.24, 0.3, 0], [0.55, 0.6, 0.51], .sky, radius: 0.067)
        cylinder([-0.24, 0.625, 0], radius: 0.1, height: 0.06, .blue)
        box([-0.63, 0.042, 0.16], [0.16, 0.084, 0.19], .sage, radius: 0.036)
        rod([0, 0.12, 0], [0.29, 0.12, 0], radius: 0.034, .silver)
        rod([0.29, 0.12, 0], [0.29, 0.04, 0], radius: 0.034, .silver)
        box([0.2, 0.18, 0], [0.15, 0.054, 0.06], .amber, radius: 0.017,
            rotation: simd_quatf(angle: min(1, 5 * t) * .pi / 2, axis: [0, 1, 0]))
        basin([0.29, -0.7, 0], height: 0.42, radius: 0.204, .graphite)
        let level = max(0, (t - 0.45) / 0.55) * 0.2
        cylinder([0.29, -0.64 + level / 2, 0], radius: 0.14, height: 0.016 + level, .water)
        group(visible: t > 0.2) { d in
            let fall = max(0, (t - 0.2) * 4)
            let end = max(-0.64 + level, 0.04 - 0.68 * fall * fall)
            d.rod([0.29, 0.04, 0], [0.29, end, 0], radius: 0.013, .water)
        }
    }

    /// The marked, closed drinking supply never enters the utility tray.
    mutating func separateWater(_ t: Float) {
        for side: Float in [-1, 1] {
            let x = side * 0.48
            contact([x, -0.52, 0], width: 1.07, depth: 0.98)
            // The utility container comes down to its tray.
            contact([x, -0.46, 0], width: 0.73, depth: 0.66, strength: side < 0 ? 0.35 : 0.35 * t)
            box([x, -0.49, 0], [0.87, 0.06, 0.76], .sand, radius: 0.02)
            let y: Float = side < 0 ? -0.085 : 0.26 - 0.345 * t
            let color: SceneTint = side < 0 ? .blue : .graphite
            box([x, y, 0], [0.55, 0.75, 0.48], color, radius: 0.075)
            cylinder([x - 0.13, y + 0.39, 0], radius: 0.081, height: 0.08, .silver)
            box([x, y, 0.245], [0.37, 0.34, 0.024], .porcelain, radius: 0.01)
            basin([x, y - 0.1, 0.27], height: 0.18, radius: 0.066, .blue)
            group(visible: side > 0) { d in
                d.rod([x - 0.14, y - 0.13, 0.36], [x + 0.14, y + 0.13, 0.36], radius: 0.025, .amber)
            }
        }
    }

    /// Cross section. Seat and both liners share the same support.
    mutating func linedBucket(_ t: Float) {
        contact([0, -0.58, 0], width: 1.5, depth: 1.36)
        contact([0, -0.52, 0], width: 1.13, depth: 1.05)
        box([0, -0.55, 0], [1.22, 0.06, 1.08], .wood, radius: 0.025)
        basin([0, -0.52, 0], height: 0.81, radius: 0.45, .slate)
        for i in 0 ... 1 {
            let lift = 0.27 * (1 - min(1, max(0, 3 * t - Float(i))))
            let r: Float = i == 0 ? 0.406 : 0.38
            basin([0, -0.44 + lift + Float(i) * 0.03, 0], height: 0.75, radius: r, i == 0 ? .teal : .sky)
        }
        let ring = SceneProfile([[0, 0.94], [0.5, 1], [1, 0.94], [1, 0.69], [0, 0.69], [0, 0.94]], hollow: true)
        turned([0, 0.39 + 0.42 * min(1, (1 - t) * 3), 0], [1.03, 0.095, 1.03], ring, .porcelain)
    }

    mutating func cleanBoundary(_ t: Float) {
        for side: Float in [-1, 1] {
            contact([side * 0.51, -0.36, 0], width: 1.2, depth: 1.38)
            box([side * 0.51, -0.33, 0], [1, 0.06, 1.13], side < 0 ? .porcelain : .clay)
            cylinder([0, 0, side * 0.47], radius: 0.04, height: 0.6, .ink)
        }
        box([0, 0.24, -0.47 + 0.47 * t], [0.04, 0.11, 0.01 + 0.94 * t], .amber)
        for x: Float in [0.34, 0.72] {
            contact([x, -0.3, 0.13], width: 0.34, depth: 0.56)
            box([x, -0.22, 0.13], [0.22, 0.16, 0.42], .rubber, radius: 0.061)
            cylinder([x, -0.025, 0.025], radius: 0.11, height: 0.41, .rubber)
            cylinder([x, 0.17, 0.025], radius: 0.113, height: 0.044, .gold)
        }
        contact([-0.51, -0.3, 0], width: 0.78, depth: 0.63)
        for i in 0 ... 3 {
            box([-0.51, -0.24 + Float(i) * 0.12, 0], [0.6, 0.12, 0.46], i.isMultiple(of: 2) ? .sky : .fabric, radius: 0.045)
        }
    }
}
#endif
