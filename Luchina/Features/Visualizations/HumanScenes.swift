import Foundation
import simd

// The profiles run from the first joint to the next. Dimensions belong to the pose.
extension SceneProfile {
    static let palm = SceneProfile([
        [0, 0.58], [0.11, 0.65], [0.24, 0.75], [0.43, 0.91], [0.64, 0.99],
        [0.81, 1], [0.9, 0.97], [0.96, 0.77], [1, 0.24],
    ])
    static let knuckle = SceneProfile([
        [0, 0.15], [0.06, 0.64], [0.16, 0.91], [0.25, 1], [0.75, 1], [0.84, 0.91], [0.94, 0.64], [1, 0.15],
    ])
    static let face = SceneProfile([
        [0, 0.16], [0.04, 0.5], [0.16, 0.74], [0.3, 0.91], [0.46, 0.98],
        [0.65, 1], [0.76, 0.97], [0.87, 0.85], [0.95, 0.59], [1, 0.14],
    ])
    static let faceSize: V3 = [0.289, 0.362, 0.345]
    static let hair = SceneProfile([
        [0, 0.59], [0.1, 0.88], [0.28, 0.99], [0.48, 1], [0.72, 0.89], [0.9, 0.62], [1, 0.14],
    ])
    static let jacket = SceneProfile([
        [0, 0.72], [0.05, 0.81], [0.14, 0.85], [0.29, 0.79], [0.43, 0.81], [0.65, 0.94],
        [0.77, 0.99], [0.86, 1], [0.91, 0.95], [0.95, 0.74], [1, 0.36],
    ])
    static let sleeve = SceneProfile([
        [0, 0.25], [0.05, 0.7], [0.14, 0.97], [0.28, 1], [0.47, 0.91], [0.66, 0.87],
        [0.82, 0.74], [0.88, 0.8], [0.96, 0.76], [1, 0.6],
    ])
    static let forearm = SceneProfile([
        [0, 0.73], [0.08, 0.92], [0.22, 1], [0.38, 0.94], [0.53, 0.82], [0.83, 0.62], [1, 0.56],
    ])
    static let trousers = SceneProfile([
        [0, 0.49], [0.08, 0.88], [0.2, 1], [0.37, 0.98], [0.61, 0.86], [0.83, 0.67], [0.94, 0.71], [1, 0.62],
    ])
    static let shin = SceneProfile([
        [0, 0.81], [0.11, 0.94], [0.25, 1], [0.4, 0.96], [0.76, 0.7], [0.87, 0.67], [0.94, 0.76], [1, 0.73],
    ])
    static let shoe = SceneProfile([
        [0, 0.45], [0.06, 0.85], [0.2, 0.94], [0.42, 0.89], [0.68, 1], [0.85, 0.97], [0.95, 0.77], [1, 0.21],
    ])
    static let outsole = SceneProfile([
        [0, 0.48], [0.05, 0.81], [0.14, 1], [0.26, 1], [0.43, 0.88],
        [0.64, 1], [0.84, 1], [0.95, 0.86], [1, 0.38],
    ])
}

/// Ease a single movement within a pose sequence. Pause outside its interval.
func phase(_ t: Float, _ start: Float, _ end: Float) -> Float {
    let x = max(0, min(1, (t - start) / (end - start)))
    return x * x * (3 - 2 * x)
}

private let vertical = V3(0, 1, 0)

// These studies of joint motion and contact give no first aid instructions.
extension SceneDrawing {
    // A shaft flares at both ends. The fingertip narrows from its final joint to the nail.
    private static let handBone = SceneProfile([
        [0, 0.72], [0.06, 0.96], [0.12, 0.92], [0.24, 0.69], [0.45, 0.57],
        [0.67, 0.56], [0.8, 0.66], [0.9, 0.95], [0.95, 1], [1, 0.77],
    ])
    private static let fingerSurface = SceneProfile([
        [0, 0.96], [0.06, 0.97], [0.15, 0.95], [0.29, 0.99], [0.43, 1],
        [0.64, 0.94], [0.8, 0.89], [0.92, 0.91], [1, 0.9],
    ])
    private static let fingertip = SceneProfile([
        [0, 0.96], [0.09, 0.97], [0.22, 0.94], [0.48, 0.96], [0.66, 0.95],
        [0.83, 0.91], [0.95, 0.86], [1, 0.84],
    ])

