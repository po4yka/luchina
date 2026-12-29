#if DEBUG
import Foundation
import simd

private let acrossAirway = V3(1, 0, 0)
private let uprightAirway = V3(0, 1, 0)
private let frontAirway = V3(0, 0, 1)

/// The torso trainers pivot at the pelvis. Keep the hands in the same frame as the landmarks.
private struct AirwayTorso {
    let hip: V3
    let yaw: Float
    let facing, frame: simd_quatf

    init(_ hip: V3, lean: Float, yaw: Float = 0) {
        self.hip = hip
        self.yaw = yaw
        facing = simd_quatf(angle: yaw, axis: uprightAirway)
        frame = facing * simd_quatf(angle: lean, axis: acrossAirway)
    }

    func point(_ x: Float, _ y: Float, _ z: Float) -> V3 {
        hip + frame.act([x, y, z])
    }
}

extension SceneDrawing {
    /// One adult can still cough. The helper turns but does not make contact.
    mutating func coughExchange(_ t: Float) {
        let listen = phase(t, 0.06, 0.42)
        let cough = phase(t, 0.42, 0.56) - phase(t, 0.56, 0.73)
        let repeatCough = phase(t, 0.75, 0.84) - phase(t, 0.84, 0.98)
        let bend = cough + repeatCough * 0.91
        box([0, 0.045, 0.04], [2.23, 0.09, 1.08], .silver, radius: 0.043)
        let speaker = Mannequin(x: -0.67, yaw: 1.17, shirt: .teal, shin: 0.08 + 0.066 * bend,
                                thigh: 0.105 + 0.106 * bend, lean: 0.04 + 0.25 * bend, gaze: 0.27 * bend)
        let helper = Mannequin(x: 0.67, yaw: -1.08, shirt: .blue, shin: 0.04 + 0.068 * listen,
                               thigh: 0.06 + 0.05 * listen, lean: 0.14 * listen, gaze: 0.38 * (1 - listen))
        person(speaker, reach: 0.035)
        let gaze = simd_quatf(angle: 0.68 - 1.11 * listen, axis: uprightAirway) * helper.look
        let crown = helper.chest + helper.torso.act([0, 0.146, 0]) + uprightAirway * 0.164
        recoveryTorso(helper.hip, helper.torso, .blue)
        rod(helper.chest, crown, radius: 0.085, .skin)
        face(at: crown, look: gaze, tiedHair: false)
        for side: Float in [-1, 1] {
            leg(helper, side: side)
            arm(helper, side: side, reach: 0.19 * listen, grip: nil, grasp: 0)
        }
        // An open question is followed by two independent cough cues.
        let question = phase(t, 0.07, 0.22) - phase(t, 0.33, 0.42)
        let q = V3(0.05, 2.37 + 0.094 * question, 0.01)
        group(visible: question > 0.01) { d in
            d.box(q, [0.284, 0.318, 0.045], .porcelain, radius: 0.021)
            let hook: [V3] = [[-0.063, 0.051, 0.03], [-0.031, 0.097, 0.03], [0.045, 0.097, 0.03],
                              [0.067, 0.045, 0.03], [0, -0.011, 0.03], [0, -0.041, 0.03]]
            for i in 1 ..< hook.count { d.rod(q + hook[i - 1], q + hook[i], radius: 0.018, .graphite) }
            d.ball(q + [0, -0.098, 0.03], V3(repeating: 0.044), .graphite)
        }
        let source = speaker.chest + speaker.forward * (0.222 + 0.142 * bend) + uprightAirway * 0.186
        for i: Float in [-1, 0, 1] {
            let ray = simd_normalize(speaker.forward + uprightAirway * (0.37 * i - 0.25))
            let start = source + ray * (0.046 + 0.048 * bend)
            group(visible: bend > 0.03) { d in
                d.rod(start, start + ray * (0.062 + 0.084 * bend), radius: 0.014, .amber)
            }
        }
    }

