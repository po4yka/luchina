#if DEBUG
import Foundation
import simd

// The infant has a short neck, a rounded skull, a long trunk and short flexed limbs.
// Local X runs from the head to the feet. The face points along local -Y.
struct InfantPose {
    let origin: V3
    let frame: simd_quatf

    func point(_ x: Float, _ y: Float, _ z: Float) -> V3 {
        origin + frame.act([x, y, z])
    }

    var upright: simd_quatf {
        frame * simd_quatf(simd_float3x3(columns: (V3(0, 0, 1), V3(-1, 0, 0), V3(0, -1, 0))))
    }
}

private extension SceneProfile {
    static let seatedThigh = SceneProfile([
        [0, 0.39], [0.038, 0.77], [0.104, 0.862], [0.157, 0.936], [0.29, 1],
        [0.72, 1], [0.875, 0.995], [0.938, 0.963], [0.976, 0.826], [1, 0.498],
    ])

    static let infantHead = SceneProfile([
        [0, 0.25], [0.05, 0.53], [0.16, 0.84], [0.32, 0.964], [0.54, 1], [0.7, 0.96],
        [0.82, 0.85], [0.93, 0.591], [0.98, 0.33], [1, 0.16],
    ])
    static let romper = SceneProfile([
        [0, 0.38], [0.05, 0.72], [0.15, 0.89], [0.34, 0.98], [0.47, 1],
        [0.63, 0.982], [0.84, 0.98], [0.91, 0.93], [0.97, 0.718], [1, 0.43],
    ])
}

extension SceneDrawing {
    /// The head is already supported when the forearm settles onto the thigh.
    mutating func infantSupport(_ t: Float) {
        lapStudy(raised: 1 - phase(t, 0.04, 0.9), clearance: 0.236)
    }

    /// Show one hand placement and release. There is no impact, count or simulated result.
    mutating func infantBack(_ t: Float) {
        let gap = 0.236 * (1 - phase(t, 0.04, 0.45)) + 0.142 * phase(t, 0.57, 0.95)
        lapStudy(raised: 0, clearance: gap)
    }

    /// Both hands support the head through the turn. End with the thumbs at rest.
    mutating func infantTurn(_ t: Float) {
        let cradle = phase(t, 0.015, 0.19)
        lapStudy(raised: 0, clearance: 0.142 * (1 - cradle), cradle: cradle,
                 roll: phase(t, 0.2, 0.61), transfer: phase(t, 0.615, 0.956))
    }

    /// A separate recovery study. The infant stays in the adult's arms.
    mutating func infantHold(_ t: Float) {
        let watch = phase(t, 0.04, 0.85)
        let nod = simd_quatf(angle: 0.68 + 0.345 * watch, axis: [1, 0, 0])
        let gaze = simd_quatf(angle: -0.47 + 0.39 * watch, axis: [0, 1, 0])
        let neck = V3(0, 1.055, -0.256)
        let head = neck + (gaze * nod).act([0, 0.192, 0.037])
        contact([0, 0, -0.248], width: 1.113, depth: 0.645)
        turned([0, 0.493, -0.265], [0.841, 0.985, 0.519], .jacket, .blue)
        turned([0, 0.949, -0.265], [0.397, 0.08, 0.341], .knuckle, .fabric)
        rod([0, 0.839, -0.265], neck, radius: 0.11, .skin)
        rod(neck, head, radius: 0.096, .skin)
        face(at: head, look: gaze * nod, tiedHair: true)

        let tilt = simd_quatf(angle: 0.196, axis: [0, 0, 1])
        let baby = InfantPose(origin: [0, 0.58, 0.255], frame: tilt * simd_quatf(angle: -1.4, axis: [1, 0, 0]))
        clothedInfant(baby, resting: true, breath: sin(.pi * t) * 0.008)
        for side: Float in [-1, 1] {
            let shoulder = V3(0.373 * side, 0.811, -0.221)
            let elbow = baby.origin + tilt.act([side * 0.505, -0.218, -0.099])
            let wrist = baby.origin + tilt.act([side * 0.105, -0.164, 0.012])
            ball(shoulder, V3(repeating: 0.22), .blue)
            limb(shoulder, elbow, width: 0.222, overlap: 0.146, profile: .sleeve, tint: .blue)
            ball(elbow, V3(repeating: 0.189), .skin)
            limb(elbow, wrist, width: 0.186, overlap: 0.085, profile: .forearm, tint: .skin)
            let along = tilt.act([-side, 0, 0])
            let palm = tilt.act([0, 1, 0])
            fingers(wrist: wrist, forward: along, palm: palm, side: side, flex: 0.12)
        }
    }
}

