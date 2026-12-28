#if DEBUG
import Foundation
import simd

private let venueUp = V3(0, 1, 0)
private let venueX = V3(1, 0, 0)
private let venueZ = V3(0, 0, 1)

// The dots on each fictional plan mark equal distances, even across a bend.
// The figures on these discs are map symbols. No route reads a location.
private struct VenuePath {
    private let points: [V3]
    private let lengths: [Float]
    private let distance: Float

    init(_ points: [V3]) {
        self.points = points
        lengths = zip(points, points.dropFirst()).map { simd_distance($0, $1) }
        distance = lengths.reduce(0, +)
    }

    func point(_ u: Float) -> V3 {
        var remaining = u * distance
        for (index, length) in lengths.enumerated() {
            if remaining < length {
                let delta = points[index + 1] - points[index]
                return points[index] + delta * (remaining / length)
            }
            remaining -= length
        }
        return points[points.count - 1]
    }
}

private extension SceneDrawing {
    func venueTurn(_ radians: Float) -> simd_quatf {
        simd_quatf(angle: radians, axis: venueUp)
    }

    mutating func venueBase(_ depth: Float = 2.85) {
        contact([0, -0.154, 0], width: 4.96, depth: depth + 0.41)
        box([0, -0.077, 0], [4.46, 0.154, depth], .bone, radius: 0.068)
    }

    mutating func venuePawn(_ p: V3, _ color: SceneTint, _ scale: Float = 1) {
        contact(p, width: 0.47 * scale, depth: 0.41 * scale)
        cylinder(p + venueUp * (0.027 * scale), radius: 0.135 * scale, height: 0.054 * scale, .graphite)
        turned(p + venueUp * (0.209 * scale), V3(0.241, 0.31, 0.191) * scale, .jacket, color)
        ball(p + venueUp * (0.441 * scale), V3(0.193, 0.201, 0.193) * scale, .wood)
    }

    mutating func venueTrail(_ path: VenuePath, t: Float, dots: Int = 18) -> V3 {
        for i in 0 ..< dots {
            let u = Float(i) / Float(dots)
            let p = path.point(u) + venueUp * 0.011
            cylinder(p, radius: 0.028, height: 0.022, .slate)
            group(visible: u <= t) { $0.cylinder(p + venueUp * 0.014, radius: 0.034, height: 0.01, .amber) }
        }
        return path.point(t)
    }

    mutating func venueHome(_ p: V3, _ color: SceneTint) {
        contact(p, width: 1.06, depth: 0.83)
        box(p + [0, 0.26, 0], [0.759, 0.52, 0.631], .porcelain, radius: 0.022)
        for sign: Float in [-1, 1] {
            let turn = simd_quatf(angle: -sign * 0.46, axis: venueZ)
            box(p + [sign * 0.206, 0.579, 0], [0.48, 0.081, 0.733], color, radius: 0.018, rotation: turn)
        }
        box(p + [0.14, 0.163, 0.325], [0.18, 0.326, 0.026], .wood)
        box(p + [-0.181, 0.293, 0.325], [0.182, 0.162, 0.027], .sky)
        box(p + [-0.181, 0.293, 0.343], [0.019, 0.162, 0.012], .porcelain)
    }

    mutating func venuePhone(_ p: V3, scale s: Float = 1, screen: SceneTint = .sky) {
        box(p + venueUp * (0.048 * s), V3(0.476, 0.096, 0.865) * s, .ink, radius: 0.046 * s)
        box(p + venueUp * (0.101 * s), V3(0.429, 0.017, 0.802) * s, screen, radius: 0.007 * s)
        box(p + V3(0, 0.113, -0.349) * s, V3(0.128, 0.012, 0.032) * s, .graphite)
        box(p + V3(0, 0.113, 0.355) * s, V3(0.179, 0.012, 0.019) * s, .porcelain)
    }

    mutating func venueReceiver(_ p: V3, scale s: Float = 1, tilt: Float = 0) {
        let q = venueTurn(tilt)
        let ends = V3(0.14, 0, 0)
        rod(p - q.act(ends * s), p + q.act(ends * s), radius: 0.039 * s, .amber)
        for sign: Float in [-1, 1] {
            let foot = p + q.act(V3(0.141 * sign, 0, 0.041) * s)
            box(foot, V3(0.098, 0.082, 0.151) * s, .amber, radius: 0.034 * s, rotation: q)
            box(foot + q.act(V3(0, 0, 0.079) * s), V3(0.093, 0.08, 0.023) * s, .graphite, rotation: q)
        }
    }

    mutating func voiceRays(_ p: V3, _ t: Float, scale: Float = 1) {
        for i in 0 ... 2 {
            let u = Float(i - 1)
            let ray = V3(cos(u * 0.48), sin(u * 0.48), 0)
            let a = p + ray * ((0.16 + 0.07 * t) * scale)
            rod(a, a + ray * ((0.09 + 0.2 * t) * scale), radius: 0.026 * scale, .amber)
        }
    }

    mutating func venueCounter(_ p: V3) {
        box(p + [0, 0.185, 0], [1.14, 0.37, 0.33], .wood, radius: 0.026)
        box(p + [0, 0.385, 0], [1.21, 0.064, 0.406], .sand, radius: 0.02)
        box(p + [-0.334, 0.469, 0], [0.208, 0.102, 0.163], .ink, radius: 0.018)
        box(p + [-0.334, 0.49, 0.084], [0.16, 0.051, 0.018], .sky)
        venuePawn(p + [0.19, 0, -0.374], .teal, 1.36)
    }

    mutating func venueLamp(_ p: V3) {
        cylinder(p + venueUp * 0.061, radius: 0.114, height: 0.122, .ink)
        cylinder(p + venueUp * 0.544, radius: 0.034, height: 1.064, .slate)
        ball(p + venueUp * 1.074, [0.218, 0.28, 0.218], .gold)
        cylinder(p + venueUp * 1.2, radius: 0.126, height: 0.047, .graphite)
    }
}

