import Foundation
import simd

private let upAxis = V3(0, 1, 0)

/// Each foot has its own landing positions. The first and last steps bring the feet together.
struct FootTravel {
    let left, right: SIMD2<Float>
    let advance: Float

    init(_ t: Float, distance: Float, count: Int = 7, lead: Float = 1, clearance: Float = 0.123) {
        let beat = t * Float(count + 1)
        let step = min(Int(beat), count)
        let fraction = beat - Float(step)
        let stride = distance / Float(count)
        // The pelvis continues forward when support changes. Only the landing foot stops.
        if step == 0 {
            advance = 0.5 * fraction * fraction * stride
        } else if step == count {
            let rest = 1 - fraction
            advance = distance - 0.5 * rest * rest * stride
        } else {
            advance = (beat - 0.5) * stride
        }
        let landing = Float(step) * stride
        let a = Float(max(0, step - 1)) * stride
        let b = Float(min(count, step + 1)) * stride
        let lift = sin(.pi * fraction)
        let swing = SIMD2(a + (b - a) * phase(fraction, 0, 1), clearance * lift * lift)
        let support = SIMD2(landing, 0)
        let leftMoves = step.isMultiple(of: 2) == (lead > 0)
        left = leftMoves ? swing : support
        right = leftMoves ? support : swing
    }
}

enum Carry {
    case free, blanket, pets, leash, cane, offer(Float)
}

extension SceneDrawing {
    mutating func exitRehearsal(_ t: Float) {
        threshold()
        // The small stagger keeps the three paths distinct in the overview.
        for lane: Float in [-1, 0, 1] {
            let helper = lane != 0
            let shirt: SceneTint = helper ? (lane > 0 ? .teal : .clay) : .blue
            let glance = lane * 0.55 * (1 - phase(t, 0, 0.34) + phase(t, 0.72, 1))
            let gait = FootTravel(t, distance: 2.84, lead: helper ? -1 : 1)
            walker(at: [-1.42 - lane * 0.49, 0, lane * 1.02], gait: gait, shirt: shirt, glance: glance)
        }
    }

    mutating func quietCorner(_ t: Float) {
        floorSlab(width: 5.42, depth: 3.42)
        // The gap between the two wall sections marks the exit. The side wall is cut down.
        box([-2.53, 1.295, -1.56], [0.19, 2.59, 0.13], .slate, radius: 0.02)
        box([1.021, 1.295, -1.56], [3.19, 2.59, 0.13], .porcelain, radius: 0.024)
        box([-1.498, 2.527, -1.56], [1.878, 0.137, 0.15], .slate, radius: 0.018)
        box([-1.498, 0.003, -1.447], [1.878, 0.006, 0.27], .amber)
        box([2.555, 0.373, 0], [0.12, 0.746, 3.01], .silver, radius: 0.018)
        // The fabric screen and mat identify the same resting place from every angle.
        for i in 0 ..< 9 {
            box([0.571 + Float(i) * 0.216, 1.295, -1.457], [0.211, 2.47, 0.09], .sage, radius: 0.042)
        }
        box([1.43, 0.002, 0], [1.97, 0.004, 2.325], .fabric)
        for z: Float in [-1.082, 1.082] {
            box([1.43, 0.005, z], [1.93, 0.002, 0.058], .sky)
        }
        let progress = phase(t, 0.04, 0.93)
        let turn = 1 - phase(t, 0, 0.28) + phase(t, 0.73, 1)
        walker(at: [-1.691, 0, 0.536], gait: FootTravel(progress, distance: 2.85),
               shirt: .blue, glance: 0.58 * turn, carry: .blanket)
        walker(at: [-1.234, 0, -0.536], gait: FootTravel(progress, distance: 2.85, lead: -1),
               shirt: .teal, glance: -0.7 * turn)
    }

    mutating func petExit(_ t: Float) {
        threshold()
        let progress = phase(t, 0.123, 1)
        let feet = FootTravel(progress, distance: 2.67)
        let owner = V3(-1.49, 0, 0.263)
        let handle = walker(at: owner, gait: feet, shirt: .teal, glance: 0.64 * (1 - phase(t, 0.14, 0.31)),
                            pitch: 0.18 + 0.51 * (1 - phase(t, 0.13, 0.31)), carry: .pets)
        let approach = phase(t, 0, 0.123)
        let start = V3(-1.31, 0, -0.667)
        let route = FootTravel(approach, distance: 0.433, count: 2, clearance: 0.065)
        let walk = FootTravel(progress, distance: 2.67, count: 12, clearance: 0.066)
        let paws = t < 0.123 ? route : walk
        let offset: Float = t < 0.123 ? 0 : 0.433
        let collar = dog(at: start + V3(offset, 0, 0), gait: paws)
        // The leash follows the two moving anchors. Shorter separation gives the line more slack.
        let slack = sqrt(max(0.001, 1.09 - simd_distance_squared(handle, collar))) * 0.35
        var previous = handle
        for i in 1 ... 8 {
            let a = Float(i) / 8
            let point = handle + (collar - handle) * a - upAxis * (slack * 4 * a * (1 - a))
            rod(previous, point, radius: 0.014, .amber)
            previous = point
        }
    }

