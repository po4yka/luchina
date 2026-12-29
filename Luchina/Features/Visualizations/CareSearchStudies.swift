#if DEBUG
import Foundation
import simd

private let careUp = V3(0, 1, 0)
private let careRight = V3(1, 0, 0)
private let careFront = V3(0, 0, 1)

// These marks sit on a model, never on a live call screen. No end of a line indicates a reply.
private extension SceneDrawing {
    mutating func careCross(_ p: V3, size: Float, _ color: SceneTint, upright: Bool = false) {
        let turn = simd_quatf(angle: upright ? -.pi / 2 : 0, axis: careRight)
        box(p, V3(1, 0.14, 0.33) * size, color, radius: 0.024 * size, rotation: turn)
        box(p, V3(0.33, 0.15, 1) * size, color, radius: 0.024 * size, rotation: turn)
    }

    mutating func carePhone(_ p: V3, scale s: Float, progress: Float) {
        func at(_ x: Float, _ y: Float, _ z: Float) -> V3 { p + V3(x, y, z) * s }
        box(at(0, 0.09, 0), V3(0.93, 0.18, 1.69) * s, .ink, radius: 0.087 * s)
        box(at(0, 0.185, 0), V3(0.828, 0.034, 1.573) * s, .sky, radius: 0.013 * s)
        box(at(0, 0.213, -0.687), V3(0.226, 0.023, 0.057) * s, .slate, radius: 0.01 * s)
        cylinder(at(0, 0.212, 0.311), radius: 0.33 * s, height: 0.049 * s, .teal)
        rod(at(-0.146, 0.258, 0.251), at(0.146, 0.258, 0.251), radius: 0.04 * s, .porcelain)
        for f: Float in [-1, 1] {
            rod(at(0.148 * f, 0.258, 0.251), at(0.183 * f, 0.258, 0.357), radius: 0.049 * s, .porcelain)
            box(at(0.183 * f, 0.258, 0.374), V3(0.129, 0.091, 0.095) * s, .porcelain, radius: 0.035 * s)
        }
        for i in 0 ..< 3 {
            let r = 0.154 + Float(i) * 0.114 + 0.126 * progress
            func arc(_ n: Int) -> V3 {
                let a = Float(n) * 0.245
                return at(sin(a) * r, 0.224, 0.019 - cos(a) * r)
            }
            for j in -3 ..< 3 { rod(arc(j), arc(j + 1), radius: 0.019 * s, .blue) }
        }
    }

    mutating func careMedicines(_ p: V3, scale s: Float) {
        box(p + careUp * 0.18 * s, V3(0.573, 0.36, 0.318) * s, .teal, radius: 0.051 * s)
        box(p + careUp * 0.351 * s, V3(0.577, 0.042, 0.334) * s, .gold, radius: 0.016 * s)
        careCross(p + V3(0, 0.18, 0.166) * s, size: 0.226 * s, .porcelain, upright: true)
        for f: Float in [-1, 1] {
            let x = f * 0.128 * s
            cylinder(p + V3(x, 0.417 * s, 0), radius: 0.088 * s, height: 0.135 * s, .porcelain)
            cylinder(p + V3(x, 0.49 * s, 0), radius: 0.093 * s, height: 0.043 * s, .blue)
        }
    }

    mutating func careWheel(_ p: V3, _ spin: Float, _ f: Float, scale s: Float = 1) {
        let turn = simd_quatf(angle: .pi / 2, axis: careRight)
        cylinder(p, radius: 0.21 * s, height: 0.131 * s, .rubber, rotation: turn)
        cylinder(p + careFront * (f * 0.069 * s), radius: 0.124 * s, height: 0.025 * s, .silver, rotation: turn)
        let offset = V3(sin(spin) * 0.076, cos(spin) * 0.076, f * 0.085) * s
        ball(p + offset, V3(repeating: 0.043 * s), .ink)
    }

    mutating func careDrop(_ p: V3, size: Float, _ tint: SceneTint) {
        ball(p, V3(0.79, 0.9, 0.79) * size, tint)
        ball(p + careUp * (size * 0.419), V3(0.457, 0.86, 0.457) * size, tint)
    }

    mutating func careSheet(_ center: V3, width: Float, depth: Float) {
        box(center - careUp * 0.064, [width + 0.093, 0.108, depth + 0.114], .slate, radius: 0.045)
        box(center - careUp * 0.009, [width, 0.027, depth], .porcelain, radius: 0.013)
        let z = center.z - depth * 0.5
        box([center.x, center.y + 0.022, z], [0.581, 0.061, 0.172], .aluminum, radius: 0.03)
        box([center.x, center.y + 0.053, z], [0.263, 0.018, 0.066], .slate, radius: 0.008)
    }
}

// MARK: - Nosebleed

extension SceneDrawing {
    mutating func noseTransport(_ t: Float, alternate: Bool) {
        let travel = 1.42 * phase(t, 0.08, 0.97)
        let car = V3(-0.71 + travel, 0, 0)
        floorSlab(width: 4.21, depth: 2.17)
        for i in -2 ... 2 {
            box([Float(i) * 0.83, 0.004, -0.884], [0.432, 0.008, 0.063], .porcelain)
        }
        contact(car, width: 2.58, depth: 1.59)
        box(car + [0, 0.319, 0], [2.285, 0.328, 1.208], .blue, radius: 0.139)
        box(car + [0.876, 0.493, 0], [0.501, 0.195, 1.137], .sky, radius: 0.087)
        for f: Float in [-1, 1] {
            for x: Float in [-0.728, 0.713] {
                careWheel(car + [x, 0.21, f * 0.58], travel / 0.21, f)
            }
            box(car + [1.127, 0.389, 0.415 * f], [0.052, 0.097, 0.206], .gold, radius: 0.025)
            let seat = car + [0.078, 0.503, f * 0.311]
            let coat: SceneTint = f < 0 ? .teal : .amber
            box(seat, [0.5, 0.072, 0.448], .slate, radius: 0.033)
            box(seat + [-0.227, 0.217, 0], [0.094, 0.488, 0.445], .slate, radius: 0.041)
            ball(seat + [0, 0.214, 0], [0.303, 0.441, 0.343], coat)
            ball(seat + [0.012, 0.494, 0], [0.239, 0.264, 0.227], .skin)
            ball(seat + [-0.023, 0.561, 0], [0.221, 0.153, 0.238], .leather)
            for s: Float in [-1, 1] {
                let hand = seat + V3(f < 0 ? 0.353 : 0.189, f < 0 ? 0.261 : 0.116, s * 0.133)
                rod(seat + [0, 0.304, s * 0.137], hand, radius: 0.051, coat)
                ball(hand, V3(repeating: 0.087), .skin)
            }
        }
        let hub = car + [0.43, 0.764, -0.311]
        rod(hub, hub + [0.262, -0.164, 0], radius: 0.026, .graphite)
        for j in 0 ..< 12 {
            func wheel(_ n: Int) -> V3 {
                let a = Float(n) * .pi / 6
                return hub + V3(0.048 * sin(a), 0.135 * sin(a), 0.132 * cos(a))
            }
            rod(wheel(j), wheel(j + 1), radius: 0.021, .ink)
        }
        careMedicines(car + [-0.631, 0.483, 0.193], scale: 0.94)
        group(visible: alternate) { d in
            d.box(car + [-0.727, 0.84, -0.461], [0.827, 0.73, 0.147], .porcelain, radius: 0.058)
            d.careCross(car + [-0.727, 0.92, -0.381], size: 0.47, .teal, upright: true)
            d.box(car + [-0.727, 1.263, -0.461], [0.451, 0.117, 0.137], .blue, radius: 0.041)
        }
    }

