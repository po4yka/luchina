#if DEBUG
import Foundation
import simd

private let rise = V3(0, 1, 0)
private let acrossFloor = V3(1, 0, 0)
private let towardViewer = V3(0, 0, 1)
private let lying = simd_quatf(simd_float3x3(columns: (-towardViewer, -acrossFloor, rise)))

extension SceneDrawing {
    /// Minor injury only. The pack comes to the forehead and moves away with the hand.
    mutating func coolPack(_ t: Float) {
        let reach = phase(t, 0.04, 0.4) - phase(t, 0.61, 0.96)
        let move = phase(t, 0.52, 0.96)
        restingAdult(padding: 0.086)
        headPad(under: 1)
        let pack = V3(-0.999 - 0.172 * move, 0.477 + 0.255 * (1 - reach), -0.235 * (1 - reach))
        box(pack, [0.116, 0.043, 0.207], .porcelain, radius: 0.018)
        box(pack + rise * 0.036, [0.104, 0.038, 0.19], .water, radius: 0.015)
        for side: Float in [-1, 1] {
            box(pack + towardViewer * (0.091 * side) + rise * 0.031,
                [0.116, 0.062, 0.026], .porcelain, radius: 0.011)
            box(pack + towardViewer * (0.067 * side) + rise * 0.056,
                [0.116, 0.013, 0.034], .sky, radius: 0.006)
        }
        let wrist = pack + V3(0, 0.092, -0.049)
        watcher(x: -0.681, lean: 0.78 + 0.293 * reach, gaze: -0.47 - 0.15 * move,
                left: wrist, right: [-0.39, 0.431, -0.803])
    }

    /// Only the nearby object is a hazard. The floor and pelvis do not move.
    mutating func clearHazards(_ t: Float) {
        let clear = phase(t, 0.015, 0.29)
        let change = phase(t, 0.29, 0.465)
        let under = phase(t, 0.465, 0.721)
        let open = phase(t, 0.732, 0.97)
        let lift = phase(under, 0.11, 0.486)
        restingAdult(padding: 0.086 * lift, loosen: open)
        headPad(under: under)
        let hazard = V3(-1.311 - 0.178 * clear, 0.136, -0.158 - 0.547 * clear)
        box(hazard, [0.211, 0.272, 0.206], .wood, radius: 0.011)
        for side: Float in [-1, 1] {
            box(hazard + rise * (0.105 * side), [0.218, 0.03, 0.212], .amber, radius: 0.011)
        }
        contact([hazard.x, 0, hazard.z], width: 0.332, depth: 0.338)
        // Push the edge with the palm. Keep the fingers parallel to the hem and clear of the hair.
        let away = phase(t, 0.723, 0.946)
        let hem = simd_quatf(simd_float3x3(columns: (rise, -towardViewer, -acrossFloor)))
        let flat = simd_quatf(real: 1, imag: .zero)
        let grasp = simd_slerp(flat, hem, phase(change, 0.1, 0.876))
        let edge = V3(-1.006, 0.069, -0.412 * (1 - under) - 0.217 - 0.034)
        let grip = hazard + V3(0, 0.17, -0.049)
        let travel = grip + (edge - grip) * change + rise * (0.218 * sin(.pi * change))
        let left = travel + V3(0, 0.284, -0.295) * away
        let start = V3(-0.625, 0.393, -0.68)
        let zip = V3(-0.602 + 0.191 * open, 0.47 - 0.025 * open, -0.049)
        let reach = phase(t, 0.51, 0.732)
        let right = start + (zip - start) * reach + rise * (0.089 * sin(.pi * reach))
        watcher(x: -0.866, lean: 1.27 + 0.148 * change, gaze: -0.43 + 0.86 * under,
                left: left, right: right, leftGrip: grasp)
    }

