import Foundation
import simd

private let alongArm = simd_quatf(angle: -.pi / 2, axis: [0, 0, 1])
private let band = SceneProfile([
    [0, 0.94], [0.1, 1], [0.9, 1], [1, 0.94], [1, 0.82], [0, 0.82]
], hollow: true)

extension SceneDrawing {
    mutating func bleedContact(_ t: Float) {
        box([-0.069, 0.032, 0], [1.251, 0.064, 0.698], .slate, radius: 0.025)
        contact([-0.069, 0, 0], width: 1.49, depth: 0.854)
        contact([-0.073, 0.065, 0], width: 1.164, depth: 0.3)
        let scale: Float = 2.3, wound = V3(-0.229, 0.255, 0)
        func arm(_ look: ScenePerson.Look, _ side: BodyPose.Side, shirt: SceneTint? = nil) -> ScenePerson {
            var person = ScenePerson(look, .stand(), scale: scale, shirt: shirt)
            person.sides = [side]
            return person
        }
        var hurt = arm(.arms, .left)
        hurt.touch(.left, [0.297, 0.088, 0], fingers: [1, 0.03, 0], palm: [0, -1, 0], curl: SIMD8(repeating: 0.04))
        hurt.forearm(.left, from: [-1, 0.07, 0])
        person(hurt)
        let elbow = hurt.joints.position("lowerarm01_L")
        rod(elbow - [0.12, 0, 0], elbow + [0.04, 0, 0], radius: 0.13, .blue)
        rod(elbow + [0.028, 0, 0], elbow + [0.05, 0, 0], radius: 0.132, .fabric)
        cylinder(wound, radius: 0.036, height: 0.016, .amber, rotation: simd_quatf(angle: -0.36, axis: [0, 0, 1]))
        for side: Float in [-1, 1] {
            box([wound.x, 0.069, side * 0.2], [0.042, 0.009, 0.072], .gold, radius: 0.004)
        }
        let reach = phase(t, 0, 0.62), press = phase(t, 0.56, 0.84)
        let palm = wound + V3(0.06, 0.32, -0.16) * (1 - reach) + V3(0, 0.022 - 0.022 * press, 0)
        var helper = arm(.helperArms, .right, shirt: .teal)
        helper.touch(.right, palm, fingers: [0.1, -0.12 * reach, 1], palm: [0, -1, -0.1], curl: BodyPose.softHand * (1 + 0.9 * press))
        helper.forearm(.right, from: [-0.12, 0.62 + 0.12 * press, -1])
        person(helper)
        contact([wound.x, wound.y, 0], width: 0.19, depth: 0.237, strength: 0.15 * reach + 0.25 * press)
    }

    mutating func clothContact(_ t: Float) {
        restingArm()
        handOnArm(t)
    }

    mutating func clearWrist(_ t: Float) {
        restingArm()
        let release = phase(t, 0, 0.32)
        let lift = phase(t, 0.25, 0.62)
        let remove = phase(t, 0.57, 0.93)
        let dial = V3(0.056, 0.229, 0) + [0, 0.267 * lift, -0.141 * lift]
        box(dial, [0.115, 0.033, 0.123], .aluminum, radius: 0.015)
        box(dial + [0, 0.016, 0], [0.1, 0.01, 0.11], .ink, radius: 0.005)
        cylinder(dial + [0, 0.023, 0], radius: 0.038, height: 0.005, .slate)
        for end: V3 in [[0.019, 0, 0.018], [-0.013, 0, -0.027]] {
            let p = dial + V3(0, 0.026, 0)
            rod(p, p + end, radius: 0.0035, .porcelain)
        }
        for side: Float in [-1, 1] {
            var p = dial + V3(0, -0.004, 0.054 * side)
            for part in 0 ..< 7 {
                let angle = (0.608 + Float(part) * 0.315) * (1 - release * 0.94)
                let end = p + V3(0, -sin(angle), side * cos(angle)) * 0.026
                let tilt = simd_quatf(angle: side * angle, axis: [1, 0, 0])
                box((p + end) / 2, [0.064, 0.013, 0.028], part == 6 ? .aluminum : .leather,
                    radius: 0.004, rotation: tilt)
                p = end
            }
        }
        let ring = V3(0.274 + 0.225 * remove, 0.139, 0.016)
        turned(ring, [0.046, 0.019, 0.046], band, .gold, rotation: alongArm)
        ball(ring + [0, 0.022, 0], [0.022, 0.014, 0.021], .brass)
    }

