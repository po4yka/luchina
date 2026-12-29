#if DEBUG
import Foundation
import simd

private let fireUp = V3(0, 1, 0)
private let fireFront = V3(0, 0, 1)

extension SceneDrawing {
    /// A plan marker leaves through the clear opening. The hazard is always on the other side.
    private mutating func fireExit(_ t: Float) {
        heatBase(4.34, 2.52)
        for side: Float in [-1, 1] {
            box([0.783, 0.484, 0.26 + side * 0.716], [0.114, 0.968, 0.564], .porcelain, radius: 0.027)
            box([0.783, 0.989, 0.26 + side * 0.716], [0.126, 0.042, 0.582], .slate)
        }
        box([0.783, 0.011, 0.26], [0.122, 0.022, 0.87], .brass)
        let x = 0.018 + 1.804 * phase(t, 0, 0.94)
        heatPawn([x, 0.022, 0.26], .teal)
        box([0.91, 0.011, 0.26], [2.34, 0.022, 0.652], .bone)
        for side: Float in [-1, 1] {
            rod([1.303, 0.044, 0.26 + side * 0.173], [1.506, 0.044, 0.26], radius: 0.026, .graphite)
        }
    }

    mutating func panExit(_ t: Float) {
        fireExit(t)
        let pan = V3(-1.397, 0.68, -0.32)
        box(pan - [0, 0.378, 0], [1.238, 0.604, 1.125], .silver, radius: 0.065)
        box(pan - [0, 0.052, 0], [1.25, 0.048, 1.143], .graphite, radius: 0.023)
        cylinder(pan - [0, 0.014, 0], radius: 0.417, height: 0.028, .slate)
        cylinder(pan + [0, 0.097, 0], radius: 0.389, height: 0.194, .ink)
        cylinder(pan + [0, 0.198, 0], radius: 0.366, height: 0.013, .brass)
        box(pan + [0, 0.145, 0.609], [0.135, 0.083, 0.498], .rubber, radius: 0.04)
        incidentFire(pan + [0, 0.204, 0], t)
        // A crossed-out drop is away from the pan. No water or hand moves towards it.
        let drop = V3(-0.471, 1.111, -0.385)
        let profile = SceneProfile([[0, 0.08], [0.14, 0.8], [0.33, 1], [0.59, 0.75], [1, 0.02]])
        turned(drop, [0.286, 0.422, 0.286], profile, .water)
        rod(drop + [-0.195, -0.204, 0.159], drop + [0.195, 0.204, 0.159], radius: 0.037, .clay)
    }

    mutating func ovenClosed(_ t: Float) {
        fireExit(t)
        // View through the front pane. The frame, glass and handle never rotate.
        let oven = V3(-1.259, 0, -0.342)
        box(oven + [0, 0.57, -0.38], [1.316, 1.14, 0.124], .graphite, radius: 0.033)
        for side: Float in [-1, 1] {
            box(oven + [0.606 * side, 0.57, 0], [0.105, 1.14, 0.804], .silver, radius: 0.018)
            box(oven + [0, 0.57 + 0.498 * side, 0], [1.118, 0.144, 0.804], .slate, radius: 0.022)
            cylinder(oven + [side * 0.28, 1.075, 0.411], radius: 0.055, height: 0.064, .graphite,
                     rotation: simd_quatf(angle: .pi / 2, axis: [1, 0, 0]))
        }
        box(oven + [0, 0.213, 0], [1.067, 0.053, 0.566], .aluminum, radius: 0.026)
        incidentFire(oven + [0, 0.239, 0], t)
        box(oven + [0, 0.57, 0.381], [1.115, 0.852, 0.037], .glass)
        for x: Float in [-0.429, 0.429] {
            rod(oven + [x, 0.93, 0.398], oven + [x, 0.93, 0.52], radius: 0.032, .graphite)
        }
        rod(oven + [-0.51, 0.93, 0.52], oven + [0.51, 0.93, 0.52], radius: 0.049, .rubber)
    }

    mutating func packExit(_ t: Float) {
        fireExit(t)
        let pack = V3(-1.311, 0.116, -0.37)
        box(pack, [0.833, 0.232, 0.521], .graphite, radius: 0.065)
        box(pack + [0, 0.114, 0], [0.792, 0.028, 0.474], .silver, radius: 0.013)
        for i in 0 ... 3 {
            box(pack + [-0.278 + Float(i) * 0.1, 0.065, 0.26], [0.059, 0.03, 0.021], .teal)
        }
        box(pack + [0.215, 0, 0.261], [0.193, 0.063, 0.021], .ink)
        incidentFire(pack + [0.056, 0.131, -0.1], t)
        for i in 0 ... 4 {
            let h = Float(i) * 0.195 + 0.144 * t
            ball(pack + [-0.182 - h * 0.195, 0.207 + h, -0.203], [0.297 + h * 0.235, 0.319, 0.344], .slate)
        }
    }