    /// The moving limbs have clear space. The helper remains on their own support.
    mutating func freeSpace(_ t: Float) {
        let curl = phase(t, 0.045, 0.274) - phase(t, 0.274, 0.462)
        let relax = phase(t, 0.563, 0.758) - phase(t, 0.758, 0.977)
        restingAdult(padding: 0.086, loosen: 1, flex: 0.715 * curl + 0.48 * relax)
        headPad(under: 1)
        let back = phase(t, 0.01, 0.38)
        let z: Float = -0.751 - 0.168 * back
        watcher(x: -0.466, lean: 0.94 - 0.26 * back, gaze: -0.62 + 0.34 * curl,
                left: [-0.791, 0.48, z], right: [-0.14, 0.48, z])
    }

    /// Alertness is unknown. The helper speaks, pauses and watches. The tray stays away.
    mutating func wakingCheck(_ t: Float) {
        restingAdult(padding: 0.086, loosen: 1)
        headPad(under: 1)
        let turn = phase(t, 0.05, 0.435)
        let listen = phase(t, 0.6, 0.96)
        let gesture = phase(t, 0.06, 0.39) - phase(t, 0.52, 0.849)
        let head = watcher(x: -0.623, lean: 0.735 + 0.288 * turn, gaze: -0.211 - 0.382 * turn,
                           left: [-0.931, 0.454, -0.86],
                           right: [-0.293, 0.449 + 0.248 * gesture, -0.783 + 0.109 * gesture])
        let voice = phase(t, 0.205, 0.533)
        let source = head + V3(-0.209, -0.149, 0.084)
        group(visible: voice > 0 && listen < 0.22) { drawing in
            for i: Float in [0, 1, 2] {
                let p = source + V3(-0.096 * i - 0.196 * voice, -0.07 * i - 0.125 * voice, 0)
                drawing.ball(p, [0.036, 0.131 - 0.028 * i, 0.036], .amber,
                             rotation: simd_quatf(angle: -0.49, axis: towardViewer))
            }
        }
        box([0.94, 0.032, -0.995], [0.788, 0.064, 0.515], .wood, radius: 0.029)
        cylinder([0.775, 0.208, -1], radius: 0.103, height: 0.288, .sky)
        cylinder([0.775, 0.353, -1], radius: 0.089, height: 0.009, .water)
        cylinder([1.095, 0.078, -1], radius: 0.169, height: 0.028, .porcelain)
        ball([1.095, 0.173, -1], [0.196, 0.185, 0.195], .clay)
        rod([1.095, 0.253, -1], [1.121, 0.307, -1], radius: 0.013, .leather)
    }

