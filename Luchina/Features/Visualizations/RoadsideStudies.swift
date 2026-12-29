#if DEBUG
import Foundation
import simd

private let across = V3(1, 0, 0)
private let up = V3(0, 1, 0)
private let front = V3(0, 0, 1)

extension SceneDrawing {
    /// Two lanes. Traffic keeps moving on the far side. A warning can be given only when possible.
    mutating func crashPerimeter(_ t: Float, alternate: Bool) {
        incidentRoad()
        let flash = sin(t * .pi * 5)
        let warn = phase(t, 0.24, 0.53)
        incidentCar([0.23, 0, 0.42], .teal, lights: flash > 0 && t > 0.04)
        incidentCar([-1.56 + 3.09 * phase(t, 0, 1), 0, -0.56], .silver)
        incidentCar([1.479, 0, 0.62], .clay, lights: flash > 0 && t > 0.04)
        for i in 0 ..< 3 {
            let c = V3(0.914 + Float(i) * 0.092, 0.016, 0.704 + sin(Float(i)) * 0.197)
            ball(c, [0.346, 0.022, 0.165], .ink)
            let a = c + V3(0.187, 0.001, 0.202)
            rod(a, a + [0.044, 0, 0.043], radius: 0.015, .porcelain)
            rod(a + [0.097, 0, -0.047], a + [0.109, 0, 0.027], radius: 0.016, .sky)
        }
        let observer = V3(-1.724 + (alternate ? 0 : 1.526 * phase(t, 0.529, 0.94)), 0, 1.327)
        fieldMarker(observer)
        group(visible: !alternate && warn > 0) { d in
            d.warningTriangle([-1.575, 0.012 + 0.27 * (1 - warn), 0.65])
        }
        group(visible: alternate) { d in
            d.incidentFire([0.701, 0.339, 0.48], t)
        }
    }

    /// Separate engine cutaways. Each shaft coasts to rest before the kit is opened.
    mutating func crashIgnition(_ t: Float, alternate: Bool) {
        box([0, -0.055, 0], [3.45, 0.11, 2.135], .sand, radius: 0.046)
        contact([0, -0.11, 0], width: 3.72, depth: 2.4)
        for side: Float in [-1, 1] {
            let stop: Float = side < 0 ? 0.36 : 0.565
            let u = min(1, t / stop)
            let spindle = V3(side * 0.807, 0.364, -0.16)
            box(spindle - front * 0.297, [1.202, 0.728, 0.58], .slate, radius: 0.058)
            for y: Float in [0.123, 0.255, 0.387, 0.519] {
                box([spindle.x, y, -0.452], [1.284, 0.053, 0.587], .aluminum, radius: 0.015)
            }
            for i in 0 ..< 3 {
                let a = Float(i) * .pi * 2 / 3 + 6.281 * (2 * u - u * u)
                let q = simd_quatf(angle: a, axis: front)
                box(spindle + q.act(up * 0.17), [0.111, 0.294, 0.053], i == 0 ? .gold : .silver,
                    radius: 0.026, rotation: q)
            }
            cylinder(spindle, radius: 0.084, height: 0.159, .graphite, rotation: simd_quatf(angle: .pi / 2, axis: across))
            let switchPoint = spindle + V3(0.439, 0.078, 0)
            box(switchPoint, [0.189, 0.371, 0.082], .ink, radius: 0.04)
            let off = phase(t, stop - 0.235, stop - 0.095)
            ball(switchPoint + [0, 0.092 - 0.184 * off, 0.067], [0.146, 0.153, 0.1], .amber)
            contact([spindle.x, 0, -0.443], width: 1.39, depth: 0.94)
        }
        // A fixed no-smoking symbol remains visible in both examples.
        let p = V3(-0.997, 0.033, 0.643)
        cylinder(p, radius: 0.363, height: 0.064, .porcelain)
        box(p + [0, 0.046, 0.046], [0.406, 0.029, 0.063], .graphite, radius: 0.012)
        box(p + [0.164, 0.048, 0.046], [0.088, 0.036, 0.065], .wood, radius: 0.013)
        rod(p + [-0.185, 0.042, 0], p + [-0.143, 0.042, -0.147], radius: 0.018, .slate)
        rod(p + [-0.212, 0.09, -0.202], p + [0.212, 0.09, 0.202], radius: 0.036, .clay)
        group(visible: !alternate) { d in
            let hinge = V3(0.602, 0.184, 0.286)
            d.box([0.602, 0.084, 0.606], [1.191, 0.168, 0.69], .teal, radius: 0.043)
            let q = simd_quatf(angle: -1.601 * phase(t, 0.568, 0.81), axis: across)
            d.box(hinge + q.act([0, 0.027, 0.332]), [1.191, 0.065, 0.675], .teal, radius: 0.029, rotation: q)
            for size: V3 in [[0.366, 0.02, 0.1], [0.1, 0.02, 0.366]] {
                d.box(hinge + q.act([0, 0.064, 0.332]), size, .porcelain, radius: 0.009, rotation: q)
            }
            for side: Float in [-1, 1] {
                let lift = phase(t, 0.789, 0.974)
                let palm = V3(0.602 + side * (0.238 + 0.113 * lift), 0.18 + lift * 0.36, 0.694)
                d.box(palm, [0.263, 0.027, 0.243], .sky, radius: 0.012)
                for k in 0 ..< 4 {
                    let x = (Float(k) - 1.5) * 0.064
                    d.rod(palm + [x, 0, -0.095], palm + [x, 0, -0.282 + 0.281 * abs(x)], radius: 0.029, .sky)
                }
                d.rod(palm - across * (side * 0.108), palm + [-side * 0.19, 0, -0.136], radius: 0.03, .sky)
            }
        }
    }

