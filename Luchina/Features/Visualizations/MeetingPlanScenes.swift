import Foundation
import simd

private extension SceneProfile {
    static let globeCircle = SceneProfile([[0, 1], [1, 1], [1, 0.94], [0, 0.94]], hollow: true)
    static let clockRim = SceneProfile([
        [0, 0.91], [0.17, 1], [0.87, 1], [1, 0.95], [1, 0.86], [0, 0.86],
    ], hollow: true)
    static let shoulders = SceneProfile([
        [0, 0.85], [0.07, 0.94], [0.48, 1], [0.67, 0.95], [0.83, 0.77], [0.94, 0.52], [1, 0.31],
    ])
    static let portraitFace = SceneProfile([
        [0, 0.21], [0.05, 0.54], [0.15, 0.76], [0.32, 0.93], [0.53, 1],
        [0.71, 0.98], [0.87, 0.83], [0.96, 0.52], [1, 0.14],
    ])
}

private func planProgress(_ t: Float, from start: Float, to end: Float) -> Float {
    let p = min(1, max(0, (t - start) / (end - start)))
    return p * p * (3 - 2 * p)
}

extension SceneDrawing {
    /// The three symbols land on one plan. No reading comes from the device or the household.
    mutating func checkInTime(_ t: Float) {
        contact([0, -0.002, 0], width: 4.37, depth: 2.73)
        box([0, 0.063, 0], [3.69, 0.126, 2.1], .leather, radius: 0.061)
        box([0, 0.147, 0], [3.48, 0.042, 1.9], .bone, radius: 0.02)
        box([0, 0.184, 0.013], [3.44, 0.032, 1.88], .porcelain, radius: 0.015)
        box([0, 0.224, -0.87], [1.14, 0.083, 0.264], .aluminum, radius: 0.04)
        box([0, 0.263, -0.8], [1.025, 0.056, 0.095], .graphite, radius: 0.026)
        for side: Float in [-1, 1] {
            cylinder([side * 0.422, 0.266, -0.925], radius: 0.033, height: 0.02, .brass)
        }
        // Write each field as the corresponding object settles onto the board.
        for (index, start) in [Float(0.225), 0.56, 0.89].enumerated() {
            let left = Float(index - 1) * 1.095 - 0.376
            let ink = planProgress(t, from: start, to: start + 0.11)
            box([left + 0.376, 0.202, 0.671], [0.752, 0.009, 0.045], .silver, radius: 0.004)
            let width = 0.018 + 0.734 * ink
            box([left + width / 2, 0.21, 0.671], [width, 0.011, 0.045], .ink, radius: 0.004)
            box([left + 0.256, 0.202, 0.782], [0.512, 0.009, 0.04], .silver, radius: 0.004)
        }

        clockToken(planProgress(t, from: 0, to: 0.3))
        zoneGlobe(planProgress(t, from: 0.335, to: 0.635))
        contactCard(planProgress(t, from: 0.67, to: 0.97))
    }

    private mutating func clockToken(_ p: Float) {
        let lift = 1 - p
        let center = V3(-1.095 - 0.29 * lift, 0.28 + 0.83 * lift, 0.01)
        let tilt = simd_quatf(angle: 0.69 * lift, axis: [1, 0, 0])
        func point(_ local: V3) -> V3 { center + tilt.act(local) }
        contact([center.x, 0.201, center.z], width: 1.09, depth: 1.09, strength: 0.14 + 0.33 * p)
        turned(center, [0.974, 0.16, 0.974], .clockRim, .blue, rotation: tilt)
        cylinder(center, radius: 0.427, height: 0.131, .bone, rotation: tilt)
        for i in 0 ..< 12 {
            let turn = simd_quatf(angle: Float(i) * .pi / 6, axis: [0, 1, 0])
            let position = point(turn.act([0, 0.071, -0.358]))
            box(position, [0.022, 0.015, i.isMultiple(of: 3) ? 0.092 : 0.046], .ink,
                radius: 0.007, rotation: tilt * turn)
        }
        // The two hands share a gear ratio of 12 to 1. The example stops at the chosen time.
        let minutes = -10 + 18 * p
        let minute = minutes * .pi / 30
        let hour = (10 + minutes / 60) * .pi / 6
        rod(point([0, 0.089, 0]), point([0.2 * sin(hour), 0.089, -0.2 * cos(hour)]), radius: 0.025, .ink)
        rod(point([0, 0.114, 0]), point([0.294 * sin(minute), 0.114, -0.294 * cos(minute)]), radius: 0.02, .blue)
        cylinder(point([0, 0.105, 0]), radius: 0.052, height: 0.08, .amber, rotation: tilt)
        rod(point([0.477, 0, 0]), point([0.52, 0, 0]), radius: 0.045, .brass)
    }