extension SceneDrawing {
    mutating func clothedInfant(
        _ baby: InfantPose, resting: Bool = false, breath: Float = 0, relaxArms: Float = 0
    ) {
        let p = baby.point
        let look = baby.upright
        let head = p(-0.393, 0, 0)
        turned(head, [0.274, 0.32, 0.309], .infantHead, .skin, rotation: look)
        // A small crown of hair leaves the shape of the skull visible.
        let hair = look * simd_quatf(angle: -0.38, axis: [1, 0, 0])
        turned(p(-0.499, 0.046, 0), [0.224, 0.122, 0.239], .hair, .leather, rotation: hair)
        ball(p(-0.506, -0.035, -0.021), [0.112, 0.067, 0.107], .leather, rotation: hair)
        for side: Float in [-1, 1] {
            ball(p(-0.36, 0, side * 0.136), [0.034, 0.058, 0.048], .skin, rotation: look)
            ball(p(-0.36, 0, side * 0.147), [0.016, 0.036, 0.028], .clay, rotation: look)
            ball(p(-0.337, -0.114, side * 0.061), [0.091, 0.074, 0.067], .skin, rotation: look)
            ball(p(-0.371, -0.145, side * 0.048), [0.029, resting ? 0.006 : 0.022, 0.014], .ink, rotation: look)
            ball(p(-0.397, -0.146, side * 0.048), [0.033, 0.008, 0.009], .leather, rotation: look)
        }
        ball(p(-0.348, -0.15, 0), [0.039, 0.032, 0.035], .skin, rotation: look)
        ball(p(-0.312, -0.135, 0), [0.043, 0.012, 0.011], .leather, rotation: look)
        ball(p(-0.279, -0.087, 0), [0.102, 0.069, 0.086], .skin, rotation: look)
        rod(p(-0.277, 0, 0), p(-0.184, 0, 0), radius: 0.078, .skin)
        turned(p(0.003, -breath / 2, 0), [0.309, 0.472, 0.252 + breath], .romper, .teal, rotation: look)
        turned(p(-0.219, 0, 0), [0.193, 0.036, 0.182], .knuckle, .sky, rotation: look)
        ball(p(0.187, 0.004, 0), [0.307, 0.231, 0.243], .fabric, rotation: look)
        for x: Float in [0.017, 0.063, 0.109] {
            cylinder(p(x, -0.124 - breath, 0), radius: 0.012, height: 0.009, .porcelain, rotation: baby.frame)
        }
        for side: Float in [-1, 1] {
            // Flexion leaves both the mid-back and the sternum in view.
            let shoulder = p(-0.161, 0, 0.133 * side)
            var elbow = resting ? p(-0.049, -0.107, 0.143 * side) : p(-0.148, -0.092, 0.26 * side)
            var wrist = resting ? p(-0.142, -0.182, 0.078 * side) : p(-0.277, -0.131, 0.231 * side)
            if relaxArms > 0 {
                // Rotate both segments at constant length. The elbows open before the fists settle.
                func swing(_ v: V3, towards local: V3, by amount: Float) -> V3 {
                    let target = baby.frame.act(simd_normalize(local))
                    let rotation = simd_quatf(from: simd_normalize(v), to: target)
                    return simd_slerp(simd_quatf(real: 1, imag: .zero), rotation, amount).act(v)
                }
                let forearm = wrist - elbow
                elbow = shoulder + swing(elbow - shoulder, towards: [0.063, 0.109, 0.091 * side],
                                          by: phase(relaxArms, 0.02, 0.92))
                wrist = elbow + swing(forearm, towards: [0.132, 0.0106, 0.03 * side],
                                      by: phase(relaxArms, 0.19, 1))
            }
            ball(shoulder, V3(repeating: 0.108), .teal)
            limb(shoulder, elbow, width: 0.108, overlap: 0.061, profile: .sleeve, tint: .teal)
            ball(elbow, V3(repeating: 0.09), .teal)
            limb(elbow, wrist, width: 0.093, overlap: 0.055, profile: .forearm, tint: .teal)
            let arm = simd_normalize(wrist - elbow)
            rod(wrist - arm * 0.025, wrist, radius: 0.038, .sky)
            let fist = wrist + arm * 0.034
            ball(fist, [0.063, 0.083, 0.066], .skin, rotation: look)
            ball(fist + baby.frame.act([-0.009, 0.014, -side * 0.027]), V3(repeating: 0.032), .skin)
            for index: Float in [-1, 0, 1] {
                ball(fist + baby.frame.act([-0.025, -0.011, 0.016 * index]), [0.017, 0.038, 0.03], .skin, rotation: look)
            }

            let hip = p(0.205, 0, 0.081 * side)
            let knee = p(0.407, -0.09, 0.157 * side)
            let ankle = p(0.567, 0.043, 0.16 * side)
            limb(hip, knee, width: 0.143, overlap: 0.109, profile: .trousers, tint: .fabric)
            ball(knee, V3(repeating: 0.121), .fabric)
            limb(knee, ankle, width: 0.116, overlap: 0.071, profile: .shin, tint: .fabric)
            let leg = simd_normalize(ankle - knee)
            rod(ankle - leg * 0.048, ankle, radius: 0.055, .sky)
            ball(ankle, [0.102, 0.101, 0.11], .porcelain, rotation: look)
            ball(p(0.586, -0.005, side * 0.16), [0.103, 0.079, 0.152], .porcelain, rotation: look)
        }
    }
}

