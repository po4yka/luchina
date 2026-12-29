#if DEBUG
import Foundation
import simd

private let upRest = V3(0, 1, 0)
private let acrossRest = V3(1, 0, 0)
private let frontRest = V3(0, 0, 1)
private let restFrame = simd_quatf(real: 1, imag: .zero)

extension SceneDrawing {
    /// Two schematic sections. The carriage follows the front wall. The back never descends.
    mutating func ribReturn(_ t: Float) {
        box([0, 0.047, 0], [2.02, 0.094, 0.71], .slate, radius: 0.043)
        contact([0, 0, 0], width: 2.26, depth: 0.91)
        for youth in [false, true] {
            let x: Float = youth ? 0.44 : -0.53
            let height: Float = youth ? 0.625 : 0.468
            let width: Float = youth ? 0.839 : 0.677
            let base: Float = 0.094
            // Stagger the motion but show both sections under load in the middle still.
            let released: Float = youth ? 0.97 : 0.71
            let fraction = youth ? phase(t, 0.28, 0.48) - phase(t, 0.73, released)
                                 : phase(t, 0.04, 0.23) - phase(t, 0.52, released)
            let deflection = (youth ? 0.165 : height / 3) * fraction
            let depth = height - deflection
            let surface = base + depth
            let skin: SceneTint = youth ? .blue : .teal
            // A spine, a sternum and two curved rib sections identify the front and back.
            ball([x, base + depth / 2, 0], [width, depth, 0.451], skin)
            ball([x, base + 0.071, 0.2], [0.116, 0.109, 0.103], .bone)
            rod([x, base + 0.07, 0.24], [x, base + 0.07, 0.263], radius: 0.022, .slate)
            for side: Float in [-1, 1] {
                var last = V3(x + 0.022 * side, base + 0.056, 0.223)
                for i in 1 ... 12 {
                    let theta = Float(i) * .pi / 12
                    let next = V3(x + side * width * 0.41 * sin(theta),
                                  base + depth / 2 - (depth / 2 - 0.056) * cos(theta), 0.223)
                    rod(last, next, radius: 0.016, .bone)
                    last = next
                }
            }
            box([x, surface - 0.047, 0.226], [0.153, 0.042, 0.045], .bone, radius: 0.015)
            box([x, surface + 0.026, 0], [0.251, 0.052, 0.357], .porcelain, radius: 0.023)
            cylinder([x, surface + 0.145, 0], radius: 0.044, height: 0.186, .aluminum)
            cylinder([x, surface + 0.255, 0], radius: 0.136, height: 0.034, .amber)
            let rail = V3(x - width * 0.5 - 0.04, base, 0.203)
            rod(rail, rail + upRest * height, radius: 0.012, .silver)
            rod(rail + upRest * height, rail + V3(width * 0.4, height, 0), radius: 0.01, .sky)
            let low: Float = 0.18
            let high: Float = youth ? 0.15 : height / 3
            rod(rail + upRest * (height - low), rail + upRest * (height - high), radius: 0.025, .gold)
            let tip = V3(rail.x, surface, 0.266)
            rod(tip, [x, surface, tip.z], radius: 0.008, .amber)
            ball(tip, V3(repeating: 0.049), .amber)
            group(visible: t >= released) { drawing in
                drawing.ball([rail.x, base + height, 0.262], V3(repeating: 0.072), .water)
            }
        }
    }

    /// No transition between two acceptable resting positions. Only the contact cues move.
    mutating func supportedRest(_ t: Float, alternate: Bool) {
        let pose = RestPose(chair: alternate)
        observerFloor(1.69, 2.28)
        restSeat(pose, raised: alternate)
        restTrunk(pose)
        for side: Float in [-1, 1] {
            let leg = restLeg(pose, side)
            restOnThigh(pose, side, leg)
        }
        let sites = [pose.hip + V3(0.24, 0.633, -0.21), pose.hip + V3(0.235, -0.151, 0),
                     pose.ankle + V3(0.259, -0.109, 0.09)]
        for (i, site) in sites.enumerated() {
            let scale = phase(t, Float(i) * 0.31, Float(i) * 0.31 + 0.26)
            let reach = site + acrossRest * (0.09 + 0.29 * scale) + upRest * (0.084 * scale)
            rod(site, reach, radius: 0.019, .amber)
            ball(reach, V3(repeating: 0.037 + 0.087 * scale), .amber)
            ball(site, V3(repeating: 0.06), .gold)
        }
    }