extension SceneDrawing {
    mutating func litStore(_ t: Float, alternate: Bool) {
        venueBase(3.15)
        box([0, 0.012, 0.44], [4.43, 0.024, 0.91], .slate)
        for i in -2 ... 2 {
            box([Float(i) * 0.372, 0.03, 0.44], [0.212, 0.012, 0.031], .porcelain)
        }
        for x: Float in [-1.36, 1.16] {
            for i in -2 ... 2 {
                box([x, 0.03, 0.44 + 0.176 * Float(i)], [0.524, 0.012, 0.076], .porcelain)
            }
        }
        let store = V3(1.16, 0, -1.01)
        box(store + [0, 0.528, -0.379], [1.834, 1.056, 0.074], .sand, radius: 0.024)
        for sign: Float in [-1, 1] {
            box(store + [sign * 0.838, 0.505, -0.003], [0.067, 1.01, 0.736], .teal)
            venuePawn(store + [sign * 0.565, 0, 0.047], sign < 0 ? .blue : .teal)
            ball(store + [sign * 0.483, 0.804, 0], [0.182, 0.192, 0.182], .gold)
        }
        for i in -4 ... 4 {
            box(store + [0.206 * Float(i), 1.01, 0], [0.207, 0.113, 0.986],
                i.isMultiple(of: 2) ? .teal : .porcelain, radius: 0.012)
        }
        venueLamp([-1.882, 0, -1.08])
        venuePawn([-0.626, 0, -0.945], .blue)
        venueLamp([-0.111, 0, -1.17])
        let start = V3(-1.91, 0.035, -0.307)
        let finish = V3(1.16, 0.035, -0.492)
        let direct = VenuePath([start, [0.88, 0.035, -0.307], finish])
        let across = VenuePath([start, [-1.36, 0.035, -0.307], [-1.36, 0.035, 1.191],
                                [1.16, 0.035, 1.191], finish])
        // The walking pace is the same. The detour is twice as long, so it costs time.
        let p = venueTrail(alternate ? across : direct, t: phase(t, 0.02, alternate ? 0.96 : 0.49), dots: 27)
        venuePawn(p, .amber)
    }

    mutating func streetVoice(_ t: Float, alternate: Bool) {
        venueBase()
        venuePhone([-1.468, 0, 0.031], scale: 2.28)
        let lift = phase(t, 0.03, 0.63)
        venueReceiver([-1.468, 0.347 + lift * 0.526, 0.031], scale: 2.01, tilt: 0.65 * lift)
        venuePawn([0.123, 0, 0.28], .amber, 1.91)
        let volume = phase(t, 0.18, 0.86)
        group(visible: alternate) { $0.voiceRays([0.16, 0.811, 0.29], volume, scale: 1.75) }
        for s: Float in [-1, 1] {
            let anchor = V3(1.637, 0, s * 0.583)
            group(visible: alternate) { d in
                d.turned(anchor + venueUp * 0.301, [0.354, 0.585, 0.253], .jacket, .teal)
                d.ball(anchor + venueUp * 0.708, [0.261, 0.272, 0.261], .wood)
            }
            contact(anchor, width: 0.52, depth: 0.48, strength: alternate ? 0.38 : 0)
        }
    }

    mutating func onFootAlarm(_ t: Float, alternate: Bool) {
        venueBase()
        box([-1.57, 0.01, 0], [1.245, 0.02, 2.795], .slate)
        let q = venueTurn(.pi / 2)
        box([-1.58, 0.334, 0], [2.094, 0.403, 0.928], .blue, radius: 0.112, rotation: q)
        box([-1.58, 0.686, 0.098], [1.237, 0.4, 0.817], .glass, radius: 0.139, rotation: q)
        box([-1.58, 0.893, 0.098], [1.061, 0.055, 0.803], .silver, radius: 0.022, rotation: q)
        for s: Float in [-1, 1] {
            for end: Float in [-1, 1] {
                cylinder([-1.58 + s * 0.428, 0.207, end * 0.69], radius: 0.187, height: 0.146, .rubber,
                         rotation: simd_quatf(angle: .pi / 2, axis: venueZ))
            }
            box([-1.58 + s * 0.341, 0.383, -1.051], [0.172, 0.093, 0.034], .gold)
        }
        let path = VenuePath([[-0.593, 0, 0.31], [0.443, 0, 0.257], [1.348, 0, -0.772]])
        let p = venueTrail(path, t: phase(t, 0, 0.92))
        venuePawn(p, .amber, 1.25)
        voiceRays(p + [0, 0.542, 0], phase(t, 0.05, 0.84))
        venuePhone([-0.416, 0, -0.731])
        venueReceiver([-0.416, 0.177, -0.731], tilt: 0.61)
        group(visible: alternate) { d in
            d.box([1.173, 0.095, 0.821], [0.444, 0.19, 0.558], .teal, radius: 0.089)
            for i in -1 ... 1 {
                d.box([1.173, 0.192, 0.85 + Float(i) * 0.069], [0.25, 0.018, 0.031], .ink)
            }
            let pin = 0.221 * phase(t, 0.066, 0.53)
            d.rod([1.173, 0.081, 0.585 - pin], [1.173, 0.081, 0.423 - pin], radius: 0.032, .aluminum)
            d.ball([1.173, 0.081, 0.424 - pin], [0.154, 0.142, 0.084], .gold)
            d.voiceRays([1.374, 0.23, 0.808], phase(t, 0.29, 0.91))
        }
    }

