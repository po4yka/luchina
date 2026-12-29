#if DEBUG
import Foundation
import simd

private let washUp = V3(0, 1, 0)
private let washRight = V3(1, 0, 0)
private let washFront = V3(0, 0, 1)
private let washCenter = V3(0, 0.803, 0.133)
private let outlet = V3(0, 1.567, 0.133)

/// The wrist turns about the long axis of the hand. The palm, a fingertip or the
/// back of the hand takes over contact as the two wrists move apart and return.
struct WashHandPose {
    let side: Float
    let action: HandAction
    let shape: WorkingHand
    let rotation: simd_quatf
    var palm: V3

    /// The part of the cycle that rubs the palms and the back of each hand.
    /// Use it where the scene has too little time for the fingers and the nails.
    static let backs: Float = 0.464

    /// `rinse` turns both hands over together under the water, as the full cycle does at its end.
    init(_ t: Float, side: Float, rinse: Float = 0) {
        self.side = side
        let right = side > 0
        func turn(_ start: Float) -> Float {
            phase(t, start, start + 0.075) - phase(t, start + 0.125, start + 0.2)
        }
        let leftTurn = turn(0.066)
        let rightTurn = turn(0.264)
        let back = right ? rightTurn : leftTurn
        let between = phase(t, 0.46, 0.523) - phase(t, 0.594, 0.648)
        let tipsAt: Float = right ? 0.64 : 0.756
        let press = phase(t, tipsAt, tipsAt + 0.042) - phase(t, tipsAt + 0.078, tipsAt + 0.116)
        let fan = 0.058 + 0.942 * between
        let pose = HandAction.palm(curl: 0.492 * press, spread: fan)
        let hand = WorkingHand(pose, side: side)
        action = pose
        shape = hand

        let flip = simd_quatf(angle: -.pi * (phase(t, 0.88, 1) + rinse), axis: washRight)
        let roll = simd_quatf(angle: .pi * ((right ? 0 : 1) - back), axis: washRight)
        let across = simd_quatf(angle: right ? 0 : .pi, axis: washUp)
        rotation = flip * roll * across

        // Use the actual middle pad to set the height of the flexed hand. The
        // distal joint keeps its length as the tip sweeps across the opposite palm.
        let pad = hand.joints[1][3]
        let radius = (WorkingHand.widths[1] - 0.012) / 2
        let wave = sin(12 * .pi * t)
        let stride = 0.206 + 0.087 * wave
        let spread = 0.635 + 0.037 * sin(23 * .pi * t)
        let rub = stride + between * (spread - stride)
        let tips = -pad.x - 0.184 + 0.037 * sin(36 * .pi * t)
        let reach = rub + (tips - rub) * press
        // Move both wrists away from the basin or spout as a thumb turns through vertical.
        let clear = 0.17 * (sin(.pi * leftTurn) - sin(.pi * rightTurn))
        let lift = 0.078 * sin(.pi * back) + max(0, radius - pad.y)
        let gap = 0.115 + lift - 0.018 * between * between * between * between
        let drift = 0.051 * between + 0.046 * press * cos(36 * .pi * t)
        let center = V3(side * reach, side * gap, side * drift)
        palm = washCenter + washUp * clear + flip.act(center) - rotation.act(washUp * 0.115)
    }

    func point(_ local: V3) -> V3 { palm + rotation.act(local) }
}

