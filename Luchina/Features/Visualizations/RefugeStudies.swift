#if DEBUG
import Foundation
import simd

// A round pawn marks the reader on an illustrative plan. A square token marks
// another route without showing an attacker. None of the phones are controls.
private let rise = V3(0, 1, 0)
private let horizontal = V3(1, 0, 0)
private let front = V3(0, 0, 1)

private extension SceneDrawing {
    mutating func refugeFloor(_ tint: SceneTint = .sand) {
        contact([0, -0.159, 0], width: 4.93, depth: 3.58)
        box([0, -0.095, 0], [4.54, 0.13, 3.22], .slate, radius: 0.058)
        box([0, -0.023, 0], [4.48, 0.046, 3.16], tint, radius: 0.02)
    }

    mutating func refugePawn(_ p: V3, _ tint: SceneTint = .amber) {
        contact(p, width: 0.5, depth: 0.48)
        cylinder(p + rise * 0.035, radius: 0.189, height: 0.07, .ink)
        cylinder(p + rise * 0.079, radius: 0.166, height: 0.046, tint)
        turned(p + rise * 0.216, [0.237, 0.235, 0.237], .jacket, tint)
        ball(p + rise * 0.395, V3(repeating: 0.192), .porcelain)
    }

    mutating func otherPath(_ p: V3) {
        contact(p, width: 0.42, depth: 0.41)
        box(p + rise * 0.082, [0.31, 0.164, 0.31], .slate, radius: 0.047)
        box(p + rise * 0.176, [0.177, 0.031, 0.177], .silver, radius: 0.012)
    }

    mutating func pathMarks(_ a: V3, _ b: V3, count: Int = 9) {
        for i in 0 ... count {
            let p = a + (b - a) * (Float(i) / Float(count))
            cylinder(p + rise * 0.006, radius: 0.033, height: 0.012, .graphite)
        }
    }

    mutating func refugePhone(_ p: V3, active: Bool, progress: Float) {
        contact(p, width: 1.038, depth: 1.67)
        box(p + rise * 0.076, [0.869, 0.152, 1.508], .graphite, radius: 0.07)
        box(p + rise * 0.155, [0.789, 0.035, 1.402], .sky, radius: 0.016)
        box(p + [0, 0.176, -0.604], [0.237, 0.026, 0.042], .ink, radius: 0.012)
        box(p + [0, 0.176, 0.609], [0.293, 0.026, 0.035], .silver, radius: 0.01)
        group(visible: active) { d in
            let h = 0.033 + progress * 0.058
            d.cylinder(p + rise * (0.173 + h / 2), radius: 0.333, height: h, .teal)
            d.receiver(p + rise * (0.173 + h), .porcelain)
        }
    }

    mutating func refugeHouse(_ p: V3) {
        contact(p, width: 1.82, depth: 1.24)
        box(p + rise * 0.447, [1.507, 0.894, 0.893], .bone, radius: 0.024)
        box(p + [0, 0.343, 0.457], [0.443, 0.686, 0.044], .wood, radius: 0.019)
        ball(p + [0.132, 0.302, 0.501], V3(repeating: 0.064), .brass)
        for s: Float in [-1, 1] {
            let pane = p + V3(s * 0.482, 0.501, 0.458)
            box(pane, [0.345, 0.374, 0.046], .slate, radius: 0.019)
            for j: Float in [-1, 1] {
                box(pane + [0.079 * j, 0, 0.03], [0.131, 0.322, 0.024], .sky)
            }
            let tilt = simd_quatf(angle: -s * 0.47, axis: horizontal)
            box(p + [0, 1.006, s * 0.256], [1.68, 0.104, 0.623], .clay, radius: 0.025, rotation: tilt)
        }
        box(p + [0, 0.94, 0], [1.48, 0.148, 0.448], .bone)
        box(p + [0.486, 1.143, -0.19], [0.204, 0.348, 0.212], .slate, radius: 0.019)
    }

    mutating func refugeEntry(_ x: Float = 0) {
        // The lintel and jambs define the actual opening on the plan.
        for s: Float in [-1, 1] {
            box([x + s * 0.523, 0.56, -0.485], [0.107, 1.12, 0.155], .slate, radius: 0.024)
            box([x + s * 0.946, 0.451, -0.485], [0.747, 0.902, 0.124], .silver, radius: 0.023)
            box([x + s * 0.992, 0.49, -0.413], [0.463, 0.369, 0.043], .sky, radius: 0.018)
        }
        box([x, 1.155, -0.485], [1.151, 0.092, 0.155], .slate, radius: 0.018)
        box([x, -0.011, -0.484], [0.923, 0.026, 0.183], .teal, radius: 0.011)
    }

    mutating func soundFan(_ p: V3, _ amount: Float, _ tint: SceneTint) {
        for i in -2 ... 2 {
            let a = 0.224 * Float(i)
            let end = p + V3(cos(a), 0, sin(a)) * (0.232 + 0.82 * amount)
            rod(p, end, radius: 0.021, tint)
            ball(end, V3(repeating: 0.069), tint)
        }
    }

