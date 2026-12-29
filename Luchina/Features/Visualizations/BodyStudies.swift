#if DEBUG
import Foundation
import simd

private let studyUp = V3(0, 1, 0)

/// The chest has its own frame. The hip and limb supports stay in world space.
private struct StudyTorso {
    let hip: V3
    let frame: simd_quatf
    let shirt: SceneTint

    func point(_ x: Float, _ y: Float, _ z: Float) -> V3 {
        hip + frame.act([x, y, z])
    }

    func shoulder(_ side: Float, breath: Float = 0) -> V3 {
        point(side * (0.293 + 0.012 * breath), 0.634 + 0.026 * breath, 0.01)
    }
}

extension SceneDrawing {
    /// A chair supports the pelvis throughout. The hands go around the head to the nape.
    mutating func seatedCover(_ t: Float) {
        box([0, 0.036, 0.015], [1.76, 0.072, 1.79], .slate, radius: 0.035)
        contact([0, -0.003, 0], width: 2.12, depth: 2.15)
        let seat: V3 = [0, 0.548, -0.202]
        box(seat, [0.892, 0.114, 0.762], .wood, radius: 0.051)
        box([0, 1.068, -0.531], [0.887, 0.331, 0.092], .wood, radius: 0.044)
        for side: Float in [-1, 1] {
            for row: Float in [-1, 1] {
                let foot = V3(side * 0.366, 0.072, seat.z + 0.302 * row)
                contact(foot, width: 0.26, depth: 0.26, strength: 0.54)
                rod(foot, foot + studyUp * 0.445, radius: 0.042, .graphite)
            }
            rod([0.357 * side, 0.572, -0.506], [0.357 * side, 1.191, -0.506], radius: 0.036, .graphite)
        }

        let cover = phase(t, 0.03, 0.66)
        let bow = phase(t, 0.13, 0.71)
        let lean = simd_quatf(angle: 0.037 + 0.576 * bow, axis: [1, 0, 0])
        // Keep the pelvis on the seat as the upper body bends. Hold the cover until the end.
        let torso = StudyTorso(hip: [0, seat.y + 0.057 + 0.151, -0.21], frame: lean, shirt: .blue)
        let gaze = lean * simd_quatf(angle: 0.09 + 0.29 * bow, axis: [1, 0, 0])
        upperBody(torso, look: gaze, pelvis: simd_quatf(real: 1, imag: .zero))
        for side: Float in [-1, 1] {
            let knee: V3 = [0.19 * side, 0.735, 0.36]
            let ankle = knee - studyUp * 0.553
            studyLeg(hip: torso.hip + [0.146 * side, 0, 0], knee: knee, ankle: ankle)
            plantedShoe(ankle)
            let arc = sin(.pi * cover)
            let sweep = 0.2 + 0.144 * phase(cover, 0.55, 0.86)
            let x = side * (0.355 - 0.21 * cover + sweep * arc)
            let wrist = torso.point(x, 0.116 + 0.919 * cover + 0.09 * arc, 0.449 - 0.568 * cover + 0.39 * arc)
            let pole = lean.act([side * (0.38 + 0.3 * arc), -0.82 * (1 - cover), -0.5 + 1.39 * cover])
            let lift = phase(cover, 0, 0.65)
            let fold = phase(cover, 0.63, 1)
            let angle = 1.68 * lift + 2.48 * fold
            let direction = lean.act([-0.43 * fold * side, sin(angle), cos(angle)])
            let normal = lean.act([-side * lift, lift - 1, 0.62 * fold])
            studyArm(torso, side: side, wrist: wrist, pole: pole, direction: direction, normal: normal)
        }
    }

