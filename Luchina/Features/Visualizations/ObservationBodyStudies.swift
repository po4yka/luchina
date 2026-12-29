#if DEBUG
import Foundation
import simd

private let vertical = V3(0, 1, 0)
private let frontal = V3(0, 0, 1)
private let sideAxis = V3(1, 0, 0)
private let forwardFrame = simd_quatf(real: 1, imag: .zero)

// A supported teaching model keeps small changes visible. The guide gives the
// conditions. The spacing and motion of a marker do not measure a symptom.
extension SceneDrawing {
    mutating func lipContour(_ t: Float) {
        let swell = phase(t, 0.11, 0.84)
        detailHead(swelling: swell)
        ellipse(at: [0, -0.08, 0.176], x: sideAxis * 0.045, y: vertical * 0.019, width: 0.0023, tint: .gold)
        for side: Float in [-1, 1] {
            let x = side * (0.045 + 0.017 * swell)
            rod([x, -0.09, 0.18], [x, -0.07, 0.18], radius: 0.0022, .porcelain)
        }
    }

    mutating func irritationSites(_ t: Float) {
        detailHead()
        for side: Float in [-1, 1] {
            site([side * 0.056, 0.009, 0.18], normal: frontal, radius: 0.044,
                 amount: phase(t, 0, 0.28))
        }
        site([0, -0.037, 0.211], normal: frontal, radius: 0.031, amount: phase(t, 0.28, 0.54))
        site([0, -0.213, 0.087], normal: frontal, radius: 0.037, amount: phase(t, 0.6, 0.91))
    }

    mutating func neckReference(_ t: Float) {
        // This side view shows the existing angle, with no movement to another position.
        let look = simd_quatf(angle: 0.16, axis: sideAxis)
        let head = V3(0, 0.025, 0.041)
        face(at: head, look: look, tiedHair: false)
        rod([0, -0.263, 0], head, radius: 0.087, .skin)
        let shoulder = V3(0.272, -0.283, 0)
        ball(shoulder, V3(repeating: 0.198), .teal)
        turned([0, -0.306, 0], [0.623, 0.239, 0.395], .jacket, .teal)
        pedestal([0, -0.4255, 0], width: 0.628)
        let ear = head + look.act([0.164, -0.01, 0.004])
        for p in [ear, shoulder + sideAxis * 0.104] {
            ellipse(at: p, x: frontal * 0.052, y: vertical * 0.052, width: 0.005, tint: .amber)
            rod(p + frontal * 0.06, [p.x, p.y, 0.239], radius: 0.0033, .silver)
        }
        // Speech comes from outside the profile. Its markers never touch the head.
        for i in 0 ... 2 {
            let a = Float(i) * 0.052
            let open = syllable(t, 0.02 + a) + syllable(t, 0.39 + a) + syllable(t, 0.8 + a)
            ball([0, -0.047, 0.433 - a], [0.029, 0.017 + 0.13 * open, 0.026], .gold)
        }
    }

    mutating func wakefulness(_ t: Float) {
        let open = phase(t, 0.41, 0.53) - phase(t, 0.56, 0.82)
        let close = phase(t, 0.02, 0.34) - 0.73 * open
        detailHead(lid: close)
        for side: Float in [-1, 1] {
            let mark = V3(side * 0.117, 0.022 - 0.028 * close, 0.123)
            rod(mark - sideAxis * 0.016, mark + sideAxis * 0.016, radius: 0.0031, .amber)
            rod([mark.x, -0.013, 0.119], [mark.x, 0.029, 0.119], radius: 0.0019, .silver)
        }
    }

    mutating func earLandmarks(_ t: Float) {
        detailHead()
        let nose = V3(0.014, -0.035, 0.194)
        let ear = V3(0.174, -0.012, 0)
        let behind = V3(0.154, -0.013, -0.073)
        site(nose, normal: simd_normalize([1, 0, 1]), radius: 0.036, amount: phase(t, 0, 0.25))
        site(ear, normal: sideAxis, radius: 0.046, amount: phase(t, 0.29, 0.59))
        site(behind, normal: sideAxis, radius: 0.027, amount: phase(t, 0.64, 0.95))
    }

