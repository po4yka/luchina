#if DEBUG
import Foundation
import simd

private let hazardUp = V3(0, 1, 0)
private let hazardFront = V3(0, 0, 1)

private extension SceneProfile {
    static let pail = SceneProfile([
        [0, 0.73], [0.04, 0.79], [0.91, 0.96], [0.94, 1], [0.98, 1], [1, 0.97],
        [1, 0.91], [0.95, 0.9], [0.05, 0.72], [0, 0.69],
    ], hollow: true)
}

extension SceneDrawing {
    /// The wet trace records where the stream has landed. It cannot show the temperature.
    mutating func emberSoak(_ t: Float) {
        cylinder([0, -0.084, 0], radius: 1.8, height: 0.168, .sand)
        contact([0, -0.168, 0], width: 4.2, depth: 4.2)
        cylinder([0, 0.025, 0], radius: 1.217, height: 0.05, .slate)
        for i in 0 ..< 15 {
            let angle = 2 * Float.pi * Float(i) / 15
            let turn = simd_quatf(angle: angle, axis: hazardUp)
            let height: Float = i.isMultiple(of: 3) ? 0.233 : 0.185
            box(turn.act([0, height / 2, 1.208]), [0.482, height, 0.286],
                i.isMultiple(of: 2) ? .grayHair : .aluminum, radius: 0.09, rotation: turn)
        }

        // The shovel stays at the pit. Stirring belongs to the next step.
        let blade = V3(1.466, 0.036, 0.375)
        box(blade, [0.351, 0.057, 0.442], .aluminum, radius: 0.026)
        ball(blade + [0, 0, 0.202], [0.349, 0.054, 0.225], .aluminum)
        rod(blade, [1.466, 0.059, -0.61], radius: 0.046, .wood)
        for side: Float in [-1, 1] {
            rod([1.466, 0.059, -0.61], [1.466 + side * 0.128, 0.059, -0.786], radius: 0.024, .graphite)
        }
        rod([1.338, 0.059, -0.786], [1.594, 0.059, -0.786], radius: 0.046, .amber)
        contact([1.466, 0, 0.32], width: 0.52, depth: 0.89)

        let sweep = phase(t, 0.16, 0.86)
        let x = -0.84 + 1.68 * sweep
        func offset(_ x: Float) -> Float { 0.135 * sin(7 * x) }
        for i in -3 ... 3 {
            let coalX = 0.26 * Float(i)
            let coal = V3(coalX, 0.143, offset(coalX))
            let turn = simd_quatf(angle: 0.082 * Float(i), axis: hazardUp)
            let wet = phase(x, coalX - 0.05, coalX + 0.05)
            let length: Float = i.isMultiple(of: 2) ? 0.625 : 0.495
            box(coal, [0.245, 0.186, length], .ink, radius: 0.069, rotation: turn)
            contact([coalX, 0.05, coal.z], width: 0.433, depth: length + 0.21, yaw: 0.082 * Float(i))
            for side: Float in [-1, 1] {
                let ridge = coal + turn.act([0, 0.094, side * 0.128])
                box(ridge, [0.168, 0.021, 0.063], .graphite, radius: 0.01, rotation: turn)
                group(visible: !i.isMultiple(of: 2) && wet < 1) { d in
                    d.ball(ridge + [0, 0.014, 0], [0.163 - 0.16 * wet, 0.034, 0.059], .amber, rotation: turn)
                }
            }
            group(visible: wet > 0) { d in
                d.ball(coal + [0, 0.104, 0], [0.185, 0.037, 0.02 + 0.39 * wet], .water, rotation: turn)
                d.ball(coal + turn.act([0.058, 0.12, 0]), [0.029, 0.009, 0.073], .porcelain, rotation: turn)
            }
        }

        let tilt = phase(t, 0, 0.16) - phase(t, 0.86, 1)
        let pour = simd_quatf(angle: 1.12 * tilt, axis: [1, 0, 0])
        let lip = V3(x, 1.53 - 0.49 * tilt, offset(x) - 0.188)
        let center = lip - pour.act([0, 0.365, 0.352])
        func pail(_ point: V3) -> V3 { center + pour.act(point) }
        turned(center, [0.704, 0.73, 0.704], .pail, .blue, rotation: pour)
        cylinder(pail([0, -0.343, 0]), radius: 0.266, height: 0.041, .aluminum, rotation: pour)
        for side: Float in [-1, 1] {
            let pin = pail([side * 0.33, 0.186, 0])
            ball(pin, V3(repeating: 0.092), .silver)
            rod(pin, pail([side * 0.153, 0.44, -0.362]), radius: 0.019, .aluminum)
        }
        rod(pail([-0.155, 0.44, -0.362]), pail([0.155, 0.44, -0.362]), radius: 0.042, .rubber)

        // The stream leaves the actual rim, then falls faster as it approaches the coals.
        group(visible: t >= 0.14 && t <= 0.88) { d in
            func stream(_ u: Float) -> V3 {
                lip + [0, (0.267 - lip.y) * u * u, 0.188 * u]
            }
            for i in 0 ..< 7 {
                let u = Float(i) / 7
                d.rod(stream(u), stream(Float(i + 1) / 7), radius: 0.069 - 0.025 * u, .water)
            }
            for i in 0 ..< 6 {
                let a = Float(i) * .pi / 3
                let u = (8 * t + Float(i) / 6).truncatingRemainder(dividingBy: 1)
                let splash = V3(0.148 * cos(a) * u, 0.414 * u * (1 - u), 0.163 * sin(a) * u)
                d.ball(stream(1) + splash, [0.041, 0.06, 0.041], .sky)
            }
        }
    }

