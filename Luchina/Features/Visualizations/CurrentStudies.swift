#if DEBUG
import Foundation
import simd

private let surfaceUp = V3(0, 1, 0)
private let acrossStream = V3(0, 0, 1)

private extension SceneDrawing {
    /// In the river sections the bed is at zero, the banks run along X,
    /// and the current travels towards positive X. A clear section exposes the feet.
    mutating func channel(_ t: Float, level: Float = 0.56, width: Float = 3.7, depth: Float = 2.75,
                          speed: Float = 1, inspection: Bool = false) {
        box([0, -0.093, 0], [width, 0.186, depth], .sand, radius: 0.062)
        contact([0, -0.188, 0], width: width * 1.19, depth: depth * 1.17)
        box([0, level / 2, 0], [width - 0.01, level, depth - 0.01], .glass, radius: 0.038)
        for side: Float in [-1, 1] {
            let z = side * (depth / 2 - 0.207)
            for i in 0 ... 4 {
                let x = (Float(i) - 2) * 0.201 * width
                ball([x, 0.037, z + 0.041 * sin(x * 7)], [0.26, 0.146, 0.183],
                     i.isMultiple(of: 2) ? .slate : .silver)
            }
            if inspection {
                let bank = V3(0, 0.292, side * (depth / 2 + 0.399))
                box(bank, [width, 0.954, 0.818], .wood, radius: 0.081)
                box(bank + [0, 0.496, 0], [width, 0.062, 0.803], .sage, radius: 0.03)
            }
        }
        // Tracer spacing follows the flow. The fastest lane is in the middle.
        for i in -2 ... 2 {
            let lane = Float(i) * 0.188
            let travel = speed * (1 - 2.4 * lane * lane)
            for j in 0 ..< 4 {
                let u = Float(j) / 4 + Float(i + 2) * 0.151 + t * travel / width
                let f = u - floor(u)
                let x = (f - 0.5) * (width - 0.416)
                let z = lane * depth + 0.041 * sin(x * 5 + lane)
                let size = 0.086 + 0.275 * (1 - abs(lane))
                ball([x, level, z], [size, 0.035, 0.046], i == 0 ? .porcelain : .water)
                ball([x + size * 0.56, level + 0.007, z], [0.066, 0.042, 0.061], .porcelain)
            }
        }
    }

    mutating func currentStick(_ p: V3, _ angle: Float) {
        let q = simd_quatf(angle: angle, axis: surfaceUp)
        let tip = p + q.act([0.232, 0.009, 0])
        rod(p - q.act([0.232, 0.009, 0]), tip, radius: 0.034, .leather)
        rod(p, p + q.act([0.122, 0.025, -0.145]), radius: 0.021, .wood)
        ball(tip, [0.072, 0.071, 0.065], .sand)
    }

    mutating func riverStance(_ model: RiverBody, spread: Float = 0.226) {
        riverTorso(model, gaze: 0.12)
        for side: Float in [-1, 1] {
            riverLeg(model, side, sole: [model.hip.x + spread * side, 0, model.hip.z], bed: 0)
        }
    }

    mutating func bankSection() {
        box([0, -0.105, 0], [3.23, 0.21, 2.21], .sand, radius: 0.081)
        contact([0, -0.211, 0], width: 3.87, depth: 2.72)
        box([0, -0.134, -1.434], [3.23, 0.137, 0.668], .water, radius: 0.05)
        for i in -2 ... 2 {
            let x = Float(i) * 0.614
            ball([x, -0.059, -1.283], [0.394, 0.046, 0.066], .porcelain)
            ball([x + 0.074, 0, -1.058], [0.277, 0.174, 0.246], .slate)
        }
    }
}

extension SceneDrawing {
    mutating func riverStop(_ t: Float, alternate: Bool) {
        channel(t, level: 0.69, width: 4.21, depth: 2.25, speed: alternate ? 1.1 : 3.84, inspection: true)
        group(visible: !alternate) { d in
            d.box([0, 0.665, 0], [4.185, 0.044, 2.202], .wood, radius: 0.02)
            for n in -1 ... 1 {
                let x = -1.345 + 2.71 * t + Float(n) * 0.372
                d.currentStick([x, 0.704, Float(n) * 0.449], 0.72 * Float(n) + 1.3 * t)
                d.ball([x - 0.261, 0.695, Float(n) * 0.449], [0.311, 0.034, 0.066], .silver)
            }
        }
        group(visible: alternate) { d in
            for i in -3 ... 3 {
                d.ball([Float(i) * 0.593, 0.77, -1.351], [0.777, 1.21 - 0.167 * cos(Float(i) * 4), 0.866], .slate)
            }
        }
        currentWalker([-0.52, 0.819, 1.52], yaw: .pi, travel: 0, t: 0, signal: phase(t, 0.17, 0.61))
        currentWalker([0.073, 0.819, 1.56], yaw: -.pi + 0.27, travel: 0, t: 0, tint: .blue)
    }

    mutating func riverPace(_ t: Float, alternate: Bool) {
        channel(t, level: 0.418, width: 4.54, depth: 2.106, speed: alternate ? 3.32 : 2.25, inspection: true)
        let walk = phase(t, 0.129, 0.988)
        let toss = phase(t, 0, 0.129)
        let start: V3 = [-1.45, 0.819, 1.365]
        currentWalker(start, yaw: .pi / 2, travel: 2.23, t: walk, signal: 0.54 * (1 - toss))
        let gait = FootTravel(walk, distance: 2.23, count: 14)
        let x = start.x + gait.advance + (alternate ? 1.039 * walk : 0)
        let h = 0.442 + 0.954 * (1 - toss) + 0.395 * sin(.pi * toss)
        currentStick([x, h, 1.19 * (1 - toss)], 1.03 + 0.245 * walk)
        for z: Float in [0.52, 0.75, 0.98] {
            ball([gait.advance + start.x, 0.427, z], [0.039, 0.029, 0.144], .gold)
        }
        for side: Float in [-1, 1] {
            box([1.22 + 0.31 * side, 0.824, -1.43], [0.235, 0.04, 0.587], .sand, radius: 0.016)
        }
        rod([-1.83, 0.791, -1.63], [-1.83, 1.303, -1.63], radius: 0.078, .wood)
        ball([-1.83, 1.393, -1.63], [0.578, 0.656, 0.517], .sage)
    }

