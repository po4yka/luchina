#if DEBUG
import Foundation
import simd

private let skyward = V3(0, 1, 0)
private let east = V3(1, 0, 0)
private let south = V3(0, 0, 1)

extension SceneDrawing {
    // At landscape scale, turn the head and trunk above planted boots.
    func trailHeading(_ a: Float) -> simd_quatf { simd_quatf(angle: a, axis: skyward) }

    mutating func trailWalker(_ p: V3, _ h: Float, _ tint: SceneTint, yaw: Float = 0, look: Float = 0) {
        let facing = trailHeading(yaw)
        let body = trailHeading(yaw + look * 0.35)
        let head = trailHeading(yaw + look)
        func at(_ v: V3) -> V3 { p + body.act(v * h) }
        for s: Float in [-1, 1] {
            let boot = p + facing.act(V3(0.079 * s, 0.04, 0.046) * h)
            box(boot, V3(0.117, 0.08, 0.21) * h, .rubber, radius: 0.016 * h, rotation: facing)
            let knee = boot + facing.act(V3(0, 0.24, -0.02) * h)
            rod(boot - facing.act(south) * 0.04 * h, knee, radius: 0.05 * h, .graphite)
            rod(knee, at([s * 0.07, 0.51, 0]), radius: 0.062 * h, .slate)
            let elbow = at([s * 0.157, 0.595, -0.016])
            rod(at([s * 0.109, 0.76, 0]), elbow, radius: 0.052 * h, tint)
            rod(elbow, at([s * 0.145, 0.45, 0.069]), radius: 0.042 * h, tint)
            ball(at([s * 0.145, 0.43, 0.08]), V3(0.073, 0.087, 0.084) * h, .leather)
        }
        box(at([0, 0.634, 0]), V3(0.263, 0.369, 0.208) * h, tint, radius: 0.081 * h, rotation: body)
        box(at([0, 0.654, -0.13]), V3(0.241, 0.257, 0.132) * h, .graphite, radius: 0.039 * h, rotation: body)
        ball(at([0, 0.884, 0]), V3(0.175, 0.213, 0.19) * h, .skin)
        ball(at([0, 0.953, 0]), V3(0.195, 0.135, 0.215) * h, tint)
        ball(at([0, 0.92, 0]) + head.act(south) * 0.098 * h, V3(0.177, 0.035, 0.126) * h, tint, rotation: head)
        contact(p, width: h * 0.46, depth: h * 0.32, yaw: yaw)
    }

    mutating func shelterLayers(_ t: Float, alternate: Bool) {
        campPlot(.silver)
        campWind([-1.85, 0, 0.55], stretch: 0.36 + 0.56 * t)
        ball([-1.61 + t, 1.87 - 1.09 * t * t, -1.25], V3(repeating: 0.42), .gold)
        let p = V3(0.58, 0, 0.19)
        group(visible: !alternate) { d in
            d.ball([-0.53, 0.46, -0.48], [1.22, 1.64, 1.63], .slate)
            d.ball([-0.21, 0.19, 0.18], [0.57, 0.61, 0.72], .graphite)
            d.ball([0.98, 0, 0.16], [2.17, 0.072, 1.93], .sand)
        }
        // The layer spreads from the boots. The traveler's position never changes.
        let w = 0.44 + 1.16 * phase(t, 0.1, 0.54)
        box(p + [0, 0.034, 0], [w, 0.068, w * 0.82], .teal, radius: 0.02)
        trailWalker(p + [0, 0.068, 0], 1.39, .blue, look: alternate ? 0 : -0.55 * (1 - t))
        group(visible: alternate) { d in
            let coat = phase(t, 0.45, 0.86)
            d.box(p + [0, 0.971, 0], [0.413, 0.56, 0.346], .amber, radius: 0.134)
            for s: Float in [-1, 1] {
                let q = d.trailHeading(s * (1.49 - 1.49 * coat))
                let seam = p + [s * 0.19, 0.957, 0.185]
                d.box(seam + q.act([-s * 0.097, 0, 0]), [0.195, 0.495, 0.041], .gold, radius: 0.018, rotation: q)
            }
        }
    }

    mutating func shelterDoor(_ t: Float) {
        campPlot(.sand)
        heatTent([-0.87, 0, -0.32], scale: 1.26, opening: phase(t, 0.1, 0.88))
        trailWalker([-0.87, 0.04, -0.23], 1.04, .amber)
        heatGrill([1.32, 0, -0.74], scale: 1.19, glow: 0)
        cylinder([1.31, 0.189, 0.68], radius: 0.217, height: 0.378, .blue)
        cylinder([1.31, 0.448, 0.68], radius: 0.067, height: 0.163, .brass)
        cylinder([1.31, 0.536, 0.68], radius: 0.162, height: 0.079, .slate)
        for i in 0 ..< 3 {
            let v = trailHeading(Float(i) * 2.094).act(east)
            let rim = V3(1.31, 0.57, 0.68) + v * 0.24
            rod(rim - v * 0.17 - skyward * 0.11, rim, radius: 0.022, .graphite)
            rod(rim, rim - v * 0.09, radius: 0.022, .graphite)
        }
        box([0.441, 0.019, 0], [0.066, 0.038, 2.85], .clay)
    }