    /// A person already on the ground. A reply stops the check at the shoulders.
    mutating func crashResponse(_ t: Float, alternate: Bool) {
        let touch = phase(t, 0.035, 0.213)
        let speak = phase(t, 0.19, 0.322)
        let shift = alternate ? 0 : phase(t, 0.37, 0.564)
        let lift = alternate ? 0 : phase(t, 0.573, 0.697)
        let listen = alternate ? 0 : phase(t, 0.705, 0.896)
        let reply = alternate ? phase(t, 0.348, 0.61) : 0
        let move = 0.018 * (phase(t, 0.214, 0.256) - phase(t, 0.27, 0.324))
        let breath = phase(t, 0.782, 0.89) - phase(t, 0.907, 0.992)
        restingAdult(padding: 0, chin: lift, answer: reply, shoulderRise: move, breath: breath)
        box([-2.15, -0.054, -0.511], [0.85, 0.108, 2.611], .silver, radius: 0.045)
        let retreat = 0.14 + 0.063 * listen
        let height = sqrt(0.57 * 0.57 - 0.079 * 0.079 - retreat * retreat)
        let hip = V3(-1.641 - retreat, 0.126 + height, 0)
        let lean = 1.106 + 0.237 * touch + 0.396 * listen - 0.247 * reply
        let toward = simd_quatf(angle: .pi / 2, axis: rise)
        let frame = toward * simd_quatf(angle: lean, axis: acrossFloor)
        recoveryTorso(hip, frame, .blue)
        let center = hip + frame.act([0, 0.641, 0])
        let head = hip + frame.act([0, 0.924, -0.054]) + V3(0, 0.01, -0.146) * listen
        let turn = toward * simd_quatf(angle: 1.228 - listen * 0.726, axis: acrossFloor)
        rod(center, head, radius: 0.074, .skin)
        face(at: head, look: turn, tiedHair: true)
        for side: Float in [-1, 1] {
            let shoulder = center - towardViewer * (side * 0.293)
            let knee = V3(-1.641, 0.126, -side * 0.225)
            let ankle = knee - acrossFloor * 0.553
            recoveryLeg(hip - towardViewer * (0.146 * side), knee, ankle)
            box([knee.x, 0.011, knee.z], [0.237, 0.022, 0.216], .rubber, radius: 0.01)
            ball([knee.x, 0.062, knee.z], [0.213, 0.089, 0.197], .fabric)
            turned(ankle + [-0.104, -0.027, 0], [0.202, 0.352, 0.198], .shoe, .fabric,
                   rotation: toward * simd_quatf(angle: .pi / 2, axis: acrossFloor))
            contact(knee + [-0.311, -0.126, 0], width: 0.889, depth: 0.282)
            let atShoulder = V3(-0.789, 0.367 + move + 0.301 * (1 - touch + reply), -0.294 * side)
            let atFace: V3 = side < 0 ? [-0.757, 0.27 + 0.035 * lift, 0.201] : [-1.122, 0.415, -0.202]
            let wrist = atShoulder + (atFace - atShoulder) * shift + rise * (0.128 * sin(.pi * shift))
            let elbow = recoveryElbow(shoulder, wrist, [-0.08, 0.13, -side])
            recoveryArmLinks(shoulder, elbow, wrist, .blue)
            let angle = 1.34 * side * shift
            let palm = side < 0 ? V3(shift * 0.79, -1 + 1.59 * shift, 0) : -rise
            recoveryHands(wrist, [cos(angle), 0, sin(angle)], palm, side)
        }
        for i in 0 ... 2 {
            let p = head + V3(0.174 + Float(i) * 0.068, 0.023, 0.11)
            group(visible: speak > Float(i) / 3 && shift == 0 && reply < 0.1) { d in
                d.rod(p, p + [0.065, 0.107, 0], radius: 0.017, .amber)
            }
        }
    }

    /// The edge of the blanket settles first. The companion stays with the person.
    mutating func crashCover(_ t: Float) {
        restingAdult(padding: 0)
        let drop = phase(t, 0.04, 0.584)
        let release = phase(t, 0.61, 0.825)
        let look = phase(t, 0.75, 0.979)
        let edge = coverEdge(drop)
        let wrap = simd_quatf(angle: 0.665 - 1.332 * drop, axis: acrossFloor)
        let hand = edge + wrap.act([0, 0.053, -0.049]) + V3(0, 0.216, -0.148) * release
        let head = watcher(x: -0.19, lean: 0.861 + 0.449 * drop - 0.296 * release, gaze: 0.268 - 0.975 * look,
                           left: hand - acrossFloor * 0.293, right: hand + acrossFloor * 0.293, grip: wrap)
        box([-0.078, -0.056, 1.108], [3.29, 0.108, 0.653], .graphite, radius: 0.024)
        box([-0.078, 0.006, 0.893], [3.24, 0.014, 0.066], .porcelain)
        for n in -2 ... 2 {
            box([Float(n) * 0.663, 0.005, 1.362], [0.39, 0.012, 0.037], .sand)
        }
        group(visible: look > 0.11) { d in
            for i in -1 ... 1 {
                let a = head + V3(-0.221, Float(i) * 0.037, 0.135)
                d.rod(a, a + [-0.119 * look, Float(i) * look * 0.052, 0.03], radius: 0.011, .amber)
            }
        }
    }