    mutating func riverBuckles(_ t: Float) {
        bankSection()
        let model = RiverBody([0, 1.192, 0])
        riverStance(model)
        let open = phase(t, 0.443, 0.855)
        riverPack(model, chest: open, belt: 0)
        let beacon = model.at(-0.088, 0.295, 0.212)
        box(beacon, [0.114, 0.181, 0.07], .amber, radius: 0.025)
        box(beacon + [0, 0.034, 0.037], [0.079, 0.066, 0.016], .ink, radius: 0.006)
        rod(beacon + [-0.042, 0.068, 0], model.at(-0.046, 0.402, 0.203), radius: 0.01, .graphite)
        for side: Float in [-1, 1] {
            let reach = phase(t, 0, 0.41)
            let rest = model.at(0.387 * side, -0.058, 0.211)
            let buckle = model.at(side * (0.172 + 0.13 * open), 0.463 - 0.126 * open, 0.303 + 0.043 * open)
            let target = rest + (buckle - rest) * reach
            riverReach(model, side, target, direction: [-side * reach, reach - 1, 0], palm: [0, 0, -1],
                       flex: phase(t, 0.304, 0.49))
        }
        // Loose outer layer, already off. Both boots remain on the wearer.
        for i in 0 ... 2 {
            box([0.987, 0.06 + Float(i) * 0.085, 0], [0.619, 0.113, 0.496], .teal, radius: 0.052)
        }
        contact([0.987, 0, 0], width: 0.79, depth: 0.685)
    }

    mutating func riverRehearsal(_ t: Float) {
        bankSection()
        let close = phase(t, 0.04, 0.442)
        let reach = phase(t, 0.368, 0.753)
        let hold = phase(t, 0.671, 0.897)
        let shift = 0.083 * phase(t, 0.886, 1)
        let child = V3(shift, 0.772, 0.027)
        turned(child + [0, 0.247, 0], [0.357, 0.524, 0.249], .jacket, .amber)
        ball(child, [0.298, 0.178, 0.222], .graphite)
        rod(child + [0, 0.437, 0], child + [0, 0.61, 0], radius: 0.061, .skin)
        schoolFace(at: child + [0, 0.648, 0], rotation: simd_quatf(angle: -0.36, axis: surfaceUp), scale: 0.806)
        for side: Float in [-1, 1] {
            let x = side * (0.85 - 0.261 * close)
            let parent = RiverBody([x + shift, 1.124, -0.053], pitch: 0.119, shirt: side < 0 ? .blue : .teal)
            riverTorso(parent, gaze: 0.25)
            for leg: Float in [-1, 1] {
                let step = phase(t, leg == side ? 0.23 : 0, leg == side ? 0.445 : 0.218)
                let lift = 0.043 * sin(.pi * step)
                let sole = V3(side * (0.85 - 0.261 * step) + leg * 0.186, lift, -0.012)
                riverLeg(parent, leg, sole: sole, bed: 0)
            }
            let hand = parent.at(side * 0.381, -0.058, 0.14)
            let cue: Float = side < 0 ? 0.976 * phase(t, 0.075, 0.331) : 0
            riverReach(parent, side, hand + V3(0.174 * side * cue, cue, 0.22 * cue),
                       direction: [side * 0.364, 2 * cue - 1, 0], palm: [0, 0, -1])
            // The adult grips the back of the jacket, clear of the child's neck.
            let start = parent.at(-side * 0.353, -0.05, -0.118)
            let target = child + V3(0.189 * side, 0.356, -0.139)
            riverReach(parent, -side, start + (target - start) * reach,
                       direction: [-side, -0.32, 0], palm: [0, 0, 1], flex: hold,
                       bend: [side * 0.27, -0.3, -1])
            let hip = child + V3(0.079 * side, -0.024, 0)
            let ankle = V3(0.11 * side, 0.088, 0)
            let knee = (hip + ankle) / 2 + V3(0, 0, 0.092)
            limb(hip, knee, width: 0.151, overlap: 0.075, profile: .trousers, tint: .graphite)
            limb(knee, ankle, width: 0.12, overlap: 0.048, profile: .shin, tint: .slate)
            box(ankle + [0, -0.029, 0.039], [0.14, 0.118, 0.264], .ink, radius: 0.052)
            contact([ankle.x, 0, 0.035], width: 0.198, depth: 0.37)
            let shoulder = child + V3(0.169 * side, 0.414, 0.013)
            let grip = parent.at(-side * 0.14, 0.089, 0.203)
            let wrist = child + V3(0.212 * side, 0.016, 0.095)
            let touch = wrist + (grip - wrist) * reach
            let arm = touch - shoulder
            let across = simd_normalize(simd_cross(arm, [side, 0, 0]))
            let elbow = (shoulder + touch) / 2 - across * side * sqrt(max(0, 0.246 * 0.246 - simd_length_squared(arm) / 4))
            rod(shoulder, elbow, radius: 0.067, .amber)
            rod(elbow, touch, radius: 0.049, .skin)
            ball(touch, [0.098, 0.087, 0.077], .skin)
            for index in -1 ... 2 {
                let joint = touch + V3(side * 0.031, Float(index) * 0.018, 0)
                rod(joint, joint + V3(side * 0.052, 0, -0.054 * hold), radius: 0.012, .skin)
            }
        }
    }