    /// The mattress supports a side-to-front turn. Both hands then follow the pillow seams.
    mutating func pillowCover(_ t: Float) {
        let top: Float = 0.445
        contact([0, -0.003, 0], width: 4.37, depth: 2.34)
        box([0, 0.194, 0], [3.69, 0.188, 1.918], .wood, radius: 0.071)
        box([0, 0.354, 0], [3.647, 0.182, 1.875], .porcelain, radius: 0.087)
        box([-1.843, 0.428, 0], [0.118, 0.739, 1.93], .wood, radius: 0.051)
        for x: Float in [-1.642, 1.642] {
            for z: Float in [-0.772, 0.772] {
                cylinder([x, 0.065, z], radius: 0.087, height: 0.13, .graphite)
            }
        }
        let roll = phase(t, 0, 0.365)
        let angle = roll * .pi / 2
        let sideAxis = V3(0, cos(angle), sin(angle))
        let faceAxis = V3(0, -sin(angle), cos(angle))
        let frame = simd_quatf(simd_float3x3(columns: (sideAxis, V3(-1, 0, 0), faceAxis)))
        let height = max(0.211, 0.101 + 0.293 * cos(angle))
        let torso = StudyTorso(hip: [0.189, top + height, -0.105 * (1 - roll)], frame: frame, shirt: .teal)
        let headRise = 0.211 - height + 0.019 * (1 - roll)
        upperBody(torso, look: frame, headOffset: studyUp * headRise)
        contact([0.027, top, 0], width: 3.21, depth: 0.951, strength: 0.41)
        contact([-0.76, top, -0.047], width: 0.655, depth: 0.581, strength: 0.38)

        let draw = phase(t, 0.46, 0.831)
        let lift = phase(t, 0.341, 0.59)
        let settle = phase(t, 0.794, 0.93)
        let pillow = V3(-1.328 + 0.634 * draw, top + 0.109 + 0.593 * lift - 0.18 * settle, 0)
        box(pillow, [0.704, 0.218, 0.836], .amber, radius: 0.106)
        box(pillow, [0.709, 0.022, 0.842], .gold, radius: 0.01)
        contact([pillow.x, top, 0], width: 0.93, depth: 1.083, strength: 0.42 - 0.31 * lift)
        for side: Float in [-1, 1] {
            restingLeg(torso, side: side, top: top, sideLoad: cos(angle))
            let approach = phase(t, 0, 0.331)
            let start = V3(-0.865, top + 0.324 + 0.159 * side, side * 0.478 + 0.018)
            let edge = pillow + V3(0.239, -0.012, side * 0.448)
            let wrist = start + (edge - start) * approach
            // Draw the elbows back with the pillow. The wrists stay ahead of the elbows.
            let pole = V3(-0.285 + 1.5 * draw, 0.52 - 0.77 * draw, side)
            studyArm(torso, side: side, wrist: wrist, pole: pole, direction: [-1, 0, 0],
                     normal: [0, 0, -side])
        }
    }

    /// The doors stay closed. Compare the jacket seam with the back wall through one breath.
    mutating func cabinBreath(_ t: Float) {
        contact([0, -0.003, 0], width: 2.45, depth: 2.26)
        box([0, 0.036, 0], [2.111, 0.072, 1.892], .slate, radius: 0.033)
        box([0, 1.51, -0.864], [2.111, 2.876, 0.124], .graphite, radius: 0.051)
        for side: Float in [-1, 1] {
            let x = 0.407 * side
            box([x, 1.291, -0.779], [0.799, 2.428, 0.077], .aluminum, radius: 0.016)
            box([side * 0.804, 1.292, -0.722], [0.033, 2.428, 0.054], .silver, radius: 0.012)
        }
        box([0, 2.73, -0.785], [1.586, 0.296, 0.069], .ink, radius: 0.034)
        for row: Float in [-1, 0, 1] {
            box([0, 2.733 + row * 0.079, -0.741], [1.462, 0.027, 0.058], .silver, radius: 0.012)
        }
        for i in 0 ..< 3 {
            let y = 1.69 - Float(i) * 0.202
            cylinder([-0.934, y, -0.769], radius: 0.061, height: 0.089, .silver,
                     rotation: simd_quatf(angle: .pi / 2, axis: [1, 0, 0]))
        }
        let air = phase(t, 0, 0.465) - phase(t, 0.465, 1)
        let glance = phase(t, 0.56, 1)
        let torso = StudyTorso(hip: [0.013, 1.304, 0.16], frame: simd_quatf(angle: 0, axis: studyUp), shirt: .teal)
        let look = simd_quatf(angle: -0.61 * glance, axis: studyUp)
            * simd_quatf(angle: 0.042 - 0.295 * glance, axis: [1, 0, 0])
        upperBody(torso, look: look, breath: air)
        for side: Float in [-1, 1] {
            let ankle: V3 = [torso.hip.x + 0.192 * side, 0.182, 0.156]
            let knee = ankle + [0, 0.553, 0.029]
            studyLeg(hip: torso.hip + [side * 0.146, 0, 0], knee: knee, ankle: ankle)
            plantedShoe(ankle)
            let wrist = torso.point(side * (0.348 + 0.012 * air), -0.124 + 0.026 * air, 0.129)
            studyArm(torso, side: side, wrist: wrist, pole: [0.117 * side, 0, -1],
                     direction: [0, -1, 0.317], normal: [-side, 0, 0], breath: air)
        }
    }