    mutating func refugeClock(_ p: V3, _ t: Float) {
        cylinder(p + rise * 0.051, radius: 0.43, height: 0.102, .slate)
        cylinder(p + rise * 0.11, radius: 0.384, height: 0.024, .porcelain)
        for i in 0 ..< 12 {
            let a = Float(i) * .pi / 6
            cylinder(p + [0.329 * cos(a), 0.128, 0.329 * sin(a)], radius: 0.019, height: 0.012, .ink)
        }
        let pin = p + rise * 0.15
        let angle = 4.37 * t
        rod(pin, pin + [-0.171, 0, 0.108], radius: 0.026, .blue)
        rod(pin, pin + [0.286 * sin(angle), 0, -0.286 * cos(angle)], radius: 0.021, .amber)
        cylinder(pin, radius: 0.052, height: 0.071, .brass)
    }

    mutating func refugeBag(_ p: V3) {
        contact(p, width: 0.698, depth: 0.44)
        box(p + rise * 0.182, [0.552, 0.364, 0.286], .leather, radius: 0.071)
        box(p + [0, 0.161, 0.145], [0.336, 0.192, 0.044], .wood, radius: 0.02)
        for s: Float in [-1, 1] {
            rod(p + [s * 0.091, 0.34, 0], p + [s * 0.091, 0.449, 0], radius: 0.023, .ink)
        }
        rod(p + [-0.09, 0.449, 0], p + [0.09, 0.449, 0], radius: 0.025, .ink)
    }

    mutating func refugeBolt(_ close: Float, slide: Float) {
        let hinge = V3(-1.83, 0, -1.014)
        let turn = trailHeading(-1.03 * (1 - close))
        func here(_ p: V3) -> V3 { hinge + turn.act(p) }
        for x: Float in [-1.911, -0.425] {
            box([x, 1.002, -1.088], [0.159, 2.004, 0.171], .slate, radius: 0.016)
        }
        box([-1.17, 1.953, -1.084], [1.465, 0.119, 0.178], .slate, radius: 0.014)
        box(here([0.657, 0.944, -0.058]), [1.314, 1.87, 0.116], .wood, radius: 0.023, rotation: turn)
        for y: Float in [0.323, 1.454] {
            cylinder(hinge + rise * y, radius: 0.044, height: 0.178, .brass)
        }
        box(here([1.107, 1.18, 0.025]), [0.39, 0.218, 0.053], .leather, radius: 0.013, rotation: turn)
        for x: Float in [1.054, 1.234] {
            box(here([x, 1.18, 0.107]), [0.064, 0.15, 0.05], .graphite, radius: 0.012, rotation: turn)
        }
        // The keeper is attached to the jamb. The handle and rod share one travel limit.
        box([-0.425, 1.18, -0.908], [0.106, 0.172, 0.055], .graphite, radius: 0.014)
        let end = 1.277 + slide * 0.197
        rod(here([end - 0.469, 1.18, 0.071]), here([end, 1.18, 0.071]), radius: 0.042, .brass)
        rod(here([end - 0.411, 1.18, 0.071]), here([end - 0.411, 1.18, 0.238]), radius: 0.043, .amber)
        ball(here([1.14, 0.966, 0.073]), V3(repeating: 0.115), .brass)
        box([0.634, 0.971, -1.09], [1.946, 1.942, 0.126], .silver, radius: 0.017)
        box([1.572, 0.971, -0.327], [0.142, 1.942, 1.451], .slate, radius: 0.02)
    }

    mutating func refugeCase(_ p: V3) {
        box(p + rise * 0.18, [1.116, 0.36, 0.815], .teal, radius: 0.086)
        box(p + rise * 0.278, [1.135, 0.068, 0.834], .blue, radius: 0.026)
        for x: Float in [-0.339, 0.339] {
            box(p + [x, 0.269, 0.412], [0.112, 0.142, 0.054], .silver, radius: 0.021)
        }
        for i in 0 ... 1 {
            box(p + rise * 0.373, [0.505, 0.038, 0.166], .porcelain, radius: 0.016,
                rotation: trailHeading(Float(i) * .pi / 2))
        }
    }

    mutating func refugeCard(_ p: V3, _ tint: SceneTint) {
        box(p + rise * 0.046, [1.11, 0.092, 1.539], .porcelain, radius: 0.045)
        box(p + [0, 0.107, -0.627], [0.952, 0.031, 0.125], tint, radius: 0.015)
        for i in 0 ... 2 {
            let w: Float = i == 2 ? 0.578 : 0.878
            box(p + [-0.438 + w / 2, 0.104, 0.31 + Float(i) * 0.132], [w, 0.024, 0.049], .slate)
        }
    }

    mutating func bloodCard(_ p: V3) {
        refugeCard(p, .clay)
        ball(p + [0, 0.184, -0.045], [0.43, 0.171, 0.423], .clay)
        for i in 0 ... 4 {
            let r = 0.194 - 0.033 * Float(i)
            ball(p + [0, 0.184, -0.103 - 0.07 * Float(i)], [2 * r, 0.112, 2 * r], .clay)
        }
    }
}