    /// A model report uses the same horizontal direction and vehicle count as the road.
    mutating func crashReport(_ t: Float, alternate: Bool) {
        incidentRoad()
        let direction: Float = alternate ? -1 : 1
        let count = alternate ? 3 : 2
        let pin = V3(-1.635, 0.17, -0.459)
        rod(pin - up * 0.17, pin + up * 0.191, radius: 0.038, .ink)
        ball(pin + up * 0.281, V3(repeating: 0.266), .amber)
        for i in 0 ..< 3 {
            group(visible: i < count) { d in
                d.incidentCar([Float(i) * 1.301 - 0.929, 0, 0.211], i == 0 ? .teal : .silver)
                let stamp = phase(t, 0.49 + 0.124 * Float(i), 0.669 + 0.124 * Float(i))
                d.box([0.721 + 0.273 * Float(i), 0.071 + 0.172 * stamp, 1.252],
                      [0.186, 0.137, 0.27], .sky, radius: 0.042)
            }
        }
        roadArrow([0.434, 0.042, -0.562], sign: direction, length: 1.224)
        box([0, 0.072, 1.241], [3.285, 0.144, 0.619], .ink, radius: 0.07)
        box([0, 0.15, 1.241], [3.092, 0.014, 0.51], .porcelain, radius: 0.006)
        let arrival = phase(t, 0.08, 0.318)
        ball([-1.191, 0.047 + 0.164 * arrival, 1.241], V3(repeating: 0.202), .amber)
        let tip = phase(t, 0.29, 0.56)
        roadArrow([-0.27, 0.073 + 0.129 * tip, 1.241], sign: direction, length: 0.701)
    }