extension SceneDrawing {
    /// A portable wash station. The food container stays closed on a separate board.
    mutating func campWash(_ t: Float) {
        washBench()
        let rinse = phase(t, 0.728, 0.984)
        box([0, 0.811, -1.214], [0.966, 1.421, 0.651], .water, radius: 0.106)
        box([0, 1.522, -1.214], [0.522, 0.187, 0.449], .blue, radius: 0.059)
        washTap(t, flow: rinse, opening: phase(t, 0.68, 0.747))
        for side: Float in [-1, 1] {
            soapyHand(WashHandPose(t, side: side), lather: 1 - rinse)
        }
        box([2.364, 0.048, -0.671], [1.118, 0.096, 1.662], .wood, radius: 0.041)
        box([2.364, 0.328, -0.671], [0.831, 0.464, 1.232], .sand, radius: 0.112)
        box([2.364, 0.584, -0.671], [0.89, 0.116, 1.273], .teal, radius: 0.053)
        for side: Float in [-1, 1] {
            box([2.364 + 0.428 * side, 0.493, -0.671], [0.087, 0.201, 0.491], .graphite, radius: 0.032)
        }
    }

    mutating func soapBetweenFingers(_ t: Float) {
        washBench()
        let rinse = phase(t, 0.88, 1)
        washTap(t, flow: rinse, opening: phase(t, 0.852, 0.883))
        for side: Float in [-1, 1] {
            let pose = WashHandPose(t, side: side)
            soapyHand(pose, lather: 1 - rinse)
            // Keep the line at the free edge of the nail as the distal link turns.
            let start: Float = side > 0 ? 0.645 : 0.761
            let focus = phase(t, start, start + 0.026) - phase(t, start + 0.078, start + 0.109)
            for index in 0 ... 3 {
                let joints = pose.shape.joints[index]
                let axis = simd_normalize(joints[3] - joints[2])
                let normal = pose.shape.nails[index]
                let width = WorkingHand.widths[index] - 0.012
                let end = joints[3] + (axis * 0.21 + normal * 0.436) * width
                let edge = simd_cross(axis, normal) * (0.28 * width)
                group(visible: focus > 0.01) { d in
                    d.rod(pose.point(end - edge), pose.point(end + edge), radius: 0.004 + 0.009 * focus, .amber)
                }
            }
        }
    }

    mutating func gelCoverage(_ t: Float) {
        washBench(sink: false)
        gelSequence(t, wipeFirst: false, enabled: true)
    }

    mutating func wipeAndGel(_ t: Float, alternate: Bool) {
        washBench(sink: !alternate)
        group(visible: !alternate) { d in
            d.standardWash(t)
        }
        group(visible: alternate) { d in
            d.gelSequence(t, wipeFirst: true, enabled: alternate)
        }
    }

    mutating func soapInstead(_ t: Float, alternate: Bool) {
        washBench()
        // The dispenser beside the wash station remains unused in both cases.
        gelBottle(at: [-1.309, 0.097, -0.838], active: false)
        let approach = phase(t, 0.08, 0.32)
        let wash = phase(t, 0.27, 0.79)
        let rinse = phase(t, 0.79, 1)
        washTap(t, flow: rinse, opening: phase(t, 0.76, 0.802))
        group(visible: alternate) { d in
            let p = V3(1.241, 0.096, -0.786)
            d.box(p + washUp * 0.218, [0.337, 0.436, 0.248], .graphite, radius: 0.04)
            d.cylinder(p + [0.084, 0.475, 0], radius: 0.063, height: 0.078, .amber)
            let sign = p + [0, 0.224, 0.128]
            d.box(sign, [0.208, 0.208, 0.025], .gold, radius: 0.01,
                  rotation: simd_quatf(angle: .pi / 4, axis: washFront))
            d.box(sign + [0, 0.036, 0.014], [0.025, 0.111, 0.01], .ink)
            d.ball(sign + [0, -0.062, 0.013], [0.029, 0.029, 0.012], .ink)
        }
        for side: Float in [-1, 1] {
            var hand = WashHandPose(WashHandPose.backs * wash, side: side, rinse: rinse)
            hand.palm += V3(-0.57 + 0.101 * side, 0.083 * side, 0.169) * (1 - approach)
            soapyHand(hand, lather: approach * (1 - rinse))
            // A reported chemical exposure does not require a visible stain.
            group(visible: !alternate && rinse < 0.96) { d in
                for index in -1 ... 1 {
                    let p = hand.point([0.134 * Float(index), 0.218, 0.053 * Float(index)])
                    let size = 0.121 - 0.086 * rinse
                    d.ball(p, [size, 0.038, size * 0.66], .leather, rotation: hand.rotation)
                }
            }
        }
    }