    mutating func shelterRock(_ t: Float, alternate: Bool) {
        campPlot()
        for x: Float in [-1.5, -0.22] {
            ball([x, 0.44, -0.43], [0.748, 1.43, 1.27], .slate)
        }
        ball([-0.83, 1.11, -0.43], [2.61, 0.77, 1.84], .graphite)
        ball([-0.917, 0.404, -0.744], [1.37, 1.08, 0.651], .ink)
        campFir([1.55, 0, -0.64], 1.94)
        for i in 0 ..< 3 {
            let p = V3(-1.03 + 0.215 * Float(i), 0.025, 0.37 + 0.34 * Float(i))
            ball(p, [0.158, 0.037, 0.147], .wood)
            for j in -1 ... 1 { ball(p + [0.066 * Float(j), 0, -0.114], [0.05, 0.034, 0.078], .ink) }
        }
        for i in 0 ..< 5 {
            let u = (t + 0.22 * Float(i)).truncatingRemainder(dividingBy: 1.21) / 1.21
            func air(_ x: Float) -> V3 {
                let lift = phase(x, -2.35, -1.6) - phase(x, 0.19, 1.38)
                return [x, 0.875 + 0.764 * lift + 0.053 * Float(i), -0.071 + 0.061 * Float(i)]
            }
            let x = -2.33 + 3.72 * u
            rod(air(x), air(x + 0.27), radius: 0.028, .water)
        }
        group(visible: alternate) { d in
            for x: Float in [-0.84, 1.49] {
                for sign: Float in [-1, 1] {
                    d.rod([x - 0.305, 0.665 - 0.305 * sign, 0.53],
                          [x + 0.305, 0.665 + 0.305 * sign, 0.53], radius: 0.072, .clay)
                }
            }
            for i in -1 ... 1 { d.ball([0.254 + 0.52 * Float(i), 2.2, -0.32], [1.36, 0.52, 0.84], .slate) }
        }
    }

    // Solve in the vertical section through the drop. Acceleration on the fly is the
    // projection of gravity along its slope. Keep the outgoing velocity at the eave.
    func flyDrop(_ time: Float, hit: Float) -> SIMD2<Float> {
        let slope: Float = 0.75
        let y = 1.73 - slope * hit
        let edge: Float = 1.44
        if time <= 0 { return [hit, y + 0.85 * (1 - pow(1 + time, 2))] }
        let run = edge - hit
        let a = 4 * slope / (1 + slope * slope)
        let slide = sqrt(2 * run / a)
        if time <= slide {
            let x = hit + 0.5 * a * time * time
            return [x, 1.73 - slope * x]
        }
        let down = slope * a * slide
        let landing = (sqrt(down * down + 8 * (1.73 - slope * edge - 0.041)) - down) / 4
        let dt = min(time - slide, landing)
        let x = edge + a * slide * dt
        return [x, max(0.041, 1.73 - slope * x - 2 * dt * dt)]
    }

    mutating func tarpRunoff(_ t: Float) {
        campPlot(.silver, width: 4.67)
        box([0, 0.035, 0], [2.43, 0.07, 1.91], .sand, radius: 0.026)
        box([0, 0.108, 0], [0.6, 0.076, 1.65], .sage, radius: 0.022)
        for s: Float in [-1, 1] {
            let q = simd_quatf(angle: -s * atan(0.75), axis: south)
            box([s * 0.72, 1.118, 0], [1.8, 0.054, 2.35], .teal, radius: 0.011, rotation: q)
            for z: Float in [-1.16, 1.16] {
                let hem = V3(s * 1.44, 0.578, z)
                let peg = V3(s * 1.96, 0.04, z * 1.21)
                rod([0, 1.658, z], hem, radius: 0.025, .fabric)
                rod(hem, peg, radius: 0.016, .gold)
                cylinder(peg, radius: 0.034, height: 0.145, .slate)
            }
            // Each lane has a different contact point and a single, continuous path.
            for i in 0 ..< 9 {
                let f = Float(i)
                let hit = 0.19 + Float(i % 3) * 0.3
                let time = (t * 2.38 + f * 0.3).truncatingRemainder(dividingBy: 2.7) - 1
                let drop = flyDrop(time, hit: hit)
                let wet = drop.y < 0.05
                ball([s * drop.x, drop.y, -0.967 + 0.24 * f], wet ? [0.16, 0.026, 0.18] : [0.085, 0.094, 0.085], .blue)
            }
        }
        for z: Float in [-1.19, 1.19] {
            cylinder([0, 0.849, z], radius: 0.029, height: 1.698, .graphite)
        }
        rod([0, 1.66, -1.21], [0, 1.66, 1.21], radius: 0.044, .amber)
    }

