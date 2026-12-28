#if DEBUG
import Foundation
import simd

/// Water is at y = 0. A body afloat rotates about the shoulder line. On land,
/// the same frame comes from the two legs, so the feet stay on their supports.
struct RescuePose {
    let chest: V3
    let frame, look: simd_quatf
    let coat: SceneTint
    var hip: V3 { point(0, -0.64, 0) }
    var head: V3 { point(0, 0.147, 0) + look.act([0, 0.155, 0]) }
    var mouth: V3 { head + look.act([0, -0.077, 0.152]) }

    init(_ chest: V3, yaw: Float, pitch: Float, gaze: Float? = nil, coat: SceneTint = .teal) {
        let bearing = simd_quatf(angle: yaw, axis: [0, 1, 0])
        self.init(chest, frame: bearing * simd_quatf(angle: pitch, axis: [1, 0, 0]),
                  look: bearing * simd_quatf(angle: gaze ?? pitch, axis: [1, 0, 0]), coat: coat)
    }

    init(_ chest: V3, frame: simd_quatf, look: simd_quatf, coat: SceneTint) {
        self.chest = chest
        self.frame = frame
        self.look = look
        self.coat = coat
    }

    func point(_ x: Float, _ y: Float, _ z: Float) -> V3 {
        chest + frame.act([x, y, z])
    }
}

extension SceneDrawing {
    mutating func rescueTorso(_ body: RescuePose, breathing: Float = 0, speaking: Float = 0) {
        recoveryTorso(body.hip, body.frame, body.coat, breath: breathing)
        rod(body.point(0, 0.06, 0), body.head, radius: 0.081, .skin)
        face(at: body.head, look: body.look, tiedHair: false)
        ball(body.mouth, [0.063, 0.011 + 0.045 * speaking, 0.019], .ink, rotation: body.look)
    }

    /// Hip abduction takes place about the forward axis. Knee and ankle flexion
    /// are then relative to the thigh and shin, including during a full roll.
    @discardableResult
    mutating func rescueLeg(_ body: RescuePose, _ side: Float, flex: Float = 0, bend: Float = 0,
                            spread: Float = 0, foot: Float = 0) -> V3 {
        let hips = body.frame * simd_quatf(angle: side * spread, axis: [0, 0, 1])
        let thigh = hips * simd_quatf(angle: -flex, axis: [1, 0, 0])
        let shin = thigh * simd_quatf(angle: bend, axis: [1, 0, 0])
        let ankleFrame = shin * simd_quatf(angle: foot, axis: [1, 0, 0])
        let hip = body.point(side * 0.146, -0.64, 0)
        let knee = hip + thigh.act([0, -0.57, 0])
        let ankle = knee + shin.act([0, -0.553, 0])
        recoveryLeg(hip, knee, ankle)
        let sole = ankle + ankleFrame.act([0, -0.08, 0.089])
        let shoe = ankleFrame * simd_quatf(angle: .pi / 2, axis: [1, 0, 0])
        turned(sole, [0.181, 0.398, 0.058], .outsole, .rubber, rotation: shoe)
        turned(sole + ankleFrame.act([0, 0.063, 0]), [0.18, 0.396, 0.121], .shoe, .fabric, rotation: shoe)
        ball(ankle, [0.17, 0.161, 0.183], .fabric)
        return ankle
    }

    /// The wrist stops at full extension. The pole vector selects the elbow side.
    mutating func rescueArm(_ body: RescuePose, _ side: Float, wrist target: V3, pole: V3,
                            along: V3, palm: V3, curl: Float = 0.08) {
        let shoulder = body.point(side * 0.293, 0, 0)
        let travel = target - shoulder
        let wrist = shoulder + simd_normalize(travel) * min(0.784, simd_length(travel))
        let elbow = recoveryElbow(shoulder, wrist, pole)
        recoveryArmLinks(shoulder, elbow, wrist, body.coat)
        let forward = simd_normalize(along)
        let normal = simd_normalize(palm - forward * simd_dot(forward, palm))
        fingers(wrist: wrist, forward: forward, palm: normal, side: side, flex: curl)
    }

    /// Align the finger curl axis with the implement before closing the grip.
    mutating func rescueGrip(_ body: RescuePose, _ side: Float, on target: V3, axis: V3,
                             palm: V3, pole: V3, curl: Float) {
        let line = simd_normalize(axis)
        let normal = simd_normalize(palm - line * simd_dot(line, palm))
        let forward = simd_cross(normal, line) * side
        let wrist = target - forward * 0.119 - normal * 0.038
        rescueArm(body, side, wrist: wrist, pole: pole, along: forward, palm: normal, curl: curl)
    }

