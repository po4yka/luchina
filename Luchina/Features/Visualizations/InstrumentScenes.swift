import Foundation
import simd

private extension SceneProfile {
    static let machinedDisc = SceneProfile([
        [0, 0.89], [0.07, 0.97], [0.21, 1], [0.79, 1], [0.93, 0.97], [1, 0.89]
    ])
    static let fineRim = SceneProfile([
        [0, 0.98], [0.23, 1], [0.77, 1], [1, 0.98], [1, 0.94], [0.76, 0.93], [0.24, 0.93], [0, 0.94]
    ], hollow: true)
    static let wideRim = SceneProfile([
        [0, 0.95], [0.18, 1], [0.82, 1], [1, 0.95], [1, 0.84], [0.84, 0.8], [0.16, 0.8], [0, 0.84]
    ], hollow: true)
    static let towerBand = SceneProfile([[0, 1], [1, 0.924]])
    static let gallery = SceneProfile([
        [0, 0.62], [0.13, 0.66], [0.54, 0.87], [0.6, 0.98], [0.72, 1], [0.94, 1], [1, 0.97]
    ])
    static let lanternRoof = SceneProfile([
        [0, 0.96], [0.08, 1], [0.18, 0.99], [0.23, 0.85], [0.74, 0.34], [0.87, 0.22], [1, 0.19]
    ])
}

extension SceneDrawing {
    /// The long edge and both sight lines lie in the same vertical plane.
    mutating func height(_ t: Float) {
        let origin: V3 = [-1.39, 1.05, 0]
        let tower: Float = 1.32
        shore(tower: tower)
        lighthouse(x: tower)

        // Follow the near outline to keep the sight mark outside the opaque tower.
        func target(_ y: Float) -> V3 {
            let footing = max(0, 0.31 - y) * 0.43
            let balcony = max(0, 0.17 - abs(y - 1.83) * 0.48)
            let wall = 0.382 - 0.078 * y + footing + balcony
            let roof = max(0, min(1, (2.4 - y) / 0.26))
            return [tower - max(wall, y > 1.9 ? 0.29 : 0) * roof, y, 0]
        }
        for y: Float in [0.15, 2.4] {
            let ray = target(y) - origin
            for index in 4 ..< 15 {
                let p = origin + ray * (Float(index) / 15)
                ball(p, [0.025, 0.025, 0.025], .slate)
            }
        }
        // The dial and the dotted lines share the point on the long edge.
        let sweep = t * t * (3 - 2 * t)
        let destination = target(0.15 + 2.25 * sweep)
        let tilt = simd_quatf(from: [1, 0, 0], to: simd_normalize(destination - origin))
        phone(at: origin, tilt: tilt)
        let edge = tilt.act([0.51, 0, 0])
        rod(origin - edge, origin + edge, radius: 0.019, .amber)
        rod(origin + edge, destination, radius: 0.012, .amber)
        ball(destination, [0.124, 0.124, 0.124], .amber)
        let base = target(0.15) - origin
        let top = target(2.4) - origin
        let lower = atan2(base.y, base.x)
        let upper = atan2(top.y, top.x)
        let current = atan2(edge.y, edge.x)
        for i in 0 ... 12 {
            let angle = lower + (upper - lower) * Float(i) / 12
            let radial = V3(cos(angle), sin(angle), 0)
            let major = i.isMultiple(of: 3)
            let passed = angle <= current + 0.00001
            rod(origin + radial * (major ? 0.754 : 0.793), origin + radial * 0.844,
                radius: major ? 0.013 : 0.009, passed ? .gold : .slate)
        }
        let axis = simd_quatf(angle: .pi / 2, axis: [1, 0, 0])
        turned(origin + tilt.act([0.82, 0, 0]), [0.126, 0.043, 0.126], .wideRim, .amber, rotation: axis)
        turned(origin, [0.106, 0.109, 0.106], .machinedDisc, .ink, rotation: axis)
        turned(origin + [0, 0, 0.056], [0.064, 0.021, 0.064], .machinedDisc, .gold, rotation: axis)
    }