    mutating func riverPole(_ t: Float) {
        channel(t, level: 0.478, width: 3.1, depth: 3.4, speed: 1.67)
        let plant = phase(t, 0, 0.184)
        let load = phase(t, 0.19, 0.321) - phase(t, 0.69, 0.779)
        let move = phase(t, 0.816, 1)
        let gait = FootTravel(phase(t, 0.332, 0.73), distance: 0.221, count: 1, clearance: 0.034)
        let hip = V3(-0.082 * load, 1.161 - 0.064 * load, -0.445 + gait.advance)
        let model = RiverBody(hip, pitch: 0.12 + 0.128 * load)
        riverTorso(model, gaze: 0.248)
        let lift = 0.168 * (1 - plant) + 0.145 * sin(.pi * move)
        let tip = V3(-1.228, lift, 0.326 + 0.255 * plant + 0.221 * move)
        // The tip is ahead (+Z) and upstream (−X). Equal vertical and
        // horizontal spans give a 45° incline without overstretching the arms.
        let upstream = simd_normalize(V3(-1, 0, 0.285))
        let axis = simd_normalize(surfaceUp - upstream)
        rod(tip, tip + axis * 2.689, radius: 0.024, .wood)
        rod(tip, tip + axis * 0.133, radius: 0.027, .rubber)
        contact([tip.x, 0, tip.z], width: 0.16, depth: 0.197, strength: max(0.02, 0.62 - lift * 5))
        for side: Float in [-1, 1] {
            let foot = side < 0 ? gait.left : gait.right
            riverLeg(model, side, sole: [side * 0.264, foot.y, -0.445 + foot.x], bed: 0)
            let grip = tip + axis * (2.061 + side * 0.174)
            let axisHand = simd_normalize(simd_cross(axis, [-1, 0, 0]))
            let normal = simd_normalize(simd_cross(axisHand, axis)) * side
            riverReach(model, side, grip - axisHand * 0.119 - normal * 0.038,
                       direction: axisHand, palm: normal, flex: 1)
        }
    }

    mutating func riverShuffle(_ t: Float, alternate: Bool) {
        channel(t, level: 0.417, width: 3.16, depth: 3.611, speed: 2.14)
        let step = alternate ? phase(t, 0, 0.497) - phase(t, 0.512, 1) : phase(t, 0, 1)
        let walk = FootTravel(step, distance: alternate ? 0.774 : 1.554, count: alternate ? 3 : 6, clearance: 0.026)
        let shift = (walk.left.y - walk.right.y) * 4.2
        let hip = V3(-0.296 + 0.379 * walk.advance + shift, 1.146, -0.859 + walk.advance)
        let model = RiverBody(hip, pitch: 0.108, shirt: .teal)
        riverTorso(model, gaze: 0.294)
        for side: Float in [-1, 1] {
            let f = side < 0 ? walk.left : walk.right
            let sole = V3(-0.296 + 0.379 * f.x + 0.306 * side, f.y, -0.859 + f.x)
            riverLeg(model, side, sole: sole, bed: 0)
            let wrist = model.at(0.675 * side, 0.175 - shift * side, 0.363)
            riverReach(model, side, wrist, direction: [side, -0.2, 0.28], palm: -surfaceUp)
        }
    }

    mutating func streamFloat(_ t: Float) {
        channel(t, level: 1.08, width: 5.255, depth: 2.796, speed: 2.932)
        let model = RiverBody([-0.836 + 1.732 * t, 0.993, 0], pitch: -1.42, yaw: .pi / 2, shirt: .teal)
        riverTorso(model, gaze: 0.198)
        for side: Float in [-1, 1] {
            let sweep = 0.163 * sin(11 * t) * side
            riverKick(model, side, beat: sweep, feetUp: true)
            let hand = model.at(0.914 * side, 0.414 + sweep, -0.046)
            riverReach(model, side, hand, direction: [sweep, 0, -side], palm: [0, -1, 0])
        }
    }

    mutating func riverDrift(_ t: Float, alternate: Bool) {
        channel(t, level: 1.08, width: 5.255, depth: 2.796, speed: 2.932)
        box([0, 0.457, 1.658], [5.25, 1.27, 0.543], .sand, radius: 0.114)
        let snag = alternate ? phase(t, 0, 0.181) : 0
        let release = alternate ? phase(t, 0.26, 0.406) : 0
        let raise = alternate ? phase(t, 0.435, 0.675) : 0
        let slide = alternate ? phase(t, 0.71, 1) : 0
        let travel = alternate ? 0.277 * snag : 1.515 * t
        let z = alternate ? -0.143 : -0.143 + 0.958 * phase(t, 0.04, 1)
        let pack = RiverBody([-0.718 + travel, 0.982, z], pitch: -1.42, yaw: .pi / 2)
        let body = RiverBody(pack.hip + V3(1.359 * slide, -0.036 * slide, 0.183 * slide),
                             pitch: -1.42, yaw: .pi / 2)
        group(visible: alternate) { d in
            d.rod([-0.472, 0, -0.78], [-0.472, 0.773, -0.369], radius: 0.076, .leather)
            d.rod([-0.472, 0.601, -0.422], [-0.872, 0.624, -0.315], radius: 0.055, .leather)
        }
        riverPack(pack, chest: 1, belt: release)
        riverTorso(body, gaze: 0.094)
        for side: Float in [-1, 1] {
            let beat = sin(t * 4.2 * .pi) * side
            riverKick(body, side, beat: alternate ? 0.32 * beat * side : beat * side, feetUp: true)
            let stroke = body.at(side * (0.753 + 0.121 * beat), 0.266 + 0.257 * beat, -0.065)
            let buckle = body.at(side * (0.17 + 0.13 * release), 0.105 - 0.126 * release, 0.301)
            let hand = stroke + (buckle - stroke) * (alternate ? phase(t, 0.158, 0.262) : 0)
            let target = hand + (body.at(side * 0.32, 1.392, 0.155) - hand) * raise
            let arc = body.frame.act([side * 0.346, 0, 0.41]) * sin(.pi * raise)
            riverReach(body, side, target + arc, direction: body.frame.act([-side * (1 - raise), raise, 0]),
                       palm: body.frame.act([0, 0, -1]), flex: release * (1 - raise))
        }
    }