    private mutating func zoneGlobe(_ p: Float) {
        let base = V3(0, 0.237 + 0.95 * (1 - p), -0.13 * (1 - p))
        let center = base + [0, 0.472, 0]
        let tilt = simd_quatf(angle: -0.32, axis: [0, 0, 1])
        let spin = simd_quatf(angle: 0.21 + 1.91 * (1 - p), axis: [0, 1, 0])
        contact([0, 0.201, base.z], width: 0.998, depth: 0.998, strength: 0.1 + 0.4 * p)
        cylinder(base, radius: 0.28, height: 0.074, .brass)
        cylinder(base + [0, 0.05, 0], radius: 0.154, height: 0.052, .graphite)
        ball(center, [0.806, 0.806, 0.806], .teal)
        for latitude: Float in [-0.215, 0, 0.215] {
            let diameter = 2 * sqrt(0.41 * 0.41 - latitude * latitude)
            turned(center + tilt.act([0, latitude, 0]), [diameter, 0.019, diameter],
                   .globeCircle, .sky, rotation: tilt)
        }
        for i in 0 ..< 5 {
            let yaw = simd_quatf(angle: Float(i) * .pi / 5, axis: [0, 1, 0])
            let turn = tilt * spin * yaw * simd_quatf(angle: .pi / 2, axis: [0, 0, 1])
            let size: V3 = i == 0 ? [0.847, 0.066, 0.847] : [0.824, 0.019, 0.824]
            turned(center, size, .globeCircle, i == 0 ? .amber : .sky, rotation: turn)
        }
        ball(center + tilt.act([0, 0.415, 0]), V3(repeating: 0.081), .brass)
        // The raised location on the selected meridian rotates with the globe.
        let pin = (tilt * spin).act(V3(0, 0.158, 0.395))
        rod(center + pin * 0.92, center + pin, radius: 0.07, .porcelain)
        ball(center + pin, V3(repeating: 0.105), .amber)
    }

    private mutating func contactCard(_ p: Float) {
        let lift = 1 - p
        let center = V3(1.095 + 0.245 * lift, 0.242 + 0.875 * lift, 0.012)
        let tilt = simd_quatf(angle: 0.68 * lift, axis: [1, 0, 0])
        func point(_ local: V3) -> V3 { center + tilt.act(local) }
        contact([center.x, 0.201, center.z], width: 1.16, depth: 0.99, strength: 0.11 + 0.31 * p)
        box(center, [0.99, 0.084, 0.78], .blue, radius: 0.041, rotation: tilt)
        box(point([0, 0.05, 0]), [0.921, 0.026, 0.707], .bone, radius: 0.012, rotation: tilt)
        box(point([-0.217, 0.076, -0.314]), [0.357, 0.06, 0.145], .amber, radius: 0.029, rotation: tilt)
        let faceUp = tilt * simd_quatf(angle: -.pi / 2, axis: [1, 0, 0])
        portrait(.recipient, at: point([-0.225, 0.069, 0.041]), scale: 0.57, plane: faceUp)
        for i in 0 ..< 3 {
            let width: Float = i == 2 ? 0.232 : 0.365
            box(point([0.024 + width / 2, 0.072, Float(i - 1) * 0.134]), [width, 0.023, 0.051],
                i == 0 ? .graphite : .slate, radius: 0.011, rotation: tilt)
        }
    }

