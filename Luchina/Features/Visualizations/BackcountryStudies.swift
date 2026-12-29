#if DEBUG
import Foundation
import simd

private extension SceneDrawing {
    /// Both river scenes use the same body frame. The current and the feet point along +X.
    mutating func driftingHiker(_ t: Float, at hip: V3) {
        let body = RiverBody(hip, pitch: -1.42, yaw: .pi / 2)
        riverTorso(body, gaze: 0.094)
        for side: Float in [-1, 1] {
            let beat = sin(t * 4.2 * .pi) * side
            riverKick(body, side, beat: beat * side)
            let hand = body.at(side * (0.753 + 0.075 * beat), 0.266 + 0.211 * beat, -0.065)
            riverReach(body, side, hand, direction: body.frame.act([-side, 0, 0]),
                       palm: body.frame.act([0, 0, -1]))
        }
    }

    /// A ledge, a vertical drop and two smaller bounces on the trail.
    mutating func fallingStones(_ t: Float) {
        campPlot(.sand, width: 5.1)
        for i in 0 ... 4 {
            let x = -1.958 + Float(i) * 0.943
            let h = 2.293 - abs(x) * 0.59
            box([x, h / 2, -1.182], [1.043, h, 0.641], i.isMultiple(of: 2) ? .slate : .wood, radius: 0.138)
            ball([x, 0.116, -0.771], [0.613, 0.43, 0.452], .silver)
        }
        for i in 0 ... 4 {
            let f = Float(i)
            let p = min(1, max(0, (t - f * 0.07) / 0.72))
            let x = -0.34 + 0.156 * f
            let drop = min(1, p / 0.582)
            let first = phase(p, 0.582, 0.847)
            let next = phase(p, 0.847, 1)
            let height = 1.965 * (1 - drop * drop) + 1.16 * first * (1 - first) + 0.344 * next * (1 - next)
            let spin = simd_quatf(angle: 6 * p + f, axis: simd_normalize(V3(1, 0.5, 0.21)))
            box([x, 0.101 + height, -0.675 + 1.676 * p], [0.177, 0.184, 0.161],
                i.isMultiple(of: 2) ? .graphite : .clay, radius: 0.042, rotation: spin)
        }
    }
}

extension SceneDrawing {
    mutating func slabEdge(_ t: Float) {
        // The hiker moves across the fall line. The moving debris continues past that line.
        let angle: Float = 0.481
        let plane = simd_quatf(angle: angle, axis: [1, 0, 0])
        func onSlope(_ x: Float, _ height: Float, _ z: Float) -> V3 {
            plane.act([x, height, z])
        }
        box(onSlope(0, -0.138, 0), [4.84, 0.276, 3.7], .porcelain, radius: 0.108, rotation: plane)
        contact([0, -1.129, 0], width: 5.237, depth: 3.957)
        let p = phase(t, 0, 0.765)
        hiker(onSlope(0.388, 0.018, 0.018), to: onSlope(1.917, 0.018, 0.018),
              progress: p, size: 0.902, helmet: true)
        for i in -3 ... 3 {
            let x = Float(i) * 0.34
            for j in 0 ... 3 {
                let z = -1.57 + Float(j) * 0.305 + 2.401 * t - x * x * 0.169
                group(visible: abs(z) < 1.748) { d in
                    d.box(onSlope(x, 0.061, z), [0.394, 0.166, 0.32], .silver, radius: 0.068, rotation: plane)
                    d.ball(onSlope(x - 0.085, 0.158, z), [0.24, 0.185, 0.219], .porcelain)
                }
            }
        }
    }