private extension SceneDrawing {
    /// The lap has its own fixed frame. Both adult arms turn with the infant until the transfer.
    mutating func lapStudy(raised: Float, clearance: Float, cradle: Float = 0,
                           roll: Float = 0, transfer: Float = 0) {
        let tilt = simd_quatf(angle: 0.212, axis: [0, 0, 1])
        let lap = V3(0, 0.989, 0)
        for z: Float in [0, -0.365] {
            let center = lap + tilt.act([0.028, -0.457, z])
            let axis = tilt * simd_quatf(angle: -.pi / 2, axis: [0, 0, 1])
            turned(center, [0.36, 1.353, 0.366], .seatedThigh, .slate, rotation: axis)
            ball(lap + tilt.act([-0.557, -0.462, z]), [0.356, 0.346, 0.322], .slate, rotation: tilt)
            let knee = lap + tilt.act([-0.571, -0.427, z])
            let outside: Float = z == 0 ? 1 : -1
            let shin = V3(knee.x + 0.083, 0.002, knee.z)
            limb(knee, shin, width: 0.313, overlap: 0.004, profile: .shin, tint: .slate)
            let seam = center + tilt.act([0, 0, 0.18 * outside])
            rod(seam + tilt.act([-0.38, 0, 0]), seam + tilt.act([0.467, 0, 0]), radius: 0.007, .fabric)
            rod(seam + tilt.act([0.467, 0, 0]), seam + tilt.act([0.609, 0.113, -0.055 * outside]),
                radius: 0.011, .fabric)
            rod(knee + [0, -0.073, 0.149 * outside], shin + [0, 0.055, 0.135 * outside], radius: 0.007, .fabric)
            contact([knee.x, 0.001, knee.z], width: 0.522, depth: 0.496)
        }
        let lift = 0.181 * raised + 0.116 * sin(.pi * roll)
        // Transfer weight as the palm leaves the head. Do not leave a gap above the lap.
        let settle = phase(transfer, 0.015, 0.34)
        let offset = V3(0, lift - 0.135 * settle, -0.365 * roll)
        let orientation = tilt * simd_quatf(angle: -.pi * roll, axis: [1, 0, 0])
        let baby = InfantPose(origin: lap + tilt.act(offset), frame: orientation)
        clothedInfant(baby)
        for side: Float in [-1, 1] {
            // The amber arcs on the seams make the level between the shoulders visible.
            let a = baby.point(-0.156, 0.079, side * 0.112)
            let b = baby.point(-0.122, 0.105, side * 0.074)
            let c = baby.point(-0.092, 0.087, side * 0.104)
            rod(a, b, radius: 0.007, .gold)
            rod(b, c, radius: 0.007, .gold)
        }
        group(visible: roll < 0.5) { image in
            image.cylinder(baby.point(-0.117, 0.124, 0), radius: 0.036, height: 0.006,
                           .amber, rotation: orientation)
        }
        group(visible: roll >= 0.5) { image in
            image.cylinder(baby.point(-0.061, -0.124, 0), radius: 0.049, height: 0.006,
                           .amber, rotation: orientation)
        }
        for side: Float in [-1, 1] {
            adultCradleHand(baby, side: side, gap: clearance, cradle: cradle, transfer: transfer)
        }
    }