    mutating func tapDecision(_ t: Float, alternate: Bool) {
        washBench()
        let permitted = alternate ? 0 : phase(t, 0.337, 0.48)
        let approach = alternate ? 0 : phase(t, 0.421, 0.603)
        let rinse = alternate ? 0 : phase(t, 0.821, 0.995)
        let wash = alternate ? 0 : phase(t, 0.58, 0.821)
        washTap(t, flow: rinse, opening: alternate ? 0 : phase(t, 0.79, 0.83))
        let sign = V3(0.944, 0.985, -0.839)
        rod([0.944, 0.096, -0.863], sign, radius: 0.049, .slate)
        box(sign, [0.749, 0.605, 0.083], .ink, radius: 0.033)
        // An unanswered request never opens the valve.
        group(visible: !alternate && permitted < 1) { d in
            for i in -1 ... 1 {
                let lift = 0.056 * sin(21 * t - Float(i))
                d.ball(sign + [Float(i) * 0.157, lift, 0.05], V3(repeating: 0.092), .brass)
            }
        }
        group(visible: permitted == 1) { d in
            let joint = sign + [-0.065, -0.13, 0.067]
            d.rod(sign + [-0.192, -0.011, 0.067], joint, radius: 0.038, .water)
            d.rod(joint, sign + [0.171, 0.14, 0.067], radius: 0.038, .water)
        }
        group(visible: alternate) { d in
            for side: Float in [-1, 1] {
                d.rod(sign + [-0.165 * side, -0.165, 0.069], sign + [0.165 * side, 0.165, 0.069],
                      radius: 0.042, .amber)
            }
        }
        for side: Float in [-1, 1] {
            var hand = WashHandPose.rub(wash, side: side, rinse: rinse)
            let clear = (1 - approach) * (0.68 + (alternate ? 0.229 * phase(t, 0.11, 0.8) : 0))
            hand.palm += V3(side, 0, 0.54) * clear
            soapyHand(hand, lather: approach * (1 - rinse))
        }
    }
}

extension SceneDrawing {
    mutating func floodSkin(_ t: Float) {
        washBench()
        // The brown channel is beyond the raised boundary. It has no connection to the tap.
        box([0, 0.13, -1.418], [3.105, 0.066, 0.39], .wood, radius: 0.029)
        box([0, 0.237, -1.201], [3.147, 0.285, 0.094], .slate, radius: 0.033)
        for i in 0 ..< 7 {
            let x = -1.354 + 0.449 * Float(i)
            box([x, 0.377, -1.201], [0.236, 0.012, 0.095], .gold, radius: 0.005)
            let z = -1.429 + 0.045 * sin(7 * t + Float(i))
            ball([x, 0.158, z], [0.386, 0.052, 0.136], .sand)
        }
        let exposed = 1 - phase(t, 0.295, 0.441)
        let lather = phase(t, 0.016, 0.22)
        let wash = phase(t, 0.437, 0.971)
        let rinse = phase(t, 0.696, 0.991)
        washTap(t, flow: rinse, opening: phase(t, 0.689, 0.726))
        for side: Float in [-1, 1] {
            var hand = WashHandPose.rub(wash, side: side)
            if side > 0 {
                // The first stroke is proximal to the palm, on the exposed wrist.
                hand.palm.x += exposed * (0.128 * cos(22 * t) - 0.124)
            }
            soapyHand(hand, lather: lather * (1 - rinse))
            if side < 0 {
                for i in -1 ... 1 {
                    let mark = hand.point([0.318 + 0.04 * Float(i), 0.018, 0.138])
                    let size = 0.071 - 0.044 * rinse
                    group(visible: rinse < 0.97) { d in
                        d.ball(mark, [size, size, size], .clay)
                    }
                }
            }
        }
    }

