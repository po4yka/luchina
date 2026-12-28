import Foundation
import simd

// These poses show joint motion and the transfer of an object. They give no first aid instructions.
extension SceneDrawing {
    /// Flex the fingers from the little finger to the index finger. The thumb folds last.
    mutating func hand(_ t: Float) {
        cylinder([0, 0.055, 0], radius: 0.71, height: 0.11, .slate)
        cylinder([0, 0.125, 0], radius: 0.53, height: 0.04, .silver)
        box([0, 0.36, 0], [0.69, 0.49, 0.41], .blue, radius: 0.16)
        box([0, 0.48, 0], [0.715, 0.075, 0.435], .sky, radius: 0.035)
        ball([0, 0.69, 0], [0.79, 0.65, 0.385], .porcelain)
        box([0, 1.05, 0], [0.97, 0.93, 0.34], .porcelain, radius: 0.165)
        ball([-0.27, 0.88, 0.094], [0.46, 0.71, 0.278], .porcelain)
        ball([0.29, 0.985, 0.075], [0.36, 0.72, 0.252], .porcelain)

        // Root, three segment lengths, lateral angle and radius. The knuckles follow the palm arch.
        let fingers: [(V3, V3, Float, Float)] = [
            ([-0.358, 1.46, 0.035], [0.45, 0.29, 0.22], -0.14, 0.112),
            ([-0.115, 1.49, 0.035], [0.48, 0.33, 0.23], -0.035, 0.116),
            ([0.13, 1.46, 0.035], [0.446, 0.31, 0.215], 0.065, 0.109),
            ([0.352, 1.38, 0.035], [0.35, 0.227, 0.176], 0.21, 0.092),
        ]
        for (i, finger) in fingers.enumerated() {
            let (root, lengths, spread, radius) = finger
            let flex = phase(t, 0.045 * Float(3 - i), 0.61 + 0.045 * Float(3 - i))
            let side = spread * (1 - 0.86 * flex)
            let angles: V3 = [1.27, 2.92, 3.87]
            var base = root
            for j in 0 ..< 3 {
                let a = angles[j] * flex
                let axis = V3(sin(side) * cos(a), cos(side) * cos(a), sin(a))
                let end = base + axis * lengths[j]
                segment(base, end, radius * (1 - 0.076 * Float(j)), tip: j == 2)
                base = end
            }
        }

        // Rotate the thumb around the base of the palm before bringing it across the fingers.
        let lift = phase(t, 0, 0.54)
        let fold = phase(t, 0.58, 1)
        let thumb: [(V3, V3, V3)] = [
            ([-0.86, 0.47, 0.08], [-0.60, 0.48, 0.65], [-0.36, 0.50, 0.80]),
            ([-0.5, 0.85, 0.14], [-0.22, 0.65, 0.74], [0.64, 0.34, 0.69]),
            ([-0.22, 0.97, 0.1], [0.14, 0.72, 0.68], [0.97, 0.02, 0.2]),
        ]
        var base = V3(-0.31, 0.67, 0.03)
        let lengths: V3 = [0.47, 0.34, 0.26]
        for (i, pose) in thumb.enumerated() {
            let (open, raised, closed) = pose
            let direction = open + (raised - open) * lift + (closed - raised) * fold
            let end = base + simd_normalize(direction) * lengths[i]
            segment(base, end, 0.144 - Float(i) * 0.012, tip: i == 2)
            base = end
        }
    }

    private mutating func segment(_ base: V3, _ end: V3, _ radius: Float, tip: Bool) {
        ball(base, V3(repeating: radius * 2), .amber)
        rod(base, end, radius: radius * 0.93, .porcelain)
        if tip { ball(end, V3(repeating: radius * 1.86), .porcelain) }
    }

    /// Keep both soles on the platform as the knees flex and the arms rise.
    mutating func body(_ t: Float) {
        cylinder([0, 0.035, 0], radius: 1.03, height: 0.07, .slate)
        cylinder([0, 0.08, 0], radius: 0.944, height: 0.02, .silver)
        person(Mannequin(x: 0, yaw: -0.67, bend: phase(t, 0, 1), shirt: .blue))
    }

    /// Each person holds both rails on their side of the case. Both grips stay closed during the transfer.
    mutating func pair(_ t: Float) {
        box([0, 0.045, 0], [3.56, 0.09, 1.52], .slate, radius: 0.044)
        let offer = phase(t, 0, 0.45)
        let receive = phase(t, 0.55, 1)
        let center = V3(0.34 * (offer + receive - 1), 1.54 + 0.14 * (offer - receive), 0)
        box(center, [0.43, 0.32, 0.68], .amber, radius: 0.055)
        box(center + [0, 0.101, 0], [0.446, 0.044, 0.703], .graphite, radius: 0.017)
        box(center + [0, 0.163, 0], [0.42, 0.075, 0.67], .gold, radius: 0.036)
        for side: Float in [-1, 1] {
            let grip = center + V3(side * 0.34, 0, 0)
            rod(grip - [0, 0, 0.39], grip + [0, 0, 0.39], radius: 0.024, .graphite)
            for z: Float in [-0.16, 0.16] {
                let p = grip + V3(0, 0, z)
                rod(p, p - V3(side * 0.135, 0, 0), radius: 0.02, .graphite)
            }
            let actor = Mannequin(x: side * 1.09, yaw: -side * .pi / 2, bend: 0, shirt: side < 0 ? .blue : .teal)
            let release = side < 0 ? receive : 1 - offer
            let rest = V3(side * 0.91, 1.14, 0)
            person(actor, grip: grip + (rest - grip) * release)
        }
    }