    /// Only the reachable alarm branch. The button moves under the hand without a response signal.
    mutating func floorReach(_ t: Float) {
        let top: Float = 0.08
        contact([0, -0.003, 0.271], width: 3.633, depth: 2.473)
        box([0, 0.04, 0.271], [3.214, top, 1.963], .wood, radius: 0.035)
        for z: Float in [-0.342, 0.027, 0.396, 0.765] {
            box([0, top, z], [3.181, 0.003, 0.011], .leather, radius: 0.001)
        }
        contact([0.112, top, -0.014], width: 2.978, depth: 1.014, strength: 0.52)
        contact([-0.815, top, 0], width: 0.568, depth: 0.587, strength: 0.47)
        let frame = simd_quatf(simd_float3x3(columns: (V3(0, 0, -1), V3(-1, 0, 0), studyUp)))
        let torso = StudyTorso(hip: [0.147, top + 0.419 / 2, 0], frame: frame, shirt: .blue)
        upperBody(torso, look: frame, headOffset: -studyUp * 0.006)
        for side: Float in [-1, 1] {
            restingLeg(torso, side: side, top: top, sideLoad: 0)
        }
        studyArm(torso, side: 1, wrist: [0.228, top + 0.076, -0.368], pole: [0, 0, -1],
                 direction: [1, 0, 0.19], normal: -studyUp)

        let extend = phase(t, 0, 0.725)
        let press = phase(t, 0.753, 0.928)
        let base: V3 = [-0.61, top, 0.978]
        contact(base, width: 0.512, depth: 0.49, strength: 0.52)
        box(base + [0, 0.039, 0], [0.348, 0.078, 0.324], .ink, radius: 0.037)
        cylinder(base + [0, 0.081, 0], radius: 0.127, height: 0.017, .silver)
        let button = base + studyUp * (0.108 - 0.019 * press)
        cylinder(button, radius: 0.093, height: 0.036, .amber)
        let start = V3(-0.18, top + 0.081, 0.676)
        let target = button + [0, 0.052, -0.049]
        let wrist = start + (target - start) * extend + studyUp * (0.109 * sin(.pi * extend))
        let reach = wrist - torso.shoulder(-1)
        let pole = V3(reach.z, 0, -reach.x)
        let direction = V3(-0.395 * (1 - extend), 0, 1)
        studyArm(torso, side: -1, wrist: wrist, pole: pole, direction: direction, normal: -studyUp)
    }
}

private extension SceneDrawing {
    mutating func upperBody(_ body: StudyTorso, look: simd_quatf, breath: Float = 0, headOffset: V3 = .zero,
                            pelvis: simd_quatf? = nil) {
        let head = body.point(0, 0.941 + 0.016 * breath, 0) + headOffset
        face(at: head, look: look, tiedHair: false)
        rod(body.point(0, 0.667, 0), head, radius: 0.081, .skin)
        ball(body.hip, [0.515, 0.302, 0.368], .graphite, rotation: pelvis ?? body.frame)
        turned(body.point(0, 0.037, 0), [0.524, 0.085, 0.365], .knuckle, .ink, rotation: body.frame)
        let depth = 0.419 + 0.079 * breath
        let center = body.point(0, 0.364 + 0.018 * breath, 0.022 * breath)
        turned(center, [0.631 + 0.033 * breath, 0.773, depth], .jacket, body.shirt, rotation: body.frame)
        let collar = body.point(0, 0.73 + 0.018 * breath, 0)
        turned(collar, [0.284, 0.067, 0.264], .knuckle, .fabric, rotation: body.frame)
        let lower = body.point(0, 0.285, 0.172 + 0.045 * breath)
        let chest = body.point(0, 0.526 + 0.018 * breath, 0.207 + 0.061 * breath)
        let upper = body.point(0, 0.652 + 0.018 * breath, 0.204 + 0.061 * breath)
        rod(body.point(0, 0.039, 0.183), lower, radius: 0.011, .graphite)
        rod(lower, chest, radius: 0.011, .graphite)
        rod(chest, upper, radius: 0.011, .graphite)
        box(chest, [0.041, 0.068, 0.031], .brass, radius: 0.014, rotation: body.frame)
    }