    mutating func riverDryLayers(_ t: Float) {
        bankSection()
        let wet = phase(t, 0.032, 0.488)
        let dry = phase(t, 0.514, 0.969)
        let model = RiverBody([0, 1.17, 0], shirt: .silver)
        riverStance(model)
        for side: Float in [-1, 1] {
            riverReach(model, side, model.at(0.436 * side, -0.009, 0.169),
                       direction: [0, -1, 0.1], palm: [-side, 0, 0])
        }
        for isWet in [true, false] {
            let f = isWet ? wet : 1 - dry
            let x: Float = isWet ? -1.023 : 1.023
            let tint: SceneTint = isWet ? .fabric : .amber
            let mid = V3(x * f, 1.514 - 1.387 * f, 0.412 * sin(.pi * f))
            let fold = simd_quatf(angle: -.pi / 2 * f, axis: [1, 0, 0])
            let length = 0.783 - 0.23 * f
            turned(mid, [0.703, length, 0.481 - 0.226 * f], .jacket, tint, rotation: fold)
            turned(mid + fold.act([0, length * 0.465, 0]), [0.355, 0.116, 0.32], .knuckle, tint, rotation: fold)
            for side: Float in [-1, 1] {
                let shoulder = mid + fold.act([side * 0.291, 0.285 - 0.119 * f, 0])
                let cuff = mid + fold.act([side * (0.463 - 0.319 * f), -0.335 + 0.14 * f, 0.135])
                limb(shoulder, cuff, width: 0.234, overlap: 0.083, profile: .sleeve, tint: tint)
            }
            contact([x, 0, 0], width: 0.986, depth: 0.816, strength: 0.039 + 0.374 * f)
        }
        for n in -2 ... 2 {
            let x = -1.027 + Float(n) * 0.137
            ball([x, 0.012, 0.372 + 0.059 * cos(Float(n) * 2)], [0.069 + 0.116 * wet, 0.024, 0.083], .water)
        }
    }
}

private extension SceneDrawing {
    /// In this plan, surf travels towards the beach at positive Z. The middle
    /// band flows in the opposite direction. Removing the dark patch does not
    /// change the current, the flags, or the position of the observers.
    mutating func breakerField(_ t: Float, dark: Bool = true) {
        contact([0, -0.255, 0], width: 5.82, depth: 5.09)
        box([0, -0.13, -0.594], [4.934, 0.248, 3.143], .water, radius: 0.078)
        box([0, -0.059, 1.534], [4.934, 0.375, 1.178], .sand, radius: 0.095)
        group(visible: dark) { d in
            d.box([0, 0.001, -0.591], [0.818, 0.019, 3.026], .blue, radius: 0.009)
        }
        for side: Float in [-1, 1] {
            for row in 0 ... 3 {
                let z = -1.901 + Float(row) * 0.683 + t * 0.574
                for column in 0 ... 3 {
                    let x = side * (0.669 + 0.50 * Float(column))
                    let point = V3(x, 0.008, z + 0.067 * cos(Float(column) * 2 + t * 3))
                    ball(point, [0.588, 0.115, 0.162], .sky)
                    ball(point + [0, 0.027, 0.044], [0.543, 0.094, 0.097], .porcelain)
                }
                let u = t * 0.613 + Float(row) * 0.25 + 0.037 * side
                let drift = u - floor(u)
                let p = V3(side * 0.173, 0.038, 0.688 - 2.632 * drift)
                ball(p, [0.05, 0.036, 0.238], .sky)
                ball(p - [0, 0, 0.117], [0.059, 0.045, 0.08], .porcelain)
            }
            for i in 0 ... 2 {
                let f = phase(t, 0, 1)
                let x = (0.374 + Float(i) * 0.659 - f * 0.27) * side
                ball([x, 0.031, 0.727], [0.303, 0.048, 0.046], .porcelain)
            }
        }
    }

    mutating func watchStand() {
        for side: Float in [-1, 1] {
            let foot = V3(-1.677 + 0.181 * side, 0.122, 1.616)
            rod(foot, foot + [0.021, 0.632, -0.117], radius: 0.036, .wood)
            rod(foot - [0, 0, 0.287], foot + [0.021, 0.632, -0.117], radius: 0.036, .wood)
        }
        box([-1.677, 0.724, 1.449], [0.512, 0.064, 0.467], .silver, radius: 0.02)
        box([-1.677, 0.877, 1.647], [0.47, 0.314, 0.065], .clay, radius: 0.025)
        rod([-1.677, 0.741, 1.479], [-1.677, 1.033, 1.479], radius: 0.089, .gold)
        ball([-1.677, 1.111, 1.464], [0.162, 0.198, 0.173], .skin)
        cylinder([-1.677, 1.178, 1.464], radius: 0.145, height: 0.063, .amber)
        for x: Float in [-2.209, -0.74] {
            rod([x, 0.11, 1.187], [x, 0.968, 1.187], radius: 0.023, .ink)
            box([x + 0.158, 0.887, 1.187], [0.312, 0.111, 0.028], .clay, radius: 0.009)
            box([x + 0.158, 0.779, 1.187], [0.312, 0.111, 0.028], .gold, radius: 0.009)
        }
    }

    mutating func shorePier(_ x: Float, shore: Float = 0.946) {
        for side: Float in [-1, 1] {
            for n in 0 ... 2 {
                let p = V3(x + 0.213 * side, 0.121, shore - 0.715 * Float(n))
                cylinder(p, radius: 0.048, height: 0.459, .leather)
            }
        }
        for n in 0 ... 9 {
            box([x, 0.244, shore - Float(n) * 0.166], [0.558, 0.075, 0.158], .wood, radius: 0.016)
        }
    }

    /// A section through floating bodies. The reference is a short post outside the flow.
    mutating func offshore(_ t: Float, depth: Float = 1.648) {
        box([0, -depth - 0.06, 0], [3.754, 0.12, 3.614], .water, radius: 0.055)
        contact([0, -depth - 0.121, 0], width: 4.368, depth: 4.371)
        box([0, -depth / 2, 0], [3.742, depth, 3.604], .glass, radius: 0.044)
        cylinder([-1.658, -0.561, -1.319], radius: 0.102, height: 2.215, .wood)
        cylinder([-1.658, 0.338, -1.319], radius: 0.106, height: 0.087, .gold)
        for side: Float in [-1, 1] {
            for n in -2 ... 2 {
                let x = Float(n) * 0.621 + 0.351 * t
                let z = 1.36 * side + 0.084 * sin(8 * t + Float(n))
                ball([x, 0, z], [0.398, 0.058, 0.074], .water)
                ball([x - 0.129, 0.008, z + 0.067], [0.181, 0.039, 0.048], .porcelain)
            }
        }
    }
}