    /// The front hand takes the load before the torso tilts. The other palm only touches the marker.
    mutating func backSupport(_ t: Float) {
        let reach = phase(t, 0.01, 0.23)
        let lean = phase(t, 0.26, 0.64)
        let touch = phase(t, 0.63, 0.85) - phase(t, 0.89, 1)
        let body = AirwayTorso([0, 1.25, 0], lean: 0.14 + 0.75 * lean)
        let helper = AirwayTorso([-0.736, 1.25, 0.143], lean: 0.18 + 0.125 * lean, yaw: .pi / 2)
        airwayPlatform(center: [-0.42, 0, 0.12], width: 1.8, depth: 1.25)
        airwayTrainer(body, helper: false, onePieceFace: true)
        for side: Float in [-1, 1] { airwayLeg(body, side: side, step: 0.1) }
        asHelper { d in
            d.airwayTrainer(helper, helper: true, onePieceFace: true)
            // One foot is in front of the other. The base is wide in the direction of the lean.
            for side: Float in [-1, 1] { d.airwayLeg(helper, side: side, step: side > 0 ? -0.26 : 0.15) }
        }
        let lateral = body.frame.act(acrossAirway)
        let normal = body.frame.act(frontAirway)
        let landmark = body.point(0, 0.54, -0.206)
        ball(landmark, [0.093, 0.093, 0.012], .amber, rotation: body.frame)
        for side: Float in [-1, 1] {
            rod(body.point(side * 0.099, 0.583, -0.197), body.point(side * 0.123, 0.474, -0.177),
                radius: 0.012, .sky)
        }
        let support = body.point(-0.053, 0.505, 0.236 + 0.141 * (1 - reach))
        let back = landmark - normal * (0.04 + 0.251 * (1 - touch))
        for front in [true, false] {
            let sign: Float = front ? 1 : -1
            let wrist = (front ? support : back) - lateral * 0.049
            let shoulder = helper.point(-sign * 0.291, 0.64, 0)
            asHelper { d in
                d.airwayArm(shoulder, wrist, pole: [0, front ? -0.7 : 0.38, sign])
                d.fingers(wrist: wrist, forward: lateral, palm: -sign * normal, side: -sign, flex: 0.125)
            }
        }
    }

    mutating func abdominalGrip(_ t: Float) {
        airwayGrip(t, chest: false)
    }

    mutating func chestGrip(_ t: Float) {
        airwayGrip(t, chest: true)
    }

    /// The amber outline represents the area of lip contact. It does not measure airflow.
    mutating func breathingSeal(_ t: Float) {
        let close = phase(t, 0.03, 0.24)
        let seal = phase(t, 0.21, 0.43) - phase(t, 0.694, 0.878)
        let rise = phase(t, 0.44, 0.68) - phase(t, 0.711, 0.987)
        for infant in [false, true] {
            let baseline: Float = infant ? 0.048 : 0.796
            let mat = V3(0, baseline - 0.026, 0)
            box(mat, [1.452, 0.052, 0.603], .slate, radius: 0.022)
            contact(mat - uprightAirway * 0.026, width: 1.5, depth: 0.622)
            let head: V3
            let frame: simd_quatf
            if infant {
                let baby = InfantPose(origin: [0.01, baseline + 0.155, 0],
                                      frame: simd_quatf(angle: .pi, axis: acrossAirway))
                clothedInfant(baby, resting: true, breath: rise * 0.035)
                head = baby.point(-0.393, 0, 0)
                frame = baby.upright
                box([0.137, baseline + 0.014, 0], [0.713, 0.029, 0.357], .fabric, radius: 0.014)
            } else {
                let flat = simd_quatf(simd_float3x3(columns: (-frontAirway, -acrossAirway, uprightAirway)))
                frame = flat * simd_quatf(angle: -0.224, axis: acrossAirway)
                let rearRadius = simd_length(frame.inverse.act(uprightAirway) * V3(0.303, 0.371, 0.301) / 2)
                let rearOffset = frame.act([0, 0.038, -0.05]).y
                head = [-0.393, baseline + rearRadius - rearOffset, 0]
                schoolFace(at: head, rotation: frame, closedEyes: true)
                let thorax = V3(0.225, baseline + 0.158 + rise * 0.022, 0)
                rod(head, thorax - acrossAirway * 0.261, radius: 0.086, .skin)
                turned(thorax, [0.463, 0.764, 0.316 + 0.044 * rise], .jacket, .blue, rotation: flat)
                turned(thorax - acrossAirway * 0.327, [0.249, 0.045, 0.246], .knuckle, .sky, rotation: flat)
                for s: Float in [-1, 1] {
                    let shoulder = thorax + V3(-0.205, -0.014, 0.205 * s)
                    ball(shoulder, [0.18, 0.186, 0.148], .blue)
                }
                nosePinch(head: head, frame: frame, close: close)
            }
            let center = head + frame.act(infant ? [0, -0.063, 0.154] : [0, -0.094, 0.161])
            let outline = center + frame.act([0, 0, 0.152 * (1 - seal)])
            let length: Float = infant ? 0.057 : 0.028
            func lip(_ index: Int) -> V3 {
                let a = 2 * Float.pi * Float(index) / 20
                return outline + frame.act([0.044 * sin(a), length * cos(a), 0])
            }
            for i in 0 ..< 20 { rod(lip(i), lip(i + 1), radius: 0.009, .amber) }
            // A stationary scale line gives a reference for the rise and fall of the chest.
            let mark = V3(0.13, baseline + (infant ? 0.283 : 0.315), 0.227)
            rod(mark - acrossAirway * 0.106, mark + acrossAirway * 0.106, radius: 0.006, .gold)
        }
    }

