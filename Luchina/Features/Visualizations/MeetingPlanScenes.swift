import Foundation
import simd

private extension SceneProfile {
    static let globeCircle = SceneProfile([[0, 1], [1, 1], [1, 0.94], [0, 0.94]], hollow: true)
    static let clockRim = SceneProfile([
        [0, 0.91], [0.17, 1], [0.87, 1], [1, 0.95], [1, 0.86], [0, 0.86],
    ], hollow: true)
    static let shoulders = SceneProfile([
        [0, 0.86], [0.07, 1], [0.52, 0.93], [0.77, 0.78], [0.92, 0.54], [1, 0.24],
    ])
}

private func planProgress(_ t: Float, from start: Float, to end: Float) -> Float {
    let p = min(1, max(0, (t - start) / (end - start)))
    return p * p * (3 - 2 * p)
}

extension SceneDrawing {
    /// The three symbols land on one plan. No reading comes from the device or the household.
    mutating func checkInTime(_ t: Float) {
        contact([0, -0.002, 0], width: 4.37, depth: 2.73)
        box([0, 0.063, 0], [3.69, 0.126, 2.1], .leather, radius: 0.061)
        box([0, 0.147, 0], [3.48, 0.042, 1.9], .bone, radius: 0.02)
        box([0, 0.184, 0.013], [3.44, 0.032, 1.88], .porcelain, radius: 0.015)
        box([0, 0.224, -0.87], [1.14, 0.083, 0.264], .aluminum, radius: 0.04)
        box([0, 0.263, -0.8], [1.025, 0.056, 0.095], .graphite, radius: 0.026)
        for side: Float in [-1, 1] {
            cylinder([side * 0.422, 0.266, -0.925], radius: 0.033, height: 0.02, .brass)
        }
        for slot: Float in [-1, 0, 1] {
            box([slot * 1.095, 0.202, 0.671], [0.752, 0.009, 0.04], .slate, radius: 0.004)
            box([slot * 1.095 - 0.12, 0.202, 0.782], [0.512, 0.009, 0.04], .silver, radius: 0.004)
        }

        clockToken(planProgress(t, from: 0, to: 0.41))
        zoneGlobe(planProgress(t, from: 0.23, to: 0.77))
        contactCard(planProgress(t, from: 0.59, to: 1))
    }

    private mutating func clockToken(_ p: Float) {
        let lift = 1 - p
        let center = V3(-1.095 - 0.29 * lift, 0.28 + 0.83 * lift, 0.01)
        let tilt = simd_quatf(angle: 0.69 * lift, axis: [1, 0, 0])
        func point(_ local: V3) -> V3 { center + tilt.act(local) }
        contact([center.x, 0.201, center.z], width: 1.09, depth: 1.09, strength: 0.14 + 0.33 * p)
        turned(center, [0.974, 0.16, 0.974], .clockRim, .blue, rotation: tilt)
        cylinder(center, radius: 0.427, height: 0.131, .bone, rotation: tilt)
        for i in 0 ..< 12 {
            let turn = simd_quatf(angle: Float(i) * .pi / 6, axis: [0, 1, 0])
            let position = point(turn.act([0, 0.071, -0.358]))
            box(position, [0.022, 0.015, i.isMultiple(of: 3) ? 0.092 : 0.046], .ink,
                radius: 0.007, rotation: tilt * turn)
        }
        rod(point([0, 0.089, 0]), point([-0.16, 0.089, -0.114]), radius: 0.025, .ink)
        rod(point([0, 0.102, 0]), point([0.212, 0.102, -0.195]), radius: 0.019, .ink)
        cylinder(point([0, 0.105, 0]), radius: 0.052, height: 0.08, .amber, rotation: tilt)
    }

    private mutating func zoneGlobe(_ p: Float) {
        let base = V3(0, 0.237 + 0.95 * (1 - p), -0.13 * (1 - p))
        let center = base + [0, 0.472, 0]
        let tilt = simd_quatf(angle: -0.32, axis: [0, 0, 1])
        let spin = simd_quatf(angle: 0.21 + 1.91 * (1 - p), axis: [0, 1, 0])
        contact([0, 0.201, base.z], width: 0.998, depth: 0.998, strength: 0.1 + 0.4 * p)
        cylinder(base, radius: 0.28, height: 0.074, .brass)
        cylinder(base + [0, 0.05, 0], radius: 0.154, height: 0.052, .graphite)
        ball(center, [0.806, 0.806, 0.806], .teal)
        for latitude: Float in [-0.215, 0, 0.215] {
            let diameter = 2 * sqrt(0.41 * 0.41 - latitude * latitude)
            turned(center + tilt.act([0, latitude, 0]), [diameter, 0.019, diameter],
                   .globeCircle, .sky, rotation: tilt)
        }
        for i in 0 ..< 5 {
            let yaw = simd_quatf(angle: Float(i) * .pi / 5, axis: [0, 1, 0])
            let turn = tilt * spin * yaw * simd_quatf(angle: .pi / 2, axis: [0, 0, 1])
            let size: V3 = i == 0 ? [0.847, 0.066, 0.847] : [0.824, 0.019, 0.824]
            turned(center, size, .globeCircle, i == 0 ? .amber : .sky, rotation: turn)
        }
        ball(center + tilt.act([0, 0.415, 0]), V3(repeating: 0.081), .brass)
    }