    /// The card pushes from behind. A separate bead stays in the floor seam after the pass.
    mutating func beadSweep(_ t: Float) {
        box([0, -0.134, 0], [3.64, 0.105, 2.028], .ink, radius: 0.045)
        contact([0, -0.187, 0], width: 4.25, depth: 2.6)
        for row in -1 ... 1 {
            let z = Float(row) * 0.68
            box([0, -0.042, z], [3.64, 0.084, 0.643], .graphite, radius: 0.016)
            for side: Float in [-1, 1] {
                cylinder([1.647 * side, 0.002, z], radius: 0.037, height: 0.007, .slate)
            }
        }

        let edge = -0.796 + 1.091 * phase(t, 0.04, 0.55)
        let lift = phase(t, 0.56, 0.7)
        let card = V3(edge - 0.12 * lift, 0.25 * lift, -0.221)
        let angle: Float = 0.224
        let lean = simd_quatf(angle: angle, axis: hazardFront)
        func cardPoint(_ local: V3) -> V3 { card + lean.act(local) }
        box(cardPoint([-0.021, 0.296, 0]), [0.042, 0.572, 0.817], .sand, radius: 0.008, rotation: lean)
        box(cardPoint([-0.021, 0.024, 0]), [0.042, 0.028, 0.818], .wood, radius: 0.006, rotation: lean)
        let positions: [Float] = [-0.42, -0.158, -0.576, 0.148, -0.272]
        for (i, x) in positions.enumerated() {
            let z = -0.536 + 0.156 * Float(i)
            let r: Float = i.isMultiple(of: 2) ? 0.065 : 0.078
            // The local normal to the leading face of the inclined card sets the contact offset.
            let tangent = r * (1 - sin(angle)) / cos(angle)
            let bead = V3(max(edge + tangent, x), r, z)
            ball(bead, V3(repeating: 2 * r), .silver)
            ball(bead + r * V3(-0.46, 0.78, 0.407), V3(repeating: 0.44 * r), .porcelain)
            contact([bead.x, 0, z], width: 3.1 * r, depth: 3.1 * r, strength: 0.57)
        }

        let scan = phase(t, 0.57, 0.9)
        let beamZ = 0.806 - 0.466 * scan
        let axis = simd_quatf(angle: -.pi / 2, axis: hazardFront)
        func body(_ x: Float) -> V3 { [x, 0.162, beamZ] }
        cylinder(body(-1.379), radius: 0.124, height: 0.57, .blue, rotation: axis)
        for i in 0 ..< 4 {
            cylinder(body(-1.604 + 0.053 * Float(i)), radius: 0.129, height: 0.024, .ink, rotation: axis)
        }
        cylinder(body(-1.065), radius: 0.162, height: 0.177, .teal, rotation: axis)
        cylinder(body(-0.97), radius: 0.156, height: 0.044, .aluminum, rotation: axis)
        cylinder(body(-0.944), radius: 0.126, height: 0.017, .gold, rotation: axis)
        contact([-1.339, 0, beamZ], width: 1.13, depth: 0.57)
        group(visible: t >= 0.56) { d in
            for side: Float in [-1, 1] {
                d.rod(body(-0.94) + [0, -0.043, 0.046 * side], [1.407, 0.014, beamZ + 0.183 * side],
                      radius: 0.009, .gold)
            }
            let slope = simd_quatf(angle: -0.057, axis: hazardFront)
            d.box([0.227, 0.091, beamZ], [2.338, 0.012, 0.172], .glass, rotation: slope)
        }
        let hidden = V3(1.034, 0.042, 0.34)
        ball(hidden, V3(repeating: 0.091), .silver)
        group(visible: beamZ - hidden.z < 0.092) { d in
            let glint = hidden + [0, 0.052, 0]
            d.rod(glint - 0.12 * hazardUp, glint + 0.12 * hazardUp, radius: 0.012, .gold)
            d.rod(glint - 0.124 * hazardFront, glint + 0.124 * hazardFront, radius: 0.012, .porcelain)
        }
    }

