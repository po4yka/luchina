import Foundation
import simd

// All three examples use fictional objects. No status, recipient or delivery state enters the model.
extension SceneDrawing {
    mutating func localStatus(_ t: Float) {
        let slide = progress(t, from: 0, to: 0.42)
        let seat = progress(t, from: 0.36, to: 0.59)
        let latch = progress(t, from: 0.64, to: 0.94)
        let x: Float = 0.35
        contact([x, 0, 0], width: 2.46, depth: 1.04, strength: 0.51)
        box([x, 0.081, 0], [1.73, 0.16, 0.71], .graphite, radius: 0.078)
        box([x, 0.165, 0], [1.61, 0.052, 0.379], .rubber, radius: 0.025)
        box([x, 1.41, 0], [1.49, 2.66, 0.206], .aluminum, radius: 0.1)
        box([x, 1.41, 0.091], [1.456, 2.62, 0.097], .ink, radius: 0.048)
        box([x, 1.41, 0.138], [1.35, 2.49, 0.026], .blue, radius: 0.012)
        box([x, 2.544, 0.166], [0.441, 0.093, 0.046], .rubber, radius: 0.022)
        ball([x + 0.157, 2.544, 0.19], [0.044, 0.044, 0.017], .slate)
        for y: Float in [1.63, 1.96] {
            box([x - 0.75, y, 0], [0.036, 0.24, 0.085], .silver, radius: 0.017)
        }
        box([x, 0.263, 0.161], [0.537, 0.032, 0.027], .porcelain, radius: 0.012)

        // First align with the empty slot, then lower the tile into it. The shackle stays open.
        let slot = V3(x, 1.979, 0.164)
        box(slot, [1.253, 0.699, 0.024], .sky, radius: 0.011)
        box(slot + [0, 0, 0.016], [1.184, 0.627, 0.018], .fabric, radius: 0.008)
        let tile = slot + [-1.14 * (1 - slide), 0.12 * sin(.pi * slide), 0.093 + 0.4 * (1 - seat)]
        box(tile, [1.15, 0.592, 0.143], .porcelain, radius: 0.07)
        ball(tile + [-0.318, 0, 0.072], [0.44, 0.44, 0.018], .sky)
        portrait(at: tile + [-0.318, 0, 0.08], color: .teal)
        for row in 0 ..< 2 {
            let width: Float = row == 0 ? 0.48 : 0.33
            box(tile + [-0.046 + width / 2, 0.068 - Float(row) * 0.14, 0.089],
                [width, 0.055, 0.039], row == 0 ? .ink : .slate, radius: 0.018)
        }
        let lock = V3(x, 0.773, 0.258)
        let bridge = lock + [0, 0.341 + 0.187 * (1 - latch), 0]
        let r: Float = 0.196
        for i in 0 ..< 16 {
            func pin(_ j: Int) -> V3 {
                let a = .pi * Float(j) / 16
                return bridge + [r * cos(a), r * sin(a), 0]
            }
            rod(pin(i), pin(i + 1), radius: 0.049, .silver)
            ball(pin(i), V3(repeating: 0.098), .silver)
        }
        let collar = SceneProfile([[0, 1], [0.77, 1], [1, 0.91], [1, 0.73], [0, 0.73]], hollow: true)
        for side: Float in [-1, 1] {
            let p = bridge + [side * r, 0, 0]
            rod(p, p - [0, side < 0 ? 0.427 : 0.168, 0], radius: 0.049, .silver)
            turned(lock + [side * r, 0.234, 0], [0.144, 0.036, 0.144], collar, .brass)
        }
        box(lock, [0.656, 0.449, 0.197], .amber, radius: 0.083)
        let face = simd_quatf(angle: .pi / 2, axis: [1, 0, 0])
        cylinder(lock + [0, 0, 0.104], radius: 0.15, height: 0.022, .brass, rotation: face)
        ball(lock + [0, 0.044, 0.12], [0.129, 0.129, 0.029], .ink)
        box(lock + [0, -0.039, 0.124], [0.056, 0.137, 0.022], .ink, radius: 0.01)
    }