    /// The near edge of the cover rotates down. The hands release only after it settles.
    mutating func coverAtRest(_ t: Float) {
        restingAdult(padding: 0.086)
        headPad(under: 1)
        let drop = phase(t, 0.025, 0.763)
        let release = phase(t, 0.766, 0.988)
        let edge = coverEdge(drop)
        let wrap = simd_quatf(angle: 0.665 - 1.332 * drop, axis: acrossFloor)
        let hand = edge + wrap.act([0, 0.053, -0.049]) + V3(0, 0.196, -0.133) * release
        watcher(x: -0.19, lean: 0.861 + 0.449 * drop - 0.216 * release, gaze: 0.268 - 0.817 * release,
                left: hand - acrossFloor * 0.293, right: hand + acrossFloor * 0.293, grip: wrap)
    }

    /// A schematic section of one shared cover. The separate map gives no temperature or rate.
    mutating func sharedWarmth(_ t: Float) {
        let open = phase(t, 0.03, 0.55)
        let lean = phase(t, 0.03, 0.39)
        box([0, 0.021, -0.021], [2.664, 0.093, 1.078], .slate, radius: 0.04)
        let seam: Float = -0.431
        box([seam, 0.498, -0.319], [1.704, 0.868, 0.134], .sage, radius: 0.053)
        for sign: Float in [-1, 1] {
            let x = seam + sign * 0.372
            let frame = simd_quatf(angle: sign * 0.089 * lean, axis: towardViewer)
            let hip = V3(x, 0.214, 0)
            let neck = hip + frame.act([0, 0.766, 0])
            let head = neck + frame.act([0, 0.181, 0])
            let tint: SceneTint = sign < 0 ? .teal : .blue
            recoveryTorso(hip, frame, tint)
            rod(neck - rise * 0.071, head, radius: 0.098, .skin)
            face(at: head, look: frame, tiedHair: sign > 0)
            let shoulder = hip + frame.act([0.291 * sign, 0.598, 0])
            let elbow = shoulder + V3(sign * 0.017, -0.409, 0.066)
            limb(shoulder, elbow, width: 0.188, overlap: 0.118, profile: .sleeve, tint: tint)
            // The outer layer opens over a narrow cutaway. The rest of the cover stays in place.
            box([seam + sign * 0.523, 0.497, 0.251], [0.638, 0.838, 0.054], .teal, radius: 0.026)
            box([seam + sign * 0.106, 0.306, 0.251], [0.227, 0.446, 0.054], .teal, radius: 0.026)
            let fold = simd_quatf(angle: sign * 0.88 * open, axis: rise)
            let hinge = V3(seam + sign * 0.839, 0.507, 0.329)
            let panel = hinge + fold.act([-sign * 0.419, 0, 0])
            box(panel, [0.849, 0.848, 0.096], .sage, radius: 0.042, rotation: fold)
            for band: Float in [-0.335, 0.331] {
                box(panel + fold.act([0, band, 0.048]), [0.818, 0.028, 0.013], .teal, radius: 0.005, rotation: fold)
            }
            box([seam + sign * 0.819, 0.492, 0], [0.097, 0.859, 0.614], .sage, radius: 0.037)
            contact([x, 0.068, 0], width: 0.782, depth: 0.68)
        }
        group(visible: lean > 0.966) { drawing in
            drawing.box([seam, 0.726, 0.06], [0.025, 0.209, 0.113], .amber, radius: 0.011)
        }
        warmthMap(t)
    }

    /// Emergency example with an awake adult. Keep the child's head above the torso.
    mutating func infantWarmth(_ t: Float) {
        supportedInfant(angle: 1.33 - 0.76 * phase(t, 0.075, 0.86), gaze: phase(t, 0.02, 0.54), shirt: .fabric)
    }