    /// Both views use the same chain from the wrist to each fingertip.
    mutating func hand(_ t: Float) {
        contact([0, -0.004, 0], width: 1.76, depth: 1.76)
        cylinder([0, 0.045, 0], radius: 0.66, height: 0.09, .slate)
        cylinder([0, 0.098, 0], radius: 0.635, height: 0.016, .brass)
        cylinder([0, 0.126, 0], radius: 0.594, height: 0.04, .aluminum)
        contact([0, 0.147, 0], width: 0.99, depth: 0.72)
        turned([0, 0.322, 0], [0.761, 0.38, 0.489], .forearm, .blue)
        turned([0, 0.47, 0], [0.711, 0.156, 0.431], .knuckle, .fabric)
        let cup = phase(t, 0, 0.54)
        if showsJoints {
            wristBones()
        } else {
            turned([0, 0.995, 0], [1.036, 1.09, 0.376], .palm, .skin)
            let mound = simd_quatf(angle: 0.44 - 0.29 * phase(t, 0.53, 0.94), axis: [0, 0, 1])
            ball([-0.21, 0.901, 0.054 + 0.041 * cup], [0.468, 0.731, 0.302], .skin, rotation: mound)
            ball([0.266, 0.962, 0.042 + 0.037 * cup], [0.39, 0.789, 0.246], .skin,
                 rotation: simd_quatf(angle: -0.21 + 0.12 * cup, axis: [0, 0, 1]))
        }

        // Each knuckle has a different height, spread and delay. The little finger moves first.
        let fingers: [(V3, V3, Float, Float)] = [
            ([-0.358, 1.46, 0.035], [0.45, 0.29, 0.22], -0.14, 0.112),
            ([-0.115, 1.49, 0.035], [0.48, 0.33, 0.23], -0.035, 0.116),
            ([0.13, 1.46, 0.035], [0.446, 0.31, 0.215], 0.065, 0.109),
            ([0.352, 1.38, 0.035], [0.35, 0.227, 0.176], 0.21, 0.092),
        ]
        for (i, finger) in fingers.enumerated() {
            let (anchor, lengths, spread, radius) = finger
            // The two outer knuckles roll towards the thumb. Keep the index side stable.
            let roll = Float(max(0, i - 1)) * 0.5 * cup
            let base = V3(anchor.x * 0.58, 0.713, -0.027)
            let shaft = anchor - base
            let direction = simd_normalize(shaft + V3(-0.024, 0, 0.066) * roll)
            let root = base + direction * simd_length(shaft)
            if showsJoints {
                let frame = simd_quatf(from: vertical, to: direction)
                handLink(base, root, radius: radius * 0.58, frame: frame, metacarpal: true)
            } else {
                // The ridges on the back and the pads on the palm move with the knuckles.
                let ridge = base - V3(0, 0, 0.082)
                let joint = root - V3(0, 0.037, 0.115)
                let tilt = simd_quatf(from: vertical, to: simd_normalize(joint - ridge))
                ball((ridge + joint) / 2, [0.132, simd_distance(ridge, joint) + 0.117, 0.144],
                     .skin, rotation: tilt)
                ball(root + V3(0, -0.091, 0.031), [radius * 2.25, 0.344, 0.206], .skin, rotation: tilt)
            }
            let time = t - 0.038 * Float(3 - i)
            let baseAngle = 1.35 * phase(time, 0, 0.55)
            let middle = baseAngle + 1.71 * phase(time, 0.035, 0.56)
            let end = middle + 1.03 * phase(time, 0.09, 0.61)
            let side = spread * (1 - 0.86 * phase(time, 0, 0.51))
            var start = root
            for (j, angle) in [baseAngle, middle, end].enumerated() {
                let axis = V3(sin(side) * cos(angle), cos(side) * cos(angle), sin(angle))
                let next = start + axis * lengths[j]
                let dorsal = V3(sin(side) * sin(angle), cos(side) * sin(angle), -cos(angle))
                segment(start, next, radius * (1 - 0.076 * Float(j)), dorsal: dorsal, tip: j == 2)
                start = next
            }
        }

        // Move the thumb clear of the fingertips before adduction.
        let lift = phase(t, 0, 0.54)
        let fold = phase(t, 0.58, 0.94)
        let clearance = V3(0, 0, 0.11 * sin(.pi * fold))
        let thumb: [(V3, V3, V3)] = [
            ([-0.86, 0.47, 0.08], [-0.60, 0.48, 0.65], [-0.36, 0.50, 0.80]),
            ([-0.5, 0.85, 0.14], [-0.22, 0.65, 0.74], [0.64, 0.43, 0.69]),
            ([-0.22, 0.97, 0.1], [0.14, 0.72, 0.68], [0.97, 0.15, 0.095]),
        ]
        // The thumb has one mobile metacarpal and only two phalanges.
        var start = V3(-0.31, 0.67, 0.03)
        let lengths: V3 = [0.47, 0.34, 0.26]
        for (i, pose) in thumb.enumerated() {
            let (open, raised, closed) = pose
            let axis = simd_normalize(open + (raised - open) * lift + (closed - raised) * fold + clearance)
            let next = start + axis * lengths[i]
            let dorsal = V3(-1 + fold, 0, 0.2 + fold)
            segment(start, next, 0.144 - Float(i) * 0.012, dorsal: dorsal, tip: i == 2, metacarpal: i == 0)
            if !showsJoints && i == 0 {
                // The web spans the thumb and index. It folds towards the palm during opposition.
                let thumbSide = start + (next - start) * 0.83
                let indexSide = V3(-0.312, 1.27, 0.01)
                let web = indexSide - thumbSide
                let tilt = simd_quatf(from: vertical, to: simd_normalize(web))
                ball((thumbSide + indexSide) / 2, [0.292, simd_length(web) + 0.145, 0.183],
                     .skin, rotation: tilt)
            }
            start = next
        }
    }