    private mutating func shore(tower: Float) {
        for x: Float in [-1.27, 0, 1.27] {
            contact([x, -0.112, 0], width: 2.64, depth: 2.23, strength: 0.26)
        }
        box([0, -0.024, 0], [4.2, 0.17, 1.42], .water, radius: 0.082)
        for side: Float in [-1, 1] {
            let x = 1.39 * side
            turned([x, 0.073, 0], [1.51, 0.125, 1.37], .machinedDisc, .sand)
            turned([x, 0.126, 0], [1.35, 0.048, 1.22], .machinedDisc, .sage)
            for i in 0 ..< 5 {
                let a = Float(i - 2) * 0.41
                let rock = V3(x - side * 0.686 * cos(a), 0.086, 0.589 * sin(a))
                let size: Float = i.isMultiple(of: 2) ? 0.21 : 0.15
                ball(rock, [size, size * 0.81, 0.23], i.isMultiple(of: 3) ? .slate : .silver)
            }
        }
        for i in 0 ..< 7 {
            let x: Float = i.isMultiple(of: 2) ? -0.25 : 0.18
            let wave = V3(x + 0.09 * sin(Float(i)), 0.062, 0.17 * Float(i - 3))
            ball(wave, [i.isMultiple(of: 3) ? 0.39 : 0.23, 0.018, 0.033], .porcelain)
        }
        contact([tower, 0.151, 0], width: 1.14, depth: 1.04, strength: 0.48)
        contact([-1.39, 0.151, 0], width: 1.24, depth: 0.43, strength: 0.22)
    }

    private mutating func lighthouse(x: Float) {
        turned([x, 0.214, 0], [0.87, 0.128, 0.87], .machinedDisc, .slate)
        var diameter: Float = 0.72
        for i in 0 ..< 5 {
            let y = 0.418 + 0.28 * Float(i)
            turned([x, y, 0], [diameter, 0.28, diameter], .towerBand, i.isMultiple(of: 2) ? .porcelain : .blue)
            diameter *= 0.924
        }
        box([x, 0.452, 0.338], [0.165, 0.35, 0.045], .graphite, radius: 0.02)
        box([x, 0.446, 0.364], [0.115, 0.32, 0.014], .wood, radius: 0.006)
        ball([x - 0.033, 0.44, 0.38], [0.026, 0.026, 0.026], .brass)
        let front = simd_quatf(angle: .pi / 2, axis: [1, 0, 0])
        for i in 0 ..< 3 {
            let y = 0.81 + 0.32 * Float(i)
            let z = 0.36 - (y - 0.27) * 0.086
            turned([x, y, z], [0.126, 0.044, 0.142], .machinedDisc, .graphite, rotation: front)
            turned([x, y, z + 0.023], [0.086, 0.012, 0.103], .machinedDisc, .sky, rotation: front)
        }
        turned([x, 1.744, 0], [0.796, 0.132, 0.796], .gallery, .graphite)
        turned([x, 1.976, 0], [0.39, 0.332, 0.39], .machinedDisc, .gold)
        for i in 0 ..< 8 {
            let a = Float(i) * .pi / 4
            let radial = V3(cos(a), 0, sin(a))
            cylinder(V3(x, 1.895, 0) + 0.361 * radial, radius: 0.01, height: 0.17, .slate)
            cylinder(V3(x, 1.976, 0) + 0.199 * radial, radius: 0.016, height: 0.332, .graphite)
        }
        turned([x, 1.98, 0], [0.752, 0.026, 0.752], .fineRim, .graphite)
        turned([x, 2.218, 0], [0.591, 0.152, 0.591], .lanternRoof, .graphite)
        cylinder([x, 2.338, 0], radius: 0.018, height: 0.088, .brass)
        ball([x, 2.376, 0], [0.048, 0.048, 0.048], .brass)
    }