    mutating func infantScalp(_ t: Float) {
        let infant = infantOnMat()
        let normal = simd_normalize(V3(-0.48, 0.65, 0.59))
        let mark = infant.point(-0.393, 0, 0) + normal * 0.146
        let growth = phase(t, 0.09, 0.81)
        let frame = simd_quatf(from: vertical, to: normal)
        ball(mark, [0.128, 0.012 + 0.093 * growth, 0.099], .skin, rotation: frame)
        ellipse(at: mark + normal * 0.008, x: frame.act([0.071, 0, 0]),
                y: frame.act([0, 0, 0.058]), width: 0.005, tint: .amber)
        let cross = frame.act([0, 0, 0.054])
        let top = mark + normal * (0.008 + 0.046 * growth)
        for side: Float in [-1, 1] {
            rod(mark + cross * side, top, radius: 0.0027, .gold)
        }
    }

    mutating func chestPaths(_ t: Float) {
        let center = V3(0, 0.689, 0.229)
        restingTorso()
        let radius = 0.112 - 0.036 * phase(t, 0, 0.25)
        ellipse(at: center, x: sideAxis * radius, y: vertical * 0.079, width: 0.009, tint: .amber)
        for side: Float in [-1, 1] {
            let points: [V3] = [center + sideAxis * (0.079 * side), [side * 0.198, 0.747, 0.19],
                                [side * 0.304, 0.782, 0.12], [side * 0.382, 0.63, 0.117],
                                [side * 0.424, 0.456, 0.135]]
            trace(points, phase(t, 0.22, 0.63))
        }
        trace([center + vertical * 0.078, [0, 0.876, 0.183], [0, 0.929, 0.115],
               [0.097, 1.018, 0.119]], phase(t, 0.61, 0.96))
    }

    mutating func heatSkin(_ t: Float) {
        for side: Float in [-1, 1] {
            let head = V3(side * 0.252, 0, 0)
            detailHead(head)
            let lift = phase(t, 0, 0.28)
            let mark = head + V3(0.047, 0.078, 0.179)
            ellipse(at: mark, x: sideAxis * (0.048 + 0.019 * lift), y: vertical * 0.032,
                    width: 0.003, tint: .amber)
            if side > 0 {
                for i in -1 ... 1 {
                    let wet = phase(t, 0.28 + Float(i) * 0.08, 0.81 + Float(i) * 0.09)
                    let p = mark + V3(0.032 * Float(i), 0.011 - 0.023 * wet, 0.001)
                    let r = 0.003 + 0.018 * wet
                    ball(p, [r, r * 1.5, r], .water)
                }
            }
        }
    }

    mutating func seatedShiver(_ t: Float) {
        let shake = 0.049 * sin(t * .pi * 13.5) + 0.011 * sin(37 * t)
        let actor = Mannequin.seated(0, 0, 0.113 + shake, 0.11 - 0.27 * shake)
        observerFloor(1.23, 2.1)
        observerBody(actor, turn: 0.22 * shake)
        restingHands(actor)
        let collar = actor.hip + actor.torso.act([0, 0.727, 0])
        turned(collar, [0.417, 0.124, 0.344], .knuckle, .gold, rotation: actor.torso)
        limb(collar + [0.134, 0, 0.074], collar + [0.064, -0.216, 0.241],
             width: 0.094, overlap: 0.03, profile: .sleeve, tint: .gold)
        let hat = actor.headCenter + vertical * 0.142
        ball(hat, [0.363, 0.221, 0.407], .teal)
        cylinder(hat - vertical * 0.046, radius: 0.199, height: 0.065, .fabric)
    }