    /// Three closures have distinct axes. The exterior air fan coasts to a stop.
    mutating func airIntakes(_ t: Float) {
        box([0, 0, -0.075], [3.79, 0.16, 1.682], .slate, radius: 0.052)
        contact([0, -0.08, -0.075], width: 4.21, depth: 2.21)
        box([-0.397, 1.217, -0.839], [2.707, 2.274, 0.112], .graphite, radius: 0.026)
        // Leave actual openings in the wall, so an orbit can reveal both jambs.
        for x: Float in [-1.666, -0.515, 0.868] {
            box([x, 1.218, -0.09], [0.16, 2.276, 0.22], .porcelain, radius: 0.016)
        }
        box([-1.091, 2.147, -0.09], [1.005, 0.418, 0.22], .porcelain, radius: 0.014)
        box([0.176, 0.323, -0.09], [1.23, 0.486, 0.22], .porcelain, radius: 0.015)
        box([0.176, 1.963, -0.09], [1.23, 0.786, 0.22], .porcelain, radius: 0.015)
        box([0.176, 0.532, 0.056], [1.304, 0.068, 0.343], .wood, radius: 0.017)
        box([-0.397, 2.396, -0.363], [2.83, 0.096, 1.166], .teal, radius: 0.024)

        let door = simd_quatf(angle: -1.316 * (1 - phase(t, 0.1, 0.58)), axis: hazardUp)
        let jamb = V3(-1.583, 0.084, 0.074)
        func doorPoint(_ local: V3) -> V3 { jamb + door.act(local) }
        box(doorPoint([0.493, 0.925, 0]), [0.986, 1.85, 0.1], .wood, radius: 0.021, rotation: door)
        for y: Float in [0.282, 1.517] {
            cylinder(jamb + [0, y, 0.023], radius: 0.043, height: 0.174, .brass)
        }
        for y: Float in [0.441, 1.41] {
            box(doorPoint([0.493, y, 0.053]), [0.716, 0.652, 0.039], .sand, radius: 0.016, rotation: door)
        }
        rod(doorPoint([0.791, 0.927, 0.049]), doorPoint([0.791, 0.927, 0.184]), radius: 0.043, .brass)
        rod(doorPoint([0.791, 0.927, 0.184]), doorPoint([0.564, 0.927, 0.184]), radius: 0.032, .brass)

        let sash = simd_quatf(angle: 1.186 * (1 - phase(t, 0.02, 0.417)), axis: hazardUp)
        let hinge = V3(0.782, 1.069, 0.065)
        func window(_ local: V3) -> V3 { hinge + sash.act(local) }
        box(window([-0.606, 0, 0]), [1.119, 0.904, 0.028], .glass, radius: 0.009, rotation: sash)
        for side: Float in [-1, 1] {
            box(window([-0.606, side * 0.455, 0]), [1.211, 0.083, 0.087], .blue, radius: 0.018, rotation: sash)
            cylinder(hinge + [0, 0.355 * side, 0], radius: 0.039, height: 0.147, .brass)
        }
        for x: Float in [-1.17, -0.606, -0.041] {
            box(window([x, 0, 0]), [0.082, 0.864, 0.088], .blue, radius: 0.017, rotation: sash)
        }
        box(window([-1.17, 0, 0.071]), [0.04, 0.211, 0.075], .brass, radius: 0.016, rotation: sash)

        let vent = V3(0.176, 1.971, 0.086)
        let axis = simd_quatf(angle: .pi / 2, axis: [1, 0, 0])
        cylinder(vent, radius: 0.334, height: 0.123, .aluminum, rotation: axis)
        cylinder(vent + [0, 0, 0.07], radius: 0.294, height: 0.029, .ink, rotation: axis)
        let speed = max(0, 1 - t / 0.823)
        let spin = 4.56 * Float.pi * (1 - speed * speed)
        for i in 0 ..< 4 {
            let rotor = simd_quatf(angle: spin + Float(i) * .pi / 2, axis: hazardFront)
            let blade = vent + rotor.act([0, 0.159, 0.112])
            ball(blade, [0.119, 0.247, 0.043], i == 0 ? .gold : .sky, rotation: rotor)
        }
        cylinder(vent + [0, 0, 0.128], radius: 0.066, height: 0.061, .silver, rotation: axis)

        // A cutaway exposes the damper edge and the spindle through its centre.
        box([1.355, 1.437, -0.396], [0.798, 2.714, 0.139], .ink, radius: 0.022)
        for side: Float in [-1, 1] {
            let x = 1.355 + 0.335 * side
            box([x, 1.437, 0], [0.13, 2.714, 0.654], .clay, radius: 0.017)
            for i in 1 ... 8 {
                box([x, 0.306 * Float(i), 0.327], [0.131, 0.019, 0.012], .sand)
            }
            box([x, 2.846, 0], [0.235, 0.104, 0.717], .leather, radius: 0.026)
        }
        let spindle = V3(1.355, 1.273, 0)
        let closing = 1 - phase(t, 0.404, 0.797)
        let pivot = simd_quatf(angle: closing * .pi / 2, axis: hazardFront)
        box(spindle, [0.534, 0.061, 0.634], .amber, radius: 0.017, rotation: pivot)
        cylinder(spindle, radius: 0.048, height: 0.759, .aluminum, rotation: axis)
        box(spindle + [0, 0, 0.389], [0.312, 0.047, 0.049], .gold, radius: 0.019, rotation: pivot)
    }