    /// Local Z goes through the nostrils. The distal pads close across X while the bridge stays clear.
    mutating func noseContact(_ t: Float) {
        let pitch = simd_quatf(angle: 0.173, axis: careRight)
        let head = V3(0, 0.36, 0)
        func point(_ p: V3) -> V3 { head + pitch.act(p) }
        face(at: head, look: pitch, tiedHair: false, customExpression: true, onePiece: true)
        rod([0, 0.009, -0.126], [0, 0.27, -0.031], radius: 0.081, .skin)
        turned([0, -0.055, -0.13], [AdultFigure.jacket, 0.39, 0.419], .jacket, .teal)
        contact([0, -0.25, -0.13], width: 0.68, depth: 0.45)
        for f: Float in [-1, 1] {
            ball(point([0.055 * f, 0.008, 0.158]), [0.029, 0.019, 0.015], .ink, rotation: pitch)
            ball(point([0.055 * f - 0.004, 0.011, 0.165]), V3(repeating: 0.006), .porcelain)
            ball(point([0.013 * f, -0.0495, 0.187]), [0.014, 0.007, 0.011], .leather, rotation: pitch)
        }
        ball(point([0, -0.078, 0.152]), [0.07, 0.043, 0.021], .clay, rotation: pitch)
        ball(point([0, -0.078, 0.154]), [0.057, 0.031, 0.024], .ink, rotation: pitch)
        let approach = 1 - phase(t, 0.025, 0.47)
        let opening = 1 - phase(t, 0.43, 0.75)
        // The pads press the soft part of the nose, so the gap is less than its width.
        let pads = point([0, -0.03, 0.182 + 0.117 * approach])
        // The person's own hand comes from below. Its palm is toward the face. It turns to the nose as it arrives.
        let drop = simd_quatf(angle: 0.85 + 0.42 * approach, axis: careRight)
        // The hand leans with the forearm, so that the wrist does not bend far to the thumb.
        let frame = simd_quatf(angle: 0.21, axis: careFront) * drop * simd_quatf(simd_float3x3(columns: (careFront, careUp, -careRight)))
        let hand = HandAction.pinch(gap: 0.046, open: opening)
        workingHand(at: pads, hand, rotation: frame, side: -1, scale: 0.204, sleeve: false)
        let wrist = pads + frame.act(WorkingHand(hand, side: -1, scale: 0.204).base + [0.59 * 0.204, 0, 0])
        let shoulder = V3(AdultFigure.shoulder, 0.02, -0.13)
        recoveryArmLinks(shoulder, recoveryElbow(shoulder, wrist, [0.2, -1, 0.2]), wrist, .teal)
        // Cover the end of the forearm where the wrist bends.
        ball(wrist, [0.114, 0.114, 0.114], .skin)
        // The other sleeve is cut, as on the trainers.
        turned([-AdultFigure.shoulder, 0, -0.13], [0.147, 0.18, 0.211], .knuckle, .teal)
    }

    mutating func noseInterval(_ t: Float, alternate: Bool) {
        floorSlab(width: 3.87, depth: 2.063)
        let stop: Float = alternate ? -0.215 : -1.113
        let length = 1.78 * phase(t, 0.02, 0.92) + 0.05
        box([0, 0.014, 0.473], [3.58, 0.028, 0.136], .slate, radius: 0.012)
        box([(stop - 1.786) / 2, 0.044, 0.473], [stop + 1.786, 0.037, 0.149], .clay)
        careDrop([stop - 0.162, 0.182, 0.471], size: 0.207, .clay)
        rod([stop, 0.081, 0.228], [stop, 0.081, 0.732], radius: 0.044, .graphite)
        box([stop + length / 2, 0.049, 0.473], [length, 0.056, 0.17], .gold, radius: 0.023)
        cylinder([stop + length, 0.089, 0.473], radius: 0.127, height: 0.093, .amber)
        // Static objects behind one restriction bar. No example performs a prohibited action.
        let cup = V3(-0.91, 0.226, -0.48)
        cylinder(cup, radius: 0.211, height: 0.439, .porcelain)
        cylinder(cup + careUp * 0.22, radius: 0.168, height: 0.012, .leather)
        for h: Float in [-0.116, 0.116] {
            rod(cup + [0.178, h, 0], cup + [0.322, h, 0], radius: 0.028, .porcelain)
        }
        rod(cup + [0.322, -0.116, 0], cup + [0.322, 0.116, 0], radius: 0.028, .porcelain)
        for side: Float in [-1, 1] {
            let steam = cup + [side * 0.066, 0.267, 0]
            rod(steam, steam + [0.043, 0.099, 0], radius: 0.017, .sky)
            rod(steam + [0.043, 0.099, 0], steam + [0, 0.192, 0], radius: 0.017, .sky)
        }
        rod([0.292, 0.202, -0.48], [1.244, 0.202, -0.48], radius: 0.046, .graphite)
        for x: Float in [0.418, 1.118] {
            cylinder([x, 0.202, -0.48], radius: 0.202, height: 0.235, .ink,
                     rotation: simd_quatf(angle: .pi / 2, axis: careFront))
        }
        for x: Float in [-0.91, 0.78] {
            rod([x - 0.351, 0.514, -0.79], [x + 0.351, 0.514, -0.089], radius: 0.041, .clay)
        }
    }

    mutating func noseReview(_ t: Float, alternate: Bool) {
        floorSlab(width: 3.61, depth: 1.91)
        careSheet([-0.927, 0.128, 0], width: 1.336, depth: 1.324)
        group(visible: !alternate) { d in
            for i in 0 ..< 3 {
                for j in 0 ..< 3 {
                    let cell = V3(-1.331 + 0.402 * Float(i), 0.154, -0.309 + 0.364 * Float(j))
                    d.box(cell, [0.341, 0.042, 0.286], .sky, radius: 0.018)
                    if i == j { d.careDrop(cell + careUp * 0.115, size: 0.179, .clay) }
                }
            }
        }
        group(visible: alternate) { d in
            d.careMedicines([-0.924, 0.136, -0.119], scale: 1.43)
            d.box([-0.938, 0.159, 0.368], [0.8, 0.047, 0.223], .aluminum, radius: 0.018)
            for i in 0 ..< 4 {
                d.ball([-1.221 + Float(i) * 0.192, 0.188, 0.37], [0.135, 0.077, 0.142], .porcelain)
            }
        }
        box([1.047, 0.096, 0], [1.093, 0.192, 1.17], .teal, radius: 0.091)
        careCross([1.047, 0.211, 0], size: 0.678, .porcelain)
        let span = 0.021 + 0.74 * phase(t, 0.08, 0.91)
        rod([-0.261, 0.113, 0], [-0.261 + span, 0.113, 0], radius: 0.047, .amber)
        ball([-0.261 + span, 0.113, 0], V3(repeating: 0.147), .gold)
    }
}

// MARK: - Snake bite

private extension SceneDrawing {
    /// The two examples use the same bend, colour bands and ground position.
    mutating func stillSnake(_ base: V3, scale s: Float = 1) {
        func curve(_ i: Int) -> V3 {
            let u = Float(i) / 26
            let radius = 0.441 - 0.217 * u
            return base + V3(cos(u * 8.81) * radius, 0.071 + 0.101 * u, sin(u * 8.81) * radius) * s
        }
        for i in 0 ..< 26 {
            let radius = s * min(0.078, 0.017 + Float(i) * 0.009)
            let a = curve(i), b = curve(i + 1)
            rod(a, b, radius: radius, .leather)
            ball(b, V3(repeating: radius * 2), .leather)
            if i.isMultiple(of: 3) { rod(a, (a + b) / 2, radius: radius * 1.038, .sand) }
        }
        let head = curve(26) + V3(0.163, 0.127, -0.213) * s
        rod(curve(26), head, radius: 0.065 * s, .leather)
        ball(head, V3(0.221, 0.143, 0.191) * s, .leather)
        for f: Float in [-1, 1] { ball(head + V3(0.051, 0.044, f * 0.064) * s, V3(repeating: 0.029 * s), .ink) }
        contact(base, width: 1.181 * s, depth: 1.056 * s)
    }