    mutating func cleanupHands(_ t: Float, alternate: Bool) {
        washBench()
        let tray = V3(1.096, 0.136, -0.817)
        box(tray, [0.84, 0.08, 0.563], .slate, radius: 0.036)
        let brush = tray + [0.121, 0.163, 0.036]
        for i in -3 ... 3 {
            let tuft = brush + V3(0.061 * Float(i), -0.078, 0)
            box(tuft, [0.053, 0.091, 0.161], .leather, radius: 0.015)
        }
        box(brush, [0.459, 0.088, 0.187], .wood, radius: 0.034)
        rod(brush + [-0.084, 0, 0], brush + [-0.461, 0.143, -0.14], radius: 0.054, .fabric)
        standardWash(t)
        // The sign is a separate skin section. There is no change of state at the rinse.
        let example = V3(-1.068, 0.652, -0.934)
        group(visible: alternate) { d in
            d.box(example, [0.682, 1.112, 0.089], .ink, radius: 0.04)
            let skin = example + [0, 0.012, 0.084]
            d.box(skin, [0.522, 0.498, 0.101], .skin, radius: 0.046)
            let swell = 0.079 * phase(t, 0.025, 0.34)
            d.ball(skin + washFront * 0.043, [0.37, 0.282, 0.083 + swell], .clay)
            d.box(skin + washFront * (0.086 + swell / 2), [0.174, 0.024, 0.017], .leather, radius: 0.008)
            let mark = example + [0, 0.394, 0.056]
            d.box(mark + washUp * 0.024, [0.052, 0.124, 0.03], .amber, radius: 0.014)
            d.ball(mark - washUp * 0.064, V3(repeating: 0.051), .amber)
        }
    }

    mutating func separateBedding(_ t: Float) {
        laundryWash(t, work: false)
    }

    mutating func workClothes(_ t: Float) {
        laundryWash(t, work: true)
    }

    mutating func careWash(_ t: Float, alternate: Bool) {
        washBench()
        let bottle = V3(-1.311, 0.096, -0.854)
        cylinder(bottle + washUp * 0.284, radius: 0.164, height: 0.568, .water)
        ball(bottle + washUp * 0.547, [0.325, 0.225, 0.325], .water)
        cylinder(bottle + washUp * 0.662, radius: 0.088, height: 0.123, .sky)
        cylinder(bottle + washUp * 0.746, radius: 0.096, height: 0.077, .blue)
        for i in 0 ..< 3 {
            cylinder(bottle + washUp * (0.134 + 0.083 * Float(i)), radius: 0.169, height: 0.018, .sky)
        }
        let visit = phase(t, 0.285, 0.46) - (alternate ? 0 : phase(t, 0.583, 0.719))
        let tray = V3(1.092 - 0.126 * visit, 0.129, -0.821)
        box(tray, [0.833, 0.066, 0.548], .teal, radius: 0.024)
        group(visible: !alternate) { d in
            d.cylinder(tray + [0.17, 0.148, 0], radius: 0.164, height: 0.23, .porcelain)
            d.cylinder(tray + [0.17, 0.264, 0], radius: 0.057, height: 0.009, .slate)
            d.box(tray + [-0.163, 0.079, 0.021], [0.299, 0.092, 0.394], .silver, radius: 0.04)
            d.box(tray + [-0.163, 0.128, 0.021], [0.098, 0.011, 0.397], .blue)
        }
        group(visible: alternate) { d in
            d.cylinder(tray + washUp * 0.061, radius: 0.263, height: 0.056, .porcelain)
            for i in -1 ... 1 {
                d.ball(tray + [0.129 * Float(i), 0.144, 0], [0.117, 0.127, 0.148], .sand)
            }
        }
        let first = phase(t, 0, 0.291)
        let second = alternate ? 0 : phase(t, 0.716, 0.996)
        let p = first + second
        let rinse = phase(t, 0.157, 0.195) - phase(t, 0.243, 0.281)
        let later = alternate ? 0 : phase(t, 0.868, 0.932)
        washTap(t, flow: rinse + later, opening: rinse + later)
        let soap = 1 - phase(t, 0.17, 0.278) + (alternate ? 0 : phase(t, 0.721, 0.837) - phase(t, 0.884, 1))
        for side: Float in [-1, 1] {
            var hand = WashHandPose.rub(p, side: side)
            hand.palm += V3(0.525 + 0.272 * side, 0.016 * side, -0.468) * visit
            soapyHand(hand, lather: soap)
        }
    }
}