    private mutating func phone(at origin: V3, tilt: simd_quatf) {
        func point(_ x: Float, _ y: Float, _ z: Float) -> V3 {
            origin + tilt.act([x, y - 0.275, z])
        }
        let face = tilt * simd_quatf(angle: .pi / 2, axis: [1, 0, 0])
        box(point(0, 0, -0.04), [1.16, 0.55, 0.082], .aluminum, radius: 0.039, rotation: tilt)
        box(point(0, 0, 0.003), [1.125, 0.518, 0.024], .ink, radius: 0.011, rotation: tilt)
        box(point(0, 0, 0.016), [1.067, 0.468, 0.011], .graphite, radius: 0.005, rotation: tilt)
        box(point(0.487, 0, 0.024), [0.055, 0.155, 0.017], .ink, radius: 0.008, rotation: tilt)
        for sign: Float in [-1, 1] {
            box(point(0.22 + sign * 0.074, -0.276, -0.042), [0.11, 0.016, 0.027], .slate, radius: 0.007, rotation: tilt)
            let lens = point(0.43, 0.085 + sign * 0.089, -0.092)
            turned(lens, [0.16, 0.048, 0.16], .machinedDisc, .ink, rotation: face)
            turned(lens - V3(0, 0, 0.024), [0.111, 0.012, 0.111], .machinedDisc, .glass, rotation: face)
        }
        turned(point(0, 0, 0.024), [0.4, 0.011, 0.4], .fineRim, .silver, rotation: face)
        for i in 0 ..< 16 {
            let a = Float(i) * .pi / 8
            let tick: Float = i.isMultiple(of: 4) ? 0.129 : 0.156
            rod(point(tick * cos(a), tick * sin(a), 0.028),
                point(0.18 * cos(a), 0.18 * sin(a), 0.028), radius: 0.006, .porcelain)
        }
        // The level in the display stays horizontal as the phone tilts.
        let dial = point(0, 0, 0.037)
        rod(dial - V3(0.119, 0, 0), dial + V3(0.119, 0, 0), radius: 0.011, .gold)
        ball(dial, [0.052, 0.052, 0.025], .gold)
    }
}

private extension SceneProfile {
    static let torchSleeve = SceneProfile([
        [0, 0.97], [0.02, 1], [0.11, 1], [0.13, 0.95], [0.21, 0.95], [0.24, 0.89],
        [0.86, 0.89], [0.88, 0.94], [0.92, 0.94], [0.94, 0.89], [0.99, 0.89], [1, 0.84],
        [1, 0.71], [0.98, 0.68], [0.02, 0.68], [0, 0.71]
    ], hollow: true)
    static let lampHead = SceneProfile([
        [0, 0.98], [0.03, 1], [0.18, 1], [0.2, 0.96], [0.23, 0.96], [0.25, 1], [0.31, 1],
        [0.34, 0.95], [0.38, 0.95], [0.41, 0.97], [0.45, 0.97], [0.49, 0.93],
        [0.79, 0.72], [0.83, 0.69], [0.95, 0.69], [1, 0.65], [1, 0.5], [0.67, 0.5],
        [0.25, 0.82], [0.07, 0.9], [0, 0.91]
    ], hollow: true)
    static let reflector = SceneProfile([
        [0, 1], [0.14, 0.97], [0.52, 0.81], [0.78, 0.61], [1, 0.43],
        [1, 0.24], [0.93, 0.28], [0.82, 0.46], [0.62, 0.65], [0.33, 0.82], [0, 0.94]
    ], hollow: true)
    static let lens = SceneProfile([
        [0, 0], [0.04, 0.42], [0.16, 0.78], [0.33, 0.97], [0.46, 1], [0.79, 1], [0.93, 0.69], [1, 0]
    ])
}