    /// A break in an existing routine. The model does not show a latch or a feeding interval.
    mutating func feedingPause(_ t: Float) {
        let change = phase(t, 0.11, 0.646)
        let settle = phase(t, 0.646, 0.978)
        box([0, 0.525, -0.567], [1.05, 1.075, 0.184], .sage, radius: 0.091)
        box([0, -0.085, -0.229], [1.08, 0.17, 0.897], .sage, radius: 0.078)
        for sign: Float in [-1, 1] {
            box([sign * 0.61, 0.086, -0.226], [0.16, 0.482, 0.882], .teal, radius: 0.073)
            box([sign * 0.61, 0.332, -0.226], [0.17, 0.058, 0.895], .wood, radius: 0.028)
        }
        supportedInfant(angle: 0.731 + 0.476 * change - 0.152 * settle,
                        gaze: 1 - 0.763 * change + 0.49 * settle, shirt: .blue)
    }
}

private extension SceneDrawing {
    /// Hips, shoulders and heels keep their floor coordinates throughout the five floor studies.
    mutating func restingAdult(padding: Float, loosen: Float = 0, flex: Float = 0,
                               chin: Float = 0, answer: Float = 0, shoulderRise: Float = 0, breath: Float = 0) {
        box([-0.081, -0.054, -0.511], [3.29, 0.108, 2.611], .silver, radius: 0.048)
        contact([-0.081, -0.108, -0.511], width: 3.53, depth: 2.85)
        contact([0.088, 0, 0], width: 2.748, depth: 1.29)
        let hip = V3(0, 0.21, 0)
        let head = V3(-0.941, 0.204 + padding, 0)
        ball(hip, [0.515, 0.302, 0.368], .graphite, rotation: lying)
        turned([-0.036, 0.21, 0], [0.517, 0.085, 0.366], .knuckle, .ink, rotation: lying)
        turned([-0.364, 0.21 + 0.017 * breath, 0], [0.631, 0.773, 0.419 + 0.034 * breath], .jacket, .teal, rotation: lying)
        rod([-0.663, 0.212, 0], head, radius: 0.082, .skin)
        let tilt = simd_quatf(angle: 0.215 * chin - 0.079 * answer, axis: towardViewer)
        face(at: head, look: tilt * lying, tiedHair: false, closedEyes: answer < 0.4)
        let tab = V3(-0.602 + 0.191 * loosen, 0.425 - 0.025 * loosen, 0)
        rod([-0.071, 0.386, 0], tab, radius: 0.012, .graphite)
        box(tab, [0.069, 0.022, 0.045], .amber, radius: 0.009)
        for sign: Float in [-1, 1] {
            let end = V3(-0.693, 0.386, sign * (0.047 + 0.082 * loosen))
            rod(tab, end, radius: 0.016, .fabric)
            let shoulder = hip + V3(-0.634, 0.01 + shoulderRise, sign * 0.293)
            let elbow = recoverySegment(shoulder, 0.415, 0.082, 0.405 * sign)
            let angle = flex * (sign > 0 ? 0.79 : 1) - 0.061
            let arm = V3(cos(angle), sin(angle), 0)
            let wrist = elbow + arm * 0.37
            recoveryArmLinks(shoulder, elbow, wrist, .teal)
            fingers(wrist: wrist, forward: arm, palm: [sin(angle), -cos(angle), 0], side: -sign, flex: 0.073)
            contact([elbow.x, 0, elbow.z], width: 0.478, depth: 0.275)
            let joint = hip + towardViewer * (sign * 0.146)
            let knee = recoverySegment(joint, 0.57, 0.169, sign * 0.183)
            let ankle = recoverySegment(knee, 0.553, 0.114, sign * 0.192)
            recoveryLeg(joint, knee, ankle)
            recoveryShoe(ankle, rotation: simd_quatf(real: 1, imag: .zero))
        }
    }

    mutating func headPad(under: Float) {
        let pad = V3(-0.973, 0.043, -0.412 * (1 - under))
        box(pad, [0.467, 0.086, 0.434], .sky, radius: 0.042)
        for side: Float in [-1, 1] {
            box(pad + acrossFloor * (side * 0.172), [0.019, 0.087, 0.413], .fabric, radius: 0.009)
        }
        contact([pad.x, 0, pad.z], width: 0.63, depth: 0.584)
    }