    /// This excerpt applies only when an airway cannot be kept open after serious injury.
    /// The training torso and head rotate around the same long axis with two separate pairs of hands.
    mutating func alignedRoll(_ t: Float) {
        let angle = phase(t, 0.142, 0.948) * Float.pi / 2
        let roll = simd_quatf(angle: -angle, axis: acrossAirway)
        let flat = simd_quatf(simd_float3x3(columns: (-frontAirway, -acrossAirway, uprightAirway)))
        let frame = roll * flat
        let normal = frame.act(frontAirway)
        let side = frame.act(acrossAirway)
        // The radius of the elliptical jacket along the floor normal changes during the turn.
        let clearance = simd_length(V3(AdultFigure.jacket / 2 * sin(angle), 0.2095 * cos(angle), 0))
        let hip = V3(0.46, clearance + 0.001, -0.205 * sin(angle))
        let head = hip - acrossAirway * 0.947
        box([0, -0.036, -0.12], [1.739, 0.072, 1.381], .fabric, radius: 0.03)
        contact([0, -0.073, -0.12], width: 1.89, depth: 1.5)
        contact([hip.x - 0.417, 0, hip.z], width: 1.198, depth: 0.637)
        recoveryTorso(hip, frame, .teal)
        face(at: head, look: frame, tiedHair: false, closedEyes: true)
        rod(hip - acrossAirway * 0.68, head, radius: 0.082, .skin)
        // These three marks share a line parallel to the head, neck and back in every view.
        let rail = hip + side * -0.372 - normal * 0.035
        rod(rail, rail - acrossAirway * 0.947, radius: 0.009, .gold)
        for distance: Float in [0, 0.733, 0.947] {
            ball(rail - acrossAirway * distance, V3(repeating: 0.048), .amber)
        }
        for sign: Float in [-1, 1] {
            let palm = head + side * (sign * 0.193)
            let wrist = palm - acrossAirway * 0.049
            let elbow = wrist - acrossAirway * 0.356 + uprightAirway * 0.119
            airwayForearm(elbow, wrist, tint: .blue)
            fingers(wrist: wrist, forward: acrossAirway, palm: -sign * side, side: sign, flex: 0.13)
        }
        for shoulder in [true, false] {
            let reach: Float = shoulder ? 0.554 : 0.006
            let radial: Float = shoulder ? 0.347 : 0.292
            let anchor = hip - acrossAirway * reach - side * radial
            let wrist = anchor + normal * 0.049
            let elbow = wrist - side * 0.232 + normal * 0.301
            airwayForearm(elbow, wrist, tint: .sky)
            fingers(wrist: wrist, forward: -normal, palm: side, side: shoulder ? -1 : 1, flex: 0.32)
        }
    }
}

private extension SceneDrawing {
    mutating func airwayPlatform(center: V3, width: Float, depth: Float) {
        box(center + uprightAirway * 0.035, [width, 0.07, depth], .silver, radius: 0.03)
        contact(center, width: width + 0.15, depth: depth + 0.16)
    }