    mutating func canyonExit(_ t: Float) {
        campPlot(.sand, width: 5.38)
        let incline: Float = 0.421
        let ramp = simd_quatf(angle: incline, axis: [0, 0, 1])
        let foot = V3(-0.443, 0, 0)
        func path(_ distance: Float) -> V3 { foot + ramp.act([distance, 0, 0]) }
        let top = path(2.568)
        box(path(1.284) + ramp.act([0, -0.126, 0]), [2.568, 0.252, 3.043], .wood, radius: 0.061, rotation: ramp)
        box([2.29, top.y / 2, 0], [0.793, top.y, 3.068], .clay, radius: 0.064)
        box([-2.391, 0.743, 0], [0.556, 1.486, 3.064], .clay, radius: 0.083)
        campPack([-1.713, 0, 0.69])
        campTent([-1.367, 0, -0.791], 0.732)
        hiker(path(0.098), to: path(2.453), progress: phase(t, 0, 0.847), size: 0.91)
        let rise = phase(t, 0.59, 1)
        let h = 0.013 + 0.328 * rise
        box([-1.281, h / 2, 0], [1.685, h, 3.049], .glass)
        for i in -2 ... 2 {
            let x = -1.271 + Float(i) * 0.272
            ball([x, h, -1.283 + 2.471 * rise], [0.243, 0.057, 0.158], .water)
        }
    }

    mutating func feetDownstream(_ t: Float) {
        channel(t, level: 1.08, width: 5.255, depth: 2.796, speed: 2.932)
        driftingHiker(t, at: [-0.718 + 1.515 * t, 0.982, -0.096])
        for i in -1 ... 1 {
            let x = Float(i) * 1.543 + 0.442 * t
            for side: Float in [-1, 1] {
                rod([x - 0.214, 1.118, 1.202 + side * 0.106], [x, 1.118, 1.202], radius: 0.032, .teal)
            }
        }
    }

    mutating func bankObserver(_ t: Float) {
        channel(t, level: 1.08, width: 6.543, depth: 2.61, speed: 3.06)
        box([0, 0.582, -2.119], [6.543, 1.552, 1.665], .sand, radius: 0.087)
        let hip = V3(-1.527 + 3.333 * t, 0.982, 0.07)
        driftingHiker(t, at: hip)
        // A separate observer tracks the head. The caller keeps the phone raised.
        hiker([1.928, 1.358, -2.074], size: 1.781, facing: -0.582, coat: .teal, phone: phase(t, 0, 0.32))
        let lookout = V3(-0.923, 1.358, -2.228)
        let direction = hip + [-0.934, 0, 0] - lookout
        trailWalker(lookout, 1.86, .amber, look: atan2(direction.x, direction.z))
    }

    mutating func checkApproach(_ t: Float) {
        fallingStones(t)
        trailWalker([-1.611, 0, 0.433], 0.992, .amber, yaw: 1.634, look: -0.287 + 0.591 * phase(t, 0.122, 0.84))
        trailWalker([-2.111, 0, -0.169], 0.938, .blue, yaw: 1.438)
        hiker([1.558, 0, 0.27], size: 0.984, facing: -1.316, coat: .teal, squat: 1)
    }

    mutating func stonePath(_ t: Float, alternate: Bool) {
        fallingStones(t)
        // A person near the cliff takes cover and waits. Farther out in the valley, move away.
        group(visible: !alternate) { d in
            d.ball([0.939, 0.44, -0.136], [1.181, 1.325, 1.003], .slate)
            d.ball([1.213, 0.286, 0.008], [0.94, 0.916, 0.82], .graphite)
        }
        let start = alternate ? V3(0.848, 0, 0.785) : V3(0.579, 0, 0.523)
        let finish = alternate ? V3(2.269, 0, 1.254) : V3(1.03, 0, 0.74)
        hiker(start, to: finish, progress: phase(t, 0, alternate ? 0.632 : 0.217),
              size: 1.056, squat: alternate ? 0 : phase(t, 0.147, 0.326), helmet: true)
    }

    mutating func snowRegroup(_ t: Float) {
        campPlot(.porcelain)
        let p = phase(t, 0.041, 0.81)
        trailWalker([0, 0, -0.229], 1.183, .amber, look: -0.883 + 1.751 * p)
        for side: Float in [-1, 1] {
            hiker([1.708 * side, 0, 0.47], to: [0.49 * side, 0, 0.12], progress: p,
                  size: 1.091, coat: side > 0 ? .teal : .blue)
        }
        for i in 0 ..< 52 {
            let u = Float(i) * 0.618 + 0.862 * t
            let x = (u - floor(u) - 0.5) * 4.092
            let z = 1.295 * sin(Float(i) * 3.773)
            let y = 0.909 - 0.758 * sin(6 * t + Float(i) * 0.56)
            rod([x, y, z], [x + 0.137, y - 0.047, z], radius: 0.018, .silver)
        }
    }
}
#endif