    mutating func dustCloth(_ t: Float) {
        let lift = phase(t, 0.08, 0.85)
        let arc = sin(lift * .pi)
        let pose = RestPose(chair: false)
        observerFloor(1.91, 2.22)
        restTrunk(pose)
        for sign: Float in [-1, 1] { _ = restLeg(pose, sign) }
        let head = pose.hip + upRest * 0.95
        // The hand brings the cloth around the chin. Neither the head nor the slab rises.
        let center = head + V3(0.192 * (1 - lift), -0.47 + 0.398 * lift, 0.181 + 0.193 * (1 - lift) + 0.098 * arc)
        let tilt = simd_quatf(angle: -0.37 * (1 - lift), axis: acrossRest)
        box(center, [0.286, 0.119, 0.039], .water, radius: 0.018, rotation: tilt)
        for side: Float in [-1, 1] {
            let fold = center + tilt.act([side * 0.132, -0.039, -0.036])
            box(fold, [0.051, 0.169, 0.112], .sky, radius: 0.02,
                rotation: tilt * simd_quatf(angle: -side * 0.156, axis: upRest))
        }
        let wrist = center + tilt.act([0.093, -0.026, 0.052])
        restArm(pose, 1, wrist, [-1, 0.12, 0], -frontRest, pole: [0.8, -1, 0.46])
        restArm(pose, -1, pose.hip + [-0.309, 0.138, 0.313], frontRest, -upRest, pole: [-0.6, -1, -0.1])
        debrisGap(pose, shake: 0)
        contact([0, 0.09, pose.hip.z], width: 0.81, depth: 0.53)
    }

    mutating func shelteredHead(_ t: Float) {
        let cover = phase(t, 0.17, 0.72)
        let arc = sin(.pi * cover)
        let shake = sin(t * 41) * 0.028 * (phase(t, 0.04, 0.2) - phase(t, 0.82, 0.995))
        let pose = RestPose(chair: false)
        observerFloor(1.91, 2.22)
        restTrunk(pose)
        debrisGap(pose, shake: shake)
        for sign: Float in [-1, 1] {
            _ = restLeg(pose, sign)
            let lateral = 0.189 + 0.238 * arc - 0.083 * cover
            let wrist = pose.hip + V3(sign * lateral, 0.473 + 0.592 * cover, 0.443 - 0.547 * cover + 0.137 * arc)
            let direction = V3(-sign * cover * 0.33, -0.888 * cover, 1 - 1.29 * cover)
            let palm = V3(-sign * cover, cover - 1, 0.73 * cover)
            restArm(pose, sign, wrist, direction, palm, pole: [sign, -0.8 + 1.48 * cover, 0.28 + 0.59 * cover])
        }
    }

    mutating func stillSurvey(_ t: Float) {
        afterFall()
        box([0.89, 0.326, -0.289], [0.645, 0.643, 0.383], .slate, radius: 0.046)
        box([0.81, 0.635, -0.094], [1.033, 0.175, 0.858], .silver, radius: 0.046,
            rotation: simd_quatf(angle: 0.18, axis: upRest))
        let sites: [V3] = [[-0.386, 0.414, 0], [-0.279, 0.167, 0.443], [0.379, 0.289, 0.189]]
        surfaceFocus(sites, t)
    }

    mutating func hipLandmarks(_ t: Float) {
        afterFall()
        surfaceFocus([[0.031, 0.22, 0.271], [0.145, 0.33, 0.088]], t)
    }