    /// Solve the elbow from fixed segment lengths. The pole selects the side of the bend.
    mutating func studyArm(_ body: StudyTorso, side: Float, wrist: V3, pole: V3,
                           direction: V3, normal: V3, breath: Float = 0) {
        let shoulder = body.shoulder(side, breath: breath)
        let distance = simd_distance(wrist, shoulder)
        let unit = (wrist - shoulder) / distance
        let axis = simd_normalize(pole - unit * simd_dot(unit, pole))
        let upper: Float = 0.415
        let lower: Float = 0.37
        let along = (upper * upper - lower * lower + distance * distance) / (2 * distance)
        let elbow = shoulder + unit * along + axis * sqrt(max(0, upper * upper - along * along))
        ball(shoulder, V3(repeating: 0.201), body.shirt)
        limb(shoulder, elbow, width: 0.202, overlap: 0.136, profile: .sleeve, tint: body.shirt)
        let sleeve = (shoulder - elbow) / upper
        rod(elbow + sleeve * 0.022, elbow + sleeve * 0.073, radius: 0.082, .fabric)
        rod(elbow + sleeve * 0.066, elbow + sleeve * 0.079, radius: 0.084, .sky)
        ball(elbow, V3(repeating: 0.152), .skin)
        limb(elbow, wrist, width: 0.145, overlap: 0.041, profile: .forearm, tint: .skin)
        ball(wrist, V3(repeating: 0.085), .skin)
        let forward = simd_normalize(direction)
        let palm = simd_normalize(normal - forward * simd_dot(forward, normal))
        fingers(wrist: wrist, forward: forward, palm: palm, side: side, flex: 0.095)
    }

    mutating func studyLeg(hip: V3, knee: V3, ankle: V3) {
        limb(hip, knee, width: 0.269, overlap: 0.151, profile: .trousers, tint: .graphite)
        limb(knee, ankle, width: 0.207, overlap: 0.081, profile: .shin, tint: .slate)
        ball(knee, V3(repeating: 0.208), .graphite)
        let up = simd_normalize(knee - ankle)
        rod(ankle + up * 0.039, ankle + up * 0.115, radius: 0.085, .graphite)
    }

    mutating func plantedShoe(_ ankle: V3) {
        let sole = ankle + [0, -0.081, 0.089]
        let shoe = simd_quatf(angle: .pi / 2, axis: [1, 0, 0])
        contact(sole - studyUp * 0.029, width: 0.306, depth: 0.586, strength: 0.51)
        turned(sole, [0.181, 0.398, 0.058], .outsole, .rubber, rotation: shoe)
        turned(sole + studyUp * 0.063, [0.18, 0.396, 0.121], .shoe, .fabric, rotation: shoe)
        ball(ankle + [0, 0, 0.017], [0.169, 0.164, 0.239], .fabric)
        for row: Float in [0.084, 0.124] {
            box(ankle + [0, row < 0.1 ? 0.068 : 0.046, row], [0.116, 0.018, 0.022], .bone, radius: 0.008)
        }
    }

    /// Preserve the thigh and shin lengths as a side support becomes a front support.
    mutating func restingLeg(_ torso: StudyTorso, side: Float, top: Float, sideLoad: Float) {
        let hip = torso.point(0.146 * side, 0, 0)
        let lateral = torso.frame.act([1, 0, 0])
        let kneeY = top + 0.151 + (side + 1) * 0.133 * sideLoad
        let kneeZ = side * 0.177 * lateral.z + 0.101 * sideLoad
        let ankleY = top + 0.096 + (side + 1) * 0.101 * sideLoad
        let ankleZ = side * 0.194 * lateral.z - 0.131 * sideLoad
        func next(from p: V3, length: Float, y: Float, z: Float) -> V3 {
            let dx = sqrt(length * length - (p.y - y) * (p.y - y) - (p.z - z) * (p.z - z))
            return [p.x + dx, y, z]
        }
        let knee = next(from: hip, length: 0.57, y: kneeY, z: kneeZ)
        let ankle = next(from: knee, length: 0.553, y: ankleY, z: ankleZ)
        studyLeg(hip: hip, knee: knee, ankle: ankle)
        let foot = ankle + [0.102, 0, 0]
        let toeAxis = torso.frame * simd_quatf(angle: .pi, axis: [1, 0, 0])
        turned(foot, [0.186, 0.315, 0.192], .shoe, .fabric, rotation: toeAxis)
        ball(ankle, [0.169, 0.182, 0.179], .fabric, rotation: torso.frame)
        turned(ankle + [0.025, 0, 0], [0.189, 0.047, 0.194], .knuckle, .sky, rotation: toeAxis)
        contact([foot.x, top, foot.z], width: 0.507, depth: 0.33, strength: 0.43 - (side + 1) * 0.135 * sideLoad)
    }
}
#endif