    mutating func securedCar(_ t: Float) {
        venueBase(2.49)
        box([0, 0.013, 0.134], [4.434, 0.026, 1.837], .slate)
        for i in -3 ... 3 {
            box([Float(i) * 0.589, 0.034, 0.947], [0.329, 0.016, 0.028], .porcelain)
        }
        let p = V3(-0.561 + 1.122 * t, 0.026, 0.127)
        contact(p, width: 3.431, depth: 1.521)
        box(p + [0, 0.516, 0], [2.932, 0.523, 1.276], .blue, radius: 0.103)
        box(p + [0, 0.843, 0], [1.76, 0.151, 1.167], .slate, radius: 0.062)
        let raise = phase(t, 0.06, 0.56)
        let close = phase(t, 0.57, 0.919)
        for s: Float in [-1, 1] {
            for end: Float in [-1, 1] {
                let axle = p + V3(end * 0.941, 0.271, s * 0.593)
                let spin = simd_quatf(angle: -1.122 * t / 0.271, axis: venueZ)
                let turn = simd_quatf(angle: .pi / 2, axis: venueX)
                cylinder(axle, radius: 0.271, height: 0.214, .rubber, rotation: turn)
                cylinder(axle + [0, 0, s * 0.111], radius: 0.177, height: 0.027, .silver, rotation: turn)
                for index in 0 ... 2 {
                    let spoke = spin * simd_quatf(angle: Float(index) * .pi / 3, axis: venueZ)
                    box(axle + [0, 0, s * 0.126], [0.288, 0.033, 0.018], .graphite, rotation: spoke)
                }
                let panel = p + V3(end * 0.467, 0, s * 0.597)
                box(panel + [0, 0.551 + 0.596 * raise, 0], [0.859, 0.571, 0.032], .glass)
                box(panel + [0, 0.758, s * 0.045], [0.879, 0.227, 0.071], .blue, radius: 0.02)
                box(panel + [-0.249, 0.735, s * 0.088], [0.264, 0.047, 0.029], .aluminum)
                box(panel + [-0.348, 0.919 - 0.154 * close, s * 0.091], [0.061, 0.186, 0.063], .amber, radius: 0.012)
            }
            for post: Float in [-0.943, 0, 0.943] {
                box(p + [post, 1.119, s * 0.586], [0.061, 0.662, 0.061], .aluminum)
            }
            box(p + [0, 1.455, s * 0.585], [1.982, 0.063, 0.082], .aluminum)
            box(p + [1.456, 0.596, s * 0.419], [0.062, 0.124, 0.268], .gold)
        }
        // Roof removed for inspection. The latch at the rear closes after the glass rises.
        box(p + [-1.459, 0.656, 0], [0.083, 0.256, 0.441], .ink, radius: 0.03)
        box(p + [-1.521, 0.828 - 0.159 * close, 0], [0.053, 0.238, 0.177], .amber, radius: 0.018)
        // The phone stays in a holder on the dashboard. The driver only speaks.
        venuePawn(p + [-0.06, 0.919, -0.25], .amber, 0.9)
        voiceRays(p + [0.02, 1.31, -0.25], phase(t, 0.05, 0.9), scale: 0.8)
        let phone = p + V3(0.72, 1.16, -0.25)
        cylinder(phone + [0.05, -0.215, 0], radius: 0.09, height: 0.052, .graphite)
        rod(phone + [0.05, -0.2, 0], phone + [0.05, 0, 0], radius: 0.027, .graphite)
        box(phone, [0.052, 0.4, 0.22], .ink, radius: 0.02)
        box(phone + [-0.029, 0, 0], [0.012, 0.35, 0.187], .sky)
    }
}

private extension SceneDrawing {
    mutating func deskScreen(_ p: V3, color: SceneTint) {
        box(p + [0, 0.049, 0], [0.866, 0.098, 0.393], .slate, radius: 0.043)
        box(p + [0, 0.29, 0], [0.163, 0.424, 0.147], .aluminum, radius: 0.043)
        box(p + [0, 0.981, 0], [1.79, 1.244, 0.167], .graphite, radius: 0.072)
        box(p + [0, 0.981, 0.087], [1.673, 1.125, 0.034], color, radius: 0.016)
        box(p + [0, 0.047, 0.694], [1.49, 0.094, 0.55], .silver, radius: 0.036)
        for i in -3 ... 3 {
            for j in -1 ... 1 {
                box(p + [Float(i) * 0.197, 0.11, 0.694 + Float(j) * 0.151], [0.166, 0.048, 0.119],
                    .porcelain, radius: 0.018)
            }
        }
    }

    mutating func venueMoney(_ p: V3) {
        for i in 0 ... 2 {
            box(p + [0.041 * Float(i), 0.023 + Float(i) * 0.042, 0], [0.553, 0.044, 0.305],
                .sage, radius: 0.014)
        }
        cylinder(p + [0.09, 0.137, 0], radius: 0.094, height: 0.023, .teal)
        for i in 0 ... 1 {
            cylinder(p + [0.249, 0.151 + Float(i) * 0.045, 0.088], radius: 0.114, height: 0.045, .brass)
        }
    }

    mutating func venueLock(_ p: V3, release: Float = 0) {
        let top = p + venueUp * (0.196 + release * 0.143)
        for s: Float in [-1, 1] {
            let shank: Float = s < 0 ? 0.14 + release * 0.143 : 0.14
            rod(top + [0.077 * s, -shank, 0], top + [0.077 * s, 0, 0], radius: 0.028, .slate)
        }
        rod(top + [-0.077, 0, 0], top + [0.077, 0, 0], radius: 0.028, .slate)
        box(p, [0.306, 0.224, 0.104], .brass, radius: 0.045)
        ball(p + [0, 0.014, 0.057], [0.074, 0.074, 0.024], .ink)
        box(p + [0, -0.024, 0.057], [0.03, 0.063, 0.022], .ink)
    }

    mutating func meetingClock(_ p: V3, angle: Float, rim: SceneTint) {
        contact(p, width: 1.12, depth: 1.12)
        cylinder(p + venueUp * 0.083, radius: 0.48, height: 0.166, rim)
        cylinder(p + venueUp * 0.165, radius: 0.418, height: 0.028, .porcelain)
        for n in 0 ..< 12 {
            let q = venueTurn(Float(n) * .pi / 6)
            box(p + q.act([0, 0.186, -0.341]), [0.028, 0.024, 0.074], .graphite, rotation: q)
        }
        let hand = venueTurn(-angle)
        box(p + hand.act([0, 0.205, -0.137]), [0.059, 0.037, 0.299], .amber, radius: 0.014, rotation: hand)
        box(p + [0, 0.229, -0.14], [0.036, 0.031, 0.306], .ink, radius: 0.013)
        cylinder(p + venueUp * 0.249, radius: 0.054, height: 0.052, .brass)
    }
}