private extension WashHandPose {
    /// Keep the palms together as the forearms turn. A second pass starts in the same pose.
    /// `rinse` then turns both hands over together under the water.
    static func rub(_ t: Float, side: Float, rinse: Float = 0) -> Self {
        let stroke = 0.205 + 0.091 * sin(6 * .pi * t)
        let roll = -1.243 * sin(2 * .pi * t) - .pi * rinse
        let turn = simd_quatf(angle: roll, axis: washRight)
        let resting = Self(0, side: side)
        let center = washCenter + turn.act([side * stroke, 0, 0])
        return Self(resting, palm: center, rotation: turn * resting.rotation)
    }

    init(_ rest: Self, palm: V3, rotation: simd_quatf) {
        side = rest.side
        shape = rest.shape
        action = rest.action
        self.palm = palm
        self.rotation = rotation
    }
}

private extension SceneDrawing {
    mutating func standardWash(_ t: Float) {
        let rinse = phase(t, 0.636, 0.969)
        washTap(t, flow: rinse, opening: phase(t, 0.604, 0.679))
        for side: Float in [-1, 1] {
            let pose = WashHandPose.rub(0.94 * t, side: side)
            soapyHand(pose, lather: 1 - rinse)
        }
    }

    mutating func laundryWash(_ t: Float, work: Bool) {
        washBench()
        let wash = phase(t, 0, 0.694)
        let rinse = phase(t, 0.37, 0.63)
        washTap(t, flow: rinse * (1 - phase(t, 0.653, 0.746)), opening: rinse * (1 - phase(t, 0.653, 0.746)))
        for side: Float in [-1, 1] {
            var pose = WashHandPose.rub(wash, side: side)
            pose.palm += V3(side * 0.721, 0.036 * side, 0.235) * phase(t, 0.679, 0.847)
            soapyHand(pose, lather: 1 - rinse)
        }

        let stack = V3(-1.122, 0.096, -0.873)
        for i in 0 ..< 3 {
            let center = stack + washUp * (0.057 + 0.114 * Float(i))
            box(center, [0.669, 0.114, 0.416], i == 1 ? .sage : .fabric, radius: 0.052)
            box(center + [0.186, 0, 0], [0.067, 0.115, 0.418], .silver, radius: 0.025)
        }
        let tub = V3(1.084, 0.096, -0.783)
        cylinder(tub + washUp * 0.173, radius: 0.483, height: 0.346, .teal)
        cylinder(tub + washUp * 0.346, radius: 0.507, height: 0.044, .silver)
        cylinder(tub + washUp * 0.369, radius: 0.45, height: 0.014, .water)
        if !work {
            let settle = phase(t, 0.596, 0.802)
            let sheet = tub + V3(-0.082, 0.426 + 0.767 * (1 - settle), -0.137)
            box(sheet, [0.476, 0.132, 0.347], .sand, radius: 0.058)
            box(sheet + [0, 0.049, 0.117], [0.476, 0.069, 0.183], .brass, radius: 0.028)
        }
        let lower = work ? phase(t, 0.626, 0.965) : phase(t, 0.773, 0.999)
        let finalHeight: Float = work ? 0.42 : 0.529
        let shirt = tub + V3(0.046, finalHeight + (1 - lower) * 0.851, 0.103)
        let frame = simd_quatf(angle: -.pi / 2 * lower, axis: washRight)
        func pin(_ p: V3) -> V3 { shirt + frame.act(p) }
        box(shirt, [0.367, 0.481, 0.101], work ? .fabric : .gold, radius: 0.046, rotation: frame)
        for side: Float in [-1, 1] {
            box(pin([side * 0.222, 0.129, 0]), [0.141, 0.189, 0.095], work ? .fabric : .gold,
                radius: 0.041, rotation: frame * simd_quatf(angle: 0.41 * side, axis: washFront))
        }
        ball(pin([0, 0.227, 0.034]), [0.128, 0.094, 0.034], .ink, rotation: frame)
        if work {
            for y: Float in [-0.127, -0.059] {
                box(pin([0, y, 0.05]), [0.36, 0.037, 0.018], .brass, radius: 0.008, rotation: frame)
            }
            for i in -1 ... 1 {
                let y = (2 * t + Float(i + 1) / 3).truncatingRemainder(dividingBy: 1)
                let root = tub + V3(Float(i) * 0.227, 0.384 + 0.176 * y, -0.273)
                let drift = 0.041 * sin(y * 2 * .pi)
                let p = root + V3(drift, 0.134, 0)
                rod(root, p, radius: 0.017, .porcelain)
                rod(p, root + [0, 0.261, 0], radius: 0.013, .porcelain)
            }
        } else {
            for i in 0 ... 2 {
                let p = pin([Float(i - 1) * 0.079, 0.035 * sin(Float(i * 4)), 0.048])
                ball(p, [0.079, 0.073, 0.027], .wood, rotation: frame)
            }
        }
    }
}