extension SceneDrawing {
    mutating func ripSurface(_ t: Float) {
        breakerField(t)
        let p = V3(0.035 * sin(t * .pi * 2), 0.071, 0.658 - 2.418 * t)
        ball(p, [0.294, 0.306, 0.294], .amber)
        cylinder(p + [0, 0.035, 0], radius: 0.151, height: 0.053, .porcelain)
        cylinder(p + [0, 0.183, 0], radius: 0.049, height: 0.108, .ink)
        for side: Float in [-1, 1] {
            rod(p + [0.106 * side, -0.033, 0.041], p + [0.228 * side, -0.033, 0.242],
                radius: 0.017, .porcelain)
        }
        currentWalker([1.357, 0.128, 1.431], yaw: .pi, travel: 0, t: 0, tint: .blue)
    }

    mutating func ripFooting(_ t: Float, alternate: Bool) {
        let bed: Float = alternate ? -2.628 : -1.354
        box([0, -2.761, 0], [2.607, 0.171, 3.576], .slate, radius: 0.057)
        contact([0, -2.849, 0], width: 3.004, depth: 4.18)
        box([0, (bed - 2.677) / 2, 0], [2.596, bed + 2.677, 3.564], .sand, radius: 0.019)
        box([0, bed / 2, 0], [2.58, -bed, 3.547], .glass, radius: 0.044)
        box([0, -1.261, 1.884], [2.597, 2.803, 0.294], .sand, radius: 0.071)
        for i in -2 ... 2 {
            let z = Float(i) * 0.611
            ball([-0.804, bed, z], [0.271, 0.153, 0.226], .slate)
            ball([0.894, 0.01, z - 0.296 * t], [0.244, 0.043, 0.061], .water)
        }
        let stand = alternate ? 0 : phase(t, 0.026, 0.346)
        let travel = FootTravel(alternate ? 0 : phase(t, 0.359, 1), distance: 1.53, count: 5, clearance: 0.081)
        let drift: Float = alternate ? -0.322 * t : 0
        let hip = V3(0, -0.714 + 0.534 * stand, -0.72 + travel.advance + drift)
        let model = RiverBody(hip, pitch: 0.236 - 0.154 * stand, shirt: .teal)
        riverTorso(model, gaze: -0.13)
        for side: Float in [-1, 1] {
            let foot = side < 0 ? travel.left : travel.right
            let y: Float = alternate ? -1.694 : bed + foot.y
            let sole = V3(side * 0.219, y, -0.72 + foot.x + drift)
            riverLeg(model, side, sole: sole, bed: bed)
            let swing = travel.advance - foot.x
            riverReach(model, side, model.at(side * (0.665 - stand * 0.243), 0.237 - 0.278 * stand, 0.269 + swing),
                       direction: [side * 0.264, -0.791, 0.477], palm: [-side, -0.289, 0])
        }
    }

    mutating func ripSignal(_ t: Float) {
        offshore(t)
        let settle = phase(t, 0, 0.379)
        let signal = phase(t, 0.425, 0.817)
        let model = RiverBody([0, -0.17, 0.089 - 0.149 * t], pitch: -1.38, shirt: .amber)
        riverTorso(model, gaze: 0.244 - 0.376 * settle)
        for side: Float in [-1, 1] {
            riverKick(model, side, beat: 0.192 * sin(t * 4))
            let lift: Float = side > 0 ? signal : 0
            let angle = lift * 1.394
            let target = model.shoulder(side) + V3(side * 0.662 * cos(angle), 0.731 * sin(angle), 0.118)
            let direction = V3(side * cos(angle), sin(angle), 0.054)
            riverReach(model, side, target, direction: direction, palm: [0, 0, 1],
                       flex: 0.124 * (1 - lift), bend: [side * 0.361, -0.138, 1])
        }
        box([0, -0.064, 1.692], [3.738, 0.258, 0.33], .sand, radius: 0.069)
    }

    mutating func ripWitness(_ t: Float, alternate: Bool) {
        breakerField(t)
        group(visible: !alternate) { d in d.watchStand() }
        let alert = phase(t, 0.248, 0.658)
        currentWalker([-0.129, 0.129, 1.563], yaw: -.pi * 0.623, travel: 0, t: 0, signal: alert)
        let p = V3(0, 0.067, -0.397 - t * 0.884)
        ball(p, [0.211, 0.219, 0.241], .skin)
        ball(p + [0, 0.069, -0.034], [0.22, 0.152, 0.192], .ink)
        ball(p + [0, -0.037, 0.164], [0.467, 0.143, 0.263], .amber)
        let wrist = p + V3(0.369, 0.408 + 0.071 * sin(t * .pi * 3), 0.125)
        rod(p + [0.179, 0, 0.135], wrist, radius: 0.047, .skin)
        ball(wrist, [0.106, 0.147, 0.096], .skin)
        group(visible: alternate) { d in
            let q = simd_quatf(angle: -.pi * 0.623, axis: surfaceUp)
            let theta = 2.48 * alert
            let y = 0.569 - 0.123 * cos(theta) - 0.118 * cos(theta + 0.5)
            let z = 0.022 + 0.123 * sin(theta) + 0.118 * sin(theta + 0.5)
            let phone = V3(-0.129, 0.129, 1.563) + q.act([0.139, y + 0.046, z])
            d.box(phone, [0.063, 0.224, 0.127], .rubber, radius: 0.021)
            d.box(phone + [0.03, 0, 0], [0.014, 0.184, 0.106], .sky, radius: 0.005)
        }
    }