    mutating func snakeGround() {
        floorSlab(width: 4.37, depth: 2.168)
        box([0, -0.019, 0], [4.232, 0.041, 2.047], .sand, radius: 0.019)
        for x: Float in [-1.733, -0.731, 1.48] {
            for i in -2 ... 2 {
                let p = V3(x + Float(i) * 0.052, 0.014, -0.802)
                rod(p, p + [0.014 * Float(i), 0.264 - 0.035 * abs(Float(i)), -0.074],
                    radius: 0.023, .sage)
            }
            ball([x, 0.037, -0.692], [0.362, 0.149, 0.245], .slate)
        }
    }
}

extension SceneDrawing {
    mutating func snakeDistance(_ t: Float) {
        snakeGround()
        stillSnake([-1.413, 0.002, 0.017])
        let gait = FootTravel(phase(t, 0.022, 0.972), distance: 1.878, count: 4)
        walker(at: [-0.311, 0.002, 0.018], gait: gait, shirt: .teal)
        let a = V3(-0.942, 0.023, 0.751)
        let b = V3(-0.311 + gait.advance, 0.023, 0.751)
        rod(a, b, radius: 0.019, .amber)
        for p in [a, b] { rod(p - careFront * 0.081, p + careFront * 0.081, radius: 0.023, .brass) }
    }

    mutating func snakeUrgency(_ t: Float) {
        floorSlab(width: 3.854, depth: 2.261)
        stillSnake([-1.227, 0, -0.344], scale: 1.114)
        carePhone([0, 0, 0.003], scale: 1.066, progress: phase(t, 0.025, 0.612))
        box([1.24, 0.24, -0.421], [0.926, 0.48, 0.707], .porcelain, radius: 0.061)
        box([1.24, 0.493, -0.421], [0.958, 0.047, 0.74], .teal, radius: 0.018)
        careCross([1.24, 0.529, -0.421], size: 0.429, .porcelain)
        box([1.24, 0.172, -0.059], [0.294, 0.341, 0.043], .sky, radius: 0.015)
        for x: Float in [0.947, 1.533] { box([x, 0.29, -0.059], [0.179, 0.132, 0.041], .blue) }
        // The ambulance leaves the hospital after the call. The bitten person does not travel to it.
        let van = V3(1.24, 0, 0.3 + 0.46 * phase(t, 0.62, 0.958))
        box(van + [0, 0.274, -0.055], [0.394, 0.348, 0.46], .porcelain, radius: 0.034)
        box(van + [0, 0.201, 0.224], [0.378, 0.203, 0.17], .porcelain, radius: 0.041)
        box(van + [0, 0.342, 0.177], [0.334, 0.126, 0.036], .sky, radius: 0.012)
        box(van + [0, 0.462, 0.107], [0.226, 0.041, 0.071], .blue, radius: 0.016)
        careCross(van + [0, 0.452, -0.107], size: 0.219, .teal)
        for side: Float in [-1, 1] {
            box(van + [side * 0.199, 0.233, -0.055], [0.011, 0.047, 0.447], .clay)
            for z: Float in [-0.174, 0.184] {
                rod(van + [side * 0.139, 0.083, z], van + [side * 0.207, 0.083, z], radius: 0.083, .rubber)
            }
        }
        contact([van.x, 0, van.z], width: 0.55, depth: 0.79)
        // The hospital and phone are visible at the first frame. No symptoms or delay are required.
        for f: Float in [-1, 1] {
            let p = V3(-0.91, 0.054, 0.504)
            rod(p + [-0.126, 0, f * 0.117], p + [0.075, 0, 0], radius: 0.038, .amber)
        }
    }

    /// Both poses are independent. A breathing movement and the rails show what stays supported.
    mutating func snakeSupport(_ t: Float, alternate: Bool) {
        floorSlab(width: 3.319, depth: 2.441)
        let angle: Float = alternate ? .pi / 2 : 0
        let tilt = simd_quatf(angle: angle, axis: careRight)
        let pose = tilt * simd_quatf(simd_float3x3(columns: (-careFront, -careRight, careUp)))
        let hip = V3(0, alternate ? 0.387 : 0.207, alternate ? -0.181 : 0)
        let head = V3(-0.941, alternate ? 0.218 : 0.204, hip.z)
        let right = pose.act(careRight)
        contact([-0.337, 0, hip.z], width: 2.295, depth: 1.12)
        contact([head.x, 0, head.z], width: 0.538, depth: 0.476)
        let breath = phase(t, 0.057, 0.445) - phase(t, 0.477, 0.913)
        recoveryTorso(hip, pose, .teal, breath: 0.571 * breath)
        face(at: head, look: pose * simd_quatf(angle: alternate ? -0.226 : 0, axis: careRight), tiedHair: false)
        rod(hip - careRight * 0.686, head, radius: 0.083, .skin)
        for f: Float in [-1, 1] {
            let shoulder = hip - careRight * 0.636 + right * f * AdultFigure.shoulder
            let wrist: V3
            let pole: V3
            let hand: V3
            if alternate {
                wrist = f < 0 ? [-1.012, 0.071, 0.234] : [-0.811, 0.201, 0.023]
                pole = f < 0 ? [1, 0, 0.69] : [0.64, 0.11, 1]
                hand = f < 0 ? [-1, 0, 0] : [-0.867, 0, -0.498]
            } else {
                wrist = shoulder + [0.69, -0.115, f * -0.147]
                pole = [0, 0, -f]
                hand = [1, 0, 0]
            }
            recoveryArm(shoulder, wrist, pole: pole, .teal)
            recoveryHands(wrist, simd_normalize(hand), -careUp, f)
            let leg = hip + right * f * 0.146
            let bend = alternate && f > 0
            // In side view the upper knee and the outer edge of the shoe touch the mat.
            // Keep the thigh at its original length as the knee moves forward.
            let z: Float = bend ? 0.18 : (alternate ? hip.z : -f * 0.196)
            let knee = recoverySegment(leg, 0.57, bend ? 0.104 : 0.139, z)
            let ankle = recoverySegment(knee, 0.553, bend ? 0.091 : 0.139, z)
            recoveryLeg(leg, knee, ankle)
            recoveryShoe(ankle, rotation: tilt)
            contact([knee.x, 0, knee.z], width: 0.464, depth: 0.277)
            if f < 0 {
                let rail = V3(knee.x - 0.241, 0.021, z + (alternate ? -0.587 : 0.311))
                let end = rail + careRight * (0.052 + phase(t, 0.027, 0.954) * 0.781)
                rod(rail, end, radius: 0.019, .amber)
                cylinder(end, radius: 0.049, height: 0.046, .gold)
                box([ankle.x - 0.136, 0.03, ankle.z], [0.286, 0.06, 0.314], .sage, radius: 0.029)
            }
        }
    }