    mutating func infantTone(_ t: Float) {
        _ = infantOnMat(relaxArms: phase(t, 0.035, 0.97))
    }

    mutating func armDrift(_ t: Float) {
        let raise = phase(t, 0.03, 0.44)
        let drift = phase(t, 0.6, 0.97)
        let person = Mannequin.seated(0, 0, 0, 0.026)
        observerFloor(1.47, 2.27)
        observerBody(person, turn: 0)
        let level = person.shoulder(side: 1, reach: 0).y
        for side: Float in [-1, 1] {
            let drop: Float = side > 0 ? drift : 0
            let shoulder = person.shoulder(side: side, reach: 0)
            let lift = 1.31 * raise - 0.65 * drop
            // Clear the seat with the fingers before raising the arms.
            let upper = simd_normalize(V3(0.5 * side, -cos(lift), sin(lift)))
            let bend = lift + 0.34 + 0.039 * raise
            let lower = simd_normalize(V3(0.2 * side, -cos(bend), sin(bend)))
            let elbow = shoulder + upper * AdultFigure.upperArm
            let wrist = elbow + lower * AdultFigure.forearm
            recoveryArmLinks(shoulder, elbow, wrist, .blue)
            let palm = simd_normalize(simd_cross(sideAxis, lower))
            fingers(wrist: wrist, forward: lower, palm: palm, side: side, flex: 0.08)
            let mark = V3(side * 0.548, level - 0.061, 0.231)
            rod(mark, mark + sideAxis * side * 0.123, radius: 0.008, .silver)
            let trace = V3(mark.x, wrist.y, mark.z)
            rod(trace, trace + sideAxis * side * 0.08, radius: 0.012, .amber)
        }
    }

    mutating func oneBodySide(_ t: Float) {
        let person = Mannequin.seated(0, 0, 0.066, 0.045)
        observerFloor(1.43, 2.22)
        observerBody(person, turn: 0)
        restingHands(person)
        let shoulder = person.shoulder(side: -1, reach: 0)
        let wrist = person.hip + V3(-0.176, 0.168, 0.333)
        let elbow = recoveryElbow(shoulder, wrist, [-0.65, -0.36, -0.75])
        let path = [shoulder + frontal * 0.128, elbow + frontal * 0.121, wrist + vertical * 0.07,
                    wrist + V3(-0.034, 0.042, 0.22), person.knee + V3(-0.19, 0, 0.137),
                    person.ankle + V3(-0.19, 0.029, 0.128)]
        trace(path, phase(t, 0.02, 0.94))
        for i in [0, 3, 5] {
            site(path[i], normal: frontal, radius: 0.075,
                 amount: phase(t, Float(i) * 0.154, Float(i) * 0.154 + 0.19))
        }
    }

    mutating func mouthCorner(_ t: Float) {
        let fall = phase(t, 0.16, 0.81)
        detailHead(droop: fall)
        for side: Float in [-1, 1] {
            let p = V3(0.064 * side, -0.077, 0.159)
            rod(p, p + sideAxis * (0.062 * side), radius: 0.0026, .silver)
            let d: Float = side > 0 ? fall : 0
            let corner = V3(0.048 * side, p.y - d * 0.033, 0.156)
            ball(corner, V3(repeating: 0.012), .amber)
        }
    }

    mutating func childEyeContour(_ t: Float) {
        let recess = phase(t, 0.13, 0.89)
        headSupport(.zero)
        schoolFace(at: .zero, rotation: forwardFrame, recess: recess)
        for side: Float in [-1, 1] {
            let p = V3(0.054 * side, -0.019, 0.172)
            ellipse(at: p, x: sideAxis * 0.038, y: vertical * 0.026, width: 0.0022, tint: .gold)
            let arc = p - V3(0, 0.021, 0.016)
            // A curved fold marks the lower orbital rim, above the cheek.
            for i in -3 ..< 3 {
                func point(_ k: Int) -> V3 {
                    let a = Float(k) / 3
                    return arc + V3(0.029 * a, 0.008 * a * a - 0.011 * recess, -0.012 * side * a)
                }
                rod(point(i), point(i + 1), radius: 0.0012 + 0.003 * recess, .clay)
            }
        }
    }