    /// Use a path marker to show the dry route in section. The attic has no access from the landing.
    mutating func floodFloors(_ t: Float) {
        box([0, -0.058, 0], [3.771, 0.116, 2.302], .slate, radius: 0.045)
        contact([0, -0.116, 0], width: 4.207, depth: 2.974)
        box([0, 1.294, -0.644], [3.341, 2.588, 0.119], .sand, radius: 0.032)
        for side: Float in [-1, 1] {
            box([side * 1.612, 1.294, 0], [0.122, 2.588, 1.274], .porcelain, radius: 0.018)
            let pitch = simd_quatf(angle: -0.413 * side, axis: hazardFront)
            box([side * 0.895, 3.035, 0], [1.99, 0.139, 1.598], .clay, radius: 0.024, rotation: pitch)
            // The attic is closed on all sides. Keep its ceiling distinct from the route.
            box([side * 0.776, 3.018, 0], [0.097, 0.716, 1.22], .wood, radius: 0.019, rotation: pitch)
        }
        box([0, 2.624, 0], [3.391, 0.126, 1.405], .leather, radius: 0.021)
        box([0, 3.051, 0], [0.086, 0.741, 1.238], .wood, radius: 0.018)
        rod([0, 3.428, -0.806], [0, 3.428, 0.806], radius: 0.095, .leather)
        for side: Float in [-1, 1] {
            let x = side * 1.117
            box([x, 2.155, -0.559], [0.677, 0.583, 0.072], .fabric, radius: 0.021)
            box([x, 2.155, -0.501], [0.568, 0.482, 0.057], .sky, radius: 0.016)
            box([x, 2.155, -0.465], [0.047, 0.482, 0.034], .porcelain, radius: 0.011)
        }

        let tread: Float = 0.244, rise: Float = 0.196
        let foot = V3(-1.18, 0.392, 0.14)
        let top = foot + 7 * V3(tread, rise, 0)
        box([-1.309, foot.y / 2, 0], [0.502, foot.y, 1.227], .wood, radius: 0.014)
        for i in 1 ... 7 {
            let stair = foot + Float(i) * V3(tread, rise, 0)
            box(stair - [0, 0.035, 0], [tread, 0.07, 0.871], .teal, radius: 0.013)
            box(stair - [0.102, 0.121, 0], [0.04, 0.155, 0.871], .wood, radius: 0.008)
            if !i.isMultiple(of: 2) {
                rod(stair - [0, 0, 0.395], stair + [0, 0.376, -0.395], radius: 0.021, .slate)
            }
        }
        rod(foot + [0, 0.376, -0.395], top + [0, 0.376, -0.395], radius: 0.036, .wood)
        box([1.102, top.y - 0.067, 0], [0.904, 0.134, 1.227], .teal, radius: 0.019)
        box([1.391, top.y / 2, 0], [0.106, top.y, 1.082], .wood, radius: 0.018)

        let level = 0.061 + 1.121 * phase(t, 0, 0.98)
        box([0, level / 2, 0.142], [3.688, level, 1.924], .water)
        for i in 0 ..< 6 {
            let x = -1.506 + 0.57 * Float(i) + 0.064 * sin(12 * t + Float(i))
            let z: Float = i.isMultiple(of: 2) ? 0.76 : 0.937
            ball([x, level, z], [0.361, 0.019, 0.056], .sky)
        }

        // Lift before translating across each riser. The marker rests on the last dry tread.
        var marker = foot
        for i in 0 ..< 7 {
            let start = 0.097 + 0.092 * Float(i)
            marker.y += rise * phase(t, start, start + 0.039)
            marker.x += tread * phase(t, start + 0.039, start + 0.089)
        }
        marker.x += 0.552 * phase(t, 0.74, 0.898)
        cylinder(marker + [0, 0.036, 0], radius: 0.097, height: 0.072, .ink)
        cylinder(marker + [0, 0.118, 0], radius: 0.071, height: 0.139, .amber)
        ball(marker + [0, 0.213, 0], V3(repeating: 0.225), .gold)
    }
}
#endif