    /// Two loose halves move apart in the gap between the pads. They can lift only
    /// after both lower ends have cleared the supported wrist.
    mutating func snakeClasp(_ t: Float) {
        floorSlab(width: 2.998, depth: 1.942)
        let wrist = V3(0.471, 0.461, 0)
        let elbow = V3(-1.162, 0.461, 0)
        let axis = simd_quatf(angle: -.pi / 2, axis: careFront)
        for x: Float in [-0.829, 0.784] {
            box([x, 0.139, 0], [0.823, 0.278, 0.783], .sage, radius: 0.099)
            contact([x, 0.278, 0], width: 0.789, depth: 0.543)
        }
        limb(elbow, wrist, width: 0.456, overlap: 0.122, profile: .forearm, tint: .skin)
        ball(wrist, [0.334, 0.349, 0.349], .skin)
        ball(wrist + [0.254, 0, 0], [0.57, 0.372, 0.516], .skin)
        for j in 0 ..< 4 {
            let base = wrist + [0.42, -0.023, (Float(j) - 1.5) * 0.11]
            let length: Float = [0.329, 0.4, 0.373, 0.278][j]
            let tip = base + [length, -0.049, 0]
            limb(base, tip, width: 0.11, overlap: 0.064, profile: .knuckle, tint: .skin)
            ball(tip, V3(repeating: 0.099), .skin)
            ball(tip + [0, 0.041, 0], [0.074, 0.019, 0.067], .nail)
        }
        limb(wrist + [0.174, 0, 0.191], wrist + [0.407, -0.067, 0.329],
             width: 0.14, overlap: 0.07, profile: .knuckle, tint: .skin)
        cylinder(elbow + [0.149, 0, 0], radius: 0.241, height: 0.575, .blue, rotation: axis)
        let release = phase(t, 0.194, 0.595)
        let remove = phase(t, 0.598, 0.949)
        let cuff = phase(t, 0.43, 0.923)
        for side: Float in [-1, 1] {
            let base = V3(0.116, 0.231 + 0.316 * remove, side * 0.382 * release)
            func band(_ j: Int) -> V3 {
                let theta = .pi * Float(j) / 14
                return base + V3(0, 1 - cos(theta), side * sin(theta)) * 0.23
            }
            for j in 0 ..< 14 {
                rod(band(j), band(j + 1), radius: 0.018, .brass)
                ball(band(j), V3(repeating: 0.037), .gold)
            }
            let clasp = band(14) + [0, 0, side * 0.025]
            box(clasp, [0.079, 0.052, 0.05], .brass, radius: 0.015)
            if side > 0 {
                let grasp = 1 - phase(t, 0.018, 0.188)
                let lift = phase(t, 0.931, 1)
                let pinch = clasp + [0, 0.156 * grasp + 0.13 * lift, 0]
                let orientation = simd_quatf(simd_float3x3(columns: (careUp, careFront, careRight)))
                workingHand(at: pinch, .pinch(gap: 0.079, open: grasp + lift), rotation: orientation,
                            scale: 0.62, sleeve: false)
            }
            func seam(_ j: Int) -> V3 {
                let a = Float(j) / 12 * (.pi - 0.056 - cuff * 0.93)
                return [-0.614, 0.461 - 0.245 * cos(a), side * 0.245 * sin(a)]
            }
            for i in 0 ..< 12 {
                let angle = (Float(i) + 0.5) / 12 * (.pi - 0.056 - cuff * 0.93)
                let frame = simd_quatf(angle: side * angle, axis: careRight)
                box((seam(i) + seam(i + 1)) / 2, [0.331, 0.034, 0.072], .fabric, radius: 0.013, rotation: frame)
            }
            cylinder(seam(12) + [0, 0.013, 0], radius: 0.033, height: 0.023, .gold)
        }
    }

    mutating func snakeRecall(_ t: Float, alternate: Bool) {
        snakeGround()
        stillSnake([-1.371, 0.01, -0.191])
        trailWalker([1.361, 0, -0.307], 1.277, .blue, yaw: -.pi / 2)
        let amount = phase(t, 0.066, 0.882)
        let p = V3(0.121, 0.071, 0.537)
        box(p, [1.824, 0.129, 0.629], .porcelain, radius: 0.059)
        for i in 0 ..< 7 {
            let x = (Float(i) - 3) * 0.212
            group(visible: amount * 7 >= Float(i)) { d in
                d.box(p + [x, 0.096, 0], [0.219, 0.062, 0.362], .leather, radius: 0.026)
                d.box(p + [x - 0.079, 0.138, 0], [0.052, 0.026, 0.362], .sand, radius: 0.01)
            }
        }
        let u = V3(1.089, 0.937, -0.283)
        group(visible: alternate) { d in
            d.box(u, [0.092, 0.232, 0.39], .ink, radius: 0.037)
            d.cylinder(u - careRight * 0.064, radius: 0.081, height: 0.056, .silver,
                       rotation: simd_quatf(angle: .pi / 2, axis: careFront))
            for f: Float in [-1, 1] {
                let a = u + [-0.168, 0.031, f * 0.171]
                d.rod(a, a + [-0.683 * amount - 0.012, 0.019, 0.096 * f], radius: 0.012, .gold)
            }
        }
    }
}

// MARK: - Tick bite

extension SceneDrawing {
    mutating func tickAllergy(_ t: Float, alternate: Bool) {
        floorSlab(width: 3.58, depth: 2.122)
        // Each example has the call option from the start. The other sign is not a prerequisite.
        careSheet([-0.78, 0.124, 0.01], width: 1.333, depth: 1.686)
        carePhone([0.992, 0, 0.008], scale: 1.064, progress: phase(t, 0, 0.913))
        let center = V3(-0.783, 0.129, -0.073)
        let frame = simd_quatf(angle: -.pi / 2, axis: careRight)
        let motion = phase(t, 0.01, 0.684)
        group(visible: !alternate) { d in
            let throat = center + [0, 0.117, -0.469]
            d.rod(throat, throat + [0, 0, 0.433], radius: 0.064, .sky)
            for f: Float in [-1, 1] {
                let branch = center + [0.214 * f, 0.12, 0.095]
                let rotation = d.trailHeading(f * 0.21)
                d.ball(branch, [0.323, 0.211, 0.653], .clay, rotation: rotation)
                d.rod(throat + [0, 0, 0.385], branch + [0, 0.105, 0], radius: 0.046, .sky)
                for side: Float in [-1, 1] {
                    d.rod(branch + [0, 0.105, 0], branch + [side * 0.075, 0.084, 0.13], radius: 0.024, .sky)
                }
                // Trace the outer lung contours. Keep the full airway clear of moving objects.
                func outline(_ index: Int) -> V3 {
                    let a = Float(index) * .pi / 12
                    return branch + rotation.act([0.187 * cos(a), 0.022, 0.352 * sin(a)])
                }
                for j in 0 ..< 24 {
                    d.group(visible: Float(j) <= 3 + 21 * motion) {
                        $0.rod(outline(j), outline(j + 1), radius: 0.016, .gold)
                    }
                }
            }
        }
        group(visible: alternate) { d in
            // The child is already limp. Keep the head tilted and arms loose on the illustration.
            // No shake, lift or response test is implied by playback.
            let neck = center + [0, 0.182, 0.057]
            let tilt = simd_quatf(angle: 0.593, axis: careUp)
            let head = neck + tilt.act([0, 0.054, -0.306])
            d.ball(center + [0, 0.124, 0.354], [0.522, 0.239, 0.698], .teal)
            d.rod(neck + [0, 0, 0.144], head, radius: 0.096, .skin)
            d.schoolFace(at: head, rotation: tilt * frame, closedEyes: true, scale: 1.56)
            for f: Float in [-1, 1] {
                let shoulder = center + [0.172 * f, 0.139, 0.152]
                let elbow = center + [0.407 * f, 0.081, 0.361]
                let wrist = center + [0.448 * f, 0.058, 0.624]
                d.ball(shoulder, V3(repeating: 0.17), .teal)
                d.limb(shoulder, elbow, width: 0.157, overlap: 0.097, profile: .sleeve, tint: .teal)
                d.ball(elbow, V3(repeating: 0.128), .skin)
                d.limb(elbow, wrist, width: 0.12, overlap: 0.056, profile: .forearm, tint: .skin)
                d.ball(wrist + [0.028 * f, -0.008, 0.063], [0.105, 0.089, 0.163], .skin,
                       rotation: d.trailHeading(0.473 * f))
            }
        }
        let tab = V3(0.126, 0.127, -0.372 + 0.764 * motion)
        box(tab, [0.442, 0.106, 0.568], .blue, radius: 0.047)
        box(tab + careUp * 0.065, [0.413, 0.039, 0.501], .porcelain, radius: 0.015)
        careCross(tab + careUp * 0.097, size: 0.32, .clay)
    }