    /// Pass out the top sheet first. Each person has the same waiting and decision symbols.
    mutating func planCopies(_ t: Float) {
        contact([0, -0.002, 0], width: 4.75, depth: 3.67)
        box([0, 0.07, 0], [3.93, 0.14, 2.737], .wood, radius: 0.069)
        box([0, 0.173, 0], [3.815, 0.066, 2.61], .slate, radius: 0.032)
        for (index, member) in PlanMember.allCases.enumerated() {
            let seat = V3(Float(index - 1) * 1.237, 0.206, -0.772)
            contact(seat, width: 1.025, depth: 0.974, strength: 0.52)
            cylinder(seat + [0, 0.043, 0], radius: 0.385, height: 0.086, .aluminum)
            cylinder(seat + [0, 0.093, 0], radius: 0.341, height: 0.041, .graphite)
            box(seat + [0, 0.012, 0.411], [0.328, 0.024, 0.115], member.shirt, radius: 0.011)
            // The outer readers follow their own sheet. The center sheet appears under the last copy.
            let time = member == .sender ? 2 * t : 2 * t - 1
            let travel = planProgress(time, from: 0.16, to: 0.84)
            let arrival = member == .recipient ? travel : planProgress(time, from: 0.67, to: 1)
            let yaw = Float(1 - index) * 0.46 * (1 - travel)
            let look = simd_quatf(angle: yaw, axis: [0, 1, 0])
                * simd_quatf(angle: -0.09 + 0.29 * arrival, axis: [1, 0, 0])
            participant(member, at: seat + [0, 0.475, 0], look: look)
        }
        planSheet([0, 0.237, 0.427], roll: 0)
        for side: Float in [-1, 1] {
            // Raise each copy before moving it sideways. Lower it only after it clears the stack.
            let time = side < 0 ? 2 * t : 2 * t - 1
            let lift = planProgress(time, from: 0, to: 0.33)
            let travel = planProgress(time, from: 0.16, to: 0.84)
            let settle = planProgress(time, from: 0.67, to: 1)
            let stack: Float = side < 0 ? 0.262 : 0.131
            let height = 0.237 + stack * (1 - lift) + 0.533 * (lift - settle)
            planSheet([side * 1.237 * travel, height, 0.427], roll: side * 0.24 * (lift - settle))
        }
    }

    private mutating func planSheet(_ p: V3, roll: Float) {
        let tilt = simd_quatf(angle: roll, axis: [0, 0, 1])
        func point(_ offset: V3) -> V3 { p + tilt.act(offset) }
        contact([p.x, 0.207, p.z], width: 1.315, depth: 1.84, strength: 0.097 / p.y)
        box(p, [1.033, 0.062, 1.428], .porcelain, radius: 0.03, rotation: tilt)
        box(point([0, 0.047, -0.551]), [0.823, 0.033, 0.112], .blue, radius: 0.016, rotation: tilt)
        for z: Float in [-0.322, 0.105] {
            box(point([-0.234, 0.05, z]), [0.333, 0.04, 0.061], .graphite, radius: 0.019, rotation: tilt)
        }
        ball(point([-0.234, 0.048, 0.038]), [0.167, 0.043, 0.092], .gold, rotation: tilt)
        rod(point([-0.234, 0.05, -0.114]), point([-0.234, 0.05, 0.024]), radius: 0.013, .gold)
        for side: Float in [-1, 1] {
            let edge = side * 0.128
            let neck = side * 0.025
            let pivot = V3(-0.234, 0.051, -0.108)
            let waist = point(pivot + [neck, 0, 0])
            rod(point(pivot + [edge, 0, -0.2]), waist, radius: 0.023, .amber)
            rod(waist, point(pivot + [edge, 0, 0.2]), radius: 0.023, .amber)
            let branch = point([0.205, 0.054, -0.121])
            let end = point([0.205 + side * 0.153, 0.054, -0.3])
            rod(branch, end, radius: 0.025, .teal)
            cylinder(end, radius: 0.058, height: 0.05, .teal, rotation: tilt)
        }
        box(point([0.205, 0.053, -0.012]), [0.054, 0.042, 0.241], .teal, radius: 0.019, rotation: tilt)
        for i in 0 ..< 3 {
            let width: Float = i == 2 ? 0.546 : 0.809
            box(point([width / 2 - 0.405, 0.041, 0.276 + Float(i) * 0.131]), [width, 0.021, 0.045],
                .slate, radius: 0.01, rotation: tilt)
        }
    }
}