    mutating func ripBreakers(_ t: Float, alternate: Bool) {
        breakerField(t, dark: !alternate)
        // A gap in the breakers is a possible clue. Offshore drift continues
        // even where white water hides the strip.
        for row in 0 ... 3 {
            let z = -1.901 + Float(row) * 0.683 + t * 0.574
            group(visible: alternate) { d in
                d.ball([0, 0.008, z], [0.94, 0.115, 0.162], .sky)
                d.ball([0, 0.035, z + 0.044], [0.851, 0.094, 0.097], .porcelain)
            }
        }
        watchStand()
        shorePier(1.471)
        for n in 0 ... 5 {
            let z = -1.323 + 0.341 * Float(n)
            ball([2.132, 0.041, z], [0.512, 0.413 + 0.182 * sin(Float(n) * 4), 0.553], .slate)
        }
        for side: Float in [-1, 1] {
            currentWalker([-0.077 + 0.243 * side, 0.129, 1.676], yaw: .pi, travel: 0, t: 0,
                          size: 0.899, tint: side < 0 ? .amber : .blue)
        }
        rod([0.75, 0.13, 1.377], [0.75, 0.736, 1.377], radius: 0.036, .graphite)
        box([0.75, 0.746, 1.377], [0.473, 0.35, 0.051], .gold, radius: 0.021)
        rod([0.75, 0.724, 1.417], [0.75, 0.858, 1.417], radius: 0.023, .ink)
        ball([0.75, 0.65, 1.417], V3(repeating: 0.052), .ink)
    }
}

private extension SceneDrawing {
    /// For the coast section X increases inland. The rise at each foot is
    /// calculated from the same slope that defines the path surface.
    mutating func coastSection(_ t: Float, retreat: Float = 0) {
        contact([0, -0.42, 0], width: 6.155, depth: 3.84)
        box([0, -0.31, 0], [5.52, 0.211, 3.261], .sand, radius: 0.084)
        let edge = -0.572 - 1.248 * retreat
        let width = edge + 2.756
        box([edge - width / 2, -0.095, 0], [width, 0.22, 3.249], .water, radius: 0.049)
        for n in -2 ... 2 {
            let z = Float(n) * 0.597
            ball([edge - 0.12 + 0.044 * sin(t * 8 + z), 0.014, z], [0.121, 0.057, 0.724], .porcelain)
            ball([-1.226 + 0.232 * sin(z * 6), -0.182, z], [0.32, 0.18, 0.227], .slate)
        }
        box([1.083, -0.078, 0], [3.348, 0.261, 3.237], .sand, radius: 0.053)
        let slope = simd_quatf(angle: atan(0.417), axis: [0, 0, 1])
        box([1.512, 0.394, 0], [2.512, 0.239, 3.212], .sage, radius: 0.074, rotation: slope)
        box([1.512, 0.514, 0], [2.516, 0.034, 0.727], .wood, radius: 0.014, rotation: slope)
        for n in 0 ... 6 {
            let x = 0.573 + 0.324 * Float(n)
            let h = 0.038 + 0.417 * (x - 0.371)
            box([x, h / 2, 0], [0.341, h, 3.154], .sage, radius: 0.047)
        }
    }

    mutating func uphillSign(_ foot: V3) {
        rod(foot, foot + [0, 0.509, 0], radius: 0.037, .graphite)
        let p = foot + [0, 0.582, 0]
        box(p, [0.56, 0.35, 0.071], .teal, radius: 0.033)
        let tip = p + V3(0.176, 0.074, 0.044)
        rod(p + [-0.164, -0.083, 0.044], tip, radius: 0.024, .porcelain)
        rod(tip, tip - [0.125, -0.028, 0], radius: 0.024, .porcelain)
        rod(tip, tip - [0.022, 0.138, 0], radius: 0.024, .porcelain)
    }

    mutating func damagedHome(_ base: V3, fall: Float) {
        box(base + [0, 0.393, 0], [1.023, 0.786, 0.802], .porcelain, radius: 0.038)
        box(base + [0.237, 0.231, 0.403], [0.233, 0.46, 0.045], .ink, radius: 0.019)
        box(base + [-0.228, 0.497, 0.404], [0.312, 0.283, 0.046], .fabric, radius: 0.02)
        for side: Float in [-1, 1] {
            let q = simd_quatf(angle: -side * 0.493, axis: [0, 0, 1])
            box(base + [0.299 * side, 0.916, 0], [0.736, 0.084, 0.981], .clay, radius: 0.027, rotation: q)
        }
        let cracks: [V3] = [[0, 0.791, 0.412], [0.105, 0.593, 0.412], [0.024, 0.442, 0.412], [0.138, 0.21, 0.412]]
        for i in 1 ..< cracks.count {
            rod(base + cracks[i - 1], base + cracks[i], radius: 0.019, .graphite)
        }
        let offset = V3(0.319 + 0.345 * fall, 0.838 - 0.776 * fall * fall, 0.512 + 0.259 * fall)
        box(base + offset, [0.269, 0.094, 0.177], .clay, radius: 0.024,
            rotation: simd_quatf(angle: fall * .pi * 2, axis: [0, 0, 1]))
    }

    mutating func downedLine(_ foot: V3) {
        let high = foot + V3(-0.176, 1.309, 0.106)
        rod(foot, high, radius: 0.049, .leather)
        rod(high - [0.23, 0, 0], high + [0.23, 0, 0], radius: 0.033, .wood)
        let wire: [V3] = [high + [0.212, 0, 0], foot + [0.176, 0.505, 0.363],
                          foot + [0.353, 0.094, 0.588], foot + [0.767, 0.024, 0.688],
                          foot + [1.286, 0.024, 0.527]]
        for i in 1 ..< wire.count {
            rod(wire[i - 1], wire[i], radius: 0.022, .ink)
        }
        ball(wire[4], V3(repeating: 0.063), .brass)
    }
}