extension SceneDrawing {
    mutating func sharedTraces(_ t: Float, alternate: Bool) {
        venueBase(2.33)
        contact([-1.123, 0, -0.307], width: 1.115, depth: 0.62)
        deskScreen([-1.123, 0, -0.307], color: .sky)
        // A stack of page tiles recedes. A separate message bubble is still on the screen.
        let left = V3(-1.123, 0.956, -0.179)
        for sign: Float in [-1, 1] {
            let chat = left + [sign * 0.184, sign * 0.223, 0]
            box(chat, [0.924, 0.345, 0.043], sign > 0 ? .teal : .blue, radius: 0.018)
            box(chat + [sign * 0.347, -0.154, 0], [0.129, 0.129, 0.042], sign > 0 ? .teal : .blue,
                rotation: simd_quatf(angle: .pi / 4, axis: venueZ))
            for i in -1 ... 1 {
                ball(chat + [Float(i) * 0.147, 0, 0.024], [0.074, 0.074, 0.031], .porcelain)
            }
        }
        // One entry stays at the top, because the history cannot be cleared completely.
        box(left + [0, 0.483, 0], [1.132, 0.16, 0.034], .porcelain, radius: 0.015)
        box(left + [0, 0.52, 0.022], [1.111, 0.07, 0.019], .amber)
        box(left + [-0.17, 0.444, 0.023], [0.725, 0.036, 0.016], .slate)
        for i in 0 ... 2 {
            let f = Float(i)
            let progress = phase(t, 0.07 + 0.151 * f, 0.54 + 0.149 * f)
            let w = left + V3(0.1 * f - 0.213, 0.14 - f * 0.129, 0.207 + 0.061 * f - 0.551 * progress)
            group(visible: progress < 0.486 + 0.11 * f) { d in
                d.box(w, [1.132, 0.612, 0.034], .porcelain, radius: 0.015)
                d.box(w + [0, 0.224, 0.022], [1.111, 0.13, 0.019], .amber)
                for j in 0 ... 1 {
                    d.box(w + [0, -0.146 * Float(j), 0.023], [0.725, 0.053, 0.016], .slate)
                }
            }
        }
        box([0, 0.015, 0], [0.043, 0.03, 1.928], .slate)
        // The other device is an option for planning. Its blank screen cannot certify privacy.
        contact([1.124, 0, -0.307], width: 1.115, depth: 0.62, strength: alternate ? 0 : 0.35)
        contact([1.124, 0, 0], width: 1.353, depth: 2.257, strength: alternate ? 0.35 : 0)
        group(visible: !alternate) { $0.deskScreen([1.124, 0, -0.307], color: .sage) }
        group(visible: alternate) { $0.venuePhone([1.124, 0, 0], scale: 2.269, screen: .sage) }
    }

    mutating func rememberedContacts(_ t: Float, alternate: Bool) {
        venueBase()
        let people = [V3(-0.567, 0, -0.656), V3(0, 0, -0.784), V3(0.567, 0, -0.656)]
        for (i, p) in people.enumerated() {
            venuePawn(p, i == 1 ? .teal : .blue, 1.29)
            let f = Float(i)
            let lift = phase(t, 0.082 + f * 0.132, 0.376 + f * 0.132)
            venueReceiver(p + [0, 0.071 + 0.199 * lift, 0.504], scale: 0.881, tilt: lift * 0.463)
        }
        let pos = V3(-1.481, 0, 0.626)
        venuePhone(pos, scale: 1.425)
        // Slide an opaque screen over the first phone. No name or number is displayed.
        let slide = phase(t, 0.28, 0.928)
        box(pos + [0, 0.188, -1.368 + 1.368 * slide], [0.861, 0.078, 1.359], .slate, radius: 0.037)
        for sign: Float in [-1, 1] {
            box(pos + [0.399 * sign, 0.073, -1.368 + 1.368 * slide], [0.062, 0.153, 1.359], .slate)
        }
        let other = V3(1.481, 0, 0.626)
        group(visible: alternate) { d in
            d.venuePhone(other, scale: 1.425)
            d.venueReceiver(other + venueUp * 0.248, scale: 1.229)
        }
        contact(other, width: 0.917, depth: 1.472, strength: alternate ? 0.3 : 0)
    }