    /// Two independent conditions. A possible fire changes the cabin only.
    mutating func crashCabin(_ t: Float, alternate: Bool) {
        box([0, -0.049, 0], [3.511, 0.098, 1.814], .slate, radius: 0.047)
        contact([0, -0.098, 0], width: 3.69, depth: 2.04)
        let open = phase(t, 0.04, 0.65)
        let pivot = V3(-0.123, 0.338, 0.374)
        let frame = simd_quatf(angle: 1.212 * open, axis: up)
        box([-0.637, 0.215, -0.101], [1.886, 0.292, 0.95], .blue, radius: 0.09)
        for x: Float in [-1.231, -0.031] {
            for z: Float in [-0.526, 0.326] {
                cylinder([x, 0.224, z], radius: 0.224, height: 0.16, .rubber, rotation: quarterAxle)
                cylinder([x, 0.224, z + 0.045], radius: 0.113, height: 0.163, .silver, rotation: quarterAxle)
            }
        }
        box([-0.619, 1.37, -0.088], [1.305, 0.073, 0.981], .blue, radius: 0.035)
        for x: Float in [-1.215, -0.066] {
            for z: Float in [-0.52, 0.326] {
                rod([x, 0.33, z], [x, 1.36, z], radius: 0.047, .blue)
            }
        }
        box(pivot + frame.act([-0.48, 0.247, 0]), [0.968, 0.495, 0.057], .blue, radius: 0.025, rotation: frame)
        box(pivot + frame.act([-0.793, 0.421, 0.039]), [0.167, 0.037, 0.046], .silver, radius: 0.015, rotation: frame)
        box([-0.874, 0.702, -0.064], [0.176, 0.693, 0.461], .graphite, radius: 0.07)
        box([-0.636, 0.43, -0.064], [0.492, 0.142, 0.461], .graphite, radius: 0.049)
        ball([-0.64, 0.748, -0.038], [0.351, 0.546, 0.347], .teal)
        ball([-0.635, 1.105, -0.042], [0.306, 0.358, 0.31], .skin)
        rod([-0.759, 0.93, 0.133], [-0.506, 0.577, 0.147], radius: 0.032, .ink)
        group(visible: alternate) { d in d.incidentFire([0.112, 0.366, 0.014], t) }
        // The helmet belongs to a separate rider, with the strap still in place.
        let face = V3(1.087, 0.78, 0.003)
        ball([1.087, 0.274, 0], [0.955, 0.537, 0.61], .fabric)
        cylinder([face.x, 0.483, face.z], radius: 0.152, height: 0.273, .skin)
        ball(face, [0.522, 0.603, 0.53], .skin)
        ball(face + up * 0.116, [0.669, 0.639, 0.663], .amber)
        box(face + [0, 0.075, 0.277], [0.573, 0.206, 0.14], .ink, radius: 0.058)
        for side: Float in [-1, 1] {
            let joint = face + V3(0.284 * side, 0.012, 0.11)
            ball(joint, V3(repeating: 0.112), .silver)
            rod(joint, face + [0.095 * side, -0.255, 0.12], radius: 0.03, .rubber)
        }
    }
}

private let quarterAxle = simd_quatf(angle: .pi / 2, axis: across)
private extension SceneDrawing {

    mutating func incidentRoad() {
        box([0, -0.072, 0], [4.638, 0.1, 3.194], .sand, radius: 0.046)
        box([0, -0.011, -0.04], [4.628, 0.022, 2.184], .slate, radius: 0.009)
        box([0, -0.011, 1.326], [4.628, 0.022, 0.546], .sand)
        box([0, -0.011, -1.364], [4.628, 0.022, 0.464], .sand)
        for marker in -3 ... 3 {
            box([Float(marker) * 0.665, 0.005, -0.064], [0.423, 0.01, 0.04], .porcelain, radius: 0.004)
        }
        for z: Float in [-1.078, 0.979] {
            box([0, 0.006, z], [4.595, 0.012, 0.032], .porcelain)
        }
        contact([0, -0.122, 0], width: 4.862, depth: 3.508)
    }

    mutating func roadArrow(_ center: V3, sign: Float, length: Float) {
        let tip = center + across * (length * sign / 2)
        rod(center - across * (length * sign / 2), tip, radius: 0.039, .blue)
        for side: Float in [-1, 1] {
            rod(tip, tip + [-0.182 * sign, 0, side * 0.139], radius: 0.039, .blue)
        }
    }
}

extension SceneDrawing {
    mutating func incidentCar(_ origin: V3, _ tint: SceneTint, lights: Bool = false) {
        box(origin + up * 0.232, [1.169, 0.255, 0.601], tint, radius: 0.074)
        box(origin + [-0.041, 0.414, 0], [0.69, 0.217, 0.543], .graphite, radius: 0.087)
        box(origin + [-0.037, 0.516, 0], [0.606, 0.057, 0.556], tint, radius: 0.028)
        for side: Float in [-1, 1] {
            for end: Float in [-1, 1] {
                let axle = origin + V3(0.369 * end, 0.13, side * 0.282)
                cylinder(axle, radius: 0.13, height: 0.102, .rubber, rotation: quarterAxle)
                cylinder(axle + front * (side * 0.048), radius: 0.073, height: 0.021, .silver, rotation: quarterAxle)
                let lamp = origin + V3(0.582 * end, 0.255, 0.224 * side)
                box(lamp, [0.034, 0.071, 0.115], end < 0 ? .clay : .porcelain, radius: 0.016)
                group(visible: lights) { $0.ball(lamp, [0.124, 0.153, 0.166], .gold) }
            }
            box(origin + [0, 0.433, side * 0.27], [0.038, 0.18, 0.023], tint, radius: 0.01)
        }
    }