    /// This diagram starts just after the occupants get out. It has no distance scale.
    mutating func vehicleExit(_ t: Float) {
        heatBase(4.265, 3.61, .sage)
        box([0, 0.012, -1.12], [4.248, 0.024, 1.335], .slate)
        for i in -3 ... 3 {
            box([0.603 * Float(i), 0.026, -1.024], [0.366, 0.011, 0.046], .porcelain)
        }
        incidentCar([-0.537, 0.024, -0.641], .blue)
        incidentFire([-0.095, 0.391, -0.631], t)
        incidentCar([-1.469 + 2.942 * phase(t, 0, 1), 0.024, -1.432], .silver)
        for side: Float in [-1, 1] {
            let move = phase(t, 0, 0.927)
            let person = V3(-0.644 + side * (0.198 + 0.132 * move) + 1.136 * move, 0, -0.06 + 1.493 * move)
            heatPawn(person, side > 0 ? .teal : .amber)
        }
    }

    mutating func sealDoor(_ t: Float) {
        heatBase(3.43, 2.185)
        let hinge = V3(-1.166, 1.17, -0.658)
        let door = simd_quatf(angle: -0.787 * (1 - phase(t, 0, 0.352)), axis: fireUp)
        box(hinge + door.act([0.934, 0, 0]), [1.868, 2.169, 0.109], .wood, radius: 0.021, rotation: door)
        ball(hinge + door.act([1.637, -0.14, 0.133]), V3(repeating: 0.181), .brass)
        for x: Float in [-1.252, 0.79] {
            box([x, 1.142, -0.675], [0.157, 2.284, 0.176], .slate)
        }
        box([-0.23, 2.341, -0.675], [2.209, 0.114, 0.176], .slate)
        let push = phase(t, 0.399, 0.851)
        let towel = V3(-0.231, 0.084, 0.91 - 1.362 * push)
        box(towel, [1.919, 0.168, 0.302], .teal, radius: 0.08)
        for x: Float in [-0.809, 0.809] {
            box(towel + [x, 0.004, 0], [0.047, 0.169, 0.305], .porcelain, radius: 0.019)
        }
        contact([towel.x, 0, towel.z], width: 2.071, depth: 0.384)
    }

    mutating func windowSignal(_ t: Float) {
        heatBase(3.25, 1.382, .silver)
        box([0, 0.246, 0], [2.98, 0.492, 0.166], .bone)
        for x: Float in [-1.422, 1.422] {
            box([x, 1.352, 0], [0.136, 1.741, 0.175], .slate)
        }
        box([0, 2.275, 0], [2.98, 0.127, 0.175], .slate)
        let light = V3(0.62 * sin(t * 3 * .pi), 1.201 + 0.437 * phase(t, 0, 0.35), -0.381)
        let axis = simd_quatf(angle: .pi / 2, axis: [1, 0, 0])
        cylinder(light, radius: 0.122, height: 0.518, .graphite, rotation: axis)
        cylinder(light + [0, 0, 0.238], radius: 0.189, height: 0.126, .teal, rotation: axis)
        cylinder(light + [0, 0, 0.302], radius: 0.153, height: 0.023, .gold, rotation: axis)
        for i in 0 ..< 8 {
            let q = simd_quatf(angle: Float(i) * .pi / 4, axis: fireFront)
            let start = light + q.act([0, 0.223, 0.328])
            rod(start, start + q.act([0, 0.155, 0.161]), radius: 0.021, .amber)
        }
        box([0, 1.352, 0], [2.713, 1.733, 0.025], .glass)
    }

    /// The outside damper turns on a fixed axle. The recirculation path is separate from the smoke.
    mutating func recirculation(_ t: Float) {
        heatBase(3.881, 2.741, .bone)
        let pivot = V3(-0.663, 0.406, 0)
        for side: Float in [-1, 1] {
            box([-1.061, 0.406, 0.47 * side], [1.679, 0.812, 0.058], .slate)
            box([-0.663, 0.498, side * 0.926], [0.135, 0.996, 0.861], .silver)
        }
        let close = phase(t, 0, 0.474)
        let angle = simd_quatf(angle: close * .pi / 2, axis: fireUp)
        box(pivot, [0.88, 0.806, 0.064], .amber, radius: 0.027, rotation: angle)
        cylinder(pivot + [0, 0.036, 0], radius: 0.062, height: 0.883, .graphite)
        for i in 0 ..< 4 {
            ball([-1.735 + 0.144 * Float(i % 2), 0.412, 0.154 * Float(i - 2)], [0.295, 0.361, 0.287], .grayHair)
        }
        airCleaner([0.867, 0, 0], flow: phase(t, 0.51, 1))
    }

    mutating func airCleaner(_ p: V3, flow: Float) {
        box(p + [0, 0.413, 0], [0.631, 0.826, 0.488], .porcelain, radius: 0.079)
        for i in 0 ..< 6 {
            box(p + [0, 0.108 + Float(i) * 0.081, 0.246], [0.466, 0.036, 0.034], .slate, radius: 0.015)
        }
        cylinder(p + [0, 0.821, 0], radius: 0.215, height: 0.033, .graphite)
        for i in 0 ..< 3 {
            let q = simd_quatf(angle: 1.883 * flow + Float(i) * 2 * .pi / 3, axis: fireUp)
            ball(p + q.act([0, 0.844, 0.095]), [0.085, 0.028, 0.204], .teal, rotation: q)
        }
        for i in 0 ..< 8 {
            let a = Float(i) * .pi / 4 + flow * .pi / 2
            let point = p + V3(0, 0.69 + cos(a) * 0.574, 0.701 + sin(a) * 0.47)
            group(visible: flow > 0.01) { $0.ball(point, V3(repeating: 0.091), .sky) }
        }
    }
}
#endif