    mutating func outsideKit(_ t: Float, alternate: Bool) {
        venueBase(3.06)
        box([0, 0.043, -0.526], [4.105, 0.086, 1.716], .sage, radius: 0.042)
        for side: Float in [-1, 1] {
            box([side * 2.024, 0.149, -0.526], [0.06, 0.255, 1.711], .teal, radius: 0.023)
        }
        box([0, 0.149, -1.345], [4.095, 0.255, 0.07], .teal, radius: 0.02)
        func item(_ x: Float, _ index: Float) -> V3 {
            let p = phase(t, 0.023 + 0.089 * index, 0.64 + 0.085 * index)
            let height = 0.163 * sin(.pi * p) + 0.086 * p
            return [x, height, 0.883 - 1.525 * p]
        }
        let records = item(-1.384, 0)
        for i in 0 ... 2 {
            let f = Float(i)
            let book = records + V3(0.081 * f - 0.081, 0.048 + 0.094 * f, 0.074 * f)
            box(book, [0.765, 0.095, 0.934], i == 2 ? .blue : .porcelain, radius: 0.033)
            box(book + [-0.32, 0.048, 0], [0.053, 0.018, 0.92], .teal)
        }
        ball(records + [0, 0.29, 0.021], [0.169, 0.024, 0.169], .brass)
        box(records + [0, 0.29, 0.229], [0.32, 0.021, 0.11], .brass, radius: 0.009)
        venueMoney(item(-0.481, 1))
        let cloth = item(0.431, 2)
        for i in 0 ... 1 {
            let size: Float = i == 0 ? 1 : 0.737
            let p = cloth + V3(0, 0.078 + 0.153 * Float(i), 0)
            box(p, [0.842 * size, 0.157, 0.881 * size], i == 0 ? .blue : .sky, radius: 0.067)
            ball(p + [0, 0.063, -0.294 * size], [0.253 * size, 0.052, 0.213 * size], .graphite)
            box(p + [0, 0.073, 0.275 * size], [0.722 * size, 0.019, 0.053], .porcelain)
        }
        let medicines = item(1.497, 3)
        box(medicines + [0, 0.182, 0], [0.653, 0.364, 0.388], .porcelain, radius: 0.035)
        box(medicines + [0, 0.363, 0], [0.412, 0.025, 0.131], .teal)
        box(medicines + [0, 0.184, 0.195], [0.618, 0.089, 0.025], .teal)
        group(visible: alternate) { d in
            let key = V3(1.707, 0.043, 1.347)
            d.box(key, [0.294, 0.085, 0.265], .graphite, radius: 0.041)
            d.box(key + [-0.292, 0, 0], [0.333, 0.05, 0.088], .brass)
            for s: Float in [-1, 1] {
                d.box(key + [-0.366 + s * 0.061, 0, 0.048], [0.056, 0.042, 0.088], .brass)
            }
        }
    }

    mutating func privateDetails(_ t: Float, alternate: Bool) {
        venueBase(2.446)
        for i in 0 ... 2 {
            let x = Float(i - 1) * 1.393
            let p = V3(x, 0, -0.448)
            contact(p, width: 1.391, depth: 1.226)
            box(p + [0, 0.32, -0.429], [1.247, 0.64, 0.084], .wood)
            for s: Float in [-1, 1] {
                box(p + [s * 0.569, 0.32, 0], [0.116, 0.64, 0.889], .wood)
            }
            box(p + [0, 0.628, 0], [1.262, 0.092, 0.962], .sand, radius: 0.035)
            let allowed = alternate && i < 2
            let slide = allowed ? phase(t, 0.309, 0.899) : 0
            let drawer = p + V3(0, 0.293, 0.743 * slide)
            box(drawer + [0, -0.22, 0.035], [0.982, 0.089, 0.818], .graphite, radius: 0.022)
            box(drawer + [0, 0, 0.468], [1.016, 0.564, 0.115], .teal, radius: 0.043)
            box(drawer + [0, -0.144, -0.027], [0.841, 0.079, 0.646], .porcelain, radius: 0.012)
            venueLock(drawer + [0, -0.055, 0.578], release: allowed ? phase(t, 0.1, 0.372) : 0)
            let tile = p + [0, 0.674, 0]
            if i == 0 {
                venueHome(tile, .clay)
            } else if i == 1 {
                box(tile + [0, 0.33, 0], [0.715, 0.66, 0.438], .slate, radius: 0.021)
                for sign: Float in [-1, 1] {
                    for row in 0 ... 2 {
                        box(tile + [sign * 0.168, 0.132 + 0.189 * Float(row), 0.226], [0.155, 0.12, 0.028], .sky)
                    }
                }
            } else {
                box(tile + [0, 0.271, 0], [0.842, 0.542, 0.087], .graphite, radius: 0.041)
                box(tile + [0, 0.392, 0.048], [0.819, 0.088, 0.025], .silver)
                box(tile + [-0.243, 0.164, 0.05], [0.162, 0.124, 0.02], .brass)
            }
        }
        // This inspection tab scans the three categories without opening them.
        let seek = phase(t, 0.013, 0.944)
        box([-1.393 + 2.786 * seek, 0.031, 1.098], [0.839, 0.062, 0.113], .amber, radius: 0.026)
    }
}

private extension SceneProfile {
    static let venueGlass = SceneProfile([
        [0, 0.83], [0.036, 0.874], [0.961, 1], [1, 0.989],
        [1, 0.922], [0.109, 0.81], [0.091, 0.787]
    ], hollow: true)
    static let venueBottle = SceneProfile([
        [0, 0.873], [0.038, 1], [0.591, 1], [0.669, 0.957],
        [0.747, 0.58], [0.798, 0.383], [0.96, 0.383], [0.963, 0.46],
        [1, 0.46], [1, 0.316], [0.799, 0.316], [0.749, 0.48],
        [0.659, 0.896], [0.591, 0.917], [0.051, 0.917]
    ], hollow: true)
}

private extension SceneDrawing {
    mutating func venueCup(_ p: V3, fill: Float, scale s: Float = 1) {
        turned(p + venueUp * (0.474 * s), V3(0.788, 0.948, 0.788) * s, .venueGlass, .glass)
        let bottom = p + venueUp * (0.09 * s)
        let h = (0.012 + 0.55 * fill) * s
        group(visible: fill > 0.002) { d in
            d.cylinder(bottom + venueUp * (h * 0.5), radius: 0.311 * s, height: h, .water)
            d.cylinder(bottom + venueUp * h, radius: (0.316 + 0.021 * fill) * s, height: 0.018 * s, .sky)
        }
    }

    mutating func venueDoor(_ p: V3, opening: Float, width: Float = 0.82, lock: Bool = false) {
        for s: Float in [-1, 1] {
            box(p + [s * (width / 2 + 0.056), 0.589, 0], [0.106, 1.178, 0.149], .teal, radius: 0.019)
        }
        box(p + [0, 1.209, 0], [width + 0.218, 0.093, 0.15], .teal, radius: 0.018)
        let q = venueTurn(-opening * .pi / 2)
        let hinge = p - venueX * (width / 2)
        let door = hinge + q.act([width * 0.5, 0.577, 0])
        box(door, [width - 0.014, 1.127, 0.057], .sand, radius: 0.02, rotation: q)
        box(door + q.act([0, 0.208, 0.036]), [width * 0.739, 0.441, 0.03], .sky, radius: 0.011, rotation: q)
        ball(door + q.act([width * 0.357, -0.047, 0.071]), V3(repeating: 0.093), .brass)
        if lock { venueLock(p + [width / 2 + 0.172, 0.689, 0.064]) }
    }
}