    mutating func airwayTrainer(_ trainer: AirwayTorso, helper: Bool, onePieceFace: Bool = false) {
        let tint: SceneTint = helper ? .blue : .teal
        let head = trainer.point(0, 0.959, 0)
        recoveryTorso(trainer.hip, trainer.frame, tint)
        rod(trainer.point(0, 0.663, 0), head, radius: 0.082, .skin)
        face(at: head, look: trainer.frame, tiedHair: helper, onePiece: onePieceFace)
        // The cut ends of the trainer's sleeves leave both contact surfaces visible.
        if !helper {
            for side: Float in [-1, 1] {
                let shoulder = trainer.point(0.289 * side, 0.607, 0)
                turned(shoulder, [0.147, 0.18, 0.211], .knuckle, tint, rotation: trainer.frame)
            }
        }
        contact([trainer.hip.x, 0.07, trainer.hip.z], width: 0.677, depth: 0.435)
    }

    /// The hip and the foot stay in place. `step` moves the foot forward or back.
    mutating func airwayLeg(_ trainer: AirwayTorso, side: Float, step: Float) {
        let facing = trainer.facing
        let hip = trainer.hip + facing.act([0.146 * side, 0, 0])
        let ankle = V3(trainer.hip.x, 0.179, trainer.hip.z) + facing.act([0.19 * side, 0, step])
        let delta = ankle - hip
        let axis = simd_normalize(delta)
        let ahead = facing.act(frontAirway)
        let bend = simd_normalize(ahead - axis * simd_dot(ahead, axis))
        let along = (0.57 * 0.57 - 0.553 * 0.553 + simd_length_squared(delta)) / (2 * simd_length(delta))
        recoveryLeg(hip, hip + axis * along + bend * sqrt(max(0, 0.57 * 0.57 - along * along)), ankle)
        let sole = ankle + facing.act([0, -0.08, 0.089])
        contact(sole - uprightAirway * 0.029, width: 0.29, depth: 0.55, strength: 0.52, yaw: trainer.yaw)
        let shoe = facing * simd_quatf(angle: .pi / 2, axis: acrossAirway)
        turned(sole, [0.181, 0.398, 0.058], .outsole, .rubber, rotation: shoe)
        turned(sole + uprightAirway * 0.063, [0.18, 0.396, 0.121], .shoe, .fabric, rotation: shoe)
    }

    /// Resolve the elbow on a circle perpendicular to the shoulder-to-wrist axis.
    mutating func airwayArm(_ start: V3, _ end: V3, pole: V3) {
        let delta = end - start
        let axis = simd_normalize(delta)
        let a: Float = 0.464, b: Float = 0.427
        let along = (a * a - b * b + simd_length_squared(delta)) / (2 * simd_length(delta))
        let bend = simd_normalize(pole - axis * simd_dot(pole, axis))
        let elbow = start + axis * along + bend * sqrt(max(0, a * a - along * along))
        recoveryArmLinks(start, elbow, end, .blue)
    }

    mutating func airwayForearm(_ elbow: V3, _ wrist: V3, tint: SceneTint) {
        let axis = simd_normalize(elbow - wrist)
        limb(elbow, wrist, width: 0.142, overlap: 0.038, profile: .forearm, tint: .skin)
        ball(wrist, V3(repeating: 0.085), .skin)
        limb(elbow + axis * 0.076, elbow - axis * 0.112, width: 0.17, overlap: 0.063,
             profile: .sleeve, tint: tint)
        rod(elbow - axis * 0.131, elbow - axis * 0.095, radius: 0.075, .fabric)
    }

