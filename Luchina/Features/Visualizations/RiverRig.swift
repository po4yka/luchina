#if DEBUG
import Foundation
import simd

/// Full-size sections use the joint lengths from the recovery studies. The local
/// vertical runs from the hip to the crown, even when the body floats on its back.
struct RiverBody {
    let hip: V3
    let frame: simd_quatf
    let shirt: SceneTint

    init(_ hip: V3, pitch: Float = 0, yaw: Float = 0, shirt: SceneTint = .blue) {
        self.hip = hip
        self.frame = simd_quatf(angle: yaw, axis: [0, 1, 0]) * simd_quatf(angle: pitch, axis: [1, 0, 0])
        self.shirt = shirt
    }

    func at(_ x: Float, _ y: Float, _ z: Float) -> V3 { hip + frame.act([x, y, z]) }
    func shoulder(_ side: Float) -> V3 { at(side * 0.293, 0.64, 0) }
}

extension SceneDrawing {
    mutating func riverTorso(_ model: RiverBody, gaze: Float = 0) {
        let look = model.frame * simd_quatf(angle: gaze, axis: [1, 0, 0])
        let head = model.at(0, 0.752, 0) + look.act([0, 0.191, 0])
        recoveryTorso(model.hip, model.frame, model.shirt)
        rod(model.at(0, 0.68, 0), head, radius: 0.081, .skin)
        face(at: head, look: look, tiedHair: false)
    }

    mutating func riverReach(_ model: RiverBody, _ side: Float, _ target: V3, direction: V3, palm: V3,
                             flex: Float = 0.18, bend: V3? = nil) {
        let shoulder = model.shoulder(side)
        let delta = target - shoulder
        let wrist = shoulder + simd_normalize(delta) * min(0.784, simd_length(delta))
        let elbow = recoveryElbow(shoulder, wrist, bend ?? model.frame.act([side * 0.62, -0.52, -1]))
        recoveryArmLinks(shoulder, elbow, wrist, model.shirt)
        let axis = simd_normalize(direction)
        let normal = simd_normalize(palm - axis * simd_dot(axis, palm))
        fingers(wrist: wrist, forward: axis, palm: normal, side: side, flex: flex)
    }

    /// Solve the knee from the ankle so the stance foot never slides. No shadow
    /// follows an airborne foot up from the riverbed.
    mutating func riverLeg(_ model: RiverBody, _ side: Float, sole: V3, bed: Float) {
        let hip = model.at(0.146 * side, 0, 0)
        let ankle = sole + V3(0, 0.109, 0)
        let ray = simd_normalize(ankle - hip)
        let d = simd_distance(ankle, hip)
        let along = (0.57 * 0.57 - 0.553 * 0.553 + d * d) / (2 * d)
        let pole = V3(side * 0.24, 0, 1)
        let axis = simd_normalize(pole - ray * simd_dot(ray, pole))
        let knee = hip + ray * along + axis * sqrt(max(0, 0.57 * 0.57 - along * along))
        recoveryLeg(hip, knee, ankle)
        riverBoot(ankle, orientation: simd_quatf(angle: 0, axis: [1, 0, 0]))
        let clearance = max(0, sole.y - bed)
        contact([sole.x, bed, sole.z + 0.089], width: 0.27, depth: 0.52, strength: max(0, 0.54 - 12 * clearance))
    }

    private mutating func riverBoot(_ ankle: V3, orientation: simd_quatf) {
        let frame = orientation * simd_quatf(angle: .pi / 2, axis: [1, 0, 0])
        let center = ankle + orientation.act([0, -0.08, 0.089])
        turned(center, [0.181, 0.398, 0.058], .outsole, .rubber, rotation: frame)
        turned(center + orientation.act([0, 0.063, 0]), [0.18, 0.396, 0.121], .shoe, .fabric, rotation: frame)
        ball(ankle, V3(repeating: 0.161), .fabric)
        for z: Float in [0.08, 0.13] {
            box(ankle + orientation.act([0, 0.098 - 0.41 * z, z]), [0.115, 0.015, 0.024], .sand,
                radius: 0.006, rotation: orientation)
        }
    }

    /// Small knee and ankle rotations only. The current translates the whole body.
    mutating func riverKick(_ model: RiverBody, _ side: Float, beat: Float, feetUp: Bool = false) {
        let hip = model.at(0.146 * side, 0, 0)
        let flex: Float = feetUp ? 0.535 : 0.23
        let thigh = model.frame * simd_quatf(angle: -flex - 0.14 * beat * side, axis: [1, 0, 0])
        let shin = thigh * simd_quatf(angle: 0.38 + 0.12 * side * beat, axis: [1, 0, 0])
        let knee = hip + thigh.act([0, -0.57, 0])
        let ankle = knee + shin.act([0, -0.553, 0])
        recoveryLeg(hip, knee, ankle)
        riverBoot(ankle, orientation: shin * simd_quatf(angle: feetUp ? 0.11 : 0.45, axis: [1, 0, 0]))
    }