extension SceneDrawing {
    mutating func refugeExit(_ t: Float, alternate: Bool) {
        refugeFloor()
        refugeEntry()
        refugeBag([-1.58, 0, -0.906])
        box([-1.555, 0.139, -0.351], [0.401, 0.278, 0.205], .ink, radius: 0.046)
        rod([-1.555, 0.132, -0.274], [-1.555, 0.132, -0.129], radius: 0.094, .silver)
        pathMarks([0.13, 0, -1.238], [0.13, 0, 1.24], count: 13)
        refugePawn([0.13, 0, -1.238 + 2.48 * phase(t, 0, 0.86)])
        let follow = alternate ? Float.zero : phase(t, 0.19, 1)
        refugePawn([-0.265, 0, -1.306 + 2.095 * follow], .blue)
    }

    mutating func refugeSight(_ t: Float, alternate: Bool) {
        refugeFloor()
        let z = 0.987 - phase(t, 0.03, 0.79) * 1.196
        let eye = V3(-1.616, 0.39, z)
        let other = V3(1.647, 0.39, 0)
        refugePawn([eye.x, 0, z])
        otherPath([other.x, 0, 0])
        group(visible: !alternate) { d in
            d.box([0, 0.554, -0.423], [0.429, 1.108, 1.54], .silver, radius: 0.022)
            for x: Float in [-0.102, 0.102] {
                for i in 0 ... 4 {
                    d.cylinder([x, 1.166, -1.02 + 0.288 * Float(i)], radius: 0.027, height: 0.125, .graphite)
                }
            }
        }
        group(visible: alternate) { d in
            d.box([0, 0.554, -0.423], [0.047, 1.108, 1.54], .glass)
            for end: Float in [-1.193, 0.347] {
                d.box([0, 0.554, end], [0.092, 1.108, 0.059], .slate)
            }
        }
        for i in 0 ..< 21 {
            let p = eye + (other - eye) * (Float(i + 1) / 22)
            let blocked = z * (other.x - 0.2145) / (other.x - eye.x) < 0.347
            group(visible: alternate || !blocked || p.x < -0.226) {
                $0.ball(p, V3(repeating: 0.064), .gold)
            }
        }
    }

    mutating func refugeBarrier(_ t: Float, alternate: Bool) {
        refugeFloor()
        refugeBolt(1, slide: phase(t, 0.015, 0.21))
        let move = phase(t, 0.26, 0.55)
        let p = V3(-1.143, 0, 0.944 - 1.552 * move)
        contact(p, width: 1.58, depth: 0.77, strength: alternate ? 0 : 0.39)
        group(visible: !alternate) { d in
            d.box(p + [0, 0.431, 0], [1.438, 0.862, 0.623], .leather, radius: 0.028)
            for i in 0 ... 2 {
                let q = p + V3(0, 0.155 + 0.273 * Float(i), 0.319)
                d.box(q, [1.363, 0.239, 0.052], .wood, radius: 0.018)
                d.rod(q + [-0.128, 0, 0.053], q + [0.128, 0, 0.053], radius: 0.029, .brass)
            }
        }
        refugePawn([-0.127 + phase(t, 0.5, 0.91) * 1.132, 0, -0.39 + 0.511 * phase(t, 0.49, 0.92)])
        let buzz = 1 - phase(t, 0.66, 0.85)
        let phone = V3(0.491 + 0.051 * buzz * sin(t * 71), 0, 0.935)
        box(phone + rise * 0.051, [0.43, 0.102, 0.763], .graphite, radius: 0.039)
        box(phone + rise * 0.105, [0.377, 0.026, 0.68], .sky)
        for i in 0 ... 2 {
            let q = phone + V3(0.325 + 0.113 * Float(i), 0.106, 0)
            let half = 0.089 + 0.064 * Float(i)
            group(visible: buzz > Float(i) * 0.3) { d in
                d.rod(q - front * half, q + front * half, radius: 0.024, .amber)
            }
        }
    }

    mutating func refugeListen(_ t: Float, alternate: Bool) {
        refugeFloor(.bone)
        refugePhone([-1.416, 0, 0], active: t >= 0.203, progress: phase(t, 0.2, 0.39))
        // The operator has an earpiece and a boom microphone. No emergency number is dialled.
        let p = V3(1.453, 0.168, 0)
        for i in 0 ..< 12 {
            func ear(_ n: Int) -> V3 {
                let a = Float(n) * .pi / 12
                return p + V3(0.519 * cos(a), 0, -0.689 * sin(a))
            }
            rod(ear(i), ear(i + 1), radius: 0.062, .slate)
        }
        for s: Float in [-1, 1] {
            box(p + [0.506 * s, 0, 0.138], [0.224, 0.334, 0.418], .blue, radius: 0.106)
        }
        rod(p + [0.484, 0, 0.185], p + [0.116, 0, 0.648], radius: 0.038, .graphite)
        ball(p + [0.109, 0, 0.644], [0.27, 0.151, 0.14], .ink)
        for track in 0 ... 1 {
            let s: Float = track == 0 ? -1 : 1
            box([0, 0.036, s * 0.314], [1.618, 0.072, 0.159], .silver, radius: 0.029)
            for i in 0 ... 8 {
                let start = 0.22 + Float(i) * 0.051 + 0.076 * Float(track)
                let h = 0.088 + 0.233 * abs(sin(Float(i) * 2.22 + 5.17 * t))
                group(visible: t > start && (track == 0 || !alternate)) {
                    $0.box([s * (Float(i) - 4) * 0.167, 0.072 + h / 2, s * 0.314],
                           [0.092, h, 0.103], track == 0 ? .blue : .amber, radius: 0.019)
                }
            }
        }
    }