    /// The second hand closes over the first. Only the abdominal path has an upward component.
    mutating func airwayGrip(_ t: Float, chest: Bool) {
        let approach = phase(t, 0.018, 0.406)
        let clasp = phase(t, 0.32, 0.678)
        let draw = phase(t, 0.71, 0.966)
        let lean: Float = chest ? 0 : 0.205 + 0.071 * approach
        // The torso moves with the hands on the mount. No hand sinks through the contact surface.
        let torso = AirwayTorso([0, 0.22, -0.054 * draw], lean: lean)
        let rearLean: Float = chest ? 0 : 0.192 + 0.091 * approach - 0.021 * draw
        let helper = AirwayTorso([0, 0.22, -0.481], lean: rearLean)
        airwayPlatform(center: [0, 0, -0.151], width: 1.269, depth: 1.279)
        airwayTrainer(torso, helper: false)
        airwayTrainer(helper, helper: true)
        let y: Float = chest ? 0.504 : 0.271
        let surface: Float = chest ? 0.207 : 0.178
        let frame = torso.frame
        let target = torso.point(0, y, surface)
        // The lower marker is the navel. The upper bar follows the breastbone.
        ball(torso.point(0, 0.167, 0.179), [0.042, 0.042, 0.019], .graphite, rotation: frame)
        rod(torso.point(0, 0.383, 0.189), torso.point(0, 0.635, 0.213), radius: 0.017, .bone)
        ball(target, [0.086, 0.077, 0.014], .amber, rotation: frame)
        let up = frame.act(uprightAirway)
        let normal = frame.act(frontAirway)
        let arc: Float = chest ? 0 : 0.037 * draw
        let fist = target + normal * (0.069 + 0.071 * (1 - approach))
            + up * arc - acrossAirway * (0.249 * (1 - approach))
        let wrap = target + normal * (0.167 - 0.042 * (1 - clasp))
            + up * arc + acrossAirway * (0.247 * (1 - clasp))
        let first = fist - acrossAirway * 0.095
        let second = wrap + acrossAirway * 0.081
        let reach: Float = chest ? 0.09 : 0.025
        airwayArm(helper.point(-0.296, 0.64, reach), first, pole: [-1, -0.52, 0])
        airwayArm(helper.point(0.296, 0.64, reach), second, pole: [1, -0.52, 0])
        ball(fist - acrossAirway * 0.022, [0.174, 0.139, 0.122], .skin, rotation: frame)
        for offset: Float in [-0.045, -0.015, 0.015, 0.045] {
            let knuckle = fist + up * offset + acrossAirway * 0.052
            limb(knuckle + normal * 0.031, knuckle - normal * 0.032, width: 0.035, overlap: 0.02,
                 profile: .knuckle, tint: .skin)
        }
        ball(fist + up * 0.042 - normal * 0.038, [0.106, 0.049, 0.051], .skin, rotation: frame)
        fingers(wrist: second, forward: -acrossAirway, palm: -normal, side: 1, flex: 0.13 + 0.71 * clasp)
        // A short vector outside the arms makes the path legible without a simulated impact.
        let origin = target + V3(0.524, -0.052, 0.13)
        let direction = simd_normalize(-frontAirway + uprightAirway * (chest ? 0 : 0.88))
        let tip = origin + direction * (0.041 + 0.187 * draw)
        let cross = simd_cross(direction, acrossAirway)
        rod(origin, tip, radius: 0.012, .amber)
        for s: Float in [-1, 1] {
            rod(tip, tip - direction * 0.037 + cross * (s * 0.023), radius: 0.012, .amber)
        }
    }

    mutating func nosePinch(head: V3, frame: simd_quatf, close: Float) {
        let axis = frame.act(acrossAirway)
        let nose = head + frame.act([0, -0.05, 0.173])
        let normal = frame.act(frontAirway)
        let up = frame.act(uprightAirway)
        // Each digit hinges around its own fixed root on the hand at the forehead.
        let center = nose + normal * 0.056 + up * 0.103
        ball(center + up * 0.044, [0.159, 0.139, 0.091], .skin, rotation: frame)
        airwayForearm(center + up * 0.315 + normal * 0.163, center + up * 0.098, tint: .blue)
        for s: Float in [-1, 1] {
            let root = center + axis * (0.042 * s)
            let tip = nose + axis * (s * (0.039 + 0.064 * (1 - close)))
            let delta = tip - root
            let perpendicular = simd_normalize(simd_cross(delta, axis))
            let mid = (root + tip) / 2 + perpendicular * sqrt(0.078 * 0.078 - simd_length_squared(delta) / 4)
            limb(root, mid, width: 0.043, overlap: 0.019, profile: .knuckle, tint: .skin)
            limb(mid, tip, width: 0.038, overlap: 0.02, profile: .knuckle, tint: .skin)
            ball(tip, V3(repeating: 0.039), .skin)
        }
    }
}
#endif