    mutating func tickTips(_ t: Float) {
        // Share the exact joint and jaw geometry with the next step. Stop before the lift.
        tickLift(0.33 * t)
        let gap = 0.122 * (1 - phase(0.33 * t, 0.06, 0.33))
        for side: Float in [-1, 1] {
            let jaw = V3(side * (0.055 + gap), 0.328, 0)
            let end = jaw + [side * 0.309, 0, 0.377]
            rod(jaw + [0.016 * side, 0, 0.039], end, radius: 0.009, .gold)
            cylinder(end, radius: 0.036, height: 0.022, .amber)
        }
    }

    mutating func tickClean(_ t: Float, alternate: Bool) {
        let skin = V3(0, 0.292, 0)
        box([0, 0.098, 0], [1.92, 0.196, 1.45], .clay, radius: 0.065)
        box([0, 0.244, 0], [1.92, 0.096, 1.45], .skin, radius: 0.041)
        contact([0, 0, 0], width: 2.09, depth: 1.59)
        ball(skin, [0.104, 0.022, 0.089], .clay)
        let spread = phase(t, 0.389, 0.933)
        let first = phase(t, 0.082, 0.391)
        group(visible: !alternate) { d in
            let nozzle = V3(0, 0.929, 0)
            let turn = simd_quatf(angle: -0.776, axis: careFront)
            let axis = turn.act(careUp)
            d.cylinder(nozzle + axis * 0.082, radius: 0.049, height: 0.182, .teal, rotation: turn)
            d.cylinder(nozzle + axis * 0.182, radius: 0.124, height: 0.087, .porcelain, rotation: turn)
            d.cylinder(nozzle + axis * 0.464, radius: 0.179, height: 0.491, .brass, rotation: turn)
            d.cylinder(nozzle + axis * 0.444, radius: 0.184, height: 0.264, .porcelain, rotation: turn)
            d.careCross(nozzle + axis * 0.444 + [0, 0, 0.187], size: 0.185, .teal, upright: true)
            d.group(visible: first < 1) { $0.careDrop(nozzle - careUp * (0.04 + 0.589 * first * first), size: 0.089, .gold) }
            for j in 0 ..< 22 {
                let a = Float(j) * 2 * .pi / 22
                let r = 0.058 + spread * 0.309
                d.group(visible: spread > 0) {
                    $0.ball(skin + V3(cos(a) * r, 0.009, sin(a) * r), [0.114, 0.023, 0.115], .gold)
                }
            }
        }
        group(visible: alternate) { d in
            d.box([-0.601, 0.388, -0.402], [0.474, 0.192, 0.328], .teal, radius: 0.094)
            d.box([-0.601, 0.48, -0.402], [0.283, 0.021, 0.141], .sage, radius: 0.009)
            d.rod([0.799, 1.227, 0], [0, 1.227, 0], radius: 0.091, .silver)
            d.rod([0, 1.227, 0], [0, 1.017, 0], radius: 0.092, .silver)
            d.cylinder([0, 1.027, 0], radius: 0.103, height: 0.063, .slate)
            for i in 0 ..< 11 {
                let u = phase(t, 0.052 + 0.044 * Float(i), 0.392 + 0.044 * Float(i))
                d.group(visible: u > 0 && u < 1) {
                    $0.ball([0, 1.009 - 0.71 * u * u, 0], [0.097, 0.133, 0.098], .water)
                }
            }
            for j in 0 ..< 19 {
                let a = Float(j) * 2.4
                let r = 0.122 + Float(j % 4) * 0.066 + 0.335 * spread
                let width = 0.075 + Float(j % 3) * 0.035
                d.ball([cos(a) * r, 0.315, sin(a) * r], V3(repeating: width), j.isMultiple(of: 3) ? .sky : .porcelain)
            }
        }
    }

    mutating func tickHistory(_ t: Float, alternate: Bool) {
        floorSlab(width: 3.94, depth: 2.17)
        for i in 0 ..< 3 {
            let p = V3(-1.5 + 0.278 * Float(i), 0, -0.324 + 0.091 * Float(i % 2))
            cylinder(p + careUp * 0.216, radius: 0.048, height: 0.432, .wood)
            ball(p + careUp * 0.518, [0.442, 0.62, 0.399], .sage)
        }
        group(visible: !alternate) { d in
            let tick = V3(-1.204, 0.057, 0.351)
            d.ball(tick, [0.191, 0.116, 0.286], .leather)
            d.ball(tick + [0, 0, 0.131], [0.132, 0.109, 0.144], .ink)
            for j in 0 ..< 4 {
                for f: Float in [-1, 1] {
                    let root = tick + [0, 0, 0.078 - 0.048 * Float(j)]
                    d.rod(root, root + [f * 0.197, -0.035, 0.088 - 0.054 * Float(j)], radius: 0.017, .ink)
                }
            }
        }
        // Two sample appearances share a position on the observation strip. Neither predicts a diagnosis.
        let arrival = phase(t, 0.096, 0.942)
        box([0.277, 0.025, 0.664], [2.931, 0.042, 0.128], .slate)
        box([-0.064, 0.053, 0.66], [0.912, 0.035, 0.076], .sky)
        box([0.994, 0.053, 0.66], [1.049, 0.035, 0.076], .water)
        let x = -0.542 + 1.457 * arrival
        cylinder([x, 0.092, 0.66], radius: 0.099, height: 0.067, .gold)
        let patch = V3(x, 0.086, -0.014)
        for f: Float in [-1, 1] {
            let p = patch + [0, 0, f * 0.275]
            box(p, [0.81, 0.164, 0.493], f < 0 ? .skin : .leather, radius: 0.066)
            if f < 0 {
                for j in 0 ..< 22 {
                    let a = Float(j) * 2 * .pi / 22
                    ball(p + [cos(a) * 0.236, 0.079, sin(a) * 0.133], [0.094, 0.03, 0.078], .clay)
                }
            } else {
                ball(p + [0, 0.08, 0], [0.464, 0.033, 0.249], .graphite)
            }
        }
        box([1.615, 0.044, -0.218], [0.459, 0.089, 0.485], .teal, radius: 0.038)
        careCross([1.615, 0.104, -0.218], size: 0.355, .porcelain)
    }