    mutating func waterOffer(_ t: Float) {
        floorSlab(width: 4.29, depth: 2.469)
        for x: Float in [-1.633, 1.633] {
            box([x, 1.235, -1.079], [0.925, 2.47, 0.14], .slate, radius: 0.044)
            box([x, 1.17, -0.998], [0.793, 2.34, 0.068], .wood, radius: 0.026)
            ball([x * 0.857, 1.056, -0.923], V3(repeating: 0.085), .brass)
        }
        let offer = phase(t, 0.51, 0.94)
        let stand = FootTravel(0, distance: 0)
        walker(at: [-1.155, 0, -0.119], gait: stand, shirt: .blue, glance: -0.624 * offer,
               pitch: 0.087 + 0.658 * offer, carry: .offer(offer))
        walker(at: [1.13, 0, 0.013], gait: stand, shirt: .teal, facing: -1)
        // The question originates with the speaker. No signal travels back from the neighbour.
        let cue = phase(t, 0, 0.13) - phase(t, 0.42, 0.595)
        group(visible: cue > 0.001) { drawing in
            drawing.question(at: [-0.42, 2.22 + cue * 0.124, 0.013])
        }
        // Leave the water with the speaker. An offer does not imply delivery.
        let jug = V3(-0.475, 0.657, 0.528)
        box([jug.x, 0.185, jug.z], [0.71, 0.37, 0.639], .slate, radius: 0.065)
        contact([jug.x, 0.37, jug.z], width: 0.614, depth: 0.515)
        box(jug, [0.459, 0.574, 0.376], .blue, radius: 0.077)
        for x: Float in [-0.162, 0.008] {
            rod(jug + [x, 0.25, 0], jug + [x, 0.37, 0], radius: 0.032, .blue)
        }
        rod(jug + [-0.162, 0.37, 0], jug + [0.008, 0.37, 0], radius: 0.032, .blue)
        cylinder(jug + [0.137, 0.309, 0], radius: 0.066, height: 0.089, .amber)
        droplet(at: jug + [0, 0, 0.194], tint: .sky)
    }
}

extension SceneDrawing {
    private func facingRotation(_ sign: Float) -> simd_quatf {
        simd_quatf(angle: sign * .pi / 2, axis: upAxis)
    }

    mutating func floorSlab(width: Float, depth: Float) {
        contact([0, -0.16, 0], width: width * 1.21, depth: depth * 1.27)
        box([0, -0.095, 0], [width, 0.13, depth], .graphite, radius: 0.063)
        box([0, -0.033, 0], [width - 0.072, 0.066, depth - 0.072], .silver, radius: 0.032)
    }

    mutating func threshold() {
        floorSlab(width: 5.48, depth: 3.956)
        box([-1.38, 0.001, 0], [2.57, 0.002, 3.771], .wood)
        box([0, 0.002, 0], [0.185, 0.004, 3.575], .brass)
        // Cut the near jamb down to the threshold so it cannot hide the feet.
        box([0, 0.122, 1.758], [0.21, 0.244, 0.21], .slate, radius: 0.023)
        box([0, 1.308, -1.758], [0.21, 2.616, 0.21], .slate, radius: 0.023)
        box([-0.887, 1.234, -1.758], [1.625, 2.468, 0.088], .porcelain, radius: 0.034)
        box([-0.887, 1.746, -1.706], [1.212, 0.994, 0.027], .sky, radius: 0.013)
        rod([-1.465, 1.074, -1.686], [-1.465, 1.074, -1.543], radius: 0.047, .brass)
        rod([-1.465, 1.074, -1.543], [-1.182, 1.074, -1.543], radius: 0.039, .brass)
        for y: Float in [0.375, 2.063] {
            cylinder([-0.112, y, -1.682], radius: 0.041, height: 0.191, .brass)
        }
        for z: Float in [-1.36, 1.36] {
            let point = V3(0.821, 0.005, z)
            for sign: Float in [-1, 1] {
                rod(point, point + [-0.232, 0, 0.169 * sign], radius: 0.021, .teal)
            }
        }
    }