    mutating func refugeReport(_ t: Float) {
        refugeFloor(.bone)
        let map = V3(-0.872, 0, 0)
        box(map + rise * 0.034, [2.36, 0.068, 2.762], .sand, radius: 0.022)
        for s: Float in [-1, 1] {
            box(map + [s * 1.033, 0.194, 0], [0.12, 0.252, 2.29], .slate)
            for x: Float in [-0.677, 0.677] {
                box(map + [x, 0.194, s * 1.107], [0.608, 0.252, 0.119], .slate)
            }
            box(map + [0, 0.087, s * 1.107], [0.709, 0.038, 0.119], .teal)
        }
        refugePawn(map + [-0.56, 0.068, 0.51])
        let stem = map + V3(0.484, 0.124, 0.508)
        let end = stem - front * (0.139 + 1.084 * phase(t, 0.09, 0.51))
        rod(stem, end, radius: 0.051, .blue)
        for s: Float in [-1, 1] {
            rod(end, end + [s * 0.206, 0, 0.218], radius: 0.048, .blue)
        }
        // The three fields stand for known facts. The empty fourth line stays empty.
        box([1.259, 0.071, 0], [1.586, 0.142, 2.52], .leather, radius: 0.057)
        box([1.259, 0.154, 0], [1.469, 0.047, 2.398], .porcelain, radius: 0.02)
        box([1.259, 0.182, -1.105], [0.814, 0.077, 0.213], .slate, radius: 0.037)
        let fields: [ReportItem] = [.incident, .place, .party, .injury]
        for (i, item) in fields.enumerated() {
            let start = Float(i) * 0.284
            let q = V3(0.756, 0.189, -0.724 + 0.506 * Float(i))
            reportItem(item, q + horizontal * 0.106)
            let line = q + horizontal * 0.412
            box(line + horizontal * 0.318, [0.636, 0.023, 0.049], .silver)
            let w = 0.02 + 0.564 * phase(t, start, start + 0.242)
            group(visible: i < 3 && t > start) { d in
                d.box(line + horizontal * (w / 2) + rise * 0.046, [w, 0.069, 0.113], .blue)
            }
        }
    }

    mutating func refugeVisitors(_ t: Float, alternate: Bool) {
        refugeFloor(.bone)
        refugeEntry(0.326)
        trailWalker([-1.608, 0, 0.716], 0.86, .teal, yaw: 1.41, look: 0.154 * phase(t, 0, 0.27))
        let approach = phase(t, 0.02, 0.513)
        for i in 0 ... 1 {
            let delay = Float(i) * 0.218
            refugePawn([0.162 + Float(i) * 0.581, 0, 1.132 + delay - 0.779 * approach], .blue)
        }
        // Stop the example before entry when the warning would be unsafe.
        let amount = phase(t, 0.24, 0.784)
        group(visible: !alternate && amount > 0) { d in
            d.soundFan([-1.367, 0.692, 0.691], amount, .amber)
        }
    }

    mutating func refugeHands(_ t: Float) {
        observerFloor(2.434, 1.91)
        let model = Mannequin(x: 0, yaw: 0, shirt: .teal, shin: 0.053, thigh: 0.099, lean: 0.031, gaze: 0)
        observerBody(model, turn: 0, seated: false)
        let viewpoint = V3(0.74 - 1.48 * phase(t, 0.04, 0.954), 0.154, 0.796)
        cylinder(viewpoint, radius: 0.141, height: 0.127, .slate)
        cylinder(viewpoint + rise * 0.069, radius: 0.086, height: 0.049, .sky)
        for s: Float in [-1, 1] {
            leg(model, side: s)
            let wrist = model.chest + V3(0.552 * s, -0.021, 0.283)
            reachedHand(model, s, wrist, rise, front, flex: 0.018, elbowPole: [0.033 * s, -1, -0.22])
            // A floor projection shows the observer's changing angle, without moving the hands.
            let palm = V3(wrist.x, 0.111, wrist.z)
            rod([viewpoint.x, 0.111, viewpoint.z], palm, radius: 0.015, .gold)
            cylinder(palm, radius: 0.047, height: 0.037, .amber)
        }
    }