    mutating func tickInspection(_ t: Float) {
        floorSlab(width: 4.947, depth: 1.117)
        let slide = phase(t, 0.014, 0.429)
        // A second, unfastened garment layer moves away from a clothed adult.
        let adult = V3(-0.762, 1.206, 0)
        let neutral = trailHeading(0)
        recoveryTorso(adult, neutral, .teal)
        rod(adult + [0, 0.648, 0], adult + [0, 0.9, 0], radius: 0.089, .skin)
        face(at: adult + [0, 0.931, 0], look: neutral, tiedHair: false)
        let coat = adult + [-1.039 * slide, 0.359 + 0.117 * slide, 0.249 + 0.055 * slide]
        box(coat, [0.636, 0.81, 0.106], .blue, radius: 0.049)
        box(coat + [0, 0, 0.062], [0.029, 0.809, 0.023], .gold)
        for f: Float in [-1, 1] {
            let leg = adult + [f * 0.14, 0, 0]
            recoveryLeg(leg, leg - careUp * 0.562, leg - careUp * 1.099)
            box(leg + [0, -1.127, 0.051], [0.199, 0.158, 0.339], .rubber, radius: 0.061)
            let shoulder = adult + [f * AdultFigure.shoulder, 0.63, 0]
            let elbow = shoulder + [f * 0.107, -0.344, 0]
            let hand = elbow + [0, -0.369, 0.021]
            recoveryArmLinks(shoulder, elbow, hand, .teal)
            recoveryHands(hand, -careUp, -careRight * f, f)
            rod(coat + [f * 0.25, 0.269, 0], coat + [f * 0.416, -0.339, 0], radius: 0.095, .blue)
        }
        let child = V3(0.369, 0.808, 0)
        schoolFace(at: child + [0, 0.627, 0], rotation: neutral)
        rod(child + [0, 0.309, 0], child + [0, 0.58, 0], radius: 0.076, .skin)
        ball(child + [0, 0.181, 0], [0.406, 0.624, 0.3], .amber)
        for f: Float in [-1, 1] {
            let p = child + [f * 0.094, 0, 0]
            rod(p, p - careUp * 0.728, radius: 0.079, .slate)
            box(p + [0, -0.744, 0.027], [0.142, 0.128, 0.233], .rubber, radius: 0.043)
            let q = child + [f * 0.147, 0.39, 0]
            rod(q, q + [f * 0.097, -0.382, 0], radius: 0.066, .amber)
            ball(q + [f * 0.098, -0.418, 0], [0.128, 0.151, 0.122], .skin)
        }
        _ = dog(at: [1.564, 0, 0], gait: FootTravel(0, distance: 0))
        let sweep = phase(t, 0.178, 0.978)
        let x = -1.853 + 3.719 * sweep
        let center = V3(x, 1.784 - 1.267 * sweep, 0.387)
        for j in 0 ..< 24 {
            func ring(_ i: Int) -> V3 {
                let a = .pi * Float(i) / 12
                return center + V3(cos(a), sin(a), 0) * 0.296
            }
            rod(ring(j), ring(j + 1), radius: 0.026, .gold)
        }
        rod(center + [0.201, -0.211, 0], center + [0.422, -0.436, 0], radius: 0.049, .graphite)
    }

    mutating func tickCuff(_ t: Float, alternate: Bool) {
        floorSlab(width: 3.089, depth: 1.918)
        let travel = phase(t, 0.086, 0.903)
        let foot = V3(-0.689, 0, 0)
        box(foot + [0, 0.147, 0.131], [0.676, 0.294, 1.163], .leather, radius: 0.144)
        box(foot + [0, 0.062, 0.131], [0.691, 0.124, 1.172], .rubber, radius: 0.059)
        cylinder(foot + careUp * 0.879, radius: 0.215, height: 1.301, .skin)
        let hem = 1.336 - travel * 0.604
        cylinder(foot + careUp * (hem + 0.432), radius: 0.251, height: 0.864, .sand)
        cylinder(foot + careUp * (hem + 0.031), radius: 0.261, height: 0.062, .brass)
        // A fixed front cutaway shows the hem passing inside the opening.
        for j in 0 ..< 21 {
            let a = 0.733 + Float(j) * (2 * .pi - 1.466) / 20
            let frame = trailHeading(a)
            let p = foot + frame.act([0, 0, 0.307])
            box(p + careUp * 0.697, [0.082, 0.896, 0.053], .teal, radius: 0.021, rotation: frame)
            box(p + careUp * 1.113, [0.083, 0.103, 0.061], .sky, radius: 0.021, rotation: frame)
        }
        let board = V3(0.747, 0.678, -0.269)
        box(board, [1.148, 1.325, 0.12], .silver, radius: 0.057)
        for dark in [false, true] {
            group(visible: dark == alternate) { d in
                d.box(board + [0, 0, 0.077], [0.992, 1.194, 0.06], dark ? .graphite : .porcelain, radius: 0.026)
            }
        }
        let mark = board + [0, 0, 0.143]
        ball(mark, [0.093, 0.151, 0.076], .ink)
        for f: Float in [-1, 1] {
            for j in 0 ..< 4 {
                let q = mark + [0, 0.063 - Float(j) * 0.038, 0]
                rod(q, q + [0.084 * f, 0.033 - 0.019 * Float(j), 0], radius: 0.008, .ink)
            }
        }
    }
}

// MARK: - Missing child

private extension SceneDrawing {
    mutating func searchPool(_ p: V3) {
        box(p + [0, 0.069, 0], [1.15, 0.137, 1.314], .porcelain, radius: 0.066)
        box(p + [0, 0.134, 0], [0.969, 0.077, 1.12], .water, radius: 0.037)
        for i in 0 ..< 3 {
            let q = p + [-0.23 + Float(i) * 0.095, 0.176, -0.317 + Float(i) * 0.239]
            rod(q, q + [0.237, 0, 0], radius: 0.016, .sky)
        }
        for f: Float in [-1, 1] {
            let foot = p + [0.481, 0.131, f * 0.125]
            rod(foot, foot + [0, 0.197, 0], radius: 0.023, .silver)
            rod(foot + [0, 0.197, 0], foot + [-0.186, 0.197, 0], radius: 0.023, .silver)
            rod(foot + [-0.186, 0.197, 0], foot + [-0.186, 0, 0], radius: 0.023, .silver)
        }
    }

    mutating func searchVehicle(_ p: V3, open: Float, scale s: Float = 1) {
        func at(_ x: Float, _ y: Float, _ z: Float) -> V3 { p + V3(x, y, z) * s }
        box(at(0, 0.192, 0), V3(1.32, 0.196, 0.667) * s, .blue, radius: 0.078 * s)
        box(at(0.096, 0.391, 0), V3(0.623, 0.313, 0.584) * s, .sky, radius: 0.083 * s)
        box(at(0.076, 0.554, 0), V3(0.53, 0.048, 0.569) * s, .blue, radius: 0.021 * s)
        box(at(-0.431, 0.299, 0), V3(0.366, 0.037, 0.57) * s, .graphite, radius: 0.014 * s)
        for f: Float in [-1, 1] {
            for x: Float in [-0.388, 0.406] { careWheel(at(x, 0.1281, f * 0.313), 0, f, scale: 0.61 * s) }
            box(at(0.026, 0.426, f * 0.291), V3(0.043, 0.265, 0.023) * s, .graphite)
            box(at(0.642, 0.244, f * 0.218), V3(0.05, 0.077, 0.132) * s, .gold, radius: 0.022 * s)
        }
        let hinge = at(-0.252, 0.333, 0)
        let tilt = simd_quatf(angle: -1.196 * open, axis: careFront)
        box(hinge + tilt.act(-careRight * 0.201 * s), V3(0.404, 0.051, 0.597) * s, .blue,
            radius: 0.018 * s, rotation: tilt)
    }

    mutating func searchPin(_ p: V3, tint: SceneTint) {
        cylinder(p + careUp * 0.029, radius: 0.109, height: 0.056, tint)
        rod(p + [0, 0.032, 0], p + [0, 0.217, 0], radius: 0.023, .brass)
        ball(p + [0, 0.244, 0], V3(repeating: 0.179), tint)
    }