    /// The horizontal half-span lowers the pelvis as the feet separate. Solve each knee
    /// from the two segment lengths. The swing of an arm opposes its leg.
    @discardableResult
    mutating func walker(at origin: V3, gait: FootTravel, shirt: SceneTint, facing: Float = 1,
                         glance: Float = 0, pitch: Float = 0.085, carry: Carry = .free, older: Bool = false) -> V3 {
        let forward = V3(facing, 0, 0)
        let right = V3(0, 0, -facing)
        let orientation = facingRotation(facing)
        let halfSpan = (gait.left.x - gait.right.x) / 2
        let sway = (gait.right.y - gait.left.y) * 0.37
        let pelvis = origin + forward * gait.advance + right * sway + upAxis * (1.203 - 0.52 * halfSpan * halfSpan)
        let chest = pelvis + upAxis * 0.64 + forward * 0.032
        let head = chest + upAxis * 0.298 + forward * 0.026
        let gaze = simd_quatf(angle: glance, axis: upAxis) * orientation
        face(at: head, look: gaze * simd_quatf(angle: pitch, axis: [1, 0, 0]), tiedHair: shirt == .teal, grayHair: older)
        rod(chest, head, radius: 0.09, .skin)
        ball(pelvis - upAxis * 0.025, [0.52, 0.265, 0.356], .graphite, rotation: orientation)
        let tilt = orientation * simd_quatf(angle: 0.05, axis: [1, 0, 0])
        turned(pelvis + [facing * 0.017, 0.355, 0], [AdultFigure.jacket, 0.779, 0.422], .jacket, shirt, rotation: tilt)
        turned(pelvis + upAxis * 0.042, [0.55, 0.069, 0.373], .knuckle, .fabric, rotation: tilt)
        turned(chest + upAxis * 0.093, [0.279, 0.088, 0.258], .knuckle, .ink, rotation: tilt)
        rod(pelvis + forward * 0.187 + upAxis * 0.071, chest + forward * 0.207, radius: 0.012, .ink)

        var lead = V3.zero
        for side: Float in [-1, 1] {
            let outside = right * side
            let foot = side > 0 ? gait.left : gait.right
            let ankle = origin + forward * foot.x + upAxis * (0.11 + foot.y) + outside * 0.156
            walkingLeg(hip: pelvis + outside * 0.146, ankle: ankle, forward: forward, facing: orientation,
                       ground: origin.y, lift: foot.y)
            let shoulder = chest + outside * AdultFigure.shoulder
            let swing = -halfSpan * side
            var upper = swing - 0.064
            var lower = swing + 0.237
            var spread: Float = 0
            var open: Float = 0
            var grip = false
            switch carry {
            case .free: break
            case .blanket:
                upper = 0.25
                lower = .pi / 2
                open = 1
            case .pets:
                grip = true
                upper = side < 0 ? -0.017 : 0.168
                lower = side < 0 ? 0.122 : 0.866
                // Move the carrying arm out until the inner wall clears the moving knee.
                spread = side < 0 ? 0.902 : 0.242
            case .leash, .cane:
                if side > 0 {
                    grip = true
                    upper = 0.18
                    lower = 0.92
                    spread = 0.21
                }
            case .offer(let fraction):
                if side < 0 {
                    upper += 0.684 * fraction
                    lower += 0.966 * fraction
                    spread = 0.42 * fraction
                    open = fraction
                }
            }
            let arm = forward * sin(upper) - upAxis * cos(upper)
            let elbow = shoulder + (arm * cos(spread) + outside * sin(spread)) * AdultFigure.upperArm
            let along = forward * sin(lower) - upAxis * cos(lower)
            let wrist = elbow + along * AdultFigure.forearm
            let upward = forward * cos(lower) + upAxis * sin(lower)
            let palm = simd_normalize(upward * open - outside * (1 - open))
            ball(shoulder, V3(repeating: 0.182), shirt)
            limb(shoulder, elbow, width: AdultFigure.sleeve, overlap: 0.121, profile: .sleeve, tint: shirt)
            let cuff = elbow - simd_normalize(elbow - shoulder) * 0.043
            rod(cuff, elbow, radius: 0.075, .fabric)
            ball(elbow, V3(repeating: AdultFigure.elbow), .skin)
            limb(elbow, wrist, width: AdultFigure.forearmWidth, overlap: 0.045, profile: .forearm, tint: .skin)
            ball(wrist, V3(repeating: 0.088), .skin)
            let hand = grip ? -upAxis : along
            fingers(wrist: wrist, forward: hand, palm: palm, side: side, flex: grip ? 1 : 0.19 * (1 - open))
            if grip {
                let handle = wrist + hand * 0.119 + palm * 0.038
                rod(handle - forward * 0.118, handle + forward * 0.118, radius: 0.023, .ink)
                if side < 0 {
                    carrier(handle)
                } else if case .cane = carry {
                    let foot = V3(handle.x, 0.029, handle.z)
                    rod(handle, foot, radius: 0.027, .brass)
                    cylinder(foot, radius: 0.046, height: 0.058, .rubber)
                } else {
                    lead = handle + forward * 0.118
                }
            }
        }
        if case .blanket = carry {
            let fold = chest + forward * 0.43 - upAxis * 0.29
            for i in 0 ... 2 {
                let layer = fold + upAxis * (0.094 * Float(i))
                box(layer, [0.42, 0.103, 0.73], i == 1 ? .gold : .amber, radius: 0.05)
                box(layer + forward * 0.128, [0.055, 0.106, 0.731], .porcelain, radius: 0.023)
            }
        }
        return lead
    }