    private mutating func warningTriangle(_ foot: V3) {
        let top = foot + up * 0.412
        for sign: Float in [-1, 1] {
            let p = foot + across * (0.236 * sign)
            rod(top, p, radius: 0.031, .amber)
            rod(foot, p, radius: 0.031, .amber)
            rod(p - front * 0.081, p + front * 0.081, radius: 0.02, .ink)
        }
    }

    mutating func incidentFire(_ base: V3, _ t: Float) {
        for i in -1 ... 1 {
            let h = 0.104 + phase(t, 0.02, 0.68) * (0.511 + 0.066 * sin(18 * t + Float(i)))
            let root = base + across * (Float(i) * 0.131)
            ball(root + up * (h / 2), [0.213, h, 0.237], i == 0 ? .gold : .amber)
        }
    }

    private mutating func roadsideFigure(_ pos: V3, _ color: SceneTint) {
        for side: Float in [-1, 1] {
            let foot = pos + across * (side * 0.061)
            rod(foot + up * 0.018, foot + up * 0.223, radius: 0.044, .graphite)
            ball(foot + [0, 0.029, -0.018], [0.096, 0.058, 0.128], .ink)
            rod(foot + up * 0.375, foot + [side * 0.074, 0.215, 0], radius: 0.034, color)
        }
        ball(pos + up * 0.297, [0.229, 0.282, 0.167], color)
        ball(pos + up * 0.519, [0.161, 0.196, 0.167], .skin)
        ball(pos + up * 0.583, [0.17, 0.084, 0.176], .graphite)
    }
}

extension SceneDrawing {
    /// The moving focus stops short. No scene uses a working model of the object.
    mutating func fieldStop(_ t: Float) {
        fieldTerrain()
        roadsideFigure([-1.253, 0, 0.018], .teal)
        let cue = phase(t, 0.05, 0.579)
        let x = 0.974 - 1.742 * cue
        // A line of sight, not a route across the ground.
        let start = V3(-1.151, 0.512, 0)
        let focus = V3(x, 0.238 + 0.198 * cue, -0.237 + 0.234 * cue)
        rod(start, focus, radius: 0.013, .porcelain)
        let show = phase(t, 0.348, 0.853)
        stopMark(V3(-0.765, 0.036 + show * 0.45, 0), size: 0.268)
        fieldObject([1.129, 0, -0.271])
    }

    /// The call is represented by an expanding voice cue. All four feet are fixed.
    mutating func fieldVoice(_ t: Float) {
        box([0, 0.045, 0], [4.276, 0.09, 1.992], .sand, radius: 0.038)
        contact([0, 0, 0], width: 4.54, depth: 2.191)
        for side: Float in [-1, 1] {
            let actor = Mannequin(x: 1.315 * side, yaw: side * -1.27, shirt: side < 0 ? .teal : .blue,
                                  shin: 0.062, thigh: 0.064, lean: 0.043, gaze: 0.056)
            person(actor, reach: 0)
        }
        for i in 0 ..< 3 {
            let u = phase(t, 0.041 + 0.199 * Float(i), 0.521 + 0.193 * Float(i))
            let base = V3(-0.941 + 0.586 * u + 0.295 * Float(i), 2.086, 0.13)
            for k in -3 ..< 3 {
                func point(_ j: Int) -> V3 {
                    let a = Float(j) * 0.235
                    let r = 0.165 + u * (0.155 + 0.098 * Float(i))
                    return base + V3(cos(a) * r, sin(a) * r, 0)
                }
                group(visible: u > 0.012) { d in
                    d.rod(point(k), point(k + 1), radius: 0.026, .amber)
                }
            }
        }
        for x: Float in [-0.57, 0.56] {
            fieldGrass([x, 0.09, 0.581])
        }
    }