extension SceneDrawing {
    /// The bezel and the tail cap clear their seats before the reflector and cell slide out.
    mutating func flashlight(_ t: Float) {
        func travel(_ start: Float, _ end: Float) -> Float {
            let u = min(1, max(0, (t - start) / (end - start)))
            return u * u * (3 - 2 * u)
        }
        let axis = simd_quatf(angle: -.pi / 2, axis: [0, 0, 1])
        // The rear opens first. Then the parts of the lamp come off the front.
        let cap: Float = 0.576 + 1.45 * travel(0, 0.385)
        let twist = travel(0, 0.16)
        let cell: Float = 1.115 * travel(0.135, 0.5)
        let lens: Float = -1.084 - 1.01 * travel(0.5, 0.88)
        let reflector: Float = -0.773 - 0.51 * travel(0.6, 0.97)
        let body = V3(-0.018, 1.35, 0)
        turned(body, [0.7, 1.004, 0.7], .torchSleeve, .graphite, rotation: axis)
        turned([-0.349, 1.35, 0], [0.683, 0.044, 0.683], .fineRim, .brass, rotation: axis)
        for i in 0 ..< 14 {
            let a = Float(i) * .pi / 7
            let q = simd_quatf(angle: a, axis: [1, 0, 0])
            let grip = V3(0.036, 1.35, 0) + q.act([0, 0.317, 0])
            box(grip, [0.555, 0.032, 0.059], .rubber, radius: 0.015, rotation: q)
        }
        turned([-0.328, 1.691, 0], [0.231, 0.091, 0.231], .machinedDisc, .ink)
        turned([-0.328, 1.746, 0], [0.161, 0.043, 0.161], .machinedDisc, .amber)
        let seal = -1.045 - 0.76 * travel(0.55, 0.93)
        lampOptics(lens: lens, seal: seal, reflector: reflector, axis: axis)
        torchBattery(cell: cell, cap: cap, twist: twist, axis: axis)
        contact([0, 0.806, 0], width: 1.49, depth: 0.83, strength: 0.23)
        for x in [lens, seal, reflector, cell, cap] {
            contact([x, 0.806, 0], width: 0.77, depth: 1, strength: 0.22)
        }
    }

    private mutating func lampOptics(lens: Float, seal: Float, reflector: Float, axis: simd_quatf) {
        func head(_ offset: Float) -> V3 { [reflector + offset, 1.35, 0] }
        turned(head(0), [1.051, 0.506, 1.051], .lampHead, .graphite, rotation: axis)
        for i in 0 ..< 3 {
            let diameter = 0.976 - Float(i) * 0.072
            turned(head(0.017 + 0.049 * Float(i)), [diameter, 0.027, diameter], .fineRim, .slate, rotation: axis)
        }
        turned(head(-0.109), [0.951, 0.288, 0.951], .reflector, .aluminum, rotation: axis)
        turned(head(0.062), [0.46, 0.057, 0.46], .machinedDisc, .brass, rotation: axis)
        turned(head(0.019), [0.217, 0.063, 0.217], .machinedDisc, .gold, rotation: axis)
        turned(head(0.248), [0.411, 0.033, 0.411], .machinedDisc, .rubber, rotation: axis)
        turned(head(0.287), [0.17, 0.051, 0.17], .machinedDisc, .brass, rotation: axis)
        turned([lens, 1.35, 0], [1.064, 0.116, 1.064], .wideRim, .ink, rotation: axis)
        turned([lens - 0.044, 1.35, 0], [1.005, 0.042, 1.005], .fineRim, .aluminum, rotation: axis)
        turned([lens - 0.008, 1.35, 0], [0.889, 0.118, 0.889], .lens, .glass, rotation: axis)
        turned([seal, 1.35, 0], [0.924, 0.042, 0.924], .fineRim, .rubber, rotation: axis)
    }