    mutating func snowTrench(_ t: Float, alternate: Bool) {
        campPlot(.sky, width: 4, depth: 2.72)
        let dig = phase(t, 0.06, 0.89)
        box([0, 0.536, -0.986], [4.01, 1.072, 0.749], .porcelain, radius: 0.09)
        for s: Float in [-1, 1] {
            box([s * 1.646, 0.529, 0.355], [0.711, 1.058, 1.974], .porcelain, radius: 0.093)
            ball([s * 1.62, 0.973 + dig * 0.122, 0.32], [0.724, 0.32 + dig * 0.37, 1.68], .silver)
        }
        // The cut advances from the near face to the back. The roof and trunk carry no moving parts.
        for i in 0 ..< 8 {
            let h = 1.007 - 0.934 * phase(dig, Float(i) * 0.084, 0.41 + Float(i) * 0.084)
            box([0, 0.5 * h, 1.216 - Float(i) * 0.245], [2.624, h, 0.25], .silver, radius: 0.018)
        }
        group(visible: !alternate) { d in
            d.campFir([0, 0, 0.1], 2.97)
            for s: Float in [-1, 1] {
                d.rod([0, 1.311, 0.1], [s * 1.359, 1.019, 0.444], radius: 0.053, .wood)
                d.ball([s * 0.82, 1.243, 0.28], [1.192, 0.235, 0.769], .teal)
            }
        }
        group(visible: alternate) { d in
            d.campFir([-1.611, 0, -0.12], 2.75)
            d.rod([-1.635, 1.128, -0.087], [1.642, 1.21, 0.435], radius: 0.118, .wood)
            for i in -2 ... 2 {
                let x = Float(i) * 0.53
                d.rod([x, 1.165, 0.141 + 0.161 * x], [x + 0.324, 1.193, 0.958], radius: 0.039, .wood)
            }
            d.box([0.06, 1.401, -0.079], [3.3, 0.328, 2.098], .porcelain, radius: 0.139)
        }
    }

    mutating func shelterMarker(_ t: Float, alternate: Bool) {
        campPlot(.porcelain)
        let p = V3(-0.717, 0, -0.37)
        trailWalker(p + [0, 0.075, 0], 0.847, .blue)
        group(visible: t >= 0.18) { $0.campTent(p, 1.293) }
        campFir([-1.72, 0, 0.756], 1.33)
        group(visible: !alternate) { d in
            let h = 0.21 + 1.39 * phase(t, 0.26, 0.74)
            d.cylinder([0.788, h / 2, 0.643], radius: 0.044, height: h, .wood)
            let size = 0.15 + 0.79 * phase(t, 0.49, 0.95)
            d.box([0.788 + size * 0.5, h - 0.157, 0.666], [size, 0.32, 0.044], .clay, radius: 0.015)
            d.box([0.788 + size * 0.5, h - 0.157, 0.671], [size, 0.093, 0.06], .gold, radius: 0.015)
        }
        campWind([0.725, 0, -1.186], stretch: t * 0.74)
    }

    mutating func shelterWatch(_ t: Float, alternate: Bool) {
        observerFloor(3.48, 2.49)
        for s: Float in [-1, 1] {
            rod([s * 1.657, 0.092, -0.97], [0, 2.36, -0.97], radius: 0.046, .wood)
        }
        let shake = alternate ? 0 : 0.051 * sin(t * .pi * 11)
        let slump = alternate ? 0.242 * phase(t, 0.18, 0.91) : 0
        let subject = Mannequin.seated(-0.791, 0.71, 0.107 + shake + slump, 0.271 + slump)
        let check = phase(t, 0.26, 0.92)
        let other = Mannequin.seated(0.822, -0.91, 0.063 + 0.162 * check, 0.119 + 0.43 * check)
        observerBody(other, turn: 0.41 - 0.872 * check)
        restingHands(other)
        observerBody(subject, turn: shake * 0.41)
        restingHand(subject, side: -1)
        let slip = alternate ? phase(t, 0.55, 0.72) : 0
        let wrist = subject.hip + subject.right * 0.289 + subject.forward * 0.393
            + skyward * (0.338 + shake - slip * 0.11)
        reachedHand(subject, 1, wrist, subject.forward, -subject.right, flex: 0.75 - 0.69 * slip)
        let fall = max(0, min(1, (t - 0.622) / 0.32))
        let hold = wrist + subject.forward * 0.122 - subject.right * 0.071
        var cup = hold + subject.forward * (0.204 * slip) + subject.right * (0.267 * slip)
        if alternate { cup.y = max(0.192, hold.y - 1.01 * fall * fall) }
        cylinder(cup, radius: 0.074, height: 0.194, .gold)
        cylinder(cup + skyward * 0.094, radius: 0.078, height: 0.019, .brass)
        cylinder(cup + skyward * 0.104, radius: 0.065, height: 0.008, .ink)
        let collar = subject.hip + subject.torso.act([0, 0.71, 0])
        turned(collar, [0.421, 0.127, 0.366], .knuckle, .amber, rotation: subject.torso)
    }
}
#endif