    /// The road, sign, wire and observer do not move. An arc scans from a fixed eye point.
    mutating func fieldSurvey(_ t: Float) {
        fieldTerrain()
        box([-1.742, 0.006, 0], [0.686, 0.012, 2.589], .slate)
        for z: Float in [-0.91, -0.224, 0.462, 1.148] {
            box([-1.742, 0.018, z], [0.036, 0.012, 0.331], .porcelain)
        }
        let eye = V3(-0.468, 0.538, 0.734)
        roadsideFigure(eye - up * 0.538, .teal)
        fieldSign([0.514, 0, -0.812])
        fieldObject([1.428, 0, 0.101])
        rod([0.82, 0.161, 0.35], [1.736, 0.129, 0.89], radius: 0.012, .silver)
        let pan = 1.109 - phase(t, 0.03, 0.926) * 2.383
        for i in -1 ... 1 {
            let a = pan + Float(i) * 0.149
            let tip = eye + [sin(a) * 0.921, -0.161, -cos(a) * 0.921]
            rod(eye, tip, radius: 0.012, .gold)
            ball(tip, V3(repeating: 0.046), .amber)
        }
    }

    mutating func fieldRetreat(_ t: Float, alternate: Bool) {
        fieldTerrain()
        fieldObject([1.486, 0, -0.714])
        group(visible: !alternate) { d in
            d.pavedStrip()
        }
        let progress = alternate ? 0 : phase(t, 0.147, 0.886)
        fieldMarker([0.282 - progress * 1.825, alternate ? 0 : 0.028, 0.218])
        roadsideFigure([-1.744, 0, -0.676], .blue)
        let warn = phase(t, 0.11, 0.46)
        stopMark([-1.174, 0.085 + 0.431 * warn, -0.614], size: 0.212)
    }

    /// Summon help from the fixed position by voice. No transmission or rescue path is shown.
    mutating func fieldHelp(_ t: Float) {
        fieldTerrain()
        fieldSign([-0.401, 0, -0.366])
        roadsideFigure([-1.43, 0, 0.203], .blue)
        // A person in the distance. The observer remains on the near side.
        ball([1.32, 0.094, 0.057], [0.493, 0.175, 0.255], .teal)
        ball([1.002, 0.096, 0.057], V3(repeating: 0.186), .skin)
        for side: Float in [-1, 1] {
            rod([1.469, 0.07, 0.057 + side * 0.054], [1.812, 0.058, 0.057 + side * 0.107],
                radius: 0.059, .graphite)
            rod([1.221, 0.063, 0.057 + side * 0.093], [1.413, 0.039, 0.057 + side * 0.206],
                radius: 0.04, .fabric)
        }
        stopMark([-0.631, 0.299, 0.424], size: 0.177)
        for i in -2 ... 2 {
            let u = phase(t, 0.051, 0.916)
            let start = V3(-1.578, 0.566, 0.216)
            let end = start + V3(-0.385, 0.273 + Float(i) * 0.147, 0) * u
            rod(start, end, radius: 0.022, .gold)
        }
    }

    mutating func fieldVerge(_ t: Float, alternate: Bool) {
        fieldTerrain()
        pavedStrip()
        group(visible: alternate) { d in d.fieldSign([0.305, 0.027, 0.18]) }
        let drive = phase(t, 0.058, 0.918)
        let end: Float = alternate ? -0.687 : 1.341
        let x = -1.489 + drive * (end + 1.489)
        incidentCar([x, 0.028, 0.205], .blue)
        for i in 0 ... 7 {
            fieldGrass([-1.473 + Float(i) * 0.371, 0, 0.956])
        }
    }