    private mutating func walkingLeg(hip: V3, ankle: V3, forward: V3, facing: simd_quatf,
                                     ground: Float, lift: Float) {
        let length = simd_distance(hip, ankle)
        let axis = (ankle - hip) / length
        let distance = (0.57 * 0.57 - 0.553 * 0.553 + length * length) / (2 * length)
        let bend = simd_normalize(forward - axis * simd_dot(forward, axis))
        let knee = hip + axis * distance + bend * sqrt(max(0, 0.57 * 0.57 - distance * distance))
        limb(hip, knee, width: 0.269, overlap: 0.15, profile: .trousers, tint: .graphite)
        limb(knee, ankle, width: 0.207, overlap: 0.082, profile: .shin, tint: .slate)
        ball(knee, V3(repeating: 0.201), .graphite)
        let sole = ankle + forward * 0.085 - upAxis * 0.078
        contact([sole.x, ground + 0.005, sole.z], width: 0.558, depth: 0.268, strength: 0.56 - lift * 2.8)
        let shoe = facing * simd_quatf(angle: .pi / 2, axis: [1, 0, 0])
        turned(sole, [0.181, 0.398, 0.058], .outsole, .rubber, rotation: shoe)
        turned(sole + upAxis * 0.064, [0.185, 0.391, 0.129], .shoe, .fabric, rotation: shoe)
        ball(ankle + forward * 0.022, [0.218, 0.157, 0.165], .fabric)
    }

    private mutating func carrier(_ handle: V3) {
        let center = handle - upAxis * 0.427
        for sign: Float in [-1, 1] {
            let post = handle + [sign * 0.105, 0, 0]
            rod(post, post - upAxis * 0.158, radius: 0.021, .ink)
        }
        contact([center.x, 0.006, center.z], width: 1.086, depth: 0.714, strength: 0.22)
        box(center, [0.85, 0.52, 0.49], .porcelain, radius: 0.102)
        box(center + [0, 0.21, 0], [0.866, 0.133, 0.496], .blue, radius: 0.063)
        box(center - [0, 0.211, 0], [0.862, 0.127, 0.493], .fabric, radius: 0.06)
        for sign: Float in [-1, 1] {
            box(center + [0, 0, 0.24 * sign], [0.704, 0.322, 0.021], .ink, radius: 0.01)
            for column in -2 ... 2 {
                box(center + [0.43 * sign, 0, 0.069 * Float(column)], [0.016, 0.211, 0.032], .slate, radius: 0.007)
            }
        }
        let cat = center + [0.063, -0.024, 0.225]
        ball(cat, [0.26, 0.216, 0.143], .clay)
        for side: Float in [-1, 1] {
            let lean = simd_quatf(angle: -side * 0.312, axis: [0, 0, 1])
            turned(cat + [0.085 * side, 0.092, 0.021], [0.107, 0.131, 0.071], .earTip, .clay, rotation: lean)
            ball(cat + [0.052 * side, 0.014, 0.066], [0.033, 0.043, 0.018], .ink)
            ball(cat + [0.023 * side, -0.04, 0.064], [0.068, 0.049, 0.035], .sand)
        }
        ball(cat + [0, -0.024, 0.082], [0.029, 0.02, 0.021], .ink)
        for column: Float in [-0.283, -0.179, -0.079, 0.203, 0.289] {
            rod(center + [column, -0.157, 0.263], center + [column, 0.157, 0.263], radius: 0.011, .silver)
        }
    }

