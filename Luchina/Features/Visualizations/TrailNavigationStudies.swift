#if DEBUG
import Foundation
import simd

private let vertical = V3(0, 1, 0)

private extension SceneDrawing {
    /// Fictional relief map. All landmarks, grid lines and tracks turn with the sheet.
    mutating func trailMap(yaw: Float = 0) {
        let frame = trailHeading(yaw)
        func point(_ x: Float, _ y: Float, _ z: Float) -> V3 { frame.act([x, y, z]) }
        contact([0, -0.16, 0], width: 4.72, depth: 3.26, yaw: yaw)
        box(point(0, -0.08, 0), [4.14, 0.16, 2.97], .sand, radius: 0.072, rotation: frame)
        box(point(0, 0.023, 0), [4.06, 0.046, 2.89], .porcelain, radius: 0.02, rotation: frame)
        for i in -3 ... 3 {
            let x = Float(i) * 0.49
            rod(point(x, 0.047, -1.364), point(x, 0.047, 1.364), radius: 0.011, .silver)
        }
        for i in -2 ... 2 {
            let z = Float(i) * 0.48
            rod(point(-1.966, 0.048, z), point(1.966, 0.048, z), radius: 0.01, .silver)
        }
        // Fixed bend and contour terraces give visual anchors even in the overhead view.
        let river: [V3] = [[-1.95, 0.058, 0.46], [-1.16, 0.058, 0.77], [-0.17, 0.058, 0.83],
                           [0.82, 0.058, 1.23], [1.99, 0.058, 0.71]]
        for (a, b) in zip(river, river.dropFirst()) {
            rod(frame.act(a), frame.act(b), radius: 0.042, .water)
        }
        for i in 0 ... 3 {
            let s = Float(i)
            cylinder(point(-1.29 + s * 0.033, 0.09 + s * 0.077, -0.804),
                     radius: 0.45 - 0.085 * s, height: 0.079, i.isMultiple(of: 2) ? .sage : .teal)
        }
        for i in 0 ... 2 {
            let x = 0.78 + 0.27 * Float(i)
            box(point(x, 0.136, 0.58), [0.193, 0.176, 0.246], .wood, radius: 0.031, rotation: frame)
            box(point(x, 0.25, 0.58), [0.224, 0.068, 0.276], .clay, radius: 0.022, rotation: frame)
        }
    }

    mutating func routeDots(_ points: [V3], progress: Float, tint: SceneTint) {
        for i in 1 ..< points.count {
            for j in 0 ..< 6 {
                let f = Float(j) / 6
                let q = points[i - 1] + (points[i] - points[i - 1]) * f
                let stop = (Float(i - 1) + f) / Float(points.count - 1)
                group(visible: progress > stop) { d in
                    if tint == .amber {
                        d.box(q, [0.102, 0.044, 0.102], tint)
                    } else {
                        d.cylinder(q, radius: 0.052, height: 0.044, tint)
                    }
                }
            }
        }
    }

    mutating func trailCompass(_ p: V3, yaw: Float, declination: Float) {
        cylinder(p + vertical * 0.041, radius: 0.502, height: 0.082, .graphite)
        cylinder(p + vertical * 0.085, radius: 0.454, height: 0.035, .porcelain)
        for i in 0 ..< 24 {
            let q = trailHeading(yaw + Float(i) * .pi / 12)
            let length: Float = i.isMultiple(of: 6) ? 0.113 : 0.054
            box(p + q.act([0, 0.111, -0.418 + length / 2]), [0.028, 0.018, length], .ink, rotation: q)
        }
        let heading = trailHeading(yaw)
        for side: Float in [-1, 1] {
            let offset = V3(0.087 * side, 0.112, -0.333)
            rod(p + heading.act(offset), p + heading.act([0, 0.112, -0.492]), radius: 0.027, .blue)
        }
        // A fictional local correction. The housing reference and the magnetic needle are distinct.
        let offset = trailHeading(yaw + declination)
        for side: Float in [-1, 1] {
            box(p + offset.act([0.064 * side, 0.114, -0.156]), [0.019, 0.019, 0.29], .teal, rotation: offset)
            let needle = trailHeading(declination)
            let tip = needle.act([0, 0.142, -0.337 * side])
            rod(p + vertical * 0.142, p + tip, radius: 0.035, side > 0 ? .amber : .slate)
        }
        cylinder(p + vertical * 0.166, radius: 0.06, height: 0.061, .brass)
    }
}