    mutating func searchPortrait(_ p: V3, _ tint: SceneTint) {
        ball(p + [0, 0.057, -0.069], [0.161, 0.127, 0.171], tint)
        ball(p + [0, 0.046, 0.093], [0.298, 0.092, 0.143], tint)
    }

    mutating func searchRoute(_ p: V3, _ progress: Float) {
        let points: [V3] = [[-0.624, 0, 0.481], [-0.624, 0, -0.216], [-0.111, 0, -0.216],
                            [-0.111, 0, 0.11], [0.542, 0, 0.11], [0.542, 0, -0.549]]
        for i in 0 ..< points.count - 1 {
            let a = p + points[i], b = p + points[i + 1]
            rod(a, b, radius: 0.065, .porcelain)
            let amount = max(0.001, min(1, progress * 5 - Float(i)))
            group(visible: amount > 0.001) { d in
                d.rod(a + careUp * 0.049, a + (b - a) * amount + careUp * 0.049, radius: 0.03, .amber)
            }
        }
    }
}

extension SceneDrawing {
    mutating func searchPriority(_ t: Float, alternate: Bool) {
        floorSlab(width: 4.372, depth: 2.211)
        group(visible: !alternate) { d in
            d.searchPool([-1.432, 0, 0.01])
            d.searchVehicle([0.043, 0, -0.083], open: phase(t, 0.23, 0.47))
            let pivot = V3(1.085, 0, 0.098)
            d.box([1.477, 0.661, -0.536], [0.811, 1.327, 0.076], .porcelain, radius: 0.026)
            for x: Float in [1.112, 1.85] {
                d.box([x, 0.661, -0.218], [0.069, 1.326, 0.657], .porcelain, radius: 0.026)
            }
            for h: Float in [0.046, 0.516, 0.906, 1.296] {
                d.box([1.48, h, -0.222], [0.747, 0.061, 0.629], .sky, radius: 0.021)
            }
            let door = d.trailHeading(-1.424 * phase(t, 0.52, 0.834))
            d.box(pivot + door.act([0.398, 0.667, 0.034]), [0.796, 1.312, 0.066],
                  .silver, radius: 0.029, rotation: door)
            let handle = pivot + door.act([0.707, 0.829, 0.119])
            d.rod(handle - careUp * 0.173, handle + careUp * 0.173, radius: 0.026, .slate)
            let scan = -1.44 + 1.475 * phase(t, 0.105, 0.337) + 1.434 * phase(t, 0.464, 0.761)
            d.rod([scan - 0.42, 0.032, 0.886], [scan + 0.42, 0.032, 0.886], radius: 0.032, .amber)
            d.cylinder([scan, 0.052, 0.886], radius: 0.097, height: 0.073, .gold)
        }
        group(visible: alternate) { d in
            let desk = V3(-0.876, 0.323, 0.216)
            d.box(desk, [1.692, 0.646, 0.443], .wood, radius: 0.057)
            d.box(desk + [0, 0.337, 0], [1.816, 0.076, 0.551], .sand, radius: 0.035)
            d.box(desk + [-0.497, 0.518, 0], [0.53, 0.324, 0.051], .ink, radius: 0.024)
            d.box(desk + [-0.497, 0.52, 0.027], [0.473, 0.251, 0.013], .sky)
            d.carePhone([1.096, 0, 0.021], scale: 1.053, progress: phase(t, 0, 0.569))
            let span = 0.027 + 0.657 * phase(t, 0, 0.382)
            d.rod([-0.031, 0.421, 0.225], [-0.031 + span, 0.421, 0.225], radius: 0.028, .gold)
            d.ball([-0.031 + span, 0.421, 0.225], V3(repeating: 0.119), .amber)
        }
        // The staff member adds a contact plane even when hidden. Keep the same support for the car.
        group(visible: alternate) { $0.trailWalker([-0.611, 0, -0.354], 1.475, .teal, look: 0.681 * t) }
    }

    mutating func searchNoWait(_ t: Float) {
        floorSlab(width: 3.673, depth: 2.226)
        let p = V3(-0.794, 0.041, -0.017)
        box(p, [1.848, 0.078, 1.735], .sage, radius: 0.033)
        searchRoute(p + careUp * 0.06, 0)
        for offset: V3 in [[-0.321, 0.106, 0.317], [0.235, 0.106, -0.331], [0.568, 0.106, 0.57]] {
            box(p + offset, [0.276, 0.14, 0.263], .sand, radius: 0.039)
        }
        let stop = phase(t, 0.039, 0.578)
        let lens = p + V3(-0.36 + 0.559 * stop, 0.352, 0.31 - 0.212 * stop)
        func ring(_ i: Int) -> V3 {
            let angle = .pi * Float(i) / 12
            return lens + V3(cos(angle), 0, sin(angle)) * 0.324
        }
        for j in 0 ..< 24 { rod(ring(j), ring(j + 1), radius: 0.026, .brass) }
        rod(lens + [-0.239, 0, 0.219], lens + [-0.51, 0, 0.481], radius: 0.057, .graphite)
        carePhone([0.968, 0, 0.02], scale: 1.17, progress: phase(t, 0, 0.95))
        // The phone is present throughout, independent of the lens position.
        let r = 0.373 + 0.29 * phase(t, 0.072, 0.85)
        for f: Float in [-1, 1] {
            rod([0.968 + f * r, 0.056, 0.581], [0.968 + f * r, 0.056, -0.435], radius: 0.018, .gold)
        }
    }

    mutating func searchTimes(_ t: Float) {
        floorSlab(width: 3.364, depth: 2.496)
        careSheet([0, 0.125, 0], width: 3.062, depth: 2.079)
        searchPortrait([-1.011, 0.137, -0.51], .blue)
        for x: Float in [-0.267, 0.188] {
            func lens(_ j: Int) -> V3 {
                let a = Float(j) * .pi / 8
                return [x + cos(a) * 0.18, 0.179, -0.527 + sin(a) * 0.132]
            }
            for i in 0 ..< 16 { rod(lens(i), lens(i + 1), radius: 0.021, .graphite) }
        }
        rod([-0.087, 0.179, -0.529], [0.009, 0.179, -0.529], radius: 0.021, .graphite)
        box([0.967, 0.176, -0.51], [0.513, 0.093, 0.495], .teal, radius: 0.041)
        for f: Float in [-1, 1] {
            rod([0.967 + 0.208 * f, 0.178, -0.703], [0.967 + 0.344 * f, 0.178, -0.524],
                radius: 0.073, .teal)
        }
        for x: Float in [-0.991, -0.027, 0.941] {
            box([x, 0.144, -0.034], [0.654, 0.025, 0.045], .silver)
        }
        rod([-1.214, 0.174, 0.581], [1.228, 0.174, 0.581], radius: 0.029, .slate)
        let first = V3(-1.024, 0.179, 0.581)
        let second = V3(-0.21 + 1.237 * phase(t, 0.049, 0.928), 0.179, 0.581)
        searchPin(first, tint: .teal)
        searchPin(second, tint: .amber)
        box([-1.021, 0.191, 0.313], [0.267, 0.129, 0.198], .sand, radius: 0.044)
        box([-1.021, 0.272, 0.313], [0.31, 0.048, 0.231], .wood, radius: 0.019)
    }