extension SceneDrawing {
    mutating func publicSquare(_ t: Float) {
        venueBase(3.08)
        venueHome([-1.579, 0, -0.973], .blue)
        venueHome([1.579, 0, -0.973], .clay)
        for s: Float in [-1, 1] {
            box([s * 1.555, 0.109, -0.409], [1.287, 0.218, 0.169], .sage, radius: 0.08)
            venueLamp([s * 1.911, 0, 0.237])
        }
        // The basin stays inside the square. The route goes around it, past the crowd.
        cylinder([0, 0.131, -0.565], radius: 0.587, height: 0.262, .silver)
        cylinder([0, 0.268, -0.565], radius: 0.492, height: 0.033, .water)
        cylinder([0, 0.459, -0.565], radius: 0.092, height: 0.373, .slate)
        cylinder([0, 0.658, -0.565], radius: 0.275, height: 0.071, .silver)
        cylinder([0, 0.7, -0.565], radius: 0.231, height: 0.031, .sky)
        venuePawn([-1.039, 0, 0.144], .blue)
        venuePawn([-0.71, 0, 0.281], .teal)
        venuePawn([0.359, 0, 1.13], .sky)
        venuePawn([0.751, 0, 1.033], .slate)
        venuePawn([1.379, 0, 0.143], .teal)
        let path = VenuePath([[-1.839, 0, 1.164], [-0.878, 0, 0.849], [0.429, 0, 0.497], [1.018, 0, 0.226]])
        let point = venueTrail(path, t: phase(t, 0.031, 0.911))
        venuePawn(point, .amber)
    }

    mutating func twoMeetingTimes(_ t: Float) {
        venueBase(2.883)
        box([-1.45, 0.036, 0], [1.294, 0.072, 2.411], .porcelain, radius: 0.028)
        venuePawn([-1.45, 0.072, 0.569], .blue, 1.541)
        let pin = V3(-1.45, 0.291 + 0.532 * (1 - phase(t, 0, 0.434)), -0.496)
        cylinder([-1.45, 0.083, -0.496], radius: 0.379, height: 0.022, .sage)
        rod(pin - venueUp * 0.197, pin + venueUp * 0.127, radius: 0.039, .graphite)
        ball(pin + venueUp * 0.199, V3(repeating: 0.318), .amber)
        for s: Float in [-1, 1] {
            box([0.702, 0.021, s * 0.673], [2.581, 0.042, 1.202], .porcelain, radius: 0.02)
        }
        venueReceiver([0.028, 0.169, -0.656], scale: 2.261, tilt: 0.592)
        venueHome([0.028, 0.042, 0.694], .clay)
        // The clock hands have different targets. They do not display the device time.
        meetingClock([1.296, 0.042, -0.673], angle: 2.54 * phase(t, 0.16, 0.591), rim: .blue)
        meetingClock([1.296, 0.042, 0.673], angle: 4.19 * phase(t, 0.418, 0.953), rim: .teal)
    }

    mutating func ownReturn(_ t: Float) {
        venueBase()
        venueHome([-1.657, 0, 0], .blue)
        venuePawn([1.808, 0, 0], .teal, 1.26)
        venueLamp([1.94, 0, -0.874])
        venuePhone([-0.473, 0, 0], scale: 1.25)
        box([-0.473, 0.148, 0], [0.267, 0.027, 0.488], .porcelain, radius: 0.013)
        box([-0.473, 0.151, -0.256], [0.112, 0.029, 0.046], .teal)
        box([-0.473, 0.17, 0], [0.209, 0.024, 0.421], .teal, radius: 0.011)
        venueMoney([0.393, 0, 0])
        let path = VenuePath([[-1.158, 0, 0.278], [-0.942, 0, 0.902], [0.765, 0, 0.902],
                              [1.397, 0, 0], [0.765, 0, -0.902], [-0.942, 0, -0.902], [-1.158, 0, -0.278]])
        let u = 0.5 * (phase(t, 0, 0.427) + phase(t, 0.566, 1))
        let point = venueTrail(path, t: u, dots: 31)
        venuePawn(point, .amber)
    }

    mutating func pourInView(_ t: Float, alternate: Bool) {
        venueBase(1.874)
        let vessel = V3(0.246, 0, 0.109)
        contact(vessel, width: 0.998, depth: 0.988)
        let flow = phase(t, 0.34, 0.783)
        venueCup(vessel, fill: alternate ? 1 : flow)
        let tilt = phase(t, 0.017, 0.367) - phase(t, 0.674, 0.975)
        let axis = simd_quatf(angle: -0.55 - 1.391 * tilt, axis: venueZ)
        let spout = vessel + V3(-0.038 - 0.511 * (1 - tilt), 1.445, 0)
        group(visible: !alternate) { d in
            let frame = spout - axis.act([0, 0.649, 0])
            d.turned(frame, [0.591, 1.298, 0.591], .venueBottle, .teal, rotation: axis)
            d.cylinder(frame - axis.act([0, 0.182, 0]), radius: 0.31, height: 0.269, .sand, rotation: axis)
            let top = spout + V3(0.02, -0.052, 0)
            let bottom = vessel + venueUp * (0.097 + 0.55 * flow)
            let fall = phase(t, 0.269, 0.342)
            let tail = phase(t, 0.702, 0.785)
            let delta = bottom - top
            d.group(visible: fall > 0 && tail < 1) {
                $0.rod(top + delta * tail, top + delta * max(0.001, fall), radius: 0.042, .water)
            }
        }
        // In the second view only the glass is present. Neither person takes it.
        venuePawn([1.784, 0, 0.052], .blue, 1.808)
        let attention = phase(t, 0.039, 0.875)
        for i in 0 ... 3 {
            let f = Float(i) * 0.201
            let y: Float = alternate ? 0.784 : 0.817 + (1 - attention) * f * 0.769
            ball([1.468 - 1.261 * f, y, 0.116], V3(repeating: 0.061), .amber)
        }
    }