    mutating func refugeAid(_ t: Float, alternate: Bool) {
        refugeFloor(.bone)
        let lift = alternate ? Float.zero : phase(t, 0.05, 0.46)
        let pivot = V3(0, 0.132, -1.025)
        let frame = simd_quatf(angle: -lift * 1.475, axis: horizontal)
        box(pivot, [0.269, 0.264, 0.263], .slate, radius: 0.044)
        for i in 0 ..< 7 {
            let offset = 0.145 + 0.27 * Float(i)
            box(pivot + frame.act(front * offset), [0.114, 0.157, 0.271],
                i.isMultiple(of: 2) ? .amber : .graphite, radius: 0.012, rotation: frame)
        }
        let p = V3(-1.19 + 2.377 * phase(t, 0.49, 0.947) * lift, 0, 0.588)
        contact(p, width: 1.36, depth: 1.097)
        refugeCase(p)
        group(visible: !alternate && lift == 1) { d in
            d.bloodCard([1.183, 0, -0.666])
        }
        // The injury indicator stays on the left in both conditions.
        ball([-1.187, 0.085, -0.572], [0.45, 0.154, 0.439], .clay)
        rod([-1.187, 0.092, -0.567], [-1.187, 0.092, -0.921], radius: 0.093, .clay)
    }

    mutating func refugeOutside(_ t: Float) {
        refugeFloor()
        refugeHouse([-1.082, 0, -0.814])
        refugePhone([1.534, 0, -0.415], active: t >= 0.804, progress: phase(t, 0.789, 0.976))
        let corner = V3(-1.08, 0, 0.396)
        let end = V3(1.484, 0, 0.847)
        pathMarks(corner + [0, 0, 0.875], corner, count: 5)
        pathMarks(corner, end, count: 13)
        let turn = phase(t, 0.296, 0.789)
        let point = corner + front * (0.875 * (1 - phase(t, 0, 0.259))) + (end - corner) * turn
        refugePawn(point)
    }

    mutating func refugePassage(_ t: Float, alternate: Bool) {
        refugeFloor()
        refugeEntry(-0.718)
        group(visible: alternate) {
            $0.box([-0.718, 0.546, -0.485], [0.927, 1.092, 0.109], .wood, radius: 0.019)
        }
        group(visible: !alternate) { d in
            d.pathMarks([-0.718, 0, -1.154], [-0.718, 0, 1.179], count: 13)
        }
        let exit = alternate ? Float.zero : phase(t, 0.058, 0.884)
        refugePawn([-0.718, 0, -1.154 + 2.333 * exit])
        box([0.831, 0.263, 0.086], [0.105, 0.526, 2.424], .silver, radius: 0.022)
        otherPath([1.638 - 0.327 * phase(t, 0.01, 0.562), 0, 1.184 - 2.35 * phase(t, 0.13, 0.939)])
    }

    mutating func refugeWait(_ t: Float) {
        refugeFloor()
        refugeBolt(phase(t, 0.02, 0.251), slide: phase(t, 0.277, 0.461))
        refugePhone([0.777, 0, 0.42], active: t > 0.499, progress: phase(t, 0.5, 0.618))
        refugeClock([-0.554, 0, 0.799], phase(t, 0.624, 0.975))
        refugePawn([0.124, 0, -0.591 + 0.398 * phase(t, 0.401, 0.614)])
    }

    mutating func refugeLocation(_ t: Float, alternate: Bool) {
        refugeFloor(.bone)
        let x: Float = alternate ? 1.081 : -1.081
        refugeHouse([x, 0, -0.8])
        refugePawn([-1.51, 0, 0.877])
        refugePhone([0.074, 0, 0.631], active: true, progress: phase(t, 0, 0.211))
        // Both markers point to distinct fields. No path joins the person to the building.
        for i in 0 ... 1 {
            let src = i == 0 ? V3(-1.51, 0.534, 0.877) : V3(x, 1.386, -0.797)
            // The house address comes first in the call.
            let target = V3(1.517, 0.142, 1.084 - Float(i) * 0.651)
            box(target - rise * 0.081, [1.092, 0.122, 0.526], .porcelain, radius: 0.039)
            let start = i == 0 ? Float(0.529) : 0.07
            let u = phase(t, start, start + 0.397)
            let q = src + (target - src) * u + rise * (u * (1 - u) * 1.61)
            if i == 0 {
                cylinder(q + rise * 0.039, radius: 0.172, height: 0.078, .amber)
                ball(q + rise * 0.111, V3(repeating: 0.135), .bone)
            } else {
                box(q + rise * 0.049, [0.388, 0.098, 0.306], .clay, radius: 0.029)
                for s: Float in [-1, 1] {
                    rod(q + [0.194 * s, 0.139, 0], q + [0, 0.257, 0], radius: 0.043, .wood)
                }
            }
        }
    }