    mutating func fieldBoundaries(_ t: Float) {
        fieldTerrain()
        let base = V3(-1.129, 0, -0.697)
        box(base + [0, 0.388, -0.376], [1.614, 0.776, 0.099], .silver, radius: 0.028)
        for side: Float in [-1, 1] {
            box(base + [side * 0.748, 0.363, 0.034], [0.118, 0.726, 0.912], .slate)
            for j in 0 ..< 3 {
                let y = 0.077 + Float(j) * 0.145
                box(base + [side * (0.48 + 0.066 * Float(j)), y, 0.458],
                    [0.382, 0.144, 0.119], .clay, radius: 0.014)
            }
        }
        for i in 0 ... 3 {
            box(base + [-0.57 + Float(i) * 0.332, 0.778, -0.116], [0.159, 0.091, 0.812],
                .wood, radius: 0.019, rotation: simd_quatf(angle: Float(i) * 0.127, axis: up))
        }
        let origin = V3(1.113, 0, -0.607)
        incidentCar(origin, .sage)
        box(origin + [-0.332, 0.492, 0], [0.537, 0.33, 0.63], .sage, radius: 0.044)
        for k in 0 ..< 6 {
            let a = Float(k) * .pi / 3
            ball([0.984 + 0.337 * cos(a), 0.065, 0.381 + 0.18 * sin(a)], [0.32, 0.153, 0.241], .wood)
        }
        ball([0.984, 0.029, 0.381], [0.548, 0.082, 0.315], .ink)
        fieldObject([-0.611, 0, 0.409])
        roadsideFigure([-1.671, 0, 1.021], .teal)
        // A review overlay grows along the limit. It is not a walking trail.
        for k in 0 ..< 9 {
            let reveal = phase(t, 0.064 + 0.083 * Float(k), 0.273 + 0.083 * Float(k))
            let point = V3(-1.721 + Float(k) * 0.429, 0.021, 0.756)
            group(visible: reveal > 0) { d in
                d.rod(point, point + across * (0.385 * reveal), radius: 0.027, .amber)
            }
        }
    }
}

private extension SceneDrawing {
    mutating func fieldTerrain() {
        box([0, -0.054, 0], [4.257, 0.108, 2.667], .sand, radius: 0.052)
        contact([0, -0.108, 0], width: 4.57, depth: 2.91)
        for x: Float in [-0.879, 1.829, 0.072] {
            fieldGrass([x, 0, -1.104])
            ball([x + 0.126, 0.046, -1.176], [0.171, 0.109, 0.14], .slate)
        }
    }

    mutating func fieldGrass(_ position: V3) {
        for i in -2 ... 2 {
            let r = simd_quatf(angle: Float(i) * 0.315, axis: front)
            ball(position + r.act(up * 0.136), [0.063, 0.324, 0.08], i == 0 ? .teal : .sage, rotation: r)
        }
    }

    mutating func fieldObject(_ p: V3) {
        box(p + up * 0.106, [0.48, 0.209, 0.318], .slate, radius: 0.076,
            rotation: simd_quatf(angle: -0.23, axis: up))
        contact(p, width: 0.633, depth: 0.501)
        warningTriangle(p + [0, 0.281, 0])
    }

    mutating func fieldSign(_ root: V3) {
        rod(root, root + up * 0.755, radius: 0.036, .wood)
        box(root + up * 0.585, [0.543, 0.525, 0.047], .graphite, radius: 0.027)
        warningTriangle(root + [0, 0.376, 0.05])
        rod(root + [0, 0.515, 0.067], root + [0, 0.618, 0.067], radius: 0.022, .porcelain)
        ball(root + [0, 0.448, 0.067], V3(repeating: 0.051), .porcelain)
    }

    mutating func stopMark(_ center: V3, size: Float) {
        cylinder(center, radius: size, height: 0.054, .clay, rotation: quarterAxle)
        box(center + front * 0.033, [size * 1.48, size * 0.371, 0.028], .porcelain, radius: 0.013)
    }

    mutating func pavedStrip() {
        box([0, 0.014, 0.215], [4.251, 0.028, 1.095], .slate, radius: 0.012)
        for z: Float in [-0.238, 0.669] { box([0, 0.035, z], [4.227, 0.014, 0.046], .porcelain) }
    }

    mutating func fieldMarker(_ root: V3) {
        cylinder(root + up * 0.061, radius: 0.19, height: 0.122, .amber)
        cylinder(root + up * 0.129, radius: 0.114, height: 0.026, .porcelain)
        ball(root + up * 0.209, V3(repeating: 0.18), .blue)
    }
}
#endif