    private mutating func wristBones() {
        // Two schematic rows. The small pisiform lies on the palm side of the triquetrum.
        let carpals: [(V3, V3, Float)] = [
            ([-0.179, 0.57, -0.018], [0.231, 0.158, 0.188], 0.42),
            ([0.003, 0.543, -0.039], [0.175, 0.151, 0.206], -0.06),
            ([0.161, 0.567, -0.046], [0.17, 0.15, 0.164], -0.29),
            ([0.189, 0.572, 0.057], [0.121, 0.113, 0.112], 0),
            ([-0.25, 0.657, 0.018], [0.167, 0.156, 0.192], 0.27),
            ([-0.13, 0.682, -0.043], [0.129, 0.131, 0.163], 0.18),
            ([0.003, 0.657, -0.037], [0.175, 0.196, 0.207], 0.06),
            ([0.162, 0.679, -0.017], [0.201, 0.157, 0.184], -0.18),
        ]
        for (center, size, angle) in carpals {
            ball(center, size, .bone, rotation: simd_quatf(angle: angle, axis: [0, 0, 1]))
        }
    }

    private mutating func handLink(_ base: V3, _ end: V3, radius: Float, frame: simd_quatf, metacarpal: Bool) {
        turned((base + end) / 2, [radius * 2, simd_distance(base, end), radius * 1.74],
               Self.handBone, .bone, rotation: frame)
        let diameter = radius * (metacarpal ? 2.06 : 2.47)
        ball(base, V3(repeating: diameter), metacarpal ? .teal : .amber)
    }

    private mutating func segment(_ base: V3, _ end: V3, _ radius: Float, dorsal: V3,
                                  tip: Bool, metacarpal: Bool = false) {
        let length = simd_distance(base, end)
        let axis = (end - base) / length
        let x = simd_normalize(simd_cross(axis, dorsal))
        let z = simd_cross(x, axis)
        let frame = simd_quatf(simd_float3x3(columns: (x, axis, z)))
        if showsJoints {
            handLink(base, end, radius: radius * 0.55, frame: frame, metacarpal: metacarpal)
            return
        }
        // Keep the broad side of each joint and the nail in the same rotating frame.
        ball(base, V3(1.97, 1.91, 1.83) * radius, .skin, rotation: frame)
        turned((base + end) / 2, [2 * radius, length, 1.86 * radius],
               tip ? Self.fingertip : Self.fingerSurface, .skin, rotation: frame)
        guard tip else { return }
        ball(end, V3(1.68, 1.45, 1.56) * radius, .skin, rotation: frame)
        let pad = end - axis * (length * 0.16) - z * (radius * 0.44)
        ball(pad, [radius * 1.54, length * 0.89, radius * 1.04], .skin, rotation: frame)
        let nail = end - axis * (length * 0.23) + z * (radius * 0.814)
        let slope = frame * simd_quatf(angle: -0.088, axis: [1, 0, 0])
        ball(nail, [radius * 1.31, length * 0.78, radius * 0.246], .nail, rotation: slope)
    }