    private mutating func person(_ actor: Mannequin, grip: V3? = nil) {
        let up = actor.up
        let hip = actor.hip
        let chest = actor.chest
        let turn = simd_quatf(angle: actor.bend * 0.34, axis: actor.right) * actor.facing
        ball(hip, [0.482, 0.32, 0.369], .graphite, rotation: turn)
        ball(hip + up * 0.275, [0.465, 0.674, 0.35], actor.shirt, rotation: turn)
        ball(hip + up * 0.51, [0.646, 0.498, 0.405], actor.shirt, rotation: turn)
        ball(hip + up * 0.115, [0.49, 0.117, 0.375], .slate, rotation: turn)
        let head = chest + up * 0.147 + V3(0, 0.156, 0)
        rod(chest, head, radius: 0.094, .sand)
        ball(chest + up * 0.083, [0.273, 0.078, 0.244], .ink, rotation: turn)
        ball(head, [0.286, 0.36, 0.33], .porcelain, rotation: actor.facing)
        ball(head + actor.forward * 0.055 - [0, 0.082, 0], [0.235, 0.24, 0.244], .porcelain, rotation: actor.facing)
        ball(head + actor.forward * 0.168 - [0, 0.05, 0], [0.055, 0.081, 0.056], .porcelain, rotation: actor.facing)
        for side: Float in [-1, 1] {
            let outward = actor.right * side
            ball(head + outward * 0.139 - [0, 0.04, 0], [0.042, 0.09, 0.068], .sand, rotation: actor.facing)
            let ankle = actor.ankle + outward * 0.19
            let knee = actor.knee + outward * 0.19
            let foot = ankle + actor.forward * 0.095 - [0, 0.066, 0]
            box(foot, [0.165, 0.086, 0.396], .ink, radius: 0.041, rotation: actor.facing)
            ball(foot + [0, 0.05, 0], [0.163, 0.146, 0.38], .graphite, rotation: actor.facing)
            limb(ankle, knee, 0.088, .slate)
            limb(knee, hip + outward * 0.15, 0.123, .graphite)
            ball(knee, [0.172, 0.172, 0.172], .amber)
            let shoulder = chest + outward * 0.293
            let (elbow, hand) = actor.arm(shoulder, grip: grip.map { $0 + outward * 0.293 })
            let wrist = hand + simd_normalize(elbow - hand) * 0.092
            ball(shoulder, V3(repeating: 0.19), actor.shirt)
            limb(shoulder, elbow, 0.092, actor.shirt)
            ball(elbow, V3(repeating: 0.138), .amber)
            limb(elbow, wrist, 0.073, .porcelain)
            ball(wrist, V3(repeating: 0.105), .silver)
            let palm = simd_quatf(from: [0, 1, 0], to: simd_normalize(hand - wrist))
            ball(hand, [0.137, 0.212, 0.137], .porcelain, rotation: palm)
            ball(hand - outward * 0.058, [0.074, 0.121, 0.074], .sand, rotation: palm)
        }
    }

    private mutating func limb(_ from: V3, _ to: V3, _ radius: Float, _ tint: SceneTint) {
        let span = to - from
        rod(from, to, radius: radius * 0.65, tint)
        ball((from + to) * 0.5, [2 * radius, simd_length(span) * 1.07, 2 * radius], tint,
             rotation: simd_quatf(from: [0, 1, 0], to: simd_normalize(span)))
    }
}

private func phase(_ t: Float, _ start: Float, _ end: Float) -> Float {
    let x = max(0, min(1, (t - start) / (end - start)))
    return x * x * (3 - 2 * x)
}

/// The lower body uses forward kinematics from two fixed ankles. Arm lengths are the same in both scenes.
private struct Mannequin {
    let facing: simd_quatf
    let bend: Float
    let shirt: SceneTint
    let ankle: V3
    let knee: V3
    let hip: V3
    let up: V3
    let chest: V3
    var forward: V3 { facing.act([0, 0, 1]) }
    var right: V3 { facing.act([1, 0, 0]) }

    init(x: Float, yaw: Float, bend: Float, shirt: SceneTint) {
        self.bend = bend
        self.shirt = shirt
        facing = simd_quatf(angle: yaw, axis: [0, 1, 0])
        let front = facing.act([0, 0, 1])
        let shin = 0.04 + bend * 0.5
        let thigh = 0.11 + bend * 0.97
        ankle = [x, 0.199, 0]
        knee = ankle + (front * sin(shin) + V3(0, cos(shin), 0)) * 0.553
        hip = knee + (V3(0, cos(thigh), 0) - front * sin(thigh)) * 0.57
        up = front * sin(bend * 0.34) + V3(0, cos(bend * 0.34), 0)
        chest = hip + up * 0.64
    }

    func arm(_ shoulder: V3, grip: V3?) -> (elbow: V3, hand: V3) {
        let upper: Float = 0.41
        let lower: Float = 0.46 // Includes the distance from the wrist to the grip.
        guard let grip else {
            let a = 1.45 * bend
            let b = 0.27 + 1.43 * bend
            let elbow = shoulder + (forward * sin(a) - V3(0, cos(a), 0)) * upper
            return (elbow, elbow + (forward * sin(b) - V3(0, cos(b), 0)) * lower)
        }
        // Intersect the two arm circles in the vertical plane. Use the lower elbow position.
        let delta = grip - shoulder
        let distance = simd_length(delta)
        let along = (upper * upper - lower * lower + distance * distance) / (2 * distance)
        let offset = sqrt(max(0, upper * upper - along * along))
        let down = simd_cross(right, delta)
        let elbow = shoulder + (delta * along + down * offset) / distance
        return (elbow, grip)
    }
}