    /// Pack straps stay with the pack when it catches. The beacon belongs to the jacket.
    mutating func riverPack(_ pack: RiverBody, chest: Float, belt: Float) {
        box(pack.at(0, 0.389, -0.344), [0.588, 0.86, 0.345], .amber, radius: 0.132, rotation: pack.frame)
        box(pack.at(0, 0.302, -0.526), [0.476, 0.38, 0.108], .leather, radius: 0.052, rotation: pack.frame)
        box(pack.at(0, 0.649, -0.481), [0.545, 0.12, 0.118], .gold, radius: 0.05, rotation: pack.frame)
        for side: Float in [-1, 1] {
            let x = 0.19 * side
            let a = pack.at(x, 0.721, -0.283)
            let b = pack.at(x, 0.721, 0.129)
            let c = pack.at(x, 0.456, 0.192)
            let d = pack.at(side * 0.272, 0.094, 0.087)
            rod(a, b, radius: 0.039, .graphite)
            rod(b, c, radius: 0.039, .graphite)
            rod(c, d, radius: 0.032, .graphite)
            rod(d, pack.at(x, 0.075, -0.332), radius: 0.037, .graphite)
            for waist in [false, true] {
                let open = waist ? belt : chest
                let y: Float = waist ? 0.088 : 0.463
                let anchor = waist ? d : c
                let center = pack.at(side * (0.036 + open * 0.13), y - 0.126 * open, 0.233 + open * 0.043)
                let tint: SceneTint = waist ? .gold : .silver
                rod(anchor, center, radius: waist ? 0.038 : 0.026, tint)
                box(center, [0.073, 0.084, 0.059], .ink, radius: 0.015, rotation: pack.frame)
                box(center + pack.frame.act([0, 0, 0.031]), [0.048, 0.051, 0.011], tint,
                    radius: 0.005, rotation: pack.frame)
            }
        }
    }

    /// Smaller figures for plan views. FootTravel keeps the planted foot fixed
    /// along the path. Height is evaluated separately at each foot on a slope.
    mutating func currentWalker(_ start: V3, yaw: Float, travel: Float, t: Float, size: Float = 1,
                                tint: SceneTint = .amber, signal: Float = 0,
                                rise: (Float) -> Float = { _ in 0 }) {
        let q = simd_quatf(angle: yaw, axis: [0, 1, 0])
        let steps = max(1, Int(travel / (size * 0.159)))
        let walk = FootTravel(t, distance: travel, count: steps, clearance: travel == 0 ? 0 : 0.048 * size)
        func path(_ distance: Float) -> V3 { start + q.act([0, rise(distance), distance]) }
        let p = path(walk.advance)
        func local(_ x: Float, _ y: Float, _ z: Float) -> V3 { p + q.act(V3(x, y, z) * size) }
        let tilt = q * simd_quatf(angle: 0.119, axis: [1, 0, 0])
        turned(local(0, 0.492, 0.015), V3(0.229, 0.269, 0.163) * size, .jacket, tint, rotation: tilt)
        ball(local(0, 0.372, 0), V3(0.176, 0.101, 0.142) * size, .graphite, rotation: q)
        ball(local(0, 0.682, 0.036), V3(0.133, 0.167, 0.146) * size, .skin, rotation: q)
        ball(local(0, 0.725, 0.019), V3(0.146, 0.111, 0.151) * size, .ink, rotation: q)
        for side: Float in [-1, 1] {
            let foot = side < 0 ? walk.left : walk.right
            let ankle = path(foot.x) + q.act(V3(side * 0.063, 0.031, 0) * size) + V3(0, foot.y, 0)
            let hip = local(side * 0.05, 0.375, 0)
            let leg = ankle - hip
            let d = simd_length(leg)
            let pole = q.act([0, 0, 1])
            let kneeAxis = simd_normalize(pole - leg * (simd_dot(leg, pole) / (d * d)))
            let knee = (hip + ankle) / 2 + kneeAxis * sqrt(max(0, pow(0.183 * size, 2) - d * d / 4))
            rod(hip, knee, radius: 0.046 * size, .graphite)
            rod(knee, ankle, radius: 0.037 * size, .fabric)
            ball(knee, V3(repeating: 0.083 * size), .graphite)
            box(ankle + q.act(V3(0, -0.007, 0.027) * size), V3(0.076, 0.048, 0.14) * size,
                .rubber, radius: 0.018 * size, rotation: q)
            let wave = side > 0 ? signal : 0
            let swing = (walk.advance - foot.x) / size
            let shoulder = local(side * 0.096, 0.569, 0.022)
            let angle = min(0.9, max(-0.9, swing * 3)) + 2.48 * wave
            let elbow = shoulder + q.act(V3(side * 0.043, -0.123 * cos(angle), 0.123 * sin(angle)) * size)
            let hand = elbow + q.act(V3(0, -0.118 * cos(angle + 0.5), 0.118 * sin(angle + 0.5)) * size)
            rod(shoulder, elbow, radius: 0.039 * size, tint)
            rod(elbow, hand, radius: 0.029 * size, .skin)
            ball(hand, V3(repeating: 0.073 * size), .skin)
        }
    }
}
#endif