    mutating func body(_ t: Float) {
        contact([0, -0.004, 0], width: 2.4, depth: 2.4)
        cylinder([0, 0.035, 0], radius: 0.99, height: 0.07, .slate)
        cylinder([0, 0.08, 0], radius: 0.937, height: 0.02, .aluminum)
        // The hips start back before the knees advance. The arms lead the final weight shift.
        let sit = phase(t, 0, 0.94)
        let extend = phase(t, 0.025, 0.78)
        let actor = Mannequin(x: 0, yaw: 0, shirt: .blue,
                             shin: 0.04 + 0.5 * phase(t, 0.1, 0.96), thigh: 0.11 + 0.97 * sit,
                             lean: 0.025 + 0.33 * extend, gaze: 0.08 + 0.125 * (extend - sit))
        person(actor, reach: extend)
    }

    /// The receiver approaches from below, closes the fingers, then takes the weight.
    mutating func pair(_ t: Float) {
        contact([0, -0.004, 0], width: 4, depth: 1.76)
        box([0, 0.04, 0], [3.57, 0.08, 1.43], .slate, radius: 0.039)
        box([0, 0.08, 0], [3.49, 0.02, 1.365], .aluminum, radius: 0.009)
        let offer = phase(t, 0.02, 0.35)
        let receive = phase(t, 0.65, 0.98)
        // The case settles while both grips are closed. Carry both sets of wrists with it.
        let share = phase(t, 0.45, 0.55)
        let lift = 0.105 * (offer - receive) - 0.034 * share * (1 - receive)
        let center = V3(0.29 * (offer + receive - 1), 1.47 + lift, 0)
        contact([center.x, 0.091, 0], width: 1.04, depth: 1.15, strength: 0.18 - 0.55 * lift)
        carryCase(center)
        for side: Float in [-1, 1] {
            let local = side < 0 ? 1 - t : t
            let reach = phase(local, 0.02, 0.34)
            let grasp = phase(local, 0.34, 0.45)
            let balance = phase(local, 0, 0.385) - 0.63 * phase(local, 0.64, 1)
            let actor = Mannequin(x: side * 1.065, yaw: -side * .pi / 2, shirt: side < 0 ? .blue : .teal,
                                 shin: 0.056 + 0.117 * balance, thigh: 0.147 + 0.062 * balance,
                                 lean: 0.02 + 0.145 * balance, gaze: 0.185 + 0.25 * balance)
            let rail = center + V3(side * 0.34, 0, 0)
            let rest = V3(side * 0.868, 1.2, 0)
            let grip = rest + (rail - rest) * reach - vertical * (0.03 * sin(.pi * reach))
            person(actor, reach: reach, grip: grip, grasp: grasp)
        }
    }