    private mutating func torchBattery(cell: Float, cap: Float, twist: Float, axis: simd_quatf) {
        func center(_ x: Float) -> V3 { [x, 1.35, 0] }
        // The cell has a radius of 0.21. The narrowest part of the sleeve has a radius of 0.238.
        cylinder(center(cell), radius: 0.21, height: 0.84, .blue, rotation: axis)
        cylinder(center(cell - 0.336), radius: 0.213, height: 0.156, .gold, rotation: axis)
        // Put both polarity marks on the wrapper. They remain inside the sleeve during travel.
        for side: Float in [-1, 1] {
            let p = center(cell + side * 0.325) + [0, 0.042, 0.206]
            let face = simd_quatf(angle: -0.2, axis: [1, 0, 0])
            let tint: SceneTint = side < 0 ? .ink : .porcelain
            box(p, [0.105, 0.025, 0.012], tint, rotation: face)
            if side < 0 {
                box(p + [0, 0, 0.002], [0.025, 0.105, 0.012], tint, rotation: face)
            }
        }
        for end: Float in [-0.419, 0.419] {
            turned(center(cell + end), [0.411, 0.025, 0.411], .machinedDisc, .aluminum, rotation: axis)
        }
        turned(center(cell - 0.446), [0.159, 0.03, 0.159], .machinedDisc, .brass, rotation: axis)
        turned(center(cell + 0.432), [0.267, 0.012, 0.267], .machinedDisc, .silver, rotation: axis)

        turned(center(cap - 0.035), [0.685, 0.114, 0.685], .wideRim, .graphite, rotation: axis)
        turned(center(cap + 0.046), [0.685, 0.092, 0.685], .machinedDisc, .graphite, rotation: axis)
        turned(center(cap + 0.094), [0.526, 0.024, 0.526], .machinedDisc, .rubber, rotation: axis)
        turned(center(cap - 0.012), [0.407, 0.034, 0.407], .machinedDisc, .brass, rotation: axis)
        for i in 0 ..< 12 {
            let a = Float(i) * .pi / 6 + twist * .pi
            let q = simd_quatf(angle: a, axis: [1, 0, 0])
            box(center(cap) + q.act([0, 0.342, 0]), [0.122, 0.027, 0.044],
                i == 0 ? .gold : .slate, radius: 0.012, rotation: q)
        }

        // The spring expands against the negative terminal until it reaches its free length.
        let base = cap - 0.029
        let length = min(0.238, base - (cell + 0.438))
        func coil(_ i: Int) -> V3 {
            let f = Float(i) / 36
            let a = (6 * f + twist) * .pi
            let r: Float = 0.115 - 0.032 * f
            return [base - length * f, 1.35 + r * cos(a), r * sin(a)]
        }
        for i in 0 ..< 36 {
            rod(coil(i), coil(i + 1), radius: 0.012, .brass)
        }
    }
}

private extension SceneProfile {
    static let compassCase = SceneProfile([
        [0, 0.8], [0.04, 0.88], [0.15, 0.95], [0.28, 0.984], [0.38, 1], [0.74, 1],
        [0.78, 0.969], [0.84, 0.969], [0.88, 0.99], [0.96, 0.99], [1, 0.97]
    ])
    static let needle = SceneProfile([
        [0, 0.43], [0.18, 0.77], [0.31, 1], [0.38, 0.94], [0.92, 0.15], [1, 0]
    ])
}