private extension SceneDrawing {
    mutating func washBench(sink: Bool = true) {
        box([0, 0.048, -0.276], [3.238, 0.096, 2.556], .silver, radius: 0.047)
        contact([0, 0, -0.276], width: 3.53, depth: 2.77)
        group(visible: sink) { d in
            d.box([0, 0.113, 0.204], [2.967, 0.034, 1.344], .slate, radius: 0.016)
            for side: Float in [-1, 1] {
                d.box([side * 1.467, 0.171, 0.207], [0.119, 0.15, 1.413], .porcelain, radius: 0.051)
                d.box([0, 0.171, 0.207 + 0.669 * side], [2.965, 0.15, 0.113], .porcelain, radius: 0.05)
            }
            d.cylinder([0, 0.132, 0.194], radius: 0.183, height: 0.013, .aluminum)
            d.cylinder([0, 0.139, 0.194], radius: 0.119, height: 0.009, .graphite)
            for i in -2 ... 2 {
                d.rod([0.041 * Float(i), 0.146, 0.097], [0.041 * Float(i), 0.146, 0.293],
                      radius: 0.009, .silver)
            }
            // The bar is away from the drain and the reservoir for drinking.
            d.box([-0.484, 0.149, -0.768], [0.533, 0.105, 0.386], .teal, radius: 0.046)
            d.box([-0.484, 0.279, -0.768], [0.438, 0.158, 0.299], .gold, radius: 0.075)
            d.ball([-0.484, 0.353, -0.768], [0.226, 0.019, 0.136], .brass)
        }
    }