extension SceneDrawing {
    /// Fictional readers. The reliefs on the phones use the same clothes and hair as the table models.
    enum PlanMember: CaseIterable {
        case sender, recipient, companion

        var shirt: SceneTint {
            switch self {
            case .sender: .blue
            case .recipient: .teal
            case .companion: .clay
            }
        }

        var hair: SceneTint {
            switch self {
            case .sender: .ink
            case .recipient: .leather
            case .companion: .grayHair
            }
        }
    }

    mutating func portrait(_ member: PlanMember, at center: V3, scale: Float,
                           plane: simd_quatf = simd_quatf(real: 1, imag: .zero)) {
        participant(member, at: center, size: V3(scale, scale, 0.35 * scale), plane: plane)
    }

    /// The neck is the origin. The shoulders stay on the base as the head turns.
    private mutating func participant(_ member: PlanMember, at center: V3, size: V3 = V3(repeating: 1),
                                      plane: simd_quatf = simd_quatf(real: 1, imag: .zero),
                                      look: simd_quatf = simd_quatf(real: 1, imag: .zero)) {
        func point(_ local: V3) -> V3 { center + plane.act(size * local) }
        func face(_ offset: V3) -> V3 { point(look.act(offset + [0, 0.176, 0.015])) }
        let pose = plane * look
        let shirt = member.shirt
        let hair = member.hair
        turned(point([0, -0.211, 0]), size * [0.662, 0.302, 0.384], .shoulders, shirt, rotation: plane)
        ball(point([0, -0.067, 0]), size * [0.332, 0.116, 0.313], .fabric, rotation: plane)
        ball(point([0, -0.016, 0]), size * [0.201, 0.245, 0.204], .skin, rotation: plane)
        turned(face(.zero), size * [0.345, 0.407, 0.365], .portraitFace, .skin, rotation: pose)
        // Cover the crown up to the fringe, including when a reader looks down at a copy.
        ball(face([0, 0.096, -0.03]), size * [0.39, 0.318, 0.409], hair, rotation: pose)
        switch member {
        case .sender:
            let sweep = pose * simd_quatf(angle: 0.23, axis: [0, 0, 1])
            ball(face([-0.022, 0.129, 0.127]), size * [0.3, 0.123, 0.148], hair, rotation: sweep)
        case .recipient:
            ball(face([0.063, 0.171, -0.143]), size * [0.189, 0.188, 0.186], hair, rotation: pose)
            ball(face([0, 0.143, 0.128]), size * [0.289, 0.104, 0.12], hair, rotation: pose)
        case .companion:
            ball(face([0, 0.158, 0.097]), size * [0.345, 0.117, 0.188], hair, rotation: pose)
        }
        for side: Float in [-1, 1] {
            ball(face([0.164 * side, -0.018, 0]), size * [0.058, 0.095, 0.065], .skin, rotation: pose)
            ball(face([0.153 * side, 0.065, 0.048]), size * [0.063, 0.134, 0.098], hair, rotation: pose)
            ball(face([0.064 * side, 0.051, 0.171]), size * [0.053, 0.013, 0.015], hair, rotation: pose)
            ball(face([0.064 * side, 0.008, 0.17]), size * [0.032, 0.043, 0.023], .ink, rotation: pose)
        }
        ball(face([0, -0.032, 0.178]), size * [0.055, 0.069, 0.051], .skin, rotation: pose)
        ball(face([0, -0.085, 0.164]), size * [0.075, 0.015, 0.02], .leather, rotation: pose)
    }
}