    /// Fixed knees and shins bear the helper's weight. The wrists follow independent targets.
    @discardableResult
    mutating func watcher(x: Float, lean: Float, gaze: Float, left: V3, right: V3,
                          grip: simd_quatf = simd_quatf(real: 1, imag: .zero),
                          leftGrip: simd_quatf? = nil) -> V3 {
        let retreat: Float = 0.15 - 0.046 * sin(lean)
        let height = sqrt(0.57 * 0.57 - 0.081 * 0.081 - retreat * retreat)
        let hip = V3(x, 0.126 + height, -0.9 - retreat)
        let frame = simd_quatf(angle: lean, axis: acrossFloor)
        recoveryTorso(hip, frame, .blue)
        let center = hip + frame.act([0, 0.634, 0.01])
        let look = simd_quatf(angle: gaze, axis: rise) * simd_quatf(angle: 1.012, axis: acrossFloor)
        let head = center + simd_quatf(angle: lean - 0.341, axis: acrossFloor).act([0, 0.287, 0.029])
        rod(center, head, radius: 0.089, .skin)
        face(at: head, look: look, tiedHair: true)
        for sign: Float in [-1, 1] {
            let wrist = sign < 0 ? left : right
            let shoulder = center + acrossFloor * (0.293 * sign)
            let elbow = recoveryElbow(shoulder, wrist, [sign, -0.108, -0.589])
            recoveryArmLinks(shoulder, elbow, wrist, .blue)
            let hand = sign < 0 ? (leftGrip ?? grip) : grip
            fingers(wrist: wrist, forward: hand.act(towardViewer), palm: hand.act(-rise), side: sign, flex: 0.084)
            let knee = V3(x + 0.227 * sign, 0.126, -0.9)
            let ankle = knee - towardViewer * 0.553
            recoveryLeg(hip + acrossFloor * (sign * 0.146), knee, ankle)
            // A thin pad carries the kneecap. The widest part of the shoe rests on the floor.
            box([knee.x, 0.011, knee.z], [0.216, 0.022, 0.237], .rubber, radius: 0.01)
            ball([knee.x, 0.062, knee.z], [0.197, 0.089, 0.213], .fabric)
            let shoe = ankle + V3(0, -0.027, -0.104)
            turned(shoe, [0.202, 0.352, 0.198], .shoe, .fabric,
                   rotation: simd_quatf(angle: .pi / 2, axis: acrossFloor))
            contact([knee.x, 0, knee.z], width: 0.425, depth: 0.491, strength: 0.49)
            contact([ankle.x, 0, ankle.z - 0.118], width: 0.38, depth: 0.654)
        }
        return head
    }

    /// The centre stays on the chest. Both folds have constant width.
    mutating func coverEdge(_ progress: Float) -> V3 {
        let length: Float = 1.641
        let center = V3(0.184, 0.456, 0)
        box(center, [length, 0.037, 0.435], .sage, radius: 0.017)
        var hold = V3.zero
        for sign: Float in [-1, 1] {
            let unfold: Float = sign < 0 ? progress : 1
            var edge = center + towardViewer * (0.209 * sign)
            for index in 0 ... 1 {
                let slope: Float = index == 0 ? 0.667 : 1.308
                let turn = simd_quatf(angle: sign * (-0.665 + (0.665 + slope) * unfold), axis: acrossFloor)
                let lengthwise = turn.act([0, 0, sign * 0.278])
                let panel = edge + lengthwise / 2
                box(panel, [length, 0.038, 0.302], .sage, radius: 0.016, rotation: turn)
                if index == 0 && sign < 0 { hold = panel }
                for band: Float in [-0.733, 0.733] {
                    box(panel + turn.act([band, 0.019, 0]),
                        [0.054, 0.009, 0.296], .teal, radius: 0.004, rotation: turn)
                }
                edge += lengthwise
            }
            rod(edge - acrossFloor * 0.783, edge + acrossFloor * 0.783, radius: 0.021, .fabric)
        }
        for band: Float in [-0.733, 0.733] {
            box(center + V3(band, 0.019, 0), [0.054, 0.009, 0.426], .teal, radius: 0.004)
        }
        hold.x = -0.19
        return hold
    }