    mutating func messageDraft(_ t: Float) {
        // The message stays in the desktop tray. There is no send or success transition.
        let paper = progress(t, from: 0.28, to: 0.61)
        let recipient = progress(t, from: 0.62, to: 0.97)
        let x: Float = -0.29
        contact([x, 0, 0], width: 3.34, depth: 1.36, strength: 0.49)
        box([x, 0.117, 0], [2.54, 0.226, 0.82], .wood, radius: 0.095)
        box([x, 0.25, 0], [2.332, 0.096, 0.657], .slate, radius: 0.044)
        box([x, 0.301, 0], [2.219, 0.037, 0.492], .rubber, radius: 0.018)
        let page = V3(x, 1.182 + (1 - paper) * 0.717, -0.06)
        box(page - [0, 0.035, 0.068], [1.851, 1.82, 0.059], .silver, radius: 0.028)
        box(page, [1.8, 1.78, 0.105], .porcelain, radius: 0.051)
        for (i, width) in [Float(1.025), 1.261, 0.887].enumerated() {
            let y = 0.318 - Float(i) * 0.155
            let start = 0.078 * Float(i)
            let review = progress(t, from: start, to: start + 0.14)
            box(page + [width * 0.5 - 0.696, y, 0.068], [width, 0.062, 0.049],
                i == 0 ? .teal : .slate, radius: 0.022)
            // The review line follows the text before the recipient is attached.
            let length = 0.04 + (width - 0.04) * review
            box(page + [length / 2 - 0.696, y - 0.053, 0.061], [length, 0.023, 0.017], .gold, radius: 0.007)
        }
        box(page + [0, 0.617, 0.059], [1.545, 0.477, 0.012], .silver, radius: 0.005)
        let tag = V3(x + 0.983 * (1 - recipient), 1.799 + 0.72 * (1 - recipient), 0.085 + 0.34 * (1 - recipient))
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
            box([x + side * 1.025, 0.792, -0.018], [0.06, 0.985, 0.19], .fabric, radius: 0.029)
            box([x + side * 0.978, 0.318, 0.252], [0.187, 0.113, 0.06], .brass, radius: 0.028)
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
            ball([x + 0.103, 1.983, 0.164], [0.04, 0.04, 0.012], .slate)
            for y: Float in [1.25, 1.5] {
                box([x + 0.56 * side, y, 0], [0.034, 0.17, 0.061], .silver, radius: 0.016)
            }
            box([x, 0.242, 0.151], [0.363, 0.027, 0.02], .slate, radius: 0.009)
            ball([x, 1.695, 0.146], [0.428, 0.428, 0.019], .silver)
            portrait(at: [x, 1.695, 0.181], color: accent)
            // Matching corner marks leave the two empty message positions visible.
            for y: Float in [0.551, 1.166] {
                for sign: Float in [-1, 1] {
                    let edge = x + 0.395 * sign
                    box([edge, y, 0.157], [0.032, 0.45, 0.024], .silver, radius: 0.011)
                    for end: Float in [-1, 1] {
                        box([edge - 0.051 * sign, y + 0.213 * end, 0.157], [0.124, 0.032, 0.024],
                            .silver, radius: 0.011)
                    }
                }
            }
        }

        let outward = progress(t, from: 0, to: 0.48)
        let back = progress(t, from: 0.64, to: 0.99)
        // Do not put the outgoing message on the recipient's phone when receipt is unknown.
        let stop: Float = withReply ? spacing : 0
        let x = -spacing + (spacing + stop) * outward
        let lift = withReply ? sin(.pi * outward) : sin(.pi * outward / 2)
        message(at: [x, 1.166 + 0.198 * sin(.pi * outward), 0.244 + 0.25 * lift], incoming: false)
        let arc = sin(.pi * back)
        let p = V3(spacing - 2 * spacing * back, 0.551 - 0.156 * arc, 0.244 + 0.25 * arc)
        let scale = 0.2 + 0.8 * progress(t, from: 0.48, to: 0.6)
        let composition = progress(t, from: 0.5, to: 0.64)
        let reveal = progress(t, from: 0.44, to: 0.73)
        group(visible: withReply && t > 0.48) { drawing in
            drawing.message(at: p, incoming: true, scale: scale, composition: composition)
        }
        group(visible: !withReply) { drawing in
            drawing.unknownDelivery(at: [0, 0.431 + 0.249 * reveal, 0.494])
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

    private mutating func message(at p: V3, incoming: Bool, scale s: Float = 1, composition: Float = 1) {
        // A folded envelope travels out. A speech bubble with a tail travels back.
        let color: SceneTint = incoming ? .teal : .blue
        box(p, V3(0.724, 0.371, 0.155) * s, color, radius: incoming ? 0.013 : 0.04)
        if incoming {
            box(p + V3(0.185, -0.158, 0) * s, V3(0.128, 0.128, 0.093) * s, color, radius: 0.007,
                rotation: simd_quatf(angle: .pi / 4, axis: [0, 0, 1]))
            for i in 0 ..< 3 {
                let start = Float(i) * 0.31
                let dot = progress(composition, from: start, to: start + 0.38)
                ball(p + V3(Float(i - 1) * 0.158, 0, 0.084) * s,
                     V3(repeating: (0.01 + 0.079 * dot) * s), .porcelain)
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
