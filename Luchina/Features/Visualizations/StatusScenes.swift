import Foundation
import simd

// All three examples use fictional objects. No status, recipient or delivery state enters the model.
extension SceneDrawing {
    mutating func localStatus(_ t: Float) {
        let slide = progress(t, from: 0, to: 0.59)
        let latch = progress(t, from: 0.56, to: 1)
        let x: Float = 0.35
        contact([x, 0, 0], width: 2.46, depth: 1.04, strength: 0.51)
        box([x, 0.081, 0], [1.73, 0.16, 0.71], .graphite, radius: 0.078)
        box([x, 1.41, 0], [1.49, 2.66, 0.206], .aluminum, radius: 0.1)
        box([x, 1.41, 0.091], [1.456, 2.62, 0.097], .ink, radius: 0.048)
        box([x, 1.41, 0.138], [1.35, 2.49, 0.026], .blue, radius: 0.012)
        box([x, 2.544, 0.166], [0.441, 0.093, 0.046], .rubber, radius: 0.022)
        ball([x + 0.157, 2.544, 0.19], [0.044, 0.044, 0.017], .slate)
        for y: Float in [1.63, 1.96] {
            box([x - 0.75, y, 0], [0.036, 0.24, 0.085], .silver, radius: 0.017)
        }
        box([x, 0.263, 0.161], [0.537, 0.032, 0.027], .porcelain, radius: 0.012)

        // The status tile seats on the display before the shackle closes.
        let tile = V3(x - 1.14 * (1 - slide), 1.979 + 0.12 * sin(.pi * slide), 0.23 + 0.4 * (1 - slide))
        box(tile, [1.15, 0.592, 0.143], .porcelain, radius: 0.07)
        portrait(at: tile + [-0.318, 0, 0.08], color: .teal)
        for row in 0 ..< 2 {
            let width: Float = row == 0 ? 0.48 : 0.33
            box(tile + [-0.046 + width / 2, 0.068 - Float(row) * 0.14, 0.089],
                [width, 0.055, 0.039], row == 0 ? .ink : .slate, radius: 0.018)
        }
        let lock = V3(x, 0.773, 0.258)
        let bridge = lock + [0, 0.341 + 0.197 * (1 - latch), 0]
        let r: Float = 0.196
        for i in 0 ..< 16 {
            func pin(_ j: Int) -> V3 {
                let a = .pi * Float(j) / 16
                return bridge + [r * cos(a), r * sin(a), 0]
            }
            rod(pin(i), pin(i + 1), radius: 0.049, .silver)
            ball(pin(i), V3(repeating: 0.098), .silver)
        }
        for side: Float in [-1, 1] {
            let p = bridge + [side * r, 0, 0]
            rod(p, p - [0, side < 0 ? 0.427 : 0.168, 0], radius: 0.049, .silver)
        }
        box(lock, [0.656, 0.449, 0.197], .amber, radius: 0.083)
        ball(lock + [0, 0.044, 0.099], [0.129, 0.129, 0.029], .ink)
        box(lock + [0, -0.039, 0.104], [0.056, 0.137, 0.022], .ink, radius: 0.01)
    }

    mutating func messageDraft(_ t: Float) {
        // The message stays in the desktop tray. There is no send or success transition.
        let paper = progress(t, from: 0, to: 0.57)
        let recipient = progress(t, from: 0.43, to: 1)
        let x: Float = -0.29
        contact([x, 0, 0], width: 3.34, depth: 1.36, strength: 0.49)
        box([x, 0.117, 0], [2.54, 0.226, 0.82], .wood, radius: 0.095)
        box([x, 0.25, 0], [2.332, 0.096, 0.657], .slate, radius: 0.044)
        let page = V3(x, 1.182 + (1 - paper) * 0.717, -0.06)
        box(page - [0, 0.035, 0.068], [1.851, 1.82, 0.059], .silver, radius: 0.028)
        box(page, [1.8, 1.78, 0.105], .porcelain, radius: 0.051)
        for (i, width) in [Float(1.025), 1.261, 0.887].enumerated() {
            let y = 0.318 - Float(i) * 0.155
            box(page + [width * 0.5 - 0.696, y, 0.068], [width, 0.062, 0.049],
                i == 0 ? .teal : .slate, radius: 0.022)
        }
        let tag = page + [0.983 * (1 - recipient), 0.617 + 0.089 * sin(.pi * recipient), 0.143 + 0.27 * (1 - recipient)]
        box(tag, [1.458, 0.424, 0.158], .amber, radius: 0.073)
        portrait(at: tag + [-0.479, 0, 0.086], color: .ink)
        box(tag + [0.128, 0, 0.099], [0.759, 0.069, 0.048], .porcelain, radius: 0.022)
        // Raised diagonal seams give the envelope a readable silhouette from the side.
        box([x, 0.819, -0.223], [2.112, 1.058, 0.128], .fabric, radius: 0.059)
        box([x, 0.791, 0.129], [2.119, 1, 0.17], .blue, radius: 0.076)
        for side: Float in [-1, 1] {
            let edge = V3(x + side * 0.997, 1.212, 0.217)
            rod(edge, [x, 0.649, 0.217], radius: 0.026, .sky)
            rod([edge.x, 0.369, 0.217], [x + side * 0.435, 0.891, 0.217], radius: 0.02, .sky)
        }
    }