extension SceneDrawing {
    mutating func childLandmark(_ t: Float) {
        campPlot()
        campFir([-0.54, 0, -0.52], 2.04)
        campFir([1.44, 0, -0.87], 1.24)
        campFir([-1.68, 0, 0.75], 0.88)
        for i in 0 ..< 11 {
            let x = Float(i) * 0.38 - 1.91
            ball([x, 0, 0.86 + 0.27 * sin(x * 1.6)], [0.67, 0.056, 0.52], .sand)
        }
        // A location token represents the child. It never walks away or follows the trail.
        let p = V3(0.12, 0, 0.14)
        cylinder(p + vertical * 0.057, radius: 0.215, height: 0.114, .graphite)
        cylinder(p + vertical * 0.252, radius: 0.104, height: 0.302, .amber)
        ball(p + vertical * 0.461, V3(repeating: 0.319), .gold)
        brightCloth([0.88, 0, -0.02], spread: phase(t, 0.08, 0.66))
    }

    mutating func lastKnownPoint(_ t: Float) {
        trailMap()
        let p = V3(-0.29, 0.098, -0.162)
        routeDots([[-1.83, 0.116, 1.19], [-0.84, 0.116, 0.68], p], progress: 1, tint: .teal)
        let base = p + vertical * (0.68 * (1 - phase(t, 0, 0.41)))
        cylinder(base, radius: 0.158, height: 0.072, .clay)
        rod(base, base + vertical * 0.486, radius: 0.034, .ink)
        ball(base + vertical * 0.51, V3(repeating: 0.244), .amber)
        let clock = V3(1.166, 0.159 + 0.683 * (1 - phase(t, 0.48, 0.96)), -0.56)
        cylinder(clock, radius: 0.536, height: 0.184, .blue)
        cylinder(clock + vertical * 0.089, radius: 0.461, height: 0.054, .porcelain)
        for i in 0 ..< 12 {
            let q = trailHeading(Float(i) * .pi / 6)
            box(clock + q.act([0, 0.122, 0.394]), [0.023, 0.018, 0.08], .graphite, rotation: q)
        }
        let pivot = clock + vertical * 0.149
        rod(pivot, pivot + [0.207, 0, -0.105], radius: 0.034, .ink)
        rod(pivot, pivot + [0, 0, -0.333], radius: 0.022, .clay)
    }

    mutating func positionAndPin(_ t: Float) {
        trailMap()
        let p = V3(-0.645, 0.1, 0.19)
        cylinder(p, radius: 0.445, height: 0.033, .sky)
        cylinder(p + vertical * 0.055, radius: 0.187, height: 0.085, .porcelain)
        cylinder(p + vertical * 0.104, radius: 0.142, height: 0.057, .blue)
        let gap = 0.704 - phase(t, 0.06, 0.89) * 0.483
        for i in 0 ... 3 {
            let q = trailHeading(Float(i) * .pi / 2)
            box(p + q.act([0, 0.138, gap]), [0.063, 0.051, 0.164], .amber, radius: 0.02, rotation: q)
        }
        let destination = V3(1.357, 0.052, -0.677)
        cylinder(destination + vertical * 0.402, radius: 0.033, height: 0.804, .graphite)
        box(destination + [0.236, 0.626, 0], [0.467, 0.303, 0.056], .clay, radius: 0.02)
    }

    mutating func compareReception(_ t: Float, alternate: Bool) {
        campPlot(.silver)
        for side: Float in [-1, 1] {
            let p = V3(side * 0.94, 0, 0)
            let present = side > 0 && !alternate
            trailPhone(p, bars: present ? 2 : 0)
            receiver(p + [0, 0.235, 0.116], .graphite)
            for offset: Float in [-1, 1] {
                group(visible: !present) { d in
                    d.rod(p + [-0.237, 0.273, -0.47 + offset * 0.167],
                          p + [0.237, 0.273, -0.47 - offset * 0.167], radius: 0.032, .clay)
                }
            }
        }
        let x = -0.94 + 1.88 * phase(t, 0.18, 0.8)
        box([x, 0.248, 0.636], [0.809, 0.045, 0.118], .amber, radius: 0.019)
    }