    private mutating func carryCase(_ p: V3) {
        box(p, [0.43, 0.32, 0.68], .amber, radius: 0.046)
        box(p + [0, 0.112, 0], [0.439, 0.031, 0.692], .rubber, radius: 0.015)
        box(p + [0, 0.154, 0], [0.435, 0.067, 0.687], .gold, radius: 0.033)
        for side: Float in [-1, 1] {
            let rail = p + V3(side * 0.34, 0, 0)
            rod(rail - [0, 0, 0.386], rail + [0, 0, 0.386], radius: 0.023, .rubber)
            for end: Float in [-1, 1] {
                // Cap each handle beyond the four fingers. The exposed rail shows where to hold.
                let a = rail + V3(0, 0, end * 0.37)
                rod(a, a + V3(0, 0, end * 0.026), radius: 0.034, .brass)
                let inset = p + V3(side * 0.17, -0.059, end * 0.337)
                box(inset, [0.076, 0.178, 0.024], .graphite, radius: 0.011)
            }
            for z: Float in [-0.16, 0.16] {
                let post = rail + V3(0, 0, z)
                rod(post, post - V3(side * 0.135, 0, 0), radius: 0.02, .aluminum)
                ball(post, [0.052, 0.052, 0.052], .rubber)
                box(p + [side * 0.125, 0.109, z.sign == .minus ? -0.347 : 0.347], [0.065, 0.098, 0.024],
                    .graphite, radius: 0.009)
            }
            for i in 0 ... 2 {
                box(p + [side * 0.148, 0.19, Float(i - 1) * 0.17], [0.063, 0.012, 0.126], .amber, radius: 0.006)
            }
        }
    }
}

/// Shared arm and trunk sizes for the adult models, in scene units. The standing figure is 2.36 units tall.
/// The shoulder span and upper arm agree with two adult body models, Anny and MHR. The widths include clothing.
enum AdultFigure {
    static let shoulder: Float = 0.245
    static let upperArm: Float = 0.36
    static let forearm: Float = 0.37
    static let reach = upperArm + forearm
    /// The shoulder blade can carry the joint this far towards a distant hand.
    static let girdle: Float = 0.06
    static let jacket: Float = 0.57
    static let sleeve: Float = 0.185
    static let forearmWidth: Float = 0.125
    static let elbow: Float = 0.132
}

/// Derive the pelvis and shoulders from planted feet. The gaze has its own pitch.
struct Mannequin {
    let yaw: Float
    let shirt: SceneTint
    let facing, torso, look: simd_quatf
    let ankle, knee, hip, chest: V3
    var forward: V3 { facing.act([0, 0, 1]) }
    var right: V3 { facing.act([1, 0, 0]) }

    func shoulder(side: Float, reach: Float) -> V3 {
        chest + right * (side * AdultFigure.shoulder) + forward * (0.028 * reach) + vertical * (0.018 * reach)
    }

    init(x: Float, yaw: Float, shirt: SceneTint, shin: Float, thigh: Float, lean: Float, gaze: Float,
         floorY: Float = 0.09) {
        self.yaw = yaw
        self.shirt = shirt
        facing = simd_quatf(angle: yaw, axis: vertical)
        torso = facing * simd_quatf(angle: lean, axis: [1, 0, 0])
        look = facing * simd_quatf(angle: gaze, axis: [1, 0, 0])
        let front = facing.act([0, 0, 1])
        ankle = [x, floorY + 0.109, 0]
        knee = ankle + (front * sin(shin) + vertical * cos(shin)) * 0.553
        hip = knee + (vertical * cos(thigh) - front * sin(thigh)) * 0.57
        chest = hip + torso.act([0, 0.64, 0])
    }
}

extension SceneDrawing {
    mutating func person(_ actor: Mannequin, reach: Float, grip: V3? = nil, grasp: Float = 0) {
        let up = actor.torso.act(vertical)
        let collar = actor.chest + up * 0.1
        let head = collar + up * 0.046 + vertical * 0.164
        face(at: head, look: actor.look, tiedHair: actor.shirt == .teal)
        if showsJoints {
            trunkJoints(actor, reach: reach, head: head)
        } else {
            rod(collar - up * 0.04, head, radius: 0.085, .skin)
            jacket(actor)
            let pelvis = simd_slerp(actor.facing, actor.torso, 0.45)
            ball(actor.hip - up * 0.025, [0.516, 0.296, 0.358], .graphite, rotation: pelvis)
            turned(actor.hip, [0.52, 0.065, 0.363], .knuckle, .ink, rotation: pelvis)
        }
        for side: Float in [-1, 1] {
            leg(actor, side: side)
            arm(actor, side: side, reach: reach, grip: grip, grasp: grasp)
        }
    }