    mutating func unblockedExit(_ t: Float, alternate: Bool) {
        venueBase(3.106)
        venueCounter([-1.17, 0, -0.876])
        venuePawn([-1.91, 0, 0.661], .sky)
        let front = V3(0.837, 0, 0.127)
        venueDoor(front, opening: 1)
        box([1.802, 0.34, 0.128], [0.744, 0.68, 0.104], .porcelain, radius: 0.02)
        box([-0.016, 0.34, 0.128], [0.546, 0.68, 0.104], .porcelain, radius: 0.02)
        let path = VenuePath([[-0.148, 0, -1.165], [0.837, 0, -0.612], [0.837, 0, 1.302]])
        let point = venueTrail(path, t: phase(t, 0.019, 0.941))
        venuePawn(point, .amber)
        group(visible: alternate) { d in
            d.venuePhone([-1.011, 0, 0.712], scale: 1.239)
            d.venueReceiver([-1.011, 0.221, 0.712], scale: 1.289, tilt: 0.49)
        }
    }
}

extension SceneDrawing {
    mutating func leaveGlass(_ t: Float, alternate: Bool) {
        venueBase(3.144)
        let table = V3(-1.422, 0, 0.777)
        contact(table, width: 1.021, depth: 1.021)
        cylinder(table + venueUp * 0.041, radius: 0.327, height: 0.082, .ink)
        cylinder(table + venueUp * 0.269, radius: 0.062, height: 0.459, .slate)
        cylinder(table + venueUp * 0.512, radius: 0.459, height: 0.077, .wood)
        venueCup(table + venueUp * 0.55, fill: 1, scale: 0.486)
        venueCounter([-1.194, 0, -0.91])
        venuePawn([1.568, 0, -0.393], .blue, 1.373)
        let stop = alternate ? V3(1.091, 0, -0.317) : V3(-0.954, 0, -0.422)
        let path = VenuePath([[-0.775, 0, 0.791], [-0.456, 0, 0.208], stop])
        let p = venueTrail(path, t: phase(t, 0, 0.713), dots: 13)
        venuePawn(p, .amber)
        let speak = phase(t, 0.666, 0.959)
        let direction = simd_normalize((alternate ? V3(1.568, 0, -0.393) : V3(-1.004, 0, -1.284)) - stop)
        group(visible: speak > 0) { d in
            for i in 0 ... 2 {
                let size = 0.054 + 0.029 * Float(i) * speak
                let a = stop + direction * (0.15 + Float(i) * 0.084) + venueUp * 0.477
                d.ball(a, [0.049, size, 0.049], .amber)
            }
        }
    }

    mutating func callBeside(_ t: Float) {
        let lift = phase(t, 0.049, 0.86)
        let other = Mannequin.seated(0.841, -0.468, -0.093, 0.056)
        let helper = Mannequin.seated(-0.841, 0.45, 0.063, 0.36 * (1 - lift))
        observerFloor(3.176, 2.306)
        observerBody(other, turn: 0)
        restingHands(other)
        observerBody(helper, turn: 0)
        restingHand(helper, side: 1)
        // Derive the grip from the rigid phone frame. The screen faces the ear.
        let pitch = simd_quatf(angle: 0.821 - 1.661 * lift, axis: venueX)
        let frame = helper.facing * pitch * venueTurn(.pi / 2)
        let start = helper.hip + helper.forward * 0.468 - helper.right * 0.291 + venueUp * 0.329
        let ear = helper.headCenter - helper.right * 0.191 - venueUp * 0.083 + helper.forward * 0.11
        let arc = helper.forward * 0.09 - helper.right * 0.158
        let phone = start + (ear - start) * lift + arc * sin(.pi * lift)
        let wrist = phone - frame.act([0, 0.104, 0.051])
        let pole = -venueUp + helper.forward * 0.679 - helper.right * 0.57
        reachedHand(helper, -1, wrist, frame.act(venueUp), frame.act(venueZ), flex: 0.1, elbowPole: pole)
        box(phone, [0.161, 0.286, 0.033], .graphite, radius: 0.016, rotation: frame)
        box(phone + frame.act([0, 0, 0.019]), [0.149, 0.257, 0.009], .sky, radius: 0.004, rotation: frame)
        box(phone + frame.act([0, 0.101, -0.019]), [0.141, 0.04, 0.011], .amber, rotation: frame)
    }

    mutating func escortedReturn(_ t: Float, alternate: Bool) {
        venueBase()
        venueHome([1.609, 0, -0.743], .teal)
        venueCounter([-1.423, 0, -0.737])
        for sign: Float in [-1, 1] {
            box([0.22, 0.056, sign * 1.074], [0.174, 0.111, 0.668], .sage, radius: 0.043)
            venueLamp([0.202, 0, sign * 0.981])
        }
        let path = VenuePath([[-1.366, 0, 0.701], [-0.478, 0, 0.314], [0.641, 0, 0.196], [1.612, 0, 0.112]])
        let travel = alternate ? 0 : phase(t, 0.044, 0.97)
        let p = venueTrail(path, t: travel)
        venuePawn(p + venueZ * 0.197, .amber)
        venuePawn(p - venueZ * 0.197, .blue)
    }

