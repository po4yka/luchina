import simd

private extension SceneProfile {
    static let shaft = SceneProfile([
        [0, 0.58], [0.04, 0.92], [0.09, 1], [0.16, 0.79], [0.26, 0.57],
        [0.58, 0.48], [0.76, 0.56], [0.86, 0.74], [0.93, 0.96], [0.98, 0.88], [1, 0.62]
    ])
    static let ribBand = SceneProfile([
        [0, 0.95], [0.17, 0.99], [0.5, 1], [0.85, 0.985], [1, 0.95],
        [1, 0.895], [0.73, 0.86], [0.25, 0.86], [0, 0.89]
    ], hollow: true)
    static let vertebra = SceneProfile([
        [0, 0.8], [0.16, 1], [0.49, 0.88], [0.81, 1], [1, 0.81]
    ])
}

/// A motion diagram. The bands indicate the volume of the chest. The limb endpoints
/// come from the clothed figure. They do not depend on the dimensions of the meshes.
extension SceneDrawing {
    private mutating func shaft(_ a: V3, _ b: V3, _ width: Float) {
        let link = b - a
        let rotation = simd_quatf(from: [0, 1, 0], to: simd_normalize(link))
        turned((a + b) / 2, [width, simd_length(link), width], .shaft, .bone, rotation: rotation)
    }

    mutating func trunkJoints(_ actor: Mannequin, reach: Float, head: V3) {
        func point(_ y: Float, _ z: Float) -> V3 { actor.hip + actor.torso.act([0, y, z]) }
        let pelvicTilt = simd_slerp(actor.facing, actor.torso, 0.45)
        let girdle = actor.hip + pelvicTilt.act([0, 0.05, 0])
        turned(girdle, [0.411, 0.052, 0.262], .ribBand, actor.shirt, rotation: pelvicTilt)
        let sacrum = actor.hip + pelvicTilt.act([0, 0.036, -0.092])
        for side: Float in [-1, 1] {
            let lateral = actor.right * side
            let hip = actor.hip + lateral * 0.146
            let wing = girdle + lateral * 0.155
            let turn = pelvicTilt * simd_quatf(angle: -side * 0.46, axis: [0, 0, 1])
            ball(wing, [0.092, 0.184, 0.207], .bone, rotation: turn)
            rod(sacrum, wing, radius: 0.048, .bone)
            rod(hip, actor.hip + pelvicTilt.act([0, -0.027, 0.079]), radius: 0.027, .bone)
        }

        let lumbar = point(0.212, -0.051)
        let thorax = point(0.515, -0.125)
        let neck = point(0.732, -0.039)
        for (a, b) in [(sacrum, lumbar), (lumbar, thorax), (thorax, neck)] {
            rod(a, b, radius: 0.032, .slate)
            let align = simd_quatf(from: [0, 1, 0], to: simd_normalize(b - a))
            for step: Float in [0.125, 0.375, 0.625, 0.875] {
                let mid = a + (b - a) * step
                turned(mid, [0.098, simd_distance(a, b) * 0.214, 0.095], .vertebra, .bone, rotation: align)
            }
        }
        rod(neck, head, radius: 0.049, .bone)
        ball(neck, V3(repeating: 0.105), .teal)

        let tilt = actor.torso * simd_quatf(angle: 0.15, axis: [1, 0, 0])
        for (i, width) in [Float(0.369), 0.43, 0.456, 0.448, 0.392].enumerated() {
            let center = point(0.342 + Float(i) * 0.065, 0.012)
            turned(center, [width, 0.035, width * 0.69], .ribBand, .bone, rotation: tilt)
        }
        shaft(point(0.35, 0.13), point(0.623, 0.145), 0.071)
        for side: Float in [-1, 1] {
            let shoulder = actor.shoulder(side: side, reach: reach)
            let crest = point(0.67, 0.098) + actor.right * (side * 0.135)
            rod(point(0.623, 0.145), crest, radius: 0.023, .bone)
            rod(crest, shoulder, radius: 0.024, .bone)
            let scapula = point(0.565, -0.097) + actor.right * (side * 0.133)
            shaft(scapula, shoulder, 0.076)
        }
    }

    mutating func legJoints(hip: V3, knee: V3, ankle: V3, outward: V3, forward: V3) {
        shaft(hip, knee, 0.113)
        ball(hip, V3(repeating: 0.129), .teal)
        shaft(knee, ankle, 0.092)
        let lower = ankle - knee
        shaft(knee + lower * 0.094 + outward * 0.055, ankle + outward * 0.046, 0.038)
        ball(knee, V3(repeating: 0.122), .amber)
        let bend = simd_normalize(hip - knee) + simd_normalize(ankle - knee)
        let front = simd_normalize(forward - bend * 0.5)
        ball(knee + front * 0.06, V3(repeating: 0.056), .gold)
        ball(ankle, V3(repeating: 0.098), .teal)
        let heel = ankle - forward * 0.046 - V3(0, 0.037, 0)
        ball(heel, V3(repeating: 0.087), .bone)
        for lane: Float in [-1, 0, 1] {
            let toe = ankle + forward * (0.246 - 0.014 * lane) + outward * (0.047 * lane) - V3(0, 0.042, 0)
            rod(ankle, toe, radius: 0.014, .bone)
            ball(toe, V3(repeating: 0.035), .bone)
        }
    }

    mutating func armJoints(shoulder: V3, elbow: V3, wrist: V3, outward: V3, thumbSide: V3) {
        shaft(shoulder, elbow, 0.081)
        ball(shoulder, V3(repeating: 0.128), .amber)
        ball(elbow, V3(repeating: 0.095), .amber)
        // Keep the radius on the thumb side of the wrist as the palm turns down.
        // Offset the middle of the radius so it can pass around the ulna.
        let forearm = wrist - elbow
        let axis = simd_normalize(forearm)
        let radial = simd_normalize(thumbSide - axis * simd_dot(thumbSide, axis))
        let near = elbow + outward * 0.024
        let far = wrist + radial * 0.025
        let across = simd_cross(axis, outward)
        let middle = (near + far) / 2 + across * (0.022 * (1 - simd_dot(outward, radial)))
        shaft(elbow - outward * 0.022, wrist - radial * 0.019, 0.044)
        rod(near, middle, radius: 0.015, .bone)
        rod(middle, far, radius: 0.015, .bone)
        ball(middle, V3(repeating: 0.03), .bone)
        ball(wrist, V3(repeating: 0.072), .teal)
    }
}