    // Follow the front of the jacket. The hem and the zip show the tilt of the trunk.
    mutating func jacket(_ actor: Mannequin) {
        func point(_ y: Float, _ z: Float = 0) -> V3 {
            actor.hip + actor.torso.act([0, y, z])
        }
        turned(point(0.351), [AdultFigure.jacket, 0.773, 0.419], .jacket, actor.shirt, rotation: actor.torso)
        turned(point(0.724), [0.275, 0.072, 0.259], .knuckle, .graphite, rotation: actor.torso)
        turned(point(0.75), [0.236, 0.035, 0.218], .knuckle, actor.shirt, rotation: actor.torso)
        for sign: Float in [-1, 1] {
            let crest = point(0.69, 0.037) + actor.right * (sign * 0.142)
            let shoulder = point(0.617, 0.055) + actor.right * (sign * 0.226)
            rod(crest, shoulder, radius: 0.015, .fabric)
        }
        turned(point(0.053), [0.545, 0.069, 0.365], .knuckle, .fabric, rotation: actor.torso)
        let waist = point(0.198, 0.165)
        let ribs = point(0.305, 0.171)
        let chest = point(0.492, 0.203)
        rod(point(0.055, 0.18), waist, radius: 0.011, .graphite)
        rod(waist, ribs, radius: 0.011, .graphite)
        rod(ribs, chest, radius: 0.011, .graphite)
        rod(chest, point(0.636, 0.21), radius: 0.011, .graphite)
        box(point(0.569, 0.217), [0.035, 0.074, 0.026], .brass, radius: 0.012, rotation: actor.torso)
    }

    mutating func face(at head: V3, look: simd_quatf, tiedHair: Bool, closedEyes: Bool = false,
                       grayHair: Bool = false, customExpression: Bool = false, onePiece: Bool = false) {
        func point(_ offset: V3) -> V3 { head + look.act(offset) }
        if onePiece {
            wholeFace(head, rotation: look)
        } else {
            turned(head, SceneProfile.faceSize, .face, .skin, rotation: look)
        }
        let hair: SceneTint = grayHair ? .grayHair : (tiedHair ? .leather : .ink)
        let tilt = look * simd_quatf(angle: -0.62, axis: [1, 0, 0])
        turned(point([0, 0.078, -0.04]), [0.307, 0.251, 0.363], .hair, hair, rotation: tilt)
        if tiedHair {
            ball(point([0, 0.108, -0.178]), [0.17, 0.162, 0.154], hair, rotation: look)
            ball(point([0, 0.094, -0.142]), [0.179, 0.112, 0.115], .teal, rotation: look)
        } else {
            let part = look * simd_quatf(angle: 0.25, axis: [0, 0, 1])
            ball(point([-0.027, 0.109, 0.098]), [0.224, 0.111, 0.115], hair, rotation: part)
        }
        for side: Float in [-1, 1] {
            ball(point([side * 0.141, -0.013, 0]), [0.05, 0.082, 0.052], .skin, rotation: look)
            ball(point([side * 0.16, -0.01, 0.004]), [0.015, 0.044, 0.03], .clay, rotation: look)
            ball(point([side * 0.134, 0.045, 0.038]), [0.038, 0.108, 0.071], hair, rotation: tilt)
            let brow = look * simd_quatf(angle: -side * 0.17, axis: [0, 0, 1])
            ball(point([side * 0.054, 0.042, 0.155]), [0.051, 0.013, 0.014], hair, rotation: brow)
            if !customExpression {
                let eye = point([side * 0.055, 0.008, 0.158])
                // A comparison can change the expression without replacing the face mesh.
                group(visible: closedEyes) { draw in
                    draw.ball(eye, [0.045, 0.009, 0.014], .leather, rotation: look)
                }
                group(visible: !closedEyes) { draw in
                    draw.ball(eye, [0.028, 0.031, 0.016], .ink, rotation: look)
                    draw.ball(eye + look.act([-0.004, 0.006, 0.007]), V3(repeating: 0.008), .porcelain)
                }
            }
            if !onePiece { ball(point([side * 0.067, -0.037, 0.127]), [0.097, 0.084, 0.066], .skin, rotation: look) }
        }
        if !onePiece {
            let bridge = look * simd_quatf(angle: -0.32, axis: [1, 0, 0])
            ball(point([0, -0.006, 0.165]), [0.032, 0.079, 0.041], .skin, rotation: bridge)
            ball(point([0, -0.033, 0.174]), [0.048, 0.034, 0.046], .skin, rotation: look)
        }
        if !customExpression {
            ball(point([0, -0.077, onePiece ? 0.155 : 0.152]), [0.059, 0.01, 0.011], .leather, rotation: look)
        }
        if onePiece { return }
        ball(point([0, -0.123, 0.101]), [0.124, 0.08, 0.08], .skin, rotation: look)
    }