    mutating func biteLocations(_ t: Float) {
        observerFloor(1.53, 1.17)
        let actor = Mannequin(x: 0, yaw: 0, shirt: .teal, shin: 0, thigh: 0, lean: 0, gaze: 0)
        person(actor, reach: 0.09)
        let head = actor.chest + upRest * 0.31
        let sites = [actor.hip + [0.325, -0.181, 0.207], actor.ankle + [0.19, 0.053, 0.202],
                     head + [0.086, -0.047, 0.144], head + [-0.041, 0.212, 0]]
        surfaceFocus(sites, t, upright: true)
    }

    mutating func cabinMobility(_ t: Float) {
        let pose = RestPose(chair: true)
        observerFloor(1.708, 2.389)
        restSeat(pose, raised: true)
        restTrunk(pose)
        box([0, 1.006, 0.988], [1.456, 0.325, 0.363], .slate, radius: 0.08)
        box([0, 0.81, -1.103], [1.269, 1.44, 0.128], .graphite, radius: 0.056)
        box([0, 1.589, -0.821], [0.491, 0.269, 0.148], .blue, radius: 0.061)
        for side: Float in [-1, 1] {
            let start: Float = side < 0 ? 0.42 : 0.72
            let lift = phase(t, start, start + 0.125) - phase(t, start + 0.15, start + 0.275)
            let knee = restLeg(pose, side, raise: lift)
            let bend = phase(t, 0, 0.24) - phase(t, 0.28, 0.59)
            let dir = V3(0, sin(bend * 1.31), cos(bend * 1.31))
            let elbow = pose.hip + V3(side * 0.342, 0.238, 0.123)
            // After the leg movement both hands settle on the thighs.
            let settle = phase(t, 0.74, 1)
            let rest = knee + V3(0, 0.155, -0.18)
            let wrist = (elbow + dir * 0.37) * (1 - settle) + rest * settle
            let palm = -acrossRest * side * (1 - settle) - upRest * settle
            restArm(pose, side, wrist, dir, palm, pole: [side * 0.3, -1, -0.38])
        }
    }

    mutating func mealAtRest(_ t: Float, alternate: Bool) {
        let look = phase(t, 0.08, 0.56)
        let slide = phase(t, 0.04, 0.36)
        let actor = Mannequin.seated(0, 0, -0.03, 0.049 + 0.221 * look)
        observerFloor(2.32, 2.24)
        observerBody(actor, turn: -0.64 * look + 0.3 * slide)
        restingHands(actor)
        box([-0.493, 1.007, 0.495], [1.11, 0.082, 0.691], .wood, radius: 0.029)
        for z: Float in [0.265, 0.749] {
            cylinder([-0.971, 0.528, z], radius: 0.042, height: 0.876, .graphite)
        }
        let p = V3(-0.761 + 0.521 * slide, 1.069, 0.495)
        box(p, [0.521, 0.042, 0.558], .silver, radius: 0.02)
        // A cutaway tracks the amount left, with pauses between sips. There is no volume scale.
        let bottom = p + upRest * 0.053
        cylinder(p + upRest * 0.037, radius: 0.173, height: 0.032, .porcelain)
        for side: Float in [-1, 1] {
            rod(bottom + [0.166 * side, 0, 0], bottom + [0.166 * side, 0.359, 0],
                radius: 0.012, .porcelain)
        }
        let sips = phase(t, 0.39, 0.51) + phase(t, 0.62, 0.74) + phase(t, 0.85, 0.97)
        let height: Float = 0.328 - (alternate ? 0.034 : 0.079) * sips
        cylinder(bottom + upRest * (height / 2), radius: 0.151, height: height, .water)
        cylinder(bottom + upRest * height, radius: 0.151, height: 0.008, .sky)
    }