    private mutating func portrait(at p: V3, color: SceneTint) {
        ball(p + [0, 0.069, 0], [0.169, 0.17, 0.088], color)
        ball(p - [0, 0.099, 0], [0.289, 0.129, 0.089], color)
    }

    /// Both paths start with the same outgoing message. Only the second path has an incoming message.
    mutating func awaitReply(_ t: Float, withReply: Bool) {
        let spacing: Float = 1.28
        for side: Float in [-1, 1] {
            let x = spacing * side
            let accent: SceneTint = side < 0 ? .blue : .teal
            contact([x, 0, 0], width: 1.644, depth: 0.924, strength: 0.53)
            box([x, 0.079, 0], [1.26, 0.154, 0.612], .graphite, radius: 0.074)
            box([x, 1.107, 0], [1.11, 2.038, 0.175], .aluminum, radius: 0.085)
            box([x, 1.107, 0.092], [1.078, 2.013, 0.069], .ink, radius: 0.032)
            box([x, 1.107, 0.131], [0.995, 1.912, 0.024], .porcelain, radius: 0.011)
            box([x, 1.983, 0.15], [0.31, 0.068, 0.024], .rubber, radius: 0.011)
            box([x, 0.242, 0.151], [0.363, 0.027, 0.02], .slate, radius: 0.009)
            portrait(at: [x, 1.711, 0.164], color: accent)
            for y: Float in [0.551, 1.166] {
                box([x, y, 0.152], [0.811, 0.455, 0.022], .silver, radius: 0.01)
            }
        }

        let outward = progress(t, from: 0, to: 0.48)
        let back = progress(t, from: 0.52, to: 1)
        // Do not put the outgoing message on the recipient's phone when receipt is unknown.
        let stop: Float = withReply ? spacing : 0
        let x = -spacing + (spacing + stop) * outward
        message(at: [x, 1.166 + 0.198 * sin(.pi * outward), 0.289], incoming: false)
        let p = V3(spacing - 2 * spacing * back, 0.551 - 0.156 * sin(.pi * back), 0.29)
        let scale = 0.2 + 0.8 * progress(t, from: 0.48, to: 0.61)
        group(visible: withReply && t > 0.48) { drawing in
            drawing.message(at: p, incoming: true, scale: scale)
        }
        group(visible: !withReply) { drawing in
            drawing.unknownDelivery(at: [0, 0.431 + 0.249 * back, 0.29])
        }
    }

    private mutating func unknownDelivery(at mark: V3) {
        func point(_ i: Int) -> V3 {
            let a = Float.pi - Float(i) * 1.5 * .pi / 18
            return mark + [0.145 * cos(a), 0.145 * sin(a), 0]
        }
        for i in 0 ..< 18 {
            rod(point(i), point(i + 1), radius: 0.042, .amber)
            ball(point(i), V3(repeating: 0.084), .amber)
        }
        rod(point(18), mark - [0, 0.213, 0], radius: 0.042, .amber)
        ball(mark - [0, 0.34, 0], V3(repeating: 0.106), .amber)
    }

    private mutating func message(at p: V3, incoming: Bool, scale s: Float = 1) {
        // A folded envelope travels out. A speech bubble with a tail travels back.
        let color: SceneTint = incoming ? .teal : .blue
        box(p, V3(0.724, 0.371, 0.155) * s, color, radius: incoming ? 0.013 : 0.04)
        if incoming {
            box(p + V3(0.185, -0.158, 0) * s, V3(0.128, 0.128, 0.093) * s, color, radius: 0.007,
                rotation: simd_quatf(angle: .pi / 4, axis: [0, 0, 1]))
            for i in -1 ... 1 {
                ball(p + V3(Float(i) * 0.158, 0, 0.084) * s, V3(repeating: 0.081 * s), .porcelain)
            }
        } else {
            for side: Float in [-1, 1] {
                rod(p + [0.33 * side, 0.145, 0.08], p + [0, -0.064, 0.08], radius: 0.018, .porcelain)
                rod(p + [0.33 * side, -0.145, 0.08], p + [0.146 * side, 0.028, 0.08], radius: 0.012, .sky)
            }
        }
    }

    private func progress(_ t: Float, from start: Float, to end: Float) -> Float {
        let u = min(1, max(0, (t - start) / (end - start)))
        return u * u * (3 - 2 * u)
    }
}