    /// The supporting hand cups the sides of the jaw. The other hand first touches the back,
    /// then supports the occiput. The hands open out to the sides before closing on the chest.
    mutating func adultCradleHand(_ baby: InfantPose, side: Float, gap: Float, cradle: Float, transfer: Float) {
        let jaw = side > 0
        let hover = V3(0.28 * gap, gap, -0.57 * gap)
        let initial = jaw ? V3(-0.212, -0.175, 0) : V3(-0.117, 0.161, 0) + hover
        let behind = V3(-0.348, 0.185, 0)
        let rest = jaw ? initial : initial + (behind - initial) * cradle
        let arc = sin(.pi * transfer)
        let middle = V3(-0.005, 0.003, 0.181 * side)
        let sweep = V3(0.05, jaw ? -0.159 : -0.052, side * 0.242) * arc
        let center = rest + (middle - rest) * transfer + sweep
        let open = simd_quatf(simd_float3x3(columns: (V3(0, 0, -side), V3(-1, 0, 0), V3(0, side, 0))))
        let closed = simd_quatf(simd_float3x3(columns: (V3(-side, 0, 0), V3(0, 1, 0), V3(0, 0, -side))))
        let hand = simd_slerp(open, closed, transfer)
        let rotation = baby.frame * hand
        let palm = baby.origin + baby.frame.act(center)
        turned(palm, [0.166, 0.174, 0.068], .palm, .skin, rotation: rotation)
        let wrist = palm + rotation.act([0, -0.072, -0.023])
        let along = simd_normalize(V3(1, -0.027 * side, side * transfer * 0.73))
        let axis = baby.frame.act(along)
        let elbow = wrist + axis * 0.513
        ball(wrist, V3(repeating: 0.101), .skin)
        limb(elbow, wrist, width: 0.153, overlap: 0.05, profile: .forearm, tint: .skin)
        rod(elbow - axis * 0.118, elbow + axis * 0.092, radius: 0.104, .blue)
        rod(elbow - axis * 0.119, elbow - axis * 0.072, radius: 0.106, .fabric)
        ball(elbow + axis * 0.09, V3(repeating: 0.206), .blue)

        // Move only the anchors in the palm frame. Solve the joint on the same side of
        // the root-to-pad line throughout the transfer, including a reverse seek.
        func anchor(_ start: V3, _ end: V3) -> V3 {
            let target = closed.inverse.act(end - middle)
            return start + (target - start) * transfer
        }
        func point(_ local: V3) -> V3 { palm + rotation.act(local) }
        func bend(from root: V3, to tip: V3, near: Float, far: Float, pole: V3) -> V3 {
            let distance = simd_distance(root, tip)
            let line = (tip - root) / distance
            let projection = (near * near - far * far + distance * distance) / (2 * distance)
            let height = sqrt(max(0, near * near - projection * projection))
            let normal = simd_normalize(pole - line * simd_dot(line, pole))
            return root + line * projection + normal * height
        }
        for i in 0 ..< 4 {
            let u = Float(i)
            // The two palms face each other. Preserve the order of the four digits.
            let digit = jaw ? 3 - u : u
            let x = -0.019 + (digit - 1.5) * 0.037
            let lane = (u - 1.5) * 0.037
            let root = jaw ? V3(-0.062 + 0.022 * u, 0.016 - 0.012 * u, 0.008)
                           : V3(lane, 0.009 + 0.004 * u, -0.005)
            let tip = jaw ? V3(-0.113 + 0.008 * u, 0.115 - 0.012 * u, 0.083 + 0.008 * u)
                          : V3(lane, 0.159 - 0.003 * u, 0.088 * cradle - 0.048)
            let a = anchor(root, [x, 0.053, 0.167 * side])
            let b = anchor(tip, [x, 0.139, (0.024 + digit * 0.006) * side])
            let pole = V3(0, b.z - a.z, a.y - b.y)
            let joint = bend(from: a, to: b, near: 0.088 - 0.002 * digit,
                             far: 0.083 - 0.003 * digit, pole: pole)
            let base = point(a), knuckle = point(joint), end = point(b)
            limb(base, knuckle, width: 0.038, overlap: 0.025, profile: .knuckle, tint: .skin)
            limb(knuckle, end, width: 0.035, overlap: 0.022, profile: .knuckle, tint: .skin)
            ball(end, V3(repeating: 0.034), .skin)
        }
        // Swing the thumb clear of the fingers before opposition.
        let thumbBase = jaw ? V3(0.046, 0.01, 0.005) : V3(-0.058, -0.019, -0.005)
        let thumbTip = jaw ? V3(0.113, 0.115, 0.083) : V3(-0.128, 0.105, 0.014)
        let a = anchor(thumbBase, [-0.036, -0.05, side * 0.173])
        let b = anchor(thumbTip, [-0.061, -0.148, side * 0.024]) + V3(0.077 * side * arc, 0, 0)
        let pole = V3(side * (1 - transfer), -transfer, -0.5)
        let joint = point(bend(from: a, to: b, near: 0.101, far: 0.085, pole: pole))
        let pad = point(b)
        limb(point(a), joint, width: 0.064, overlap: 0.041, profile: .knuckle, tint: .skin)
        limb(joint, pad, width: 0.048, overlap: 0.031, profile: .knuckle, tint: .skin)
        ball(pad, V3(repeating: 0.048), .skin)
    }
}
#endif