    mutating func droopingLids(_ t: Float) {
        detailHead([-0.204, 0, 0], lid: phase(t, 0.03, 0.46) * 0.81)
        let p = V3(0.245, -0.012, 0)
        box(p, [0.349, 0.264, 0.045], .slate, radius: 0.022)
        rod(p - vertical * 0.13, p - vertical * 0.291, radius: 0.017, .aluminum)
        pedestal(p - vertical * 0.285, width: 0.273)
        for side: Float in [-1, 1] {
            let shift = phase(t, 0.52, 0.92)
            let image = p + V3(side * 0.058 * shift, side * 0.012 * shift, 0.038 + side * 0.009)
            let tint: SceneTint = side < 0 ? .gold : .porcelain
            box(image, [0.116, 0.082, 0.012], tint, radius: 0.005)
            for end: Float in [-1, 1] {
                rod(image + [0.073 * end, 0.033, 0], image + [0, 0.093, 0], radius: 0.009, tint)
            }
            box(image + [0, -0.02, 0.008], [0.036, 0.041, 0.006], .ink)
        }
    }

    mutating func chestToBack(_ t: Float) {
        restingTorso()
        // The track goes outside the stationary arm on the nearer side.
        let path: [V3] = [
            [0, 0.606, 0.232], [0.239, 0.61, 0.207], [0.423, 0.589, 0.142],
            [0.499, 0.571, 0.012], [0.434, 0.587, -0.131], [0.244, 0.619, -0.194],
            [0.096, 0.701, -0.224],
        ]
        trace(path, phase(t, 0.05, 0.77))
        site(path[6], normal: -frontal, radius: 0.079, amount: phase(t, 0.75, 0.99))
    }
}

private extension SceneDrawing {
    mutating func pedestal(_ p: V3, width: Float) {
        box(p - vertical * 0.024, [width, 0.048, width * 0.67], .slate, radius: 0.023)
        contact(p - vertical * 0.048, width: width + 0.11, depth: width * 0.82)
    }

    mutating func headSupport(_ head: V3) {
        rod(head - vertical * 0.253, head, radius: 0.077, .skin)
        turned(head - vertical * 0.257, [0.425, 0.102, 0.242], .knuckle, .teal)
        turned(head - vertical * 0.231, [0.204, 0.043, 0.189], .knuckle, .fabric)
        pedestal(head - vertical * 0.308, width: 0.445)
    }

    mutating func detailHead(
        _ head: V3 = .zero, lid: Float = 0, droop: Float = 0, swelling: Float = 0
    ) {
        headSupport(head)
        face(at: head, look: forwardFrame, tiedHair: false, customExpression: true)
        for side: Float in [-1, 1] {
            let eye = head + V3(side * 0.055, 0.008, 0.16)
            let center = eye - vertical * (0.014 * lid)
            ball(center, [0.043, 0.035 - 0.032 * lid, 0.015], .porcelain)
            ball(center + frontal * 0.006, [0.025, 0.031 - 0.029 * lid, 0.012], .ink)
            group(visible: lid < 0.72) { drawing in
                drawing.ball(center + [-0.004, 0.004, 0.012], V3(repeating: 0.007), .porcelain)
            }
            let edge = eye + V3(0, 0.015 - 0.029 * lid, 0.012)
            ball(edge, [0.047, 0.005, 0.007], .leather)
            let down: Float = side > 0 ? droop : 0
            let corner = head + [side * (0.045 + 0.015 * swelling), -0.077 - 0.033 * down, 0.145 + 0.025 * swelling]
            let mid = head + V3(0, -0.077, 0.153 + 0.027 * swelling)
            let hinge = (corner + mid) * 0.5 + V3(0, 0.009 * down, 0.003)
            for ends in [(mid, hinge), (hinge, corner)] {
                let h = 0.005 + 0.009 * swelling
                for top: Float in [-1, 1] {
                    let offset = vertical * (h * top)
                    rod(ends.0 + offset, ends.1 + offset, radius: h * 1.24, .clay)
                }
                rod(ends.0 + frontal * h, ends.1 + frontal * h, radius: 0.0027, .leather)
            }
        }
    }