    mutating func leg(_ actor: Mannequin, side: Float) {
        let outward = actor.right * side
        let hip = actor.hip + outward * 0.146
        let knee = actor.knee + outward * 0.19
        let ankle = actor.ankle + outward * 0.19
        let sole = ankle + actor.forward * 0.089 - vertical * 0.08
        contact(sole - vertical * 0.028, width: 0.29, depth: 0.55, strength: 0.52, yaw: actor.yaw)
        let shoe = actor.facing * simd_quatf(angle: .pi / 2, axis: [1, 0, 0])
        turned(sole, [0.181, 0.398, 0.058], .outsole, .rubber, rotation: shoe)
        if showsJoints {
            legJoints(hip: hip, knee: knee, ankle: ankle, outward: outward, forward: actor.forward)
            return
        }
        limb(hip, knee, width: 0.269, overlap: 0.151, profile: .trousers, tint: .graphite)
        limb(knee, ankle, width: 0.207, overlap: 0.081, profile: .shin, tint: .slate)
        ball(knee, V3(repeating: 0.197), .graphite)
        // The knee panel follows the angle between the two rigid links.
        let up = simd_normalize(actor.hip - actor.ankle)
        let front = simd_cross(actor.right, up)
        let panel = simd_quatf(simd_float3x3(columns: (actor.right, up, front)))
        turned(knee + front * 0.055, [0.181, 0.199, 0.112], .knuckle, .fabric, rotation: panel)
        let shin = simd_quatf(from: vertical, to: simd_normalize(knee - ankle))
        turned(ankle + (knee - ankle) * 0.125, [0.168, 0.076, 0.171], .knuckle, .graphite, rotation: shin)
        turned(sole + vertical * 0.063, [0.18, 0.396, 0.121], .shoe, .fabric, rotation: shoe)
        ball(ankle + actor.forward * 0.023, [0.17, 0.161, 0.24], .fabric, rotation: actor.facing)
        for row: Float in [0.084, 0.124] {
            let y: Float = row < 0.1 ? 0.068 : 0.045
            box(ankle + actor.forward * row + vertical * y, [0.116, 0.018, 0.022],
                .bone, radius: 0.008, rotation: actor.facing)
        }
    }

    mutating func limb(_ from: V3, _ to: V3, width: Float, overlap: Float,
                       profile: SceneProfile, tint: SceneTint) {
        let length = simd_distance(from, to)
        let axis = (to - from) / length
        turned((from + to) / 2, [width, length + overlap, width], profile, tint,
               rotation: simd_quatf(from: vertical, to: axis))
    }