    /// The opening has no bottom plane. The translucent skin and the far section
    /// leave the submerged legs visible in both the profile and the plan view.
    mutating func rescueWater(_ left: Float, _ right: Float, depth: Float, ice: Bool, t: Float) {
        let half = depth / 2
        let x = (left + right) / 2
        let width = right - left
        box([x, -0.015, 0], [width, 0.03, depth], .glass, radius: 0.014)
        box([x, -0.132, -half], [width, 0.249, 0.065], .water, radius: 0.022)
        contact([x, -0.257, -half], width: width + 0.17, depth: 0.246, strength: 0.21)
        box([x, -0.009, half], [width, 0.018, 0.027], .water, radius: 0.008)
        for side: Float in [-1, 1] {
            let edge = side * half
            for i in 0 ..< 4 {
                let wave = sin(Float(i) * 2.19 + 7 * t)
                let u = (Float(i) + 0.47) / 4
                let crest = V3(left + width * u + wave * 0.03, 0.005, edge - side * (0.19 + 0.064 * wave))
                ball(crest, [width * 0.163, 0.027 + wave * 0.009, 0.052], .water)
                ball(crest + [0.05, 0.01, 0.017], [width * 0.086, 0.019, 0.026], .porcelain)
            }
            if ice {
                box([x, 0.01, edge + side * 0.128], [width, 0.137, 0.273], .sky, radius: 0.032)
                box([x, 0.084, edge + side * 0.132], [width, 0.036, 0.271], .porcelain, radius: 0.016)
                for i in 0 ..< 7 {
                    let a = Float(i) * 1.75
                    let px = left + (Float(i) + 0.5) * width / 7
                    let piece = V3(px, 0.038, edge - side * (0.004 + 0.034 * sin(a)))
                    let tilt = simd_quatf(angle: 0.44 * cos(a), axis: [0, 1, 0])
                    box(piece, [width * 0.114, 0.099, 0.177], .porcelain, radius: 0.013, rotation: tilt)
                }
            }
        }
    }

    /// Crests propagate from the point of displacement. No ripple follows a
    /// released object through the air or appears at the feet on dry ground.
    mutating func rescueRipple(_ center: V3, _ amount: Float, radius: Float) {
        let extent = radius * (0.51 + 0.49 * amount)
        for i in 0 ..< 8 {
            let a = Float(i) * .pi / 4
            let arc = V3(center.x + extent * sin(a), 0.009, center.z + extent * cos(a))
            let frame = simd_quatf(angle: a, axis: [0, 1, 0])
            ball(arc, [extent * 0.67, 0.037 - 0.021 * amount, 0.042], i.isMultiple(of: 2) ? .water : .porcelain,
                 rotation: frame)
        }
    }

    mutating func rescueBank(ice: Bool, edge: Float = -0.7, width: Float = 1.9, depth: Float = 3.2) {
        let x = edge - width / 2
        box([x, -0.053, 0], [width, 0.366, depth], .wood, radius: 0.062)
        box([x, 0.152, 0], [width, 0.056, depth], ice ? .porcelain : .sand, radius: 0.025)
        contact([x, -0.237, 0], width: width + 0.63, depth: depth + 0.54)
        for i in 0 ..< 8 {
            let z = depth * ((Float(i) + 0.5) / 8 - 0.5)
            let w = cos(Float(i) * 4.67)
            ball([edge - 0.017, -0.017, z], [0.148 + w * 0.046, 0.195 + w * 0.039, depth * 0.106], .slate)
        }
    }

    /// Planted feet and a low centre of mass for the helper on the bank.
    mutating func shoreHelper(_ x: Float, lean: Float, low: Bool, gaze: Float = 0.46,
                              voice: Float = 0, floor: Float = 0.18) -> RescuePose {
        let helper = Mannequin(x: x, yaw: .pi / 2, shirt: .blue, shin: low ? 0.66 : 0.036,
                               thigh: low ? 1.58 : 0.039, lean: lean, gaze: gaze, floorY: floor)
        let body = RescuePose(helper.chest, frame: helper.torso, look: helper.look, coat: helper.shirt)
        rescueTorso(body, speaking: voice)
        for side: Float in [-1, 1] { leg(helper, side: side) }
        return body
    }

    mutating func rescueVoice(_ start: V3, direction: V3, progress: Float) {
        let axis = simd_normalize(direction)
        let across = simd_normalize(simd_cross(axis, [0, 0, 1]))
        for i in 0 ..< 3 {
            let u = Float(i) / 3
            let radius = 0.09 + u * 0.18
            let center = start + axis * (0.19 + 0.42 * u + 0.16 * progress)
            group(visible: progress > u) { drawing in
                for j in -2 ... 2 {
                    let offset = Float(j) * 0.43
                    let ray = across * sin(offset) + axis * cos(offset)
                    drawing.ball(center + ray * radius, V3(repeating: 0.046), .amber)
                }
            }
        }
    }
}
#endif