    mutating func washTap(_ t: Float, flow: Float, opening: Float) {
        let base = V3(0, 0.097, -0.834)
        let cap = V3(0, outlet.y + 0.113, base.z)
        cylinder(base + washUp * 0.052, radius: 0.153, height: 0.104, .slate)
        rod(base, cap, radius: 0.082, .aluminum)
        rod(cap, outlet + washUp * 0.113, radius: 0.077, .aluminum)
        rod(outlet, outlet + washUp * 0.127, radius: 0.087, .graphite)
        ball(cap, V3(repeating: 0.165), .aluminum)
        ball(outlet + washUp * 0.113, V3(repeating: 0.154), .aluminum)
        let hub = base + washUp * 0.841
        let lever = hub + V3(0.326 * cos(1.08 * opening), 0.326 * sin(1.08 * opening), 0)
        rod(hub, lever, radius: 0.039, .aluminum)
        ball(lever, V3(repeating: 0.116), .blue)
        // The stream follows the moving valve. Runoff starts outside the two hands.
        group(visible: flow > 0.001) { d in
            let impact = washCenter + washUp * 0.229
            let width = 0.014 + 0.035 * min(1, 3 * flow)
            d.washFlow(outlet, impact, radius: width, t)
            for side: Float in [-1, 1] {
                let edge = washCenter + V3(0.026 * side, 0.009, 0.32 * side)
                let crown = edge + V3(0, 0.168, -0.067 * side)
                d.rod(impact, crown, radius: width * 0.53, .water)
                d.rod(crown, edge, radius: width * 0.51, .water)
                d.washFlow(edge, [0.088 * side, 0.145, edge.z + 0.034 * side], radius: width * 0.576, t)
            }
        }
    }

    mutating func washFlow(_ a: V3, _ b: V3, radius: Float, _ t: Float) {
        rod(a, b, radius: radius, .water)
        for i in 0 ..< 5 {
            let p = (t * 6.103 + Float(i) / 5).truncatingRemainder(dividingBy: 1)
            ball(a + (b - a) * p, V3(2.28, 3.37, 2.28) * radius, .sky)
        }
    }

    /// Keep fabric out of the stroke over the opposite wrist and out of the rinse.
    mutating func bareHand(_ hand: WashHandPose) {
        workingHand(at: hand.palm, hand.action, rotation: hand.rotation, side: hand.side, sleeve: false)
        let frame = hand.rotation * simd_quatf(angle: .pi / 2, axis: washFront)
            * simd_quatf(angle: .pi / 2, axis: washUp)
        turned(hand.point([0.582, 0.115, 0]), [0.348, 0.417, 0.201], .sleeve, .skin, rotation: frame)
    }

    mutating func soapyHand(_ hand: WashHandPose, lather: Float) {
        bareHand(hand)
        group(visible: lather > 0.01) { d in
            for i in 0 ..< 9 {
                let angle = 2.399 * Float(i)
                let point = hand.point([0.046 + 0.209 * sin(angle), 0.204, 0.173 * cos(angle)])
                let size = lather * (0.096 + 0.035 * cos(2 * angle)) + 0.002
                d.ball(point, V3(repeating: size), i.isMultiple(of: 3) ? .sky : .porcelain)
                d.ball(point + hand.rotation.act([0.053, 0.022, 0.033]) * lather,
                       V3(repeating: 0.566 * size), .porcelain)
            }
            for i in 0 ..< 4 {
                let p = hand.shape.joints[i][1] + washUp * 0.054
                d.ball(hand.point(p), V3(repeating: 0.012 + 0.064 * lather), .porcelain)
            }
        }
    }

    /// The outlet sits above the open left palm. This is a touch-free dispenser.
    mutating func gelBottle(at foot: V3, active: Bool) {
        box(foot + washUp * 0.467, [0.528, 0.934, 0.426], .teal, radius: 0.135)
        box(foot + [0, 0.471, 0.207], [0.421, 0.495, 0.038], .porcelain, radius: 0.018)
        ball(foot + [0, 0.467, 0.229], [0.17, 0.199, 0.062], .water)
        for i: Float in [-1, 1] {
            rod(foot + [0, 0.615, 0.229], foot + [0.069 * i, 0.496, 0.229], radius: 0.021, .water)
        }
        cylinder(foot + washUp * 0.963, radius: 0.137, height: 0.102, .slate)
        let hub = foot + washUp * 1.29
        rod(foot + washUp * 0.977, hub, radius: 0.067, .aluminum)
        let end = hub + washFront * (active ? washCenter.z - foot.z : 0.217)
        rod(hub, end, radius: 0.074, .ink)
        cylinder(end - washUp * 0.047, radius: 0.079, height: 0.099, .graphite)
    }