    mutating func infantOnMat(relaxArms: Float = 0) -> InfantPose {
        let baby = InfantPose(origin: [0, 0.207, 0], frame: simd_quatf(angle: .pi, axis: sideAxis))
        box([0, 0.026, 0], [1.428, 0.052, 0.891], .slate, radius: 0.021)
        box([0.134, 0.0665, 0], [0.721, 0.029, 0.346], .fabric, radius: 0.014)
        contact([0, 0, 0], width: 1.49, depth: 0.993)
        contact([-0.393, 0.052, 0], width: 0.386, depth: 0.347)
        for side: Float in [-1, 1] {
            contact([0.018, 0.052, 0.235 * side], width: 0.37, depth: 0.115, strength: 0.13 + 0.38 * relaxArms)
        }
        clothedInfant(baby, resting: true, relaxArms: relaxArms)
        return baby
    }

    mutating func restingTorso() {
        let base = V3(0, 0.151, 0)
        pedestal(.zero, width: 1.104)
        recoveryTorso(base, forwardFrame, .teal)
        rod(base + vertical * 0.677, base + vertical * 0.95, radius: 0.088, .skin)
        face(at: base + vertical * 0.95, look: forwardFrame, tiedHair: true)
        for side: Float in [-1, 1] {
            let shoulder = base + V3(AdultFigure.shoulder * side, 0.641, 0)
            let elbow = shoulder + simd_normalize(V3(0.237 * side, -1, 0.194)) * AdultFigure.upperArm
            let forearm = simd_normalize(V3(-side * 0.027, -0.288, 0.953))
            let wrist = elbow + forearm * AdultFigure.forearm
            recoveryArmLinks(shoulder, elbow, wrist, .teal)
            recoveryHands(wrist, forearm, -vertical, side)
        }
    }

    mutating func ellipse(at p: V3, x: V3, y: V3, width: Float, tint: SceneTint) {
        var previous = p + x
        for i in 1 ... 24 {
            let a = Float(i) * .pi / 12
            let next = p + x * cos(a) + y * sin(a)
            rod(previous, next, radius: width, tint)
            previous = next
        }
    }

    mutating func site(_ p: V3, normal: V3, radius: Float, amount: Float) {
        let frame = normal == -frontal ? simd_quatf(angle: .pi, axis: vertical) : simd_quatf(from: frontal, to: normal)
        let r = radius * (0.68 + 0.32 * amount)
        group(visible: amount > 0.01) { drawing in
            drawing.ellipse(at: p, x: frame.act([r, 0, 0]), y: frame.act([0, r, 0]),
                            width: radius * 0.113, tint: .amber)
        }
    }

    // Preserve the segment list while the tip passes each anatomical landmark.
    mutating func trace(_ points: [V3], _ progress: Float) {
        let advance = progress * Float(points.count - 1)
        var tip = points[0]
        for i in 1 ..< points.count {
            let fraction = min(1, max(0, advance - Float(i - 1)))
            let delta = points[i] - points[i - 1]
            let end = points[i - 1] + delta * max(0.001, fraction)
            group(visible: fraction > 0.001) { drawing in
                drawing.rod(points[i - 1], end, radius: 0.014, .amber)
            }
            if fraction > 0 { tip = end }
        }
        ball(tip, V3(repeating: 0.056), .gold)
    }
}
#endif