    mutating func searchAlert(_ t: Float, alternate: Bool) {
        floorSlab(width: 3.735, depth: 2.041)
        box([-0.98, 0.043, 0], [1.364, 0.088, 1.558], .sky, radius: 0.041)
        group(visible: !alternate) { $0.careMedicines([-0.994, 0.087, 0], scale: 1.727) }
        group(visible: alternate) { $0.searchPool([-0.971, 0.087, 0]) }
        carePhone([1.025, 0, 0], scale: 1.043, progress: phase(t, 0, 0.853))
        let p = V3(0.114, 0.164 + 0.292 * phase(t, 0.013, 0.646), 0)
        for f: Float in [-1, 1] {
            rod(p + [0, 0, -0.342], p + [f * 0.343, 0, 0.275], radius: 0.039, .amber)
        }
        rod(p + [-0.343, 0, 0.275], p + [0.343, 0, 0.275], radius: 0.039, .amber)
        rod(p + [0, 0, -0.136], p + [0, 0, 0.054], radius: 0.039, .graphite)
        ball(p + [0, 0, 0.156], V3(repeating: 0.082), .graphite)
    }

    mutating func searchThreshold(_ t: Float) {
        floorSlab(width: 5.127, depth: 2.989)
        box([1.001, 0.714, -1.293], [2.801, 1.428, 0.136], .porcelain, radius: 0.057)
        box([-0.386, 0.714, -0.973], [0.132, 1.428, 0.57], .porcelain, radius: 0.057)
        box([-0.386, 0.423, 0.954], [0.132, 0.846, 0.615], .porcelain, radius: 0.057)
        box([-0.386, 0.012, -0.014], [0.212, 0.024, 1.327], .brass, radius: 0.011)
        walker(at: [-2.092, 0, 0], gait: FootTravel(phase(t, 0.02, 0.821), distance: 1.191, count: 3), shirt: .blue)
        let bed = V3(1.114, 0.316, -0.618)
        box(bed, [1.998, 0.205, 1.008], .wood, radius: 0.045)
        for f: Float in [-1, 1] {
            for g: Float in [-1, 1] {
                box(bed + [f * 0.901, -0.209, g * 0.387], [0.096, 0.214, 0.096], .wood, radius: 0.022)
            }
        }
        box(bed + [0, 0.184, 0], [1.955, 0.184, 0.984], .fabric, radius: 0.072)
        box(bed + [-0.708, 0.329, 0], [0.404, 0.156, 0.628], .sand, radius: 0.074)
        box(bed + [0.371, 0.323, 0.027], [1.207, 0.099, 0.963], .teal, radius: 0.047)
        box(bed + [0.248, 0.438, 0.119], [0.491, 0.142, 0.403], .amber, radius: 0.063)
        let desk = V3(1.493, 0.552, 0.914)
        box(desk, [1.456, 0.086, 0.671], .wood, radius: 0.034)
        for f: Float in [-1, 1] { box(desk + [f * 0.577, -0.287, 0], [0.095, 0.53, 0.577], .wood) }
        box(desk + [-0.123, 0.063, 0], [0.604, 0.054, 0.413], .silver, radius: 0.024)
        box(desk + [-0.123, 0.268, -0.193], [0.604, 0.404, 0.034], .graphite, radius: 0.016)
        box(desk + [-0.123, 0.268, -0.172], [0.538, 0.346, 0.017], .ink)
        box(desk + [0.438, 0.071, 0], [0.197, 0.058, 0.361], .ink, radius: 0.027)
        cylinder([0.332, 0.23, 0.614], radius: 0.234, height: 0.459, .slate)
        cylinder([0.332, 0.458, 0.614], radius: 0.241, height: 0.034, .ink)
        cylinder(desk + [-0.559, 0.14, 0], radius: 0.071, height: 0.184, .sky)
        rod(desk + [-0.559, 0.167, 0], desk + [-0.493, 0.463, 0], radius: 0.016, .teal)
        box(desk + [-0.498, 0.444, 0], [0.044, 0.079, 0.05], .porcelain)
    }

    mutating func searchCompanion(_ t: Float, alternate: Bool) {
        floorSlab(width: 3.837, depth: 2.324)
        let map = V3(-0.777, 0.067, -0.089)
        box(map, [1.893, 0.135, 1.883], .slate, radius: 0.061)
        let track = phase(t, 0.226, 0.934)
        searchRoute(map + careUp * 0.079, track)
        group(visible: !alternate) { d in
            for f: Float in [-1, 1] {
                d.searchPortrait(map + [0.388 + 0.162 * f, 0.107, 0.534], f < 0 ? .gold : .sky)
            }
        }
        group(visible: alternate) { d in
            let p = map + [0.334, 0.127, 0.537]
            d.box(p, [0.713, 0.119, 0.424], .sky, radius: 0.052)
            for f: Float in [-1, 1] {
                d.rod(p + [0, 0.081, 0.031], p + [f * 0.306, 0.081, -0.117], radius: 0.019, .blue)
            }
        }
        careSheet([1.038, 0.127, 0], width: 1.208, depth: 1.836)
        searchPortrait([0.767, 0.131, -0.446], .blue)
        searchPin([0.767, 0.13, 0.39], tint: .teal)
        for row in 0 ..< 2 {
            for i in 0 ..< 3 {
                let start = 0.124 * Float(row * 3 + i)
                let progress = phase(t, start, start + 0.286)
                let z = -0.587 + Float(row) * 0.856 + Float(i) * 0.137
                let length = 0.029 + 0.428 * progress
                box([1.042 + length / 2, 0.154, z], [length, 0.041, 0.071], .slate, radius: 0.011)
            }
        }
    }

    mutating func searchFolder(_ t: Float, alternate: Bool) {
        floorSlab(width: 3.864, depth: 2.567)
        box([-0.104, 0.057, 0], [3.261, 0.113, 2.152], .brass, radius: 0.053)
        box([-1.126, 0.054, -1.073], [0.942, 0.098, 0.236], .brass, radius: 0.042)
        box([-0.085, 0.139, 0], [3.058, 0.049, 1.932], .sand, radius: 0.023)
        let photo = V3(-1.002, 0.187, -0.337)
        box(photo, [0.799, 0.043, 0.934], .porcelain, radius: 0.02)
        box(photo + careUp * 0.028, [0.663, 0.025, 0.773], .sky, radius: 0.011)
        for f: Float in [-1, 1] {
            let corner = photo + [0.315 * f, 0.05, 0.366 * f]
            rod(corner, corner - careRight * 0.16 * f, radius: 0.012, .ink)
            rod(corner, corner - careFront * 0.16 * f, radius: 0.012, .ink)
        }
        for i in 0 ..< 3 {
            let u = phase(t, 0.046 + Float(i) * 0.174, 0.459 + Float(i) * 0.174)
            let p = V3(0.532 + 0.557 * (1 - u), 0.221, -0.636 + Float(i) * 0.427)
            box(p, [1.541, 0.089, 0.38], .porcelain, radius: 0.041)
            let item = p + [-0.529, 0.043, 0]
            switch i {
            case 0: searchPortrait(item, .teal)
            case 1: searchPin(item, tint: .amber)
            default:
                box(item + [0, 0.051, 0], [0.288, 0.109, 0.231], .blue, radius: 0.044)
                box(item + [0, 0.078, -0.133], [0.145, 0.057, 0.058], .slate, radius: 0.024)
            }
            box(p + [0.151, 0.051, 0], [0.863, 0.022, 0.074], .slate, radius: 0.01)
        }
        group(visible: alternate) { d in
            let x = 0.348 * (1 - phase(t, 0.646, 0.951))
            let strip = V3(x - 0.071, 0.211, 0.667)
            d.box(strip, [2.701, 0.083, 0.451], .porcelain, radius: 0.038)
            d.searchVehicle(strip + [-0.866, 0.042, 0], open: 0, scale: 0.52)
            for i in 0 ..< 3 {
                d.box(strip + [-0.179 + 0.557 * Float(i), 0.067, 0], [0.45, 0.052, 0.197],
                      i == 1 ? .blue : .silver, radius: 0.017)
            }
        }
    }
}
#endif