    mutating func refugeInspection(_ t: Float) {
        refugeFloor()
        box([0, 0.8, -1.395], [4.284, 1.6, 0.136], .silver, radius: 0.026)
        box([-1.243, 0.391, -0.742], [1.285, 0.781, 0.755], .wood, radius: 0.037)
        for i in 0 ... 2 {
            let z: Float = i == 1 ? 0.04 : -0.319
            let q = V3(-1.243, 0.138 + 0.244 * Float(i), z)
            box(q - front * 0.237, [1.148, 0.207, 0.514], .leather, radius: 0.019)
            box(q + front * 0.043, [1.181, 0.211, 0.063], .sand, radius: 0.023)
            ball(q + front * 0.104, V3(repeating: 0.087), .brass)
        }
        refugeBag([0.983, 0, 0.492])
        // Only the inspection light and the two outlines move. No person enters the house.
        let scan = -1.897 + 3.769 * phase(t, 0.02, 0.548)
        group(visible: t < 0.583) { d in
            d.rod([scan, 0.05, 1.234], [scan, 0.05, -1.251], radius: 0.018, .sky)
            d.rod([scan, 0.05, -1.251], [scan, 1.424, -1.251], radius: 0.019, .blue)
        }
        for i in 0 ... 1 {
            let p = i == 0 ? V3(-1.243, 0.012, -0.359) : V3(0.983, 0.012, 0.492)
            let r = i == 0 ? V3(0.744, 0, 0.754) : V3(0.415, 0, 0.306)
            let start = 0.591 + 0.191 * Float(i)
            let u = phase(t, start, start + 0.171)
            group(visible: u > 0) { d in
                for s: Float in [-1, 1] {
                    let c = p + r * s
                    d.rod(c, c - horizontal * (2 * r.x * s * u), radius: 0.024, .amber)
                    d.rod(c, c - front * (2 * r.z * s * u), radius: 0.024, .amber)
                }
            }
        }
    }

    mutating func refugeNoChase(_ t: Float) {
        refugeFloor(.bone)
        box([0, 0.009, -0.492], [4.427, 0.018, 1.248], .silver)
        for i in -3 ... 3 {
            box([Float(i) * 0.59, 0.022, -0.994], [0.359, 0.012, 0.053], .porcelain)
        }
        for s: Float in [-1, 1] {
            let p = V3(1.738 * s, 0, 1.016)
            cylinder(p + rise * 0.196, radius: 0.224, height: 0.392, .clay)
            cylinder(p + rise * 0.389, radius: 0.246, height: 0.063, .leather)
            ball(p + rise * 0.546, [0.568, 0.514, 0.576], .sage)
            ball(p + [0.093, 0.721, 0], [0.403, 0.459, 0.412], .teal)
        }
        pathMarks([-1.168, 0, 0.864], [-0.238, 0, 0.597], count: 5)
        refugePawn([-1.168 + 0.93 * phase(t, 0, 0.302), 0, 0.864 - 0.267 * phase(t, 0, 0.302)])
        otherPath([-0.176 + 2.114 * phase(t, 0.176, 0.966), 0.018, -0.469])
    }

    mutating func refugeAfter(_ t: Float, alternate: Bool) {
        refugeFloor()
        let site = V3(-1.307, 0, -0.498)
        cylinder(site + rise * 0.013, radius: 0.736, height: 0.026, .silver)
        let leave = phase(t, 0.035, 0.434)
        // In one case the subject leaves first. In the other, the person can get away.
        let go = alternate ? leave : phase(t, 0.438, 0.837)
        otherPath(site + [-0.232, 0.026, -0.18 - (alternate ? 0 : 0.762 * leave)])
        let p = site + V3(0.174 + 1.963 * go, 0.026, 0.146 + 1.008 * go)
        refugePawn(p)
        // The call starts at the safe place, at once after the arrival.
        let arrival: Float = alternate ? 0.438 : 0.841
        refugePhone([1.667, 0, 0.259], active: t >= arrival, progress: phase(t, arrival, arrival + 0.139))
        // A separate bench marks the waiting place. The model has no arrival time.
        for x: Float in [0.476, 1.053] {
            box([x, 0.152, -0.806], [0.099, 0.304, 0.463], .graphite)
        }
        for i in 0 ... 2 {
            box([0.761, 0.342, -0.974 + Float(i) * 0.176], [1.073, 0.098, 0.159], .wood, radius: 0.022)
        }
        box([0.761, 0.534, -1.043], [1.073, 0.41, 0.068], .wood, radius: 0.028)
        box([0.852, 0.012, 0.573], [0.633, 0.024, 0.669], .sage, radius: 0.01)
    }

    mutating func refugeInjury(_ t: Float, alternate: Bool) {
        refugeFloor(.silver)
        let open = phase(t, 0.049, 0.398)
        let card = phase(t, 0.091, 0.765)
        box([-0.826, 0.072, 0.01], [1.73, 0.144, 1.748], .bone, radius: 0.058)
        let casePosition = V3(-0.826, 0.144, 0.453 - open * 0.41)
        contact([casePosition.x, 0.144, casePosition.z], width: 1.357, depth: 1.087)
        refugeCase(casePosition)
        box([1.052, 0.064, 0.071], [1.44, 0.128, 1.922], .slate, radius: 0.051)
        box([1.052, 0.134, 0.853], [1.187, 0.081, 0.139], .leather, radius: 0.029)
        group(visible: !alternate) { d in
            d.bloodCard([1.052, 0.144 + sin(card * .pi) * 0.246, -0.026 - 0.712 * (1 - card)])
        }
    }