extension SceneDrawing {
    mutating func compass(_ t: Float) {
        // Pause with the case one quarter turn away from the stationary pointer.
        let quarter = min(1, 2 * t)
        let remainder = max(0, 2 * t - 1)
        let turn: Float = .pi * (0.5 * quarter * quarter * (3 - 2 * quarter)
                                 + 0.25 * remainder * remainder * (3 - 2 * remainder))
        let axis: V3 = [0, 1, 0]
        let rotation = simd_quatf(angle: turn, axis: axis)
        contact([0, 0.153, 0], width: 2.92, depth: 2.92, strength: 0.49)
        turned([0, 0.317, 0], [2.39, 0.324, 2.39], .compassCase, .graphite)
        turned([0, 0.489, 0], [2.34, 0.112, 2.34], .fineRim, .aluminum)
        turned([0, 0.504, 0], [2.203, 0.083, 2.203], .fineRim, .brass)
        cylinder([0, 0.502, 0], radius: 1.047, height: 0.062, .porcelain)
        turned([0, 0.535, 0], [1.661, 0.01, 1.661], .fineRim, .silver)
        box(rotation.act([0, 0.337, 1.21]), [0.32, 0.193, 0.274], .amber, radius: 0.066, rotation: rotation)
        turned(rotation.act([0, 0.337, 1.483]), [0.484, 0.078, 0.45], .wideRim, .brass, rotation: rotation)

        for i in 0 ..< 60 {
            let q = simd_quatf(angle: turn + Float(i) * .pi / 30, axis: axis)
            let quadrant = i.isMultiple(of: 15)
            let major = i.isMultiple(of: 5)
            let length: Float = quadrant ? 0.216 : major ? 0.145 : 0.077
            let width: Float = quadrant ? 0.054 : major ? 0.032 : 0.015
            let color: SceneTint = i == 0 ? .amber : major ? .ink : .slate
            box(q.act([0, 0.545, -1.017 + length / 2]), [width, 0.016, length], color, rotation: q)
            if major {
                box(q.act([0, 0.364, -1.193]), [0.094, 0.14, 0.039], .rubber, radius: 0.014, rotation: q)
            }
        }
        for i in 0 ..< 8 {
            let q = simd_quatf(angle: turn + Float(i) * .pi / 4, axis: axis)
            let length: Float = i.isMultiple(of: 2) ? 0.7 : 0.511
            let face = q * simd_quatf(angle: -.pi / 2, axis: [1, 0, 0])
            turned(q.act([0, 0.545, -length / 2]), [0.115, length, 0.019], .needle, .silver, rotation: face)
        }

        // The two rails mark the case reference. The needle starts between them.
        for side: Float in [-1, 1] {
            box(rotation.act([0.158 * side, 0.56, -0.488]), [0.037, 0.023, 0.536],
                .teal, radius: 0.01, rotation: rotation)
            let tip = rotation * simd_quatf(angle: side * 0.78, axis: axis)
            box(rotation.act([0.085 * side, 0.56, -0.819]), [0.037, 0.023, 0.207],
                .teal, radius: 0.01, rotation: tip)
        }

        // Both halves of the needle, the axle and the north reference stay in world space.
        for side: Float in [-1, 1] {
            let q = simd_quatf(angle: side * .pi / 2, axis: [1, 0, 0])
            let color: SceneTint = side < 0 ? .amber : .ink
            turned([0, 0.636, 0.419 * side], [0.284, 0.839, 0.094], .needle, color, rotation: q)
            rod([0, 0.683, 0.208 * side], [0, 0.646, 0.735 * side], radius: 0.011, .porcelain)
        }
        cylinder([0, 0.606, 0], radius: 0.122, height: 0.143, .graphite)
        turned([0, 0.688, 0], [0.288, 0.095, 0.288], .machinedDisc, .brass)
        turned([0, 0.743, 0], [0.144, 0.035, 0.144], .machinedDisc, .ink)
        for x: Float in [-0.092, 0.092] {
            rod([x, 0.546, -1.249], [x, 0.546, -1.506], radius: 0.024, .slate)
        }
        rod([-0.092, 0.546, -1.506], [0.092, 0.546, -1.249], radius: 0.024, .slate)
    }
}

private extension SceneProfile {
    static let cartridgeEnd = SceneProfile([
        [0, 0.93], [0.085, 1], [0.36, 1], [0.41, 0.96], [0.53, 0.96], [0.57, 0.99],
        [0.67, 0.99], [0.75, 0.94], [0.88, 0.7], [1, 0.39], [1, 0.27], [0.69, 0.27],
        [0.55, 0.63], [0.45, 0.85], [0, 0.85]
    ], hollow: true)
    static let cartridgePort = SceneProfile([
        [0, 1], [0.18, 1], [0.23, 0.92], [0.39, 0.92], [0.45, 1], [0.54, 1], [0.59, 0.92],
        [0.76, 0.92], [0.82, 1], [0.91, 1], [1, 0.94], [1, 0.78], [0, 0.78]
    ], hollow: true)
    static let dropTip = SceneProfile([[0, 1], [0.31, 0.81], [0.68, 0.44], [1, 0]])
    static let catchBowl = SceneProfile([
        [0, 0.66], [0.12, 0.78], [0.71, 0.96], [0.9, 1], [1, 0.98], [1, 0.91],
        [0.72, 0.87], [0.18, 0.7], [0.18, 0]
    ])
}