    mutating func visibleBivouac(_ t: Float) {
        campPlot()
        campFir([-1.821, 0, -0.99], 0.87)
        campFir([1.49, 0, -0.859], 1.49)
        campTent([-0.731, 0, 0.012], 1.31)
        let length = 0.16 + 1.621 * phase(t, 0, 0.43)
        box([-0.731, 0.121, 1.039 - length / 2], [0.754, 0.081, length], .amber, radius: 0.03)
        brightCloth([0.92, 0, 0.755], spread: phase(t, 0.46, 0.92))
    }

    mutating func navigationKit(_ t: Float) {
        campPlot(.sand)
        campPack([-1.62, 0, -0.504])
        let paper = V3(0.069, 0.051 + 0.573 * (1 - phase(t, 0, 0.31)), -0.577)
        box(paper, [1.75, 0.102, 1.329], .porcelain, radius: 0.039)
        for s: Float in [-1, 1] {
            box(paper + [s * 0.3, 0.053, 0], [0.016, 0.013, 1.31], .silver)
        }
        routeDots([paper + [-0.723, 0.073, -0.384], paper + [0.02, 0.073, 0.301],
                   paper + [0.59, 0.073, -0.171]], progress: 1, tint: .blue)
        trailCompass([-1.269, 0.629 * (1 - phase(t, 0.18, 0.54)), 0.694], yaw: 0, declination: 0)
        let lamp = V3(0.263, 0.161 + 0.61 * (1 - phase(t, 0.407, 0.771)), 0.684)
        // Flexible headband behind the front lamp and its retaining clips.
        func band(_ i: Int) -> V3 {
            let a = Float(i) * .pi / 10
            return lamp + [0.542 * cos(a), -0.079, 0.371 * sin(a)]
        }
        for i in 0 ..< 20 { rod(band(i), band(i + 1), radius: 0.079, .graphite) }
        let lens = simd_quatf(angle: 1.089, axis: [1, 0, 0])
        box(lamp + [0, 0.018, 0.37], [0.691, 0.32, 0.25], .amber, radius: 0.061)
        cylinder(lamp + [0, 0.07, 0.49], radius: 0.157, height: 0.146, .rubber, rotation: lens)
        cylinder(lamp + [0, 0.103, 0.56], radius: 0.123, height: 0.022, .glass, rotation: lens)
        for side: Float in [-1, 1] {
            let cell = V3(1.586 + side * 0.143, 0.358 + 0.54 * (1 - phase(t, 0.69, 1)), 0.454)
            cylinder(cell, radius: 0.117, height: 0.716, .teal)
            cylinder(cell + vertical * 0.374, radius: 0.051, height: 0.032, .brass)
        }
    }

    mutating func routeOptions(_ t: Float) {
        trailMap()
        let start = V3(-1.758, 0.114, 1.106)
        let finish = V3(1.647, 0.114, -0.937)
        routeDots([start, [-0.863, 0.114, 0.278], [0.28, 0.114, 0.107], finish],
                  progress: phase(t, 0, 0.51), tint: .teal)
        routeDots([start, [-1.61, 0.114, -0.082], [-0.405, 0.114, -0.457],
                   [0.37, 0.114, -1.067], finish], progress: phase(t, 0.51, 1), tint: .amber)
        cylinder(start, radius: 0.14, height: 0.134, .blue)
        box(finish, [0.256, 0.135, 0.256], .graphite, radius: 0.039)
    }

    mutating func orientMap(_ t: Float, alternate: Bool) {
        let yaw = -0.97 * (1 - phase(t, 0.05, 0.91))
        trailMap(yaw: yaw)
        let q = trailHeading(yaw)
        for side: Float in [-1, 1] {
            let x = side * 0.635
            rod(q.act([x, 0.075, 0.8]), q.act([x, 0.075, -1.24]), radius: 0.019, .blue)
            for s: Float in [-1, 1] {
                rod(q.act([x + 0.092 * s, 0.075, -1.095]), q.act([x, 0.075, -1.24]), radius: 0.022, .blue)
            }
        }
        trailCompass([0, 0.077, 0], yaw: yaw, declination: alternate ? 0.29 : -0.29)
    }
}
#endif