    mutating func refugeRecall(_ t: Float) {
        refugeFloor(.silver)
        box([0, 0.034, 0], [3.652, 0.068, 2.743], .leather, radius: 0.029)
        for s: Float in [-1, 1] {
            box([0.887 * s, 0.115, 0], [1.667, 0.094, 2.594], .porcelain, radius: 0.037)
            for i in 0 ... 5 {
                let q = V3(0.091 * s, 0.167, -1.04 + Float(i) * 0.417)
                box(q, [0.134, 0.022, 0.105], .silver)
            }
        }
        for i in 0 ... 5 {
            let q = V3(-0.883, 0.178, -0.895 + 0.364 * Float(i))
            box(q, [1.214, 0.032, 0.051], .silver)
        }
        refugeClock([0.895, 0.162, -0.663], 0.276)
        let shaft = V3(0.437, 0.206, 0.839)
        let tip = shaft + V3(0.864, 0, -0.611) * phase(t, 0.41, 0.832)
        group(visible: t > 0.41) { $0.rod(shaft, tip, radius: 0.037, .blue) }
        for s: Float in [-1, 1] {
            let off = V3(-0.214 + 0.091 * s, 0, 0.151 + 0.127 * s)
            group(visible: t > 0.82) {
                $0.rod(tip, tip + off * phase(t, 0.82, 0.953), radius: 0.035, .blue)
            }
        }
        let pencil = tip + (V3(0.426, 0.202, -0.619) - shaft) * (1 - phase(t, 0, 0.408))
        let axis = V3(0.561, 0.874, 0.27)
        rod(pencil, pencil + axis * 0.165, radius: 0.026, .leather)
        rod(pencil + axis * 0.133, pencil + axis, radius: 0.061, .amber)
        rod(pencil + axis, pencil + axis * 1.134, radius: 0.066, .brass)
    }

    mutating func refugeIssuers(_ t: Float, alternate: Bool) {
        refugeFloor(.bone)
        for i in 0 ... 1 {
            let x: Float = i == 0 ? -1.09 : 1.09
            let institution = V3(x, 0, -0.809)
            contact(institution, width: 1.971, depth: 1.003)
            box(institution + rise * 0.071, [1.793, 0.142, 0.819], .slate, radius: 0.028)
            box(institution + [0, 0.481, -0.237], [1.463, 0.679, 0.259], .silver, radius: 0.024)
            if i == 0 {
                for j in -1 ... 2 {
                    let p = institution + V3((Float(j) - 0.5) * 0.41, 0.48, 0.153)
                    cylinder(p, radius: 0.085, height: 0.724, .porcelain)
                    cylinder(p + rise * 0.288, radius: 0.128, height: 0.082, .sand)
                }
                for s: Float in [-1, 1] {
                    let q = institution + V3(0.402 * s, 1.023, 0)
                    box(q, [1.027, 0.094, 0.877], .teal, radius: 0.022,
                        rotation: simd_quatf(angle: -0.365 * s, axis: front))
                }
                box(institution + rise * 0.817, [1.77, 0.142, 0.824], .teal, radius: 0.026)
            } else {
                box(institution + rise * 0.859, [1.726, 0.145, 0.816], .blue, radius: 0.031)
                for col in -2 ... 2 {
                    let q = institution + V3(Float(col) * 0.295, 0.47, -0.098)
                    box(q, [0.206, 0.476, 0.057], .sky, radius: 0.024)
                }
                box(institution + [0, 0.451, 0.014], [0.374, 0.633, 0.301], .graphite, radius: 0.034)
            }
            let start = 0.032 + Float(i) * 0.42
            let u = phase(t, start, start + 0.412)
            group(visible: i == 0 || !alternate) { d in
                let item = V3(x, 0.049, 0.943)
                d.box(item, [1.185, 0.098, 0.765], i == 0 ? .teal : .blue, radius: 0.042)
                if i == 0 {
                    d.box(item + [-0.277, 0.064, -0.083], [0.283, 0.037, 0.208], .brass, radius: 0.014)
                    d.box(item + [0, 0.061, 0.215], [0.924, 0.033, 0.055], .gold)
                } else {
                    d.ball(item + [-0.312, 0.086, -0.079], V3(repeating: 0.186), .porcelain)
                    d.ball(item + [-0.312, 0.072, 0.124], [0.337, 0.137, 0.178], .porcelain)
                    for j in -1 ... 1 {
                        d.box(item + [0.166, 0.067, Float(j) * 0.151], [0.497, 0.034, 0.042], .sky)
                    }
                }
                if i == 1 {
                    // The bank also needs to know about a stolen document.
                    let from = V3(0.43, 0.06, 0.65)
                    let way = simd_normalize(V3(-0.89, 0, -0.93))
                    let end = from + way * (0.066 + 1.18 * u)
                    d.rod(from, end, radius: 0.028, .amber)
                    for s: Float in [-1, 1] {
                        d.rod(end, end - way * 0.145 + V3(-way.z, 0, way.x) * (0.118 * s), radius: 0.029, .amber)
                    }
                }
                let tip = V3(x, 0.06, 0.427 - 0.694 * u)
                d.rod([x, 0.06, 0.493], tip, radius: 0.028, .amber)
                for s: Float in [-1, 1] {
                    d.rod(tip, tip + [0.118 * s, 0, 0.145], radius: 0.029, .amber)
                }
            }
        }
    }