    /// Keep the pelvis, wrists and feet supported as the torso rotates above the seat.
    mutating func forwardSeat(_ t: Float) {
        let pose = RestPose(chair: true)
        let lean = phase(t, 0.06, 0.85)
        let neck = phase(t, 0.16, 0.91)
        let frame = simd_quatf(angle: 0.396 * lean, axis: acrossRest)
        let look = frame * simd_quatf(angle: 0.121 * neck, axis: acrossRest)
        let base = pose.hip + frame.act(upRest * 0.711)
        let head = base + look.act(upRest * 0.239)
        observerFloor(1.82, 2.128)
        restSeat(pose, raised: true)
        recoveryTorso(pose.hip, frame, .teal)
        rod(base, head, radius: 0.081, .skin)
        face(at: head, look: look, tiedHair: false)
        let open = phase(t, 0.09, 0.42)
        ball(head + look.act([0, -0.078 - open * 0.01, 0.151]),
             [0.058, 0.011 + open * 0.028, 0.019], .leather, rotation: look)
        for side: Float in [-1, 1] {
            let knee = restLeg(pose, side)
            let wrist = knee + V3(0, 0.155, -0.18)
            let shoulder = pose.hip + frame.act([side * 0.293, 0.64, 0])
            let elbow = recoveryElbow(shoulder, wrist, [side, -1, -0.41])
            recoveryArmLinks(shoulder, elbow, wrist, .teal)
            recoveryHands(wrist, frontRest, -upRest, side)
        }
    }
}

private struct RestPose {
    let hip: V3
    let knee: V3
    let ankle: V3
    init(chair: Bool) {
        hip = chair ? [0, 0.752, -0.57] : [0, 0.241, -0.48]
        let rise: Float = chair ? 0 : 0.304
        knee = hip + V3(0, rise, sqrt(0.57 * 0.57 - 0.044 * 0.044 - rise * rise))
        let drop = knee.y - 0.199
        ankle = knee + V3(0, -drop, sqrt(max(0, 0.553 * 0.553 - drop * drop)))
    }
}

private extension SceneDrawing {
    mutating func restSeat(_ pose: RestPose, raised: Bool) {
        let q = pose.hip
        box(q + [0, 0.36, -0.247], [0.93, 1.021, 0.075], .slate, radius: 0.027)
        group(visible: raised) { d in
            d.box(q + [0, -0.2, 0.061], [0.903, 0.098, 0.724], .wood, radius: 0.031)
            for x: Float in [-0.354, 0.354] {
                for z: Float in [-0.223, 0.347] {
                    d.cylinder([x, 0.3015, q.z + z], radius: 0.043, height: 0.423, .graphite)
                }
            }
        }
        contact(q - upRest * 0.151, width: 0.83, depth: 0.53)
    }

    mutating func restTrunk(_ pose: RestPose) {
        recoveryTorso(pose.hip, restFrame, .teal)
        rod(pose.hip + upRest * 0.68, pose.hip + upRest * 0.932, radius: 0.081, .skin)
        face(at: pose.hip + upRest * 0.95, look: restFrame, tiedHair: false)
    }

    mutating func restLeg(_ pose: RestPose, _ side: Float, raise: Float = 0) -> V3 {
        let knee = pose.knee + acrossRest * (0.19 * side)
        let offset = simd_quatf(angle: -0.86 * raise, axis: acrossRest).act(pose.ankle - pose.knee)
        let ankle = knee + offset
        recoveryLeg(pose.hip + acrossRest * (side * 0.146), knee, ankle)
        let shoe = simd_quatf(angle: -0.3 * raise * raise, axis: acrossRest)
        let sole = ankle + shoe.act([0, -0.08, 0.089])
        let rot = shoe * simd_quatf(angle: .pi / 2, axis: acrossRest)
        turned(sole, [0.181, 0.398, 0.058], .outsole, .rubber, rotation: rot)
        turned(sole + shoe.act(upRest * 0.063), [0.18, 0.396, 0.121], .shoe, .fabric, rotation: rot)
        contact([sole.x, 0.09, sole.z], width: 0.287, depth: 0.498, strength: 0.47 - 0.41 * raise)
        return knee
    }