extension SceneDrawing {
    mutating func coastWarning(_ t: Float, alternate: Bool) {
        let signal = phase(t, 0, 0.469)
        coastSection(t, retreat: alternate ? 0 : signal)
        group(visible: alternate) { d in
            let p = V3(-0.028, 0.993, -0.911)
            d.rod(p - [0, 0.959, 0], p, radius: 0.045, .slate)
            d.turned(p, [0.433, 0.386, 0.433], SceneProfile([[0, 0.33], [0.48, 0.49], [1, 1]]),
                     .amber, rotation: simd_quatf(angle: .pi / 2, axis: [1, 0, 0]))
            for side: Float in [-1, 1] {
                for n in 0 ... 2 {
                    let a = Float(n - 1) * 0.114
                    let start = p + V3((0.266 + 0.135 * signal) * side, a, 0.194)
                    d.rod(start, start + [0.147 * side, a * 0.426, 0.031], radius: 0.018, .gold)
                }
            }
        }
        currentWalker([-0.334, 0.052, 0], yaw: .pi / 2, travel: 2.329, t: phase(t, 0.092, 1)) {
            max(0, $0 - 0.668) * 0.417
        }
    }

    mutating func coastShaking(_ t: Float, alternate: Bool) {
        floorSlab(width: 2.496, depth: 4.384)
        let first = phase(t, 0, 0.236) - phase(t, 0.646, 0.852)
        let again = alternate ? phase(t, 0.75, 0.88) : 0
        let cover = phase(t, 0.237, 0.359) - phase(t, 0.568, 0.72)
        let protect = alternate ? phase(t, 0.885, 1) : 0
        let sway = 0.062 * sin(.pi * 8 * phase(t, 0.03, 0.563))
        let second = alternate ? 0.05 * sin(.pi * 6 * phase(t, 0.755, 1)) : 0
        kneelUnderTable(x: 0, drop: min(1, first + again), cover: cover + protect, shift: sway + second)
        let open = alternate ? phase(t, 0.574, 0.723) - phase(t, 0.754, 0.857) : phase(t, 0.574, 0.925)
        box([0, 1.099, -2.059], [1.396, 2.21, 0.109], .teal, radius: 0.032)
        let door = simd_quatf(angle: -1.353 * open, axis: surfaceUp)
        let hinge = V3(-0.631, 1.046, -1.987)
        box(hinge + door.act([0.629, 0, 0]), [1.258, 2.081, 0.075], .wood, radius: 0.035, rotation: door)
        ball(hinge + door.act([1.147, 0, 0.077]), V3(repeating: 0.094), .brass)
    }

    mutating func coastAscent(_ t: Float) {
        coastSection(t)
        uphillSign([0.248, 0.051, -0.582])
        uphillSign([1.862, 0.661, -0.582])
        currentWalker([-0.335, 0.052, 0], yaw: .pi / 2, travel: 2.771, t: t) {
            max(0, $0 - 0.669) * 0.417
        }
        for n in 0 ... 3 {
            let x = Float(n) * 0.398 + 0.818
            let y = (x - 0.371) * 0.417 + 0.064
            ball([x, y, 1.018], [0.311, 0.224, 0.452], .slate)
        }
    }

    mutating func coastDamage(_ t: Float) {
        box([0, -0.143, 0], [5.126, 0.279, 3.893], .sand, radius: 0.08)
        contact([0, -0.283, 0], width: 6.142, depth: 4.665)
        box([-2.019, 0.013, 0], [1.083, 0.047, 3.884], .water, radius: 0.022)
        box([0.545, 0.013, -1.338], [4.014, 0.047, 0.649], .water, radius: 0.022)
        for i in 0 ... 4 {
            let x = -1.045 + Float(i) * 0.784 - 0.427 * t
            ball([x, 0.04, -1.361], [0.277, 0.035, 0.069], .porcelain)
        }
        for n in 0 ... 7 {
            box([-1.482 + 0.315 * Float(n), 0.1, -1.323], [0.228, 0.091, 0.235], .wood, radius: 0.021)
        }
        box([1.821, 0.136, -1.339], [0.669, 0.143, 0.942], .graphite, radius: 0.041)
        for side: Float in [-1, 1] {
            rod([1.821 + side * 0.304, 0.274, -1.773], [1.821 + side * 0.304, 0.274, -0.897],
                radius: 0.035, .silver)
        }
        damagedHome([-0.744, 0, -0.499], fall: phase(t, 0.283, 0.591))
        downedLine([0.473, 0, -0.8])
        // The marks show the route, because the person is small at this distance.
        for n in 0 ... 9 { box([-0.919 + 0.2 * Float(n), 0.004, 1.66], [0.1, 0.012, 0.05], .teal) }
        // At this size, 10 metres from the wire is 1.58.
        currentWalker([-0.919, 0, 1.66], yaw: .pi / 2, travel: 1.8, t: t, size: 0.34)
    }