    mutating func gelSequence(_ t: Float, wipeFirst: Bool, enabled: Bool) {
        let delay: Float = wipeFirst ? 0.339 : 0
        let p = max(0, (t - delay) / (1 - delay))
        let transfer = phase(p, 0.055, 0.136)
        let rub = phase(p, 0.197, 0.987)
        let retreat = phase(p, 0.131, 0.231)
        let foot = V3(-0.206, 0.096, -0.83)
        gelBottle(at: foot, active: true)
        let drop = washCenter + [-0.206, 0.448 * (1 - transfer) + 0.039, 0]
        group(visible: enabled && p > 0.04 && p < 0.214) { d in
            d.ball(drop, [0.122 + 0.093 * transfer, 0.184 - 0.105 * transfer, 0.134], .water)
        }
        let swipe = wipeFirst ? 0.126 * sin(31 * t) * (1 - phase(t, 0.192, 0.271)) : 0
        let part = wipeFirst ? phase(t, 0.185, 0.283) : 1
        if wipeFirst {
            let wipe = washCenter + [swipe - 0.069, -0.6795 * phase(t, 0.271, 0.33), 0.595 * part]
            box(wipe, [0.574, 0.055, 0.505], .porcelain, radius: 0.026)
            for i: Float in [-1, 1] {
                box(wipe + [0, 0.011, i * 0.213], [0.573, 0.041, 0.047], .sky, radius: 0.019)
            }
            let pack = V3(0.91, 0.192, -0.693)
            box(pack, [0.612, 0.192, 0.511], .fabric, radius: 0.071)
            box(pack + [0, 0.105, 0], [0.396, 0.073, 0.281], .sky, radius: 0.034)
            box(pack + [0, 0.165, 0], [0.233, 0.072, 0.089], .porcelain, radius: 0.033)
        }
        for side: Float in [-1, 1] {
            var pose = WashHandPose((wipeFirst ? WashHandPose.backs : 0.874) * rub, side: side)
            pose.palm.y += 0.028 * side * (1 - part)
            if side > 0 {
                let away = part * (1 - retreat)
                pose.palm += V3(0.62 * away + swipe, 0.156 * away, 0.143 * away)
            }
            bareHand(pose)
            // The sheen stays attached to each segment and recedes towards the dry state.
            let fade = 1 - phase(p, 0.756, 0.982)
            for i in 0 ... 4 {
                let contact = phase(p, 0.22 + 0.026 * Float(i), 0.293 + 0.041 * Float(i))
                let wet = contact * fade
                group(visible: wet > 0.01) { d in
                    let knuckle = pose.shape.joints[i][1]
                    let tip = pose.shape.joints[i][3]
                    let normal = pose.shape.nails[i]
                    let radius = 0.004 + 0.018 * wet
                    let start = pose.point(knuckle + washUp * 0.06)
                    let end = pose.point(tip + normal * 0.057)
                    let finger = pose.point(pose.shape.joints[i][2] + normal * 0.06)
                    d.rod(start, finger, radius: radius, .sky)
                    d.rod(finger, end, radius: radius, .water)
                    let palm = pose.point([0.019 + 0.058 * Float(i), 0.215, 0.158 - 0.081 * Float(i)])
                    d.ball(palm, [0.246 * wet + 0.001, 0.036, 0.06], .water, rotation: pose.rotation)
                }
            }
        }
    }
}
#endif