    /// Opposite paws share a gait phase. The elbow bends back and the hind knee bends forwards.
    mutating func dog(at origin: V3, gait: FootTravel, stands: Bool = true) -> V3 {
        let body = origin + V3(gait.advance, 0.474, 0)
        ball(body, [0.843, 0.379, 0.332], .sand)
        let tail = body + [-0.349, 0.04, 0]
        let end = tail + V3(-0.286, 0.228, (gait.left.x - gait.right.x) * 0.252)
        limb(tail, end, width: 0.112, overlap: 0.064, profile: .forearm, tint: .clay)
        for front: Float in [-1, 1] {
            for side: Float in [-1, 1] {
                let offset = V3(front * 0.261, 0, side * 0.107)
                let root = body + offset
                let travel = front * side > 0 ? gait.left : gait.right
                let paw = origin + offset + V3(travel.x, 0.051 + travel.y, 0)
                let axis = simd_normalize(paw - root)
                let bend = V3(axis.y, -axis.x, 0)
                let height = sqrt(max(0, 0.251 * 0.251 - simd_distance_squared(paw, root) * 0.25))
                let joint = (root + paw) / 2 + bend * (height * front)
                limb(root, joint, width: 0.132, overlap: 0.07, profile: .forearm, tint: .sand)
                ball(joint, V3(repeating: 0.096), .sand)
                limb(joint, paw, width: 0.091, overlap: 0.042, profile: .shin, tint: .sand)
                ball(paw + [0.022, 0, 0], [0.154, 0.094, 0.105], .clay)
                if stands { contact([paw.x, 0.005, paw.z], width: 0.289, depth: 0.205, strength: 0.48 - travel.y * 3) }
            }
        }
        let head = body + [0.396, 0.267, 0]
        ball(body + [0.289, 0.116, 0], [0.305, 0.404, 0.286], .sand)
        let collar = body + [0.312, 0.159, 0]
        let angle = simd_quatf(angle: -0.53, axis: [0, 0, 1])
        cylinder(collar, radius: 0.176, height: 0.064, .blue, rotation: angle)
        ball(head, [0.37, 0.376, 0.35], .sand)
        ball(head + [0.161, -0.051, 0], [0.224, 0.156, 0.192], .bone)
        ball(head + [0.257, -0.02, 0], [0.078, 0.065, 0.09], .ink)
        for side: Float in [-1, 1] {
            ball(head + [0.141, 0.046, side * 0.089], V3(repeating: 0.04), .ink)
            ball(head + [-0.066, 0.017, side * 0.149], [0.149, 0.255, 0.081], .leather, rotation: angle)
        }
        return collar + [-0.121, 0.073, 0.089]
    }

    private mutating func droplet(at p: V3, tint: SceneTint) {
        turned(p, [0.166, 0.237, 0.044], .dropMark, tint)
    }

    mutating func question(at p: V3, water: Bool = true) {
        box(p, [0.708, 0.42, 0.097], .porcelain, radius: 0.048)
        let angle = simd_quatf(angle: 0.73, axis: [0, 0, 1])
        box(p + [-0.238, -0.192, 0], [0.148, 0.152, 0.076], .porcelain, radius: 0.027, rotation: angle)
        if water { droplet(at: p + [-0.133, 0, 0.054], tint: .blue) }
        let arc = p + [water ? 0.112 : 0, 0.06, 0.064]
        var last = arc - [0.073, 0, 0]
        for i in 1 ... 12 {
            let a = Float(i) * .pi / 8
            let point = arc + V3(-0.073 * cos(a), 0.073 * sin(a), 0)
            rod(last, point, radius: 0.021, .ink)
            last = point
        }
        rod(last, arc - [0, 0.122, 0], radius: 0.021, .ink)
        ball(arc - [0, 0.188, 0], V3(repeating: 0.051), .ink)
    }
}

private extension SceneProfile {
    static let earTip = SceneProfile([[0, 0.98], [0.27, 1], [0.83, 0.341], [1, 0.071]])
    static let dropMark = SceneProfile([
        [0, 0.13], [0.035, 0.48], [0.14, 0.831], [0.316, 1], [0.479, 0.909], [0.8, 0.414], [1, 0.058],
    ])
}