    mutating func coastTimber(_ t: Float) {
        offshore(t, depth: 1.936)
        let p = V3(-0.487 + 0.962 * t, 0.024 * sin(3 * .pi * t), 0.265 + 0.251 * t)
        let model = RiverBody(p + [0, -0.588, -0.607], pitch: 0.239, shirt: .amber)
        riverTorso(model, gaze: -0.18)
        let radius: Float = 0.171
        rod(p - [1.135, 0, 0], p + [1.135, 0, 0], radius: radius, .leather)
        for lane in 0 ... 8 {
            let a = Float(lane) * .pi * 2 / 9
            let v = V3(0, cos(a), sin(a)) * radius
            rod(p + v - [1.107, 0, 0], p + v + [1.109, 0, 0], radius: 0.009, .wood)
        }
        for side: Float in [-1, 1] {
            let end = p + V3(1.131 * side, 0, 0)
            rod(end, end + V3(0.014 * side, 0, 0), radius: 0.153, .sand)
            rod(end, end + V3(0.017 * side, 0, 0), radius: 0.097, .wood)
            riverKick(model, side, beat: 0.281 * sin(t * .pi * 2))
            let grip = phase(t, side < 0 ? 0 : 0.096, side < 0 ? 0.334 : 0.469)
            let top = p + V3(side * 0.328, 0.202, -0.071)
            let wrist = top + V3(side * 0.075, 0.086, -0.172) * (1 - grip)
            let shoulder = model.shoulder(side)
            let elbow = recoveryElbow(shoulder, wrist, [side * 0.657, 0.833, -0.273])
            recoveryArmLinks(shoulder, elbow, wrist, model.shirt)
            ball(wrist + [0, -0.001, 0.048], [0.134, 0.064, 0.136], .skin)
            // Roll the fingertips onto the bark. Each chord stays outside the cylinder.
            for lane in -1 ... 2 {
                let x = Float(lane) * 0.029 - 0.015
                var joint = wrist + V3(x, -0.014, 0.096)
                let span = 0.225 - 0.015 * abs(Float(lane))
                for segment in 1 ... 3 {
                    let angle = 0.135 + Float(segment) * span
                    let bend = V3(x, 0.189 * cos(angle) - 0.202, 0.071 + 0.189 * sin(angle))
                    let straight = V3(x, -0.014, 0.096 + 0.041 * Float(segment))
                    let next = wrist + straight + (bend - straight) * grip
                    rod(joint, next, radius: 0.014, .skin)
                    ball(next, V3(repeating: 0.03), .skin)
                    joint = next
                }
            }
            let thumb = wrist + V3(-0.084 * side, -0.026 * grip, 0.006)
            rod(wrist + [side * -0.037, 0, 0.039], thumb, radius: 0.022, .skin)
            rod(thumb, thumb + V3(side * -0.022, -0.026 * grip, -0.049), radius: 0.019, .skin)
        }
    }

    mutating func coastVessel(_ t: Float, alternate: Bool) {
        coastSection(t)
        let move = alternate ? 0 : phase(t, 0, 1)
        let p = V3(alternate ? -0.967 : -1.299 - 0.914 * move, 0.097 + 0.027 * sin(7 * t), 0)
        box(p, [0.851, 0.259, 0.624], .fabric, radius: 0.119)
        ball(p - [0.327, 0.005, 0], [0.539, 0.249, 0.623], .fabric)
        box(p + [0, 0.114, 0], [0.892, 0.059, 0.641], .porcelain, radius: 0.029)
        box(p + [-0.293, 0.213, 0], [0.109, 0.185, 0.576], .glass, radius: 0.041)
        box(p + [0.438, 0, 0], [0.135, 0.289, 0.186], .graphite, radius: 0.051)
        for side: Float in [-1, 1] {
            group(visible: !alternate) { d in
                d.rod(p + [0.317, -0.062, 0.311 * side], p + [0.619 + 0.218 * move, -0.063, 0.483 * side],
                      radius: 0.021, .porcelain)
            }
        }
        group(visible: alternate) { d in
            d.box([-0.374, 0.122, 0], [0.342, 0.136, 0.984], .wood, radius: 0.031)
            d.rod(p + [0.324, 0.145, -0.233], [-0.301, 0.2, -0.435], radius: 0.018, .leather)
        }
        let from = alternate ? V3(-0.789, 0.239, 0) : p + [0.03, 0.144, 0]
        currentWalker(from, yaw: alternate ? .pi / 2 : -.pi / 2,
                      travel: alternate ? 3.051 : 0, t: t, size: 0.731) { d in
            -0.187 * phase(d, 0.272, 0.66) + 0.417 * max(0, d - 1.12)
        }
        uphillSign([1.519, 0.508, -0.646])
    }

    mutating func coastDebris(_ t: Float, alternate: Bool) {
        contact([0, -0.211, 0], width: 5.84, depth: 4.13)
        box([0, -0.105, 0], [4.982, 0.21, 3.591], .slate, radius: 0.077)
        box([-1.763, 0.282, 0], [1.445, 0.572, 3.572], .sand, radius: 0.074)
        damagedHome([0.622, 0, -0.982], fall: 1)
        downedLine([0.8, 0, 0.207])
        box([0.722, 0.219, 0], [3.517, 0.438, 3.579], .glass, radius: 0.042)
        let cut = phase(t, 0.109, 0.796)
        let depth = 3.561 - cut * 2.933
        box([0.722, 0.438, -1.782 + depth / 2], [3.505, 0.023, depth], .water, radius: 0.01)
        for n in 0 ... 4 {
            let x = -0.553 + Float(n) * 0.551
            let p = V3(x, 0.092, 1.198 + 0.217 * cos(Float(n) * 3))
            box(p, [0.561, 0.144, 0.177], n.isMultiple(of: 2) ? .wood : .clay,
                radius: 0.032, rotation: simd_quatf(angle: 0.495 + Float(n), axis: surfaceUp))
        }
        // At this size, 10 metres from the wire is 2.32.
        currentWalker([-1.749, 0.568, -0.435], yaw: .pi / 2, travel: 0, t: 0, size: 0.5, signal: 0.28 * cut)
        let phone = V3(-1.45, 0.949, 1.15)
        box(phone, [0.717, 1.206, 0.085], .ink, radius: 0.041)
        box(phone + [0, 0, 0.045], [0.651, 1.076, 0.026], .porcelain, radius: 0.012)
        group(visible: !alternate) { d in
            let p = phone + V3(0, 0.11, 0.072)
            d.box(p, [0.529, 0.351, 0.026], .teal, radius: 0.011)
            for side: Float in [-1, 1] {
                d.rod(p + [0.245 * side, 0.149, 0.019], p + [0, -0.054, 0.019], radius: 0.017, .porcelain)
            }
            d.box(phone + [0, -0.237, 0.067], [0.114 + 0.363 * cut, 0.049, 0.018], .slate, radius: 0.007)
        }
        group(visible: alternate) { d in
            let p = phone + V3(0, 0.042, 0.075)
            d.rod(p + [-0.161, 0.198, 0], p + [0.161, -0.198, 0], radius: 0.046, .clay)
            for side: Float in [-1, 1] {
                d.box(p + [side * 0.156, -0.204 * side, 0], [0.178, 0.13, 0.091], .clay, radius: 0.044)
            }
        }
    }
}
#endif