extension SceneDrawing {
    /// A section through the housing exposes the layers. No change in color indicates water quality.
    mutating func filter(_ t: Float) {
        contact([0, -0.19, 0], width: 1.26, depth: 1.08, strength: 0.42)
        for side: Float in [-1, 1] {
            let q = simd_quatf(angle: side > 0 ? 0 : .pi, axis: [1, 0, 0])
            turned([0, 1.4 + side * 0.767, 0], [1.56, 0.222, 1.56], .cartridgeEnd, .graphite, rotation: q)
            turned([0, 1.4 + side * 0.76, 0], [1.525, 0.032, 1.525], .fineRim, .brass)
            turned([0, 1.4 + side * 0.987, 0], [0.538, 0.218, 0.538], .cartridgePort, .aluminum, rotation: q)
            turned([0, 1.4 + side * 0.644, 0], [1.461, 0.047, 1.461], .fineRim, .rubber)
        }
        // The rear half of the shell follows the same circular seats as the end caps.
        for i in 0 ..< 12 {
            let q = simd_quatf(angle: (Float(i) - 5.5) * .pi / 12, axis: [0, 1, 0])
            box(q.act([0, 1.4, -0.677]), [0.19, 1.31, 0.081], .slate, radius: 0.008, rotation: q)
        }
        for side: Float in [-1, 1] {
            box([side * 0.671, 1.4, 0.008], [0.091, 1.29, 0.032], .aluminum, radius: 0.013)
        }
        filterLayers()

        // Keep the outlet clear. Each drop meets the same surface that carries its ripple.
        turned([0, -0.085, 0], [0.97, 0.21, 0.97], .catchBowl, .aluminum)
        let floor: Float = -0.15
        let firstImpact: Float = 0.607
        let interval: Float = 0.078
        let depth = 0.077 + 0.039 * min(1, max(0, (t - firstImpact) / (4 * interval)))
        let surface = floor + depth
        cylinder([0, floor + depth / 2, 0], radius: 0.376, height: depth, .blue)
        for i in 0 ..< 5 {
            let phase = (t - Float(i) * interval) / firstImpact
            let f = min(1, max(0, phase))
            let start: Float = i.isMultiple(of: 2) ? 2.641 : 2.731
            let y = start + (surface + 0.057 - start) * f
            // Keep the drops in each open port. Spread them across the exposed face only inside the chamber.
            let u = min(1, max(0, (0.711 - abs(y - 1.4)) / 0.218))
            let spread = u * u * (3 - 2 * u)
            let x = (0.059 + 0.155 * spread) * Float(i - 2)
            let z: Float = (i.isMultiple(of: 2) ? 0.056 : -0.056) + 0.235 * spread
            let impact = min(1, max(0, (phase - 1) * 6))
            let height = 1 - 0.98 * min(1, impact * 4)
            group(visible: impact < 0.25) { drawing in
                drawing.ball([x, y - 0.057 * (1 - height), z], [0.107, 0.114 * height, 0.107], .blue)
                drawing.turned([x, y - 0.057 + 0.116 * height, z], [0.101, 0.083 * height, 0.101], .dropTip, .blue)
            }
            let diameter = 0.115 + impact * 0.369
            group(visible: impact > 0 && impact < 1) { drawing in
                drawing.turned([x, surface + 0.003, z], [diameter, 0.015 - 0.013 * impact, diameter],
                               .fineRim, .sky)
            }
        }
    }

    private mutating func filterLayers() {
        for row in 0 ..< 2 {
            for i in 0 ..< 7 {
                let x = Float(i - 3) * 0.17 + (row == 0 ? 0.018 : -0.018)
                let ripple = sin(Float(i * 3 + row * 8))
                let q = simd_quatf(angle: ripple * 0.36, axis: [0, 0, 1])
                let width: Float = 0.173 + ripple * 0.021
                ball([x, 1.725 + 0.193 * Float(row), -0.112], [width, 0.2, 0.359],
                     i.isMultiple(of: 3) ? .silver : .porcelain, rotation: q)
                box([x, 0.879 + 0.19 * Float(row), -0.119], [width, 0.181, 0.332],
                    i.isMultiple(of: 3) ? .slate : .graphite, radius: 0.052, rotation: q)
            }
        }
        for i in 0 ..< 14 {
            let a: Float = i.isMultiple(of: 2) ? 0.54 : -0.54
            let q = simd_quatf(angle: a, axis: [0, 1, 0])
            box([Float(i) * 0.087 - 0.5655, 1.4, -0.082], [0.037, 0.403, 0.185], .sand, radius: 0.009, rotation: q)
        }
        for side: Float in [-1, 1] {
            let y = 1.4 + side * 0.216
            box([0, y, -0.125], [1.268, 0.034, 0.369], .aluminum, radius: 0.011)
            box([0, y, 0.063], [1.252, 0.019, 0.013], .brass, radius: 0.006)
        }
    }
}