    mutating func refugeShop(_ t: Float, alternate: Bool) {
        refugeFloor()
        refugeEntry(-0.743)
        for i in -3 ... 3 {
            let p = V3(-0.743 + Float(i) * 0.349, 1.149, -0.313)
            box(p, [0.348, 0.078, 0.639], i.isMultiple(of: 2) ? .teal : .bone,
                radius: 0.023, rotation: simd_quatf(angle: 0.164, axis: horizontal))
        }
        group(visible: alternate) { d in
            for j in 0 ... 6 {
                d.box([-0.743, 0.092 + Float(j) * 0.151, -0.479], [0.931, 0.148, 0.084], .aluminum, radius: 0.017)
            }
        }
        trailWalker([1.266, 0, -0.649], 0.971, .blue, yaw: -0.353)
        trailWalker([1.788, 0, -0.262], 0.895, .teal, yaw: -0.944)
        let start = V3(0.069, 0, 1.216)
        let corner = V3(alternate ? 1.011 : -0.743, 0, 0.628)
        let end = alternate ? V3(1.018, 0, -0.139) : V3(-0.743, 0, -1.138)
        pathMarks(start, corner, count: 6)
        pathMarks(corner, end, count: 8)
        let p = start + (corner - start) * phase(t, 0, 0.408) + (end - corner) * phase(t, 0.411, 0.935)
        refugePawn(p)
    }

    mutating func refugeShout(_ t: Float) {
        refugeFloor(.bone)
        trailWalker([-1.591, 0, 0.249], 1.707, .teal, yaw: 1.217, look: 0.171 * phase(t, 0, 0.24))
        trailWalker([1.152, 0, -0.416], 1.629, .blue, yaw: -1.139)
        trailWalker([1.788, 0, 0.284], 1.547, .slate, yaw: -1.181)
        for i in 0 ... 3 {
            let u = phase(t, 0.014 + Float(i) * 0.219, 0.256 + Float(i) * 0.219)
            let p = V3(-1.307 + u * 0.977, 1.429, 0.221 - 0.243 * u)
            group(visible: u > 0 && u < 1) { d in
                d.soundFan(p, u, .amber)
            }
        }
        let lift = phase(t, 0.328, 0.65)
        group(visible: t > 0.33) { d in
            d.cylinder([0.12, 0.045 + 0.14 * lift, 0.921], radius: 0.427, height: 0.088, .blue)
            d.receiver([0.12, 0.089 + 0.14 * lift, 0.921], .porcelain)
        }
    }

    mutating func refugeWitnesses(_ t: Float, alternate: Bool) {
        refugeFloor(.bone)
        refugePhone([-1.444, 0, 0.132], active: t >= 0.077, progress: phase(t, 0.078, 0.428))
        refugePawn([-0.544, 0, -0.457])
        let pause = phase(t, 0.481, 0.845)
        for i in 0 ... 1 {
            let p = V3(0.914 + 0.714 * Float(i), 0, -0.489 + 0.417 * Float(i))
            contact(p, width: 0.478, depth: 0.436, strength: alternate ? 0 : 0.38)
            group(visible: !alternate) { d in
                d.cylinder(p + rise * 0.079, radius: 0.166, height: 0.158, .slate)
                d.turned(p + rise * 0.268, [0.332, 0.384, 0.326], .jacket, .blue)
                d.ball(p + rise * 0.537, V3(repeating: 0.215), .skin)
                let q = V3(0.205 + Float(i) * 0.201, 0.028, 0.851)
                d.box(q, [0.126, 0.056, 0.122 + 0.471 * pause], .amber, radius: 0.019)
            }
        }
        group(visible: !alternate && t > 0.481) { d in
            d.soundFan([-0.348, 0.373, -0.437], pause, .amber)
        }
    }

    mutating func refugeFollowup(_ t: Float) {
        refugeFloor(.silver)
        refugeCase([0, 0, -0.923])
        // No mark or incident is shown. Each tab represents a separate guide.
        for s: Float in [-1, 1] {
            let u = phase(t, 0.06, 0.89)
            let p = V3(s * (0.631 + 0.472 * u), 0, 0.319 + 0.264 * u)
            contact(p, width: 1.377, depth: 1.814)
            refugeCard(p, s < 0 ? .blue : .teal)
            if s < 0 {
                let neck = p + V3(0, 0.156, -0.009)
                ball(neck + [0, 0, -0.295], [0.326, 0.153, 0.354], .slate)
                box(neck - front * 0.063, [0.164, 0.104, 0.237], .sand, radius: 0.029)
                ball(neck + [0, 0, 0.108], [0.627, 0.118, 0.18], .blue)
            } else {
                box(p + [0, 0.137, -0.143], [0.694, 0.089, 0.526], .sage, radius: 0.034)
                for x in -1 ... 1 {
                    box(p + [Float(x) * 0.202, 0.191, -0.421], [0.056, 0.073, 0.127], .graphite)
                    for z: Float in [-0.212, -0.037] {
                        box(p + [Float(x) * 0.202, 0.201, z], [0.118, 0.044, 0.108], .porcelain)
                    }
                }
            }
        }
    }
}
#endif