    mutating func legSupport(_ t: Float) {
        box([0, 0.033, 0], [1.995, 0.066, 1.636], .slate, radius: 0.032)
        contact([0, 0, 0], width: 2.31, depth: 1.94)
        contact([0, 0.067, 0], width: 1.927, depth: 0.537)
        let knee = V3(-0.138, 0.232, 0)
        let ankle = V3(0.559, 0.184, 0)
        limb([-0.783, 0.25, 0], knee, width: 0.364, overlap: 0.207, profile: .trousers, tint: .fabric)
        ball(knee, [0.302, 0.296, 0.276], .fabric)
        limb(knee, ankle, width: 0.269, overlap: 0.137, profile: .shin, tint: .fabric)
        rod(ankle - [0.096, 0, 0], ankle + [0.056, 0, 0], radius: 0.095, .teal)
        let foot = simd_quatf(angle: -0.174, axis: [0, 0, 1])
        turned(ankle + [0.09, 0.099, 0], [0.217, 0.425, 0.194], .shoe, .graphite, rotation: foot)
        turned(ankle + [0.18, 0.086, 0], [0.056, 0.433, 0.199], .outsole, .rubber, rotation: foot)
        for i in 0 ..< 3 {
            box(ankle + V3(0.001 + Float(i) * 0.007, 0.102 + Float(i) * 0.036, 0),
                [0.021, 0.017, 0.116], .silver, radius: 0.008, rotation: foot)
        }
        for side: Float in [-1, 1] {
            let travel = side < 0 ? phase(t, 0, 0.48) : phase(t, 0.42, 0.94)
            let z = side * (0.614 - 0.321 * travel)
            let center = V3(-0.074, 0.221, z)
            contact([center.x, 0.067, z], width: 1.58, depth: 0.49)
            turned(center, [0.31, 1.352, 0.31], .knuckle, .sage, rotation: alongArm)
            box(center + [0, 0.128, side * 0.059], [1.247, 0.049, 0.113], .teal, radius: 0.024)
            for sign: Float in [-1, 1] {
                cylinder(center + V3(0.496 * sign, 0, 0), radius: 0.157, height: 0.043, .teal, rotation: alongArm)
                for layer in 0 ..< 3 {
                    let x = sign * (0.638 + 0.013 * Float(layer))
                    let r = 0.11 - 0.032 * Float(layer)
                    turned(center + [x, 0, 0], [2 * r, 0.029, 2 * r], band, .sage, rotation: alongArm)
                }
            }
        }
    }
}

private extension SceneDrawing {
    mutating func restingArm() {
        box([-0.069, 0.032, 0], [1.251, 0.064, 0.698], .slate, radius: 0.025)
        contact([-0.069, 0, 0], width: 1.49, depth: 0.854)
        contact([-0.073, 0.065, 0], width: 1.164, depth: 0.36)
        let elbow = V3(-0.491, 0.181, 0)
        let wrist = V3(0.113, 0.139, 0)
        limb(elbow, wrist, width: 0.209, overlap: 0.071, profile: .forearm, tint: .skin)
        ball(elbow, [0.192, 0.203, 0.203], .skin)
        rod(elbow - [0.098, 0, 0], elbow + [0.039, 0, 0], radius: 0.116, .blue)
        rod(elbow + [0.028, 0, 0], elbow + [0.047, 0, 0], radius: 0.117, .fabric)
        ball(wrist, [0.124, 0.123, 0.128], .skin)
        ball([0.181, 0.14, 0], [0.181, 0.114, 0.165], .skin)
        for lane in 0 ..< 4 {
            let z = (Float(lane) - 1.5) * 0.032
            var joint = V3(0.236, 0.139, z)
            let length: Float = [0.124, 0.143, 0.134, 0.101][lane]
            for fraction: Float in [0.46, 0.31, 0.23] {
                let end = joint + V3(length * fraction, 0, 0)
                limb(joint, end, width: 0.031, overlap: 0.018, profile: .knuckle, tint: .skin)
                joint = end
            }
            ball(joint + [-0.007, 0.013, 0], [0.026, 0.007, 0.021], .nail)
        }
        limb(wrist + [0.04, 0, -0.042], [0.2, 0.145, -0.101], width: 0.055, overlap: 0.035, profile: .knuckle, tint: .skin)
        limb([0.2, 0.145, -0.101], [0.258, 0.128, -0.126], width: 0.041, overlap: 0.029, profile: .knuckle, tint: .skin)
    }

    mutating func handOnArm(_ t: Float) {
        let center = V3(-0.229, 0.254, 0)
        cylinder(center, radius: 0.036, height: 0.009, .amber)
        for side: Float in [-1, 1] {
            box([center.x, 0.069, side * 0.162], [0.042, 0.009, 0.072], .gold, radius: 0.004)
        }
        let settle = phase(t, 0, 0.47)
        let press = phase(t, 0.49, 0.82)
        let cloth = center + V3(0, 0.022 + 0.121 * (1 - settle), 0)
        box(cloth, [0.181, 0.035, 0.189], .porcelain, radius: 0.014)
        for side: Float in [-1, 1] {
            box(cloth + [0.075 * side, 0, 0], [0.01, 0.036, 0.174], .sky, radius: 0.004)
        }
        let target = V3(-0.069, 0.2615, 0)
        let palm = target + V3(0.115, 0.217, 0) * (1 - press)
        let wrist = palm + V3(0, 0, -0.049)
        let elbow = wrist + V3(0, 0.185, -0.321)
        fingers(wrist: wrist, forward: [0, 0, 1], palm: [0, -1, 0], side: 1, flex: 0.062)
        ball(wrist, [0.097, 0.081, 0.093], .skin)
        limb(elbow, wrist, width: 0.14, overlap: 0.039, profile: .forearm, tint: .skin)
        rod(elbow - [0, -0.045, 0.078], elbow, radius: 0.077, .teal)
        contact([target.x, target.y - 0.0385, 0], width: 0.19, depth: 0.237, strength: press * 0.4)
    }
}