    private mutating func contactCard(_ p: Float) {
        let lift = 1 - p
        let center = V3(1.095 + 0.245 * lift, 0.242 + 0.875 * lift, 0.012)
        let tilt = simd_quatf(angle: 0.68 * lift, axis: [1, 0, 0])
        func point(_ local: V3) -> V3 { center + tilt.act(local) }
        contact([center.x, 0.201, center.z], width: 1.16, depth: 0.99, strength: 0.11 + 0.31 * p)
        box(center, [0.99, 0.084, 0.78], .blue, radius: 0.041, rotation: tilt)
        box(point([0, 0.05, 0]), [0.921, 0.026, 0.707], .bone, radius: 0.012, rotation: tilt)
        box(point([-0.217, 0.076, -0.314]), [0.357, 0.06, 0.145], .amber, radius: 0.029, rotation: tilt)
        cylinder(point([-0.225, 0.09, -0.048]), radius: 0.108, height: 0.06, .teal, rotation: tilt)
        ball(point([-0.225, 0.071, 0.161]), [0.351, 0.101, 0.21], .teal, rotation: tilt)
        for i in 0 ..< 3 {
            let width: Float = i == 2 ? 0.232 : 0.365
            box(point([0.024 + width / 2, 0.072, Float(i - 1) * 0.134]), [width, 0.023, 0.051],
                i == 0 ? .graphite : .slate, radius: 0.011, rotation: tilt)
        }
    }

    /// Pass out the top sheet first. Each person has the same waiting and decision symbols.
    mutating func planCopies(_ t: Float) {
        contact([0, -0.002, 0], width: 4.75, depth: 3.67)
        box([0, 0.07, 0], [3.93, 0.14, 2.737], .wood, radius: 0.069)
        box([0, 0.173, 0], [3.815, 0.066, 2.61], .slate, radius: 0.032)
        for (index, shirt) in [SceneTint.blue, .teal, .clay].enumerated() {
            let seat = V3(Float(index - 1) * 1.237, 0.206, -0.772)
            contact(seat, width: 1.025, depth: 0.974, strength: 0.52)
            cylinder(seat + [0, 0.043, 0], radius: 0.385, height: 0.086, .aluminum)
            cylinder(seat + [0, 0.093, 0], radius: 0.341, height: 0.041, .graphite)
            turned(seat + [0, 0.284, 0], [0.606, 0.344, 0.492], .shoulders, shirt)
            ball(seat + [0, 0.641, 0], V3(repeating: 0.442), shirt)
        }
        planSheet([0, 0.237, 0.427])
        for side: Float in [-1, 1] {
            let p = side < 0 ? planProgress(t, from: 0, to: 0.56) : planProgress(t, from: 0.44, to: 1)
            let stack: Float = side < 0 ? 0.262 : 0.131
            let height = 0.237 + stack * (1 - p) + 1.492 * p * (1 - p)
            planSheet([side * 1.237 * p, height, 0.427])
        }
    }

    private mutating func planSheet(_ p: V3) {
        contact([p.x, 0.207, p.z], width: 1.315, depth: 1.84, strength: 0.097 / p.y)
        box(p, [1.033, 0.062, 1.428], .porcelain, radius: 0.03)
        box(p + [0, 0.047, -0.551], [0.823, 0.033, 0.112], .blue, radius: 0.016)
        for z: Float in [-0.322, 0.105] {
            box(p + [-0.234, 0.05, z], [0.333, 0.04, 0.061], .graphite, radius: 0.019)
        }
        for side: Float in [-1, 1] {
            let edge = side * 0.128
            let neck = side * 0.025
            let pivot = p + [-0.234, 0.051, -0.108]
            rod(pivot + [edge, 0, -0.2], pivot + [neck, 0, 0], radius: 0.023, .amber)
            rod(pivot + [neck, 0, 0], pivot + [edge, 0, 0.2], radius: 0.023, .amber)
            let branch = p + [0.205, 0.054, -0.121]
            let end = branch + [side * 0.153, 0, -0.179]
            rod(branch, end, radius: 0.025, .teal)
            cylinder(end, radius: 0.058, height: 0.05, .teal)
        }
        box(p + [0.205, 0.053, -0.012], [0.054, 0.042, 0.241], .teal, radius: 0.019)
        for i in 0 ..< 3 {
            let width: Float = i == 2 ? 0.546 : 0.809
            box(p + [width / 2 - 0.405, 0.041, 0.276 + Float(i) * 0.131], [width, 0.021, 0.045],
                .slate, radius: 0.01)
        }
    }
}