    mutating func warmthMap(_ t: Float) {
        let root = V3(0.883, 0.086, -0.082)
        box(root + rise * 0.61, [0.767, 1.229, 0.104], .graphite, radius: 0.048)
        let anchor = root + V3(0, 0.503, 0.065)
        ball(anchor + rise * 0.53, [0.174, 0.203, 0.041], .porcelain)
        rod(anchor, anchor + rise * 0.464, radius: 0.042, .porcelain)
        turned(anchor + rise * 0.174, [0.3, 0.418, 0.044], .jacket, .porcelain)
        for sign: Float in [-1, 1] {
            let point = anchor + acrossFloor * (sign * 0.071)
            rod(point, point + V3(sign * 0.04, -0.421, 0), radius: 0.054, .porcelain)
            let shoulder = anchor + V3(0.145 * sign, 0.306, 0)
            rod(shoulder, shoulder + V3(0.113 * sign, -0.344, 0), radius: 0.039, .porcelain)
        }
        for (i, h) in [Float(0.271), 0.407, 0.53, 0.007].enumerated() {
            let start = 0.427 + Float(i) * 0.129
            let radius = 0.009 + 0.044 * phase(t, start, start + 0.112)
            ball(anchor + V3(0, h, 0.052), [2 * radius, 2 * radius, 0.027], .amber)
        }
    }

    /// Both forearms and the infant share one frame. The elbows rotate about fixed shoulders.
    mutating func supportedInfant(angle: Float, gaze: Float, shirt: SceneTint) {
        let tilt = simd_quatf(angle: -0.178, axis: towardViewer)
        let pivot = V3(0, 0.846, -0.149)
        let neck = V3(0, 1.038, -0.225)
        let look = simd_quatf(angle: -0.133 - 0.482 * gaze, axis: rise)
            * simd_quatf(angle: 0.452 + 0.472 * gaze, axis: acrossFloor)
        let head = neck + look.act([0, 0.201, 0.017])
        contact([0, 0, -0.248], width: 1.113, depth: 0.645)
        turned([0, 0.493, -0.265], [0.841, 0.985, 0.519], .jacket, shirt)
        turned([0, 0.955, -0.26], [0.392, 0.091, 0.329], .knuckle, .fabric)
        rod([0, 0.839, -0.265], neck, radius: 0.11, .skin)
        rod(neck, head, radius: 0.096, .skin)
        face(at: head, look: look, tiedHair: true)
        let elbows = pivot + tilt.act([0, -0.495 * cos(angle), 0.495 * sin(angle)])
        let baby = InfantPose(origin: elbows + tilt.act([0, 0.216, 0]),
                              frame: tilt * simd_quatf(angle: -2.346, axis: acrossFloor))
        clothedInfant(baby, resting: true, breath: 0.007 * gaze)
        for sign: Float in [-1, 1] {
            let shoulder = pivot + tilt.act([0.378 * sign, 0, 0])
            let elbow = elbows + tilt.act([0.478 * sign, 0, 0])
            let wrist = elbows + tilt.act([0.111 * sign, 0.047, 0.015])
            ball(shoulder, V3(repeating: 0.232), shirt)
            limb(shoulder, elbow, width: 0.228, overlap: 0.143, profile: .sleeve, tint: shirt)
            ball(elbow, V3(repeating: 0.185), .skin)
            limb(elbow, wrist, width: 0.17, overlap: 0.079, profile: .forearm, tint: .skin)
            fingers(wrist: wrist, forward: tilt.act(simd_normalize([-0.369 * sign, 0, 0.92943])),
                    palm: tilt.act([0, 1, 0]), side: sign, flex: 0.21)
        }
    }
}
#endif