    mutating func arm(_ actor: Mannequin, side: Float, reach: Float, grip: V3?, grasp: Float) {
        let upper: Float = AdultFigure.upperArm
        let lower: Float = AdultFigure.forearm
        let outward = actor.right * side
        let front = actor.forward
        let shoulder = actor.shoulder(side: side, reach: reach)
        let elbow, wrist, direction, normal: V3
        if let grip {
            // Solve the two links in the sagittal plane. The wrist follows the handle.
            let angle = -1.16 * (1 - reach)
            direction = front * cos(angle) + vertical * sin(angle)
            normal = vertical * cos(angle) - front * sin(angle)
            let target = grip + outward * AdultFigure.shoulder
            wrist = target - direction * 0.119 - normal * 0.038
            let delta = wrist - shoulder
            let distance = simd_length(delta)
            let along = (upper * upper - lower * lower + distance * distance) / (2 * distance)
            let height = sqrt(max(0, upper * upper - along * along))
            let bend = simd_cross(actor.right, delta)
            elbow = shoulder + (delta * along + bend * height) / distance
        } else {
            // Raise the elbows first, then turn the palms down as the hands extend.
            let a = -Float.pi / 2 + 1.44 * reach
            let b = -Float.pi / 2 + 0.265 + 1.43 * phase(reach, 0, 0.93)
            elbow = shoulder + (front * cos(a) + vertical * sin(a)) * upper
            direction = front * cos(b) + vertical * sin(b)
            wrist = elbow + direction * lower
            let down = front * sin(b) - vertical * cos(b)
            normal = simd_normalize(down * reach - outward * (1 - reach))
        }

        let flex = grip == nil ? 0.22 * (1 - reach) : grasp
        if showsJoints {
            armJoints(shoulder: shoulder, elbow: elbow, wrist: wrist, outward: outward,
                      thumbSide: simd_cross(direction, normal) * -side)
            fingers(wrist: wrist, forward: direction, palm: normal, side: side, flex: flex)
            return
        }
        ball(shoulder - outward * 0.035, [0.2, 0.18, 0.2], actor.shirt, rotation: actor.torso)
        limb(shoulder, elbow, width: AdultFigure.sleeve, overlap: 0.136, profile: .sleeve, tint: actor.shirt)
        ball(elbow, V3(repeating: AdultFigure.elbow), .skin)
        limb(elbow, wrist, width: AdultFigure.forearmWidth, overlap: 0.041, profile: .forearm, tint: .skin)
        let axis = (elbow - shoulder) / upper
        let sleeve = simd_quatf(from: vertical, to: axis)
        cylinder(elbow - axis * 0.042, radius: 0.074, height: 0.047, .graphite, rotation: sleeve)
        cylinder(elbow - axis * 0.075, radius: 0.075, height: 0.019, .sky, rotation: sleeve)
        ball(wrist, V3(repeating: 0.085), .skin)
        fingers(wrist: wrist, forward: direction, palm: normal, side: side, flex: flex)
    }

    mutating func fingers(wrist: V3, forward: V3, palm: V3, side: Float, flex: Float) {
        let across = simd_cross(forward, palm)
        let frame = simd_quatf(simd_float3x3(columns: (across, forward, palm)))
        if !showsJoints {
            turned(wrist + forward * 0.049, [0.133, 0.131, 0.068], .palm, .skin, rotation: frame)
        }
        // When closed, each segment touches the handle at its midpoint.
        let halfLength: Float = 0.038 * tan(Float.pi / 6)
        for lane: Float in [-1.5, -0.5, 0.5, 1.5] {
            var joint = wrist + forward * (0.119 - halfLength) + across * (lane * 0.032)
            if showsJoints { rod(wrist, joint, radius: 0.009, .bone) }
            // Close from the little finger towards the index. The tip follows the middle joint.
            let delay = 0.072 * (1.5 - side * lane)
            let middle = Float.pi / 3 * phase(flex, delay, 0.74 + delay)
            let tip = middle + Float.pi / 3 * phase(flex, delay + 0.12, 0.78 + delay)
            for a in [0, middle, tip] {
                let axis = forward * cos(a) + palm * sin(a)
                let end = joint + axis * (2 * halfLength)
                limb(joint, end, width: 0.03, overlap: 0.022, profile: .knuckle, tint: showsJoints ? .bone : .skin)
                joint = end
            }
        }

        // The thumb comes over the opposite side of the handle.
        let outside = across * -side
        let root = wrist + forward * 0.036 + outside * 0.042
        let curl = phase(flex, 0.24, 1)
        let open = simd_normalize(forward * 0.77 + palm * 0.18 + outside * 0.56)
        let closed = simd_normalize(palm * cos(0.43) + forward * sin(0.43) + outside * 0.19)
        let joint = root + simd_normalize(open * (1 - curl) + closed * curl) * 0.087
        let tip = joint + simd_normalize(forward + (palm * 0.14 - outside * 0.18) * (1 - curl)) * 0.059
        if showsJoints {
            rod(wrist, root, radius: 0.012, .bone)
        } else {
            ball(root - outside * 0.012, [0.064, 0.078, 0.064], .skin, rotation: frame)
        }
        limb(root, joint, width: 0.039, overlap: 0.022, profile: .knuckle, tint: showsJoints ? .bone : .skin)
        limb(joint, tip, width: 0.034, overlap: 0.022, profile: .knuckle, tint: showsJoints ? .bone : .skin)
    }
}