    mutating func restArm(_ pose: RestPose, _ side: Float, _ wrist: V3, _ forward: V3, _ palm: V3, pole: V3) {
        let shoulder = pose.hip + V3(side * 0.293, 0.64, 0)
        let elbow = recoveryElbow(shoulder, wrist, pole)
        recoveryArmLinks(shoulder, elbow, wrist, .teal)
        recoveryHands(wrist, simd_normalize(forward), palm, side)
    }

    mutating func restOnThigh(_ pose: RestPose, _ side: Float, _ knee: V3) {
        let slope = simd_normalize(pose.knee - pose.hip)
        let normal = simd_cross(slope, acrossRest)
        let wrist = knee - slope * 0.18 + normal * 0.155
        restArm(pose, side, wrist, slope, -normal, pole: [side, -1, -0.41])
    }

    mutating func debrisGap(_ pose: RestPose, shake: Float) {
        let height = pose.hip.y + 1.386
        box([0, height, -0.47 + shake], [1.82, 0.147, 0.974], .slate, radius: 0.023)
        for x: Float in [-0.795, 0.795] {
            box([x, (height + 0.0165) / 2, -0.723], [0.195, height - 0.1635, 0.381], .clay, radius: 0.028)
        }
        box([0, 0.49, -0.897], [1.442, 0.8, 0.237], .silver, radius: 0.036)
    }

    mutating func afterFall() {
        box([0, -0.045, 0], [2.93, 0.09, 1.534], .silver, radius: 0.041)
        contact([0, 0, 0], width: 2.8, depth: 1.175)
        let frame = simd_quatf(simd_float3x3(columns: (-frontRest, -acrossRest, upRest)))
        let hip = V3(0, 0.21, 0)
        recoveryTorso(hip, frame, .teal)
        rod([-0.67, 0.21, 0], [-0.928, 0.204, 0], radius: 0.082, .skin)
        face(at: [-0.941, 0.204, 0], look: frame, tiedHair: false)
        for side: Float in [-1, 1] {
            let shoulder = V3(-0.634, 0.22, 0.293 * side)
            let elbow = recoverySegment(shoulder, 0.415, 0.082, 0.413 * side)
            let wrist = recoverySegment(elbow, 0.37, 0.055, 0.466 * side)
            recoveryArmLinks(shoulder, elbow, wrist, .teal)
            recoveryHands(wrist, acrossRest, -upRest, -side)
            let join = hip + frontRest * (0.146 * side)
            let knee = recoverySegment(join, 0.57, 0.169, 0.183 * side)
            let ankle = recoverySegment(knee, 0.553, 0.114, 0.192 * side)
            recoveryLeg(join, knee, ankle)
            recoveryShoe(ankle, rotation: restFrame)
        }
    }

    mutating func surfaceFocus(_ sites: [V3], _ t: Float, upright: Bool = false) {
        let span = Float(sites.count)
        let plane = upright ? upRest : frontRest
        let normal = upright ? frontRest : upRest
        for (i, p) in sites.enumerated() {
            let u = span * t - Float(i)
            group(visible: u >= 0 && (u < 1 || i == sites.count - 1)) { d in
                // Focus on one site at a time. No line joins two sites.
                let focus = phase(u, 0, 0.8)
                let radius = 0.182 - 0.068 * focus
                let center = p + normal * 0.054
                var last = center + acrossRest * radius
                for segment in 1 ... 16 {
                    let theta = Float(segment) * .pi / 8
                    let next = center + (acrossRest * cos(theta) + plane * sin(theta)) * radius
                    d.rod(last, next, radius: 0.014, .amber)
                    last = next
                }
                let end = p + V3(0.22, 0.143, 0.164)
                d.ball(p, V3(repeating: 0.088), .amber)
                d.rod(p, end, radius: 0.013, .amber)
                d.ball(end, V3(repeating: 0.058), .gold)
            }
        }
    }
}
#endif