    mutating func vesselCover(_ t: Float, alternate: Bool) {
        contact([0, -0.13, 0], width: 2.246, depth: 2.246)
        cylinder([0, -0.065, 0], radius: 0.969, height: 0.13, .wood)
        cylinder([0, 0.032, 0], radius: 0.776, height: 0.064, .sand)
        let base = V3(0, 0.064, 0)
        contact(base, width: 1.013, depth: 1.013)
        group(visible: !alternate) { $0.venueCup(base, fill: 1) }
        group(visible: alternate) { d in
            d.turned(base + venueUp * 0.731, [0.713, 1.462, 0.713], .venueBottle, .glass)
            d.cylinder(base + venueUp * 0.388, radius: 0.313, height: 0.625, .water)
            d.cylinder(base + venueUp * 0.701, radius: 0.313, height: 0.011, .sky)
        }
        let rim: Float = alternate ? 1.462 : 0.948
        let radius: Float = alternate ? 0.195 : 0.436
        let alignment = phase(t, 0.027, 0.427)
        let lower = phase(t, 0.387, 0.913)
        let p = base + V3(-0.633 * (1 - alignment), rim + 0.042 + 0.646 * (1 - lower), 0)
        cylinder(p, radius: radius, height: 0.084, .amber)
        cylinder(p + venueUp * 0.039, radius: radius - 0.053, height: 0.02, .sand)
        for i in 0 ..< 16 {
            let q = venueTurn(Float(i) * .pi / 8)
            box(p + q.act([0, 0, radius]), [0.019, 0.067, 0.013], .gold, rotation: q)
        }
    }

    mutating func leaveTogether(_ t: Float) {
        venueBase(3.8)
        let gate = V3(0.051, 0, 0)
        venueDoor(gate, opening: 1, width: 1.238)
        for side: Float in [-1, 1] {
            box(gate + [1.422 * side, 0.372, 0], [1.427, 0.744, 0.116], .porcelain, radius: 0.027)
        }
        let bag = V3(1.417, 0, -1.086)
        contact(bag, width: 0.981, depth: 0.589)
        box(bag + venueUp * 0.265, [0.761, 0.53, 0.319], .leather, radius: 0.086)
        box(bag + [0, 0.222, 0.149], [0.493, 0.294, 0.086], .wood, radius: 0.025)
        for s: Float in [-1, 1] {
            rod(bag + [0.157 * s, 0.477, 0], bag + [0.157 * s, 0.662, 0], radius: 0.034, .graphite)
        }
        rod(bag + [-0.157, 0.662, 0], bag + [0.157, 0.662, 0], radius: 0.035, .graphite)
        venueHome([1.382, 0, 1.178], .teal)
        let path = VenuePath([[0.051, 0, -1.497], [0.051, 0, 0.428], [0.496, 0, 1.293]])
        let p = venueTrail(path, t: phase(t, 0.024, 0.96))
        venuePawn(p, .amber, 1.385)
        for side: Float in [-1, 1] { venuePawn(p + [side * 0.363, 0, 0.05], .blue, 0.893) }
    }

    mutating func roomOpenings(_ t: Float, alternate: Bool) {
        venueBase()
        // Two storeys show the level of the window. Only the lower opening changes.
        let floor = V3(0, 0, -0.843)
        for x: Float in [-1.881, -0.084, 1.881] {
            box(floor + [x, 1.141, 0], [0.303, 2.282, 0.168], .sand, radius: 0.028)
        }
        box(floor + [0, 1.295, 0], [4.076, 0.115, 0.416], .slate, radius: 0.022)
        box(floor + [0, 2.318, 0], [4.179, 0.116, 0.442], .slate, radius: 0.022)
        box(floor + [-1.011, 1.796, 0], [1.71, 0.968, 0.166], .porcelain)
        box(floor + [-1.526, 0.61, 0], [0.436, 1.22, 0.157], .porcelain)
        box(floor + [-0.342, 0.61, 0], [0.239, 1.22, 0.157], .porcelain)
        let progress = phase(t, 0.04, 0.865)
        venueDoor(floor + [-0.886, 0, 0.06], opening: alternate ? 0 : progress)
        for j in 0 ... 1 {
            let center = floor + [0.937, Float(j) * 1.163, 0]
            let slide: Float = j == 0 && alternate ? 0.678 * progress : 0
            box(center + [0, 0.218, 0], [1.64, 0.436, 0.161], .porcelain, radius: 0.016)
            for s: Float in [-1, 1] {
                box(center + [0, 0.462 + (s + 1) * 0.313, 0], [1.613, 0.058, 0.18], .teal)
                let offset = s < 0 ? slide : 0
                let pane = center + V3(0.378 * s + offset, 0.777, 0.051 * s)
                box(pane, [0.727, 0.564, 0.042], .glass)
                box(pane - venueX * 0.358, [0.039, 0.552, 0.051], .teal)
                box(pane + venueX * 0.358, [0.039, 0.552, 0.051], .teal)
            }
        }
        let p = V3(-0.25 + (alternate ? 0.867 : -0.459) * progress, 0, 0.805)
        venuePawn(p, .amber, 1.43)
        venuePhone(p + [0.341, 0, 0], scale: 0.478)
    }

    mutating func childDestinations(_ t: Float, alternate: Bool) {
        venueBase(3.076)
        venueHome([-1.425, 0, -0.925], .teal)
        let room = V3(1.142, 0, -0.479)
        box(room + [0, 0.498, -0.799], [1.522, 0.996, 0.096], .sand)
        for s: Float in [-1, 1] {
            box(room + [0.715 * s, 0.498, -0.406], [0.089, 0.996, 0.863], .sand)
        }
        venueDoor(room, opening: 1, width: 0.947, lock: true)
        venuePawn([0, 0, 1.236], .teal, 1.32)
        let left = VenuePath([[-0.359, 0, 0.948], [-1.426, 0, 0.269], [-1.426, 0, -0.277]])
        let right = VenuePath([[-0.359, 0, 0.948], [1.142, 0, 0.719], [1.142, 0, -0.869]])
        let p = venueTrail(alternate ? right : left, t: phase(t, 0.023, 0.972))
        for sign: Float in [-1, 1] { venuePawn(p + venueX * (sign * 0.157), .amber, 0.803) }
    }
}
#endif
