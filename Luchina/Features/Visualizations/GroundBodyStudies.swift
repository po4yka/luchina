#if DEBUG
import Foundation
import simd

private let floorUp = V3(0, 1, 0)
private let floorRight = V3(1, 0, 0)
private let floorFront = V3(0, 0, 1)

private func pitchOnFloor(_ angle: Float) -> simd_quatf {
    simd_quatf(angle: angle, axis: floorRight)
}

private func floorBlend(_ first: V3, _ last: V3, _ p: Float) -> V3 {
    first + (last - first) * p
}

/// The columns match the frame that `fingers` builds from the same two directions.
private func handFrame(_ forward: V3, palm: V3) -> simd_quatf {
    let axis = simd_normalize(forward)
    let normal = simd_normalize(palm - axis * simd_dot(axis, palm))
    return simd_quatf(simd_float3x3(columns: (simd_cross(axis, normal), axis, normal)))
}

/// Model space has a fixed floor at y = 0. Positive Z is the direction of travel.
private struct FloorBody {
    var hip: V3
    var frame: simd_quatf
    var tint: SceneTint = .teal
    var older = false

    func point(_ x: Float, _ y: Float, _ z: Float) -> V3 { hip + frame.act([x, y, z]) }
    func shoulder(_ side: Float) -> V3 { point(0.293 * side, 0.64, 0) }
}

private extension SceneDrawing {
    mutating func floorTrunk(_ body: FloorBody, gaze: Float = 0) {
        let look = body.frame * pitchOnFloor(gaze)
        let neck = body.point(0, 0.757, 0)
        let head = neck + look.act([0, 0.193, 0])
        recoveryTorso(body.hip, body.frame, body.tint)
        rod(body.point(0, 0.685, 0), head, radius: 0.083, .skin)
        face(at: head, look: look, tiedHair: false, grayHair: body.older)
        contact([body.hip.x, 0, body.hip.z], width: 0.83, depth: 0.94,
                strength: max(0.06, 0.51 - body.hip.y * 0.47))
    }

    mutating func floorArm(_ body: FloorBody, _ side: Float, to target: V3,
                           fingers axis: V3, palm: V3, pole: V3, grip: Float = 0) {
        let shoulder = body.shoulder(side)
        let reach = target - shoulder
        let ray = simd_normalize(reach)
        let wrist = shoulder + ray * min(0.7845, max(0.055, simd_length(reach)))
        let elbow = recoveryElbow(shoulder, wrist, pole)
        recoveryArmLinks(shoulder, elbow, wrist, body.tint)
        let direction = simd_normalize(axis)
        let normal = simd_normalize(palm - direction * simd_dot(direction, palm))
        fingers(wrist: wrist, forward: direction, palm: normal, side: side, flex: grip)
    }

    mutating func floorShoes(_ ankle: V3, orientation: simd_quatf) {
        let sole = ankle + orientation.act([0, -0.08, 0.089])
        let frame = orientation * pitchOnFloor(.pi / 2)
        turned(sole, [0.181, 0.398, 0.058], .outsole, .rubber, rotation: frame)
        turned(sole + orientation.act([0, 0.063, 0]), [0.18, 0.396, 0.121], .shoe, .fabric, rotation: frame)
        ball(ankle, V3(repeating: 0.165), .fabric)
        contact([sole.x, 0, sole.z], width: 0.277, depth: 0.478, strength: max(0.02, 0.54 - sole.y))
    }

    /// Solve the two links from the planted ankle. The pole defines the bend plane.
    mutating func floorLeg(_ hip: V3, _ ankle: V3, pole: V3, foot: simd_quatf) {
        let axis = simd_normalize(ankle - hip)
        let d = simd_distance(hip, ankle)
        let along = (0.57 * 0.57 - 0.553 * 0.553 + d * d) / (2 * d)
        let forward = simd_normalize(pole - axis * simd_dot(axis, pole))
        let knee = hip + axis * along + forward * sqrt(max(0, 0.57 * 0.57 - along * along))
        recoveryLeg(hip, knee, ankle)
        floorShoes(ankle, orientation: foot)
    }

    mutating func floorPalm(_ body: FloorBody, _ side: Float, _ wrist: V3) {
        floorArm(body, side, to: wrist, fingers: floorFront, palm: -floorUp,
                 pole: [side * 0.51, 0.03, -1])
        contact([wrist.x, 0, wrist.z + 0.085], width: 0.21, depth: 0.31,
                strength: max(0.02, 0.54 - wrist.y * 2))
    }

    mutating func flamePatch(_ body: FloorBody, strength: Float = 1) {
        for n in -1 ... 1 {
            let height = (0.18 - 0.053 * abs(Float(n))) * strength
            let offset = Float(n) * 0.043
            let point = body.point(0.25, 0.37 + offset, 0.088)
            let axis = simd_normalize(body.frame.act([0.74, 0, 0.38]) + floorUp * 0.67)
            let tip = point + axis * height
            limb(point, tip, width: 0.083 * strength, overlap: 0.023, profile: .sleeve,
                 tint: n == 0 ? .gold : .amber)
        }
    }
}

extension SceneDrawing {
    mutating func quakeDrop(_ t: Float) {
        floorSlab(width: 2.89, depth: 4.11)
        box([0, 1.27, -1.96], [2.82, 2.54, 0.084], .porcelain, radius: 0.037)
        box([-0.62, 1.18, -1.89], [1.12, 2.36, 0.073], .wood, radius: 0.031)
        ball([-0.202, 1.08, -1.823], V3(repeating: 0.095), .brass)
        for side: Float in [-1, 1] {
            box([0.146 * side, 0.002, 0.089], [0.209, 0.004, 0.439], .amber)
        }
        kneelUnderTable(x: 0, drop: phase(t, 0.02, 0.92), cover: 0, shift: 0, table: false)
    }

    mutating func tableGrip(_ t: Float) {
        floorSlab(width: 2.18, depth: 4.17)
        kneelUnderTable(x: 0, drop: 1, cover: phase(t, 0.02, 0.33),
                        shift: 0.19 * phase(t, 0.37, 0.59) - 0.25 * phase(t, 0.64, 0.93))
    }

    mutating func aftershockHold(_ t: Float) {
        floorSlab(width: 2.25, depth: 4.17)
        let shift = 0.139 * sin(4 * .pi * phase(t, 0.54, 1))
        kneelUnderTable(x: 0, drop: phase(t, 0, 0.34), cover: phase(t, 0.34, 0.52), shift: shift)
    }

    mutating func householdDrill(_ t: Float) {
        floorSlab(width: 4.76, depth: 4.17)
        kneelUnderTable(x: -1.14, drop: phase(t, 0, 0.41), cover: phase(t, 0.41, 0.65), shift: 0)
        kneelUnderTable(x: 1.14, drop: phase(t, 0.27, 0.69), cover: phase(t, 0.69, 0.96), shift: 0)
    }

    mutating func smokeCrawl(_ t: Float) {
        floorSlab(width: 2.03, depth: 4.29)
        // Section through the smoke behind the figure. The front stays open for inspection.
        box([-0.867, 1.267, 0], [0.085, 0.75, 4.016], .slate, radius: 0.04)
        for n in 0 ... 6 {
            let z = Float(n - 3) * 0.576
            ball([-0.765, 1.338, z], [0.43, 0.817, 0.755], n.isMultiple(of: 2) ? .graphite : .slate)
        }
        rod([-0.79, 0.892, -2], [-0.79, 0.892, 2], radius: 0.017, .amber)
        crawlAcrossFloor(phase(t, 0, 1), start: -0.951, distance: 1.53, low: true)
    }
}

extension SceneDrawing {
    /// The heel lifts around the front of the shoe. At the end, both knees carry the trunk.
    mutating func kneelUnderTable(x: Float, drop: Float, cover: Float, shift: Float, table: Bool = true) {
        let pitch = Float.pi / 2 * phase(drop, 0.19, 0.83)
        let shoe = pitchOnFloor(pitch)
        let ankle = V3(x, 0, 0.288) + shoe.act([0, 0.109, -0.288])
        let shin = 0.079 + (acos((0.104 - 0.288) / 0.553) - 0.079) * phase(drop, 0, 0.85)
        let knee = ankle + pitchOnFloor(shin).act([0, 0.553, 0])
        let fold = 0.087 + 0.812 * sin(.pi * drop) + 0.389 * drop
        let sway = shift * 0.46
        let height = sqrt(0.57 * 0.57 - sway * sway)
        let hip = knee + V3(sway, cos(fold) * height, -sin(fold) * height)
        let angle = 0.048 + 1.54 * drop + 0.16 * cover
        let body = FloorBody(hip: hip, frame: pitchOnFloor(angle), tint: x < 0 ? .blue : .teal)
        floorTrunk(body, gaze: 0.16 * cover)
        let post = V3(x + 0.473 + shift, 0, 1.703)
        if table {
            let top = post + V3(-0.51, 1.291, -0.036)
            box(top, [1.539, 0.107, 0.728], .wood, radius: 0.041)
            for offset: Float in [0, -1.072] {
                let leg = post + [offset, 0, 0]
                cylinder(leg + floorUp * 0.619, radius: 0.065, height: 1.238, .wood)
                cylinder(leg + floorUp * 0.031, radius: 0.076, height: 0.062, .rubber)
                contact(leg, width: 0.244, depth: 0.244)
            }
            cylinder(post + floorUp * 0.436, radius: 0.066, height: 0.168, .brass)
        }
        for side: Float in [-1, 1] {
            let axis = floorRight * side * 0.146
            recoveryLeg(hip + axis, knee + axis, ankle + axis)
            floorShoes(ankle + axis, orientation: shoe)
            contact(knee * [1, 0, 1] + axis, width: 0.346, depth: 0.39, strength: max(0.02, 0.73 - knee.y))
            let arm = phase(drop, 0.19, 0.96)
            let from = body.point(side * 0.35, -0.08, 0.173)
            let planted = V3(x + side * 0.334, 0.043, 1.231)
            let target = floorBlend(from, planted, arm)
            let lift = side > 0 ? phase(cover, 0.2, 1) : phase(cover, 0, 0.76)
            let grip = post + [-0.093, 0.436, -0.103]
            let nape = body.point(-0.145, 0.98, -0.192)
            var wrist = floorBlend(target, side > 0 ? grip : nape, lift)
            wrist.x += side * (side < 0 ? 0.399 : 0.051) * sin(.pi * lift)
            // The fingers point almost the opposite way at the neck. Turn the whole hand.
            // A straight blend of the two directions passes near zero and flips the hand in one frame.
            let flat = handFrame(floorFront, palm: -floorUp)
            let held = side > 0 ? handFrame(floorFront, palm: floorRight)
                                : handFrame(body.frame.act([0.22, -1, 0]), palm: body.frame.act(floorFront))
            let hand = simd_slerp(flat, held, lift)
            floorArm(body, side, to: wrist, fingers: hand.act(floorUp), palm: hand.act(floorFront), pole: [side, -0.22, -0.67],
                     grip: side > 0 ? lift : 0)
            contact([planted.x, 0, planted.z + 0.08], width: 0.22, depth: 0.33, strength: 0.38 * arm * (1 - lift))
        }
    }
}

extension SceneDrawing {
    mutating func strideStop(_ t: Float) {
        floorSlab(width: 3.09, depth: 3.08)
        let stop = phase(t, 0.01, 0.41)
        let load = phase(t, 0.23, 0.46) - phase(t, 0.46, 0.7)
        let hip = V3(0.117 * (1 - stop), 1.187 + 0.039 * stop - 0.062 * load, -0.19 * (1 - stop))
        let body = FloorBody(hip: hip, frame: pitchOnFloor(0.06 + 0.151 * (1 - stop) + 0.081 * load))
        floorTrunk(body)
        flamePatch(body)
        for side: Float in [-1, 1] {
            let swing: Float = side < 0 ? 1 - stop : 0
            let foot = V3(side * 0.146, 0.109 + swing * 0.119, -0.513 * swing)
            floorLeg(hip + floorRight * side * 0.146, foot, pole: floorFront, foot: pitchOnFloor(0.21 * swing))
            let wrist = body.point(side * 0.344, -0.072, 0.161 - side * 0.24 * (1 - stop))
            floorArm(body, side, to: wrist, fingers: [0, -1, 0.17], palm: -floorRight * side, pole: [side * 0.23, 0, -1])
        }
        let helper = Mannequin(x: -1, yaw: 1.19, shirt: .blue, shin: 0.06, thigh: 0.07, lean: 0.062,
                               gaze: 0, floorY: 0)
        person(helper, reach: 0.19)
        let cue = phase(t, 0.38, 0.56) - phase(t, 0.74, 0.93)
        group(visible: cue > 0.02) { drawing in
            for i in -1 ... 1 {
                let root = V3(-0.653, 2.045 + 0.045 * Float(i), 0.08)
                drawing.rod(root, root + [0.084 + 0.087 * cue, 0.043 * Float(i), 0], radius: 0.013, .amber)
            }
        }
    }

    mutating func faceCoverDrop(_ t: Float) {
        fireMovement(stop: 1, drop: t, roll: 0)
    }

    mutating func coveredRoll(_ t: Float) {
        fireMovement(stop: 1, drop: 1, roll: t)
    }

    /// The full action has one skeleton and one floor. The detail views use the same joint paths.
    mutating func stopDropRoll(_ t: Float) {
        let stop = phase(t, 0, 0.15)
        let drop = min(1, max(0, (t - 0.15) / 0.345))
        let roll = min(1, max(0, (t - 0.495) / 0.505))
        fireMovement(stop: stop, drop: drop, roll: roll)
    }

    private mutating func fireMovement(stop: Float, drop: Float, roll: Float) {
        floorSlab(width: 2.46, depth: 4.72)
        let sit = phase(drop, 0, 0.68)
        let recline = phase(drop, 0.48, 0.96)
        let cover = phase(drop, 0.03, 0.43)
        let fold = 0.84 * sin(.pi * sit)
        let angle = 1.36 * sin(2 * .pi * roll)
        let turn = simd_quatf(angle: angle, axis: floorFront)
        let lift = max(0, 0.293 * abs(sin(angle)) - 0.111)
        let stride = 1 - stop
        let hip = V3(0.117 * stride - 0.284 * angle, 1.226 - 1.016 * sit + lift - 0.039 * stride,
                     -0.674 * sit - 0.432 * recline - 0.165 * fold - 0.19 * stride)
        let pitch = 0.06 * (1 - sit) + 0.76 * fold - .pi / 2 * recline + 0.151 * stride
        let body = FloorBody(hip: hip, frame: turn * pitchOnFloor(pitch))
        floorTrunk(body)
        let flame = 1 - phase(roll, 0.48, 0.94)
        group(visible: flame > 0.001) { $0.flamePatch(body, strength: max(0.001, flame)) }
        for side: Float in [-1, 1] {
            let swing: Float = side < 0 ? stride : 0
            let shoe = -Float.pi / 2 * recline
            let lateral = turn.act(floorRight) * (side * 0.146)
            let sole = 0.109 * cos(shoe) - 0.11 * sin(shoe)
            let ankleY = sole * cos(angle) + 0.242 * abs(sin(angle)) + swing * 0.119
            let ankle = V3(hip.x * sit, ankleY, -0.513 * swing) + lateral
            let pole = turn.act([0, recline, 1 - recline])
            floorLeg(hip + lateral, ankle, pole: pole, foot: turn * pitchOnFloor(shoe + 0.21 * swing))
            protectFace(body, side: side, cover: cover)
            contact([hip.x - 0.293 * side * cos(angle), 0, hip.z - 0.64], width: 0.44, depth: 0.57,
                    strength: recline * (0.36 + 0.25 * side * sin(angle)))
        }
    }

    mutating func soleShuffle(_ t: Float) {
        floorSlab(width: 2.11, depth: 2.561)
        for i in 0 ... 4 {
            let z = -0.54 + 0.293 * Float(i)
            box([0, 0.001, z], [1.731, 0.002, 0.015], .slate)
        }
        // A fallen conductor behind the figure. The excerpt has no scale or finish line.
        for i in -4 ... 3 {
            func wire(_ j: Int) -> V3 { [Float(j) * 0.235, 0.04, -0.952 + 0.062 * sin(Float(j))] }
            rod(wire(i), wire(i + 1), radius: 0.04, .ink)
        }
        floorShuffle(t, start: -0.405, fromCar: false)
    }

    mutating func sillJump(_ t: Float) {
        carThreshold()
        let crouch = phase(t, 0, 0.22)
        let push = phase(t, 0.22, 0.31)
        let air = min(1, max(0, (t - 0.31) / 0.39))
        let land = phase(t, 0.7, 0.81)
        let settle = phase(t, 0.81, 1)
        let level = 0.412 * (1 - air) + 0.236 * 4 * air * (1 - air)
        let bend = 0.245 * (crouch - push) + 0.201 * land - 0.13 * settle
        let lean = 0.075 + 0.271 * (crouch - push) + 0.123 * (land - settle)
        let z = -0.428 + 1.025 * air
        let hip = V3(0, level + 1.206 - bend, z - 0.046 - 0.436 * bend)
        let body = FloorBody(hip: hip, frame: pitchOnFloor(lean), tint: .blue)
        floorTrunk(body, gaze: 0.126)
        for side: Float in [-1, 1] {
            let ankle = V3(0.09 * side, 0.109 + level, z)
            floorLeg(hip + floorRight * side * 0.146, ankle, pole: floorFront, foot: pitchOnFloor(0))
            // Keep both elbows tucked in and the hands against the chest throughout the jump.
            floorArm(body, side, to: body.point(side * 0.151, 0.476, 0.251),
                     fingers: body.frame.act([-side * 0.54, 0.83, 0.11]),
                     palm: body.frame.act([0, 0, -1]), pole: body.frame.act([side * 0.11, -1, 0.23]), grip: 0.28)
            contact([ankle.x, 0.412, -0.36], width: 0.226, depth: 0.481, strength: 0.47 * (1 - phase(air, 0, 0.23)))
        }
    }

    mutating func landingShuffle(_ t: Float) {
        carThreshold()
        floorShuffle(t, start: 0.597, fromCar: true)
    }
}

private extension SceneDrawing {
    mutating func protectFace(_ body: FloorBody, side: Float, cover: Float) {
        let arc = sin(.pi * cover)
        let x = 0.344 - 0.273 * cover + 0.103 * arc
        let wrist = body.point(side * x, -0.072 + 0.917 * cover, 0.161 + 0.052 * cover + 0.361 * arc)
        let direction = body.frame.act([0, -1 + 2 * cover, 0.17 * (1 - cover) + arc])
        let normal = body.frame.act([-side * (1 - cover), 0, -cover])
        let pole = body.frame.act([side * 0.24, -cover, -1 + 2 * cover])
        floorArm(body, side, to: wrist, fingers: direction, palm: normal, pole: pole)
    }

    mutating func armsClose(_ body: FloorBody, _ side: Float) {
        floorArm(body, side, to: body.point(side * 0.332, 0.012, 0.211), fingers: body.frame.act([0, -1, 0.51]),
                 palm: -side * floorRight, pole: [0.12 * side, -0.1, -1], grip: 0.29)
    }

    /// Only the threshold of an already open door is shown. The sole plane is y = 0.412.
    mutating func carThreshold() {
        floorSlab(width: 2.904, depth: 3.88)
        box([0, 0.307, -0.844], [2.747, 0.21, 1.572], .slate, radius: 0.058)
        box([0, 0.36, -0.09], [2.698, 0.104, 0.114], .brass, radius: 0.031)
        for side: Float in [-1, 1] {
            let center = V3(side * 1.01, 0.317, -0.254)
            let axle = pitchOnFloor(.pi / 2)
            cylinder(center, radius: 0.317, height: 0.27, .rubber, rotation: axle)
            cylinder(center + floorFront * 0.142, radius: 0.171, height: 0.026, .aluminum, rotation: axle)
        }
        box([-0.797, 1.263, -0.035], [0.097, 1.821, 0.162], .blue, radius: 0.039)
        box([-0.794, 0.773, 0.575], [0.087, 0.706, 1.175], .blue, radius: 0.039)
        box([-0.794, 1.484, 0.575], [0.036, 0.746, 1.17], .glass, radius: 0.017)
        box([-0.794, 1.872, 0.575], [0.085, 0.045, 1.176], .blue, radius: 0.02)
        box([-0.794, 1.483, 1.158], [0.085, 0.767, 0.045], .blue, radius: 0.02)
        box([-0.721, 0.991, 0.823], [0.084, 0.063, 0.24], .silver, radius: 0.027)
        box([0.604, 1.217, -1.387], [0.953, 1.614, 0.29], .slate, radius: 0.13)
        box([0.604, 0.655, -1.002], [0.91, 0.234, 0.749], .fabric, radius: 0.1)
        for i in 0 ... 3 {
            box([0.523, 0.002, 0.635 + 0.327 * Float(i)], [0.223, 0.004, 0.023], .amber)
        }
    }

    mutating func floorShuffle(_ t: Float, start: Float, fromCar: Bool) {
        // Each foot slides until its heel is level with the toe of the other foot. The last slide brings the feet together.
        let shoe: Float = 0.398
        let progress = phase(t, 0, 1)
        let beat = progress * 3
        let wave = sin(.pi * beat)
        let z = start + progress * 2 * shoe
        let initial = fromCar ? 1 - phase(t, 0, 0.18) : 0
        let hip = V3(0.047 * wave, 1.177 - 0.042 * initial, z - 0.046 - 0.031 * initial)
        let body = FloorBody(hip: hip, frame: pitchOnFloor(0.075), tint: .blue)
        floorTrunk(body, gaze: 0.126)
        for side: Float in [-1, 1] {
            let advance = side < 0 ? phase(beat, 0, 1) + phase(beat, 2, 3) : 2 * phase(beat, 1, 2)
            let foot = V3(side * 0.09, 0.109, start + shoe * advance)
            floorLeg(hip + side * 0.146 * floorRight, foot, pole: floorFront, foot: pitchOnFloor(0))
            armsClose(body, side)
        }
    }
}

extension SceneDrawing {
    mutating func restAfterFall(_ t: Float) {
        floorSlab(width: 2.01, depth: 3.52)
        crawlAcrossFloor(0, start: 0, distance: 0, low: false, turn: 0)
        // The locator moves, not the person. It gives no result for the check.
        let z = 0.961 - 1.937 * phase(t, 0.03, 0.97)
        for side: Float in [-1, 1] {
            let x = 0.57 * side
            rod([x, 0.02, z - 0.117], [x, 0.02, z + 0.117], radius: 0.02, .amber)
            rod([x, 0.02, z], [x - 0.103 * side, 0.02, z], radius: 0.02, .amber)
        }
    }

    mutating func rollToSupport(_ t: Float) {
        supportSeat()
        let turn = phase(t, 0.01, 0.59)
        let crawl = phase(t, 0.59, 0.845)
        crawlAcrossFloor(crawl, start: -0.727, distance: 0.727, low: false, turn: turn, hold: phase(t, 0.845, 1))
    }

    mutating func riseToSeat(_ t: Float) {
        supportSeat()
        let transfer = phase(t, 0, 0.28)
        let plant = phase(t, 0.045, 0.295)
        let rise = phase(t, 0.31, 0.62)
        let turn = phase(t, 0.63, 0.815)
        let sit = phase(t, 0.803, 0.983)
        let bend = 0.371 * sin(.pi * sit)
        let forward = simd_quatf(angle: .pi / 2 * turn, axis: floorUp)
        let angle = Float.pi / 2 * (1 - transfer) + 0.41 * (transfer - rise) + 0.055 * rise + bend
        let left = phase(t, 0.638, 0.718)
        let right = phase(t, 0.721, 0.805)
        let shift = 0.049 * transfer - 0.11 * rise + 0.061 * turn
            + 0.064 * (sin(.pi * left) - sin(.pi * right))
        let hip = V3(shift - 0.567 * sit, 0.674 + 0.503 * rise - 0.426 * sit, 0.056 * transfer + 0.166 * rise)
        let body = FloorBody(hip: hip, frame: forward * pitchOnFloor(angle), tint: .blue, older: true)
        floorTrunk(body)
        for side: Float in [-1, 1] {
            let move = side < 0 ? plant : phase(t, 0.315, 0.519)
            let sweep = sin(.pi * move)
            // The other sole carries the load while this foot turns to face away from the seat.
            let pivot = side < 0 ? left : right
            let yaw = simd_quatf(angle: .pi / 2 * pivot, axis: floorUp)
            let lift = Float.pi / 2 * (1 - move)
            let radius = 0.109 * cos(lift) + 0.288 * sin(lift)
            let offset = V3(0.146 * side, 0, 0)
            let x = (offset.x + 0.204 * side * sweep) * (1 - pivot)
            let z = -0.5215 + (0.744 - 0.146 * side) * move
            let ankle = V3(x, radius + 0.062 * sweep + 0.052 * sin(.pi * pivot), z)
            let foot = yaw * pitchOnFloor(lift)
            let axis = forward.act(floorFront) + floorRight * (0.53 * side * sweep)
            floorLeg(hip + forward.act(offset), ankle, pole: axis, foot: foot)
            let relax = side < 0 ? phase(t, 0.635, 0.87) : transfer
            let start = side < 0 ? railWrist : V3(0.319, 0.043, 0.686)
            let resting = body.point(side * (0.341 - 0.164 * sit), 0.077 + 0.091 * sit, 0.243 + 0.089 * sit)
            var target = floorBlend(start, resting, relax)
            target.y += 0.173 * sin(.pi * relax)
            let direction = floorBlend(floorRight, forward.act(floorFront), relax)
            floorArm(body, side, to: target, fingers: side < 0 ? direction : forward.act(floorFront),
                     palm: -floorUp, pole: forward.act([side * 0.59, -0.56, -0.88]), grip: side < 0 ? 1 - relax : 0)
        }
    }
}

private extension SceneDrawing {
    var railWrist: V3 { [-0.462, 1.122, 0.568] }

    mutating func supportSeat() {
        floorSlab(width: 2.82, depth: 4.304)
        box([-0.655, 0.545, 0.188], [0.701, 0.112, 0.802], .wood, radius: 0.043)
        box([-0.987, 1.034, 0.188], [0.099, 0.927, 0.803], .slate, radius: 0.043)
        for x: Float in [-0.949, -0.364] {
            for z: Float in [-0.152, 0.528] {
                cylinder([x, 0.251, z], radius: 0.052, height: 0.502, .wood)
                contact([x, 0, z], width: 0.227, depth: 0.227)
            }
        }
        cylinder([-0.352, 0.83, 0.568], radius: 0.039, height: 0.51, .slate)
        rod([-0.99, 1.068, 0.568], [-0.303, 1.068, 0.568], radius: 0.038, .wood)
        rod([-0.47, 1.068, 0.568], [-0.312, 1.068, 0.568], radius: 0.039, .brass)
    }

    /// The trailing hand and the opposite knee stay on the floor. Compute the hip height
    /// from the span of the knees. The unloaded knee arcs out and returns to the same track.
    mutating func crawlAcrossFloor(_ t: Float, start: Float, distance: Float, low: Bool,
                                   turn: Float = 1, hold: Float = 0) {
        let stride = FootTravel(t, distance: distance, count: low ? 6 : 3, clearance: 0.18)
        let span = 0.5 * (stride.left.x - stride.right.x)
        let mid = start + 0.5 * (stride.left.x + stride.right.x)
        let roll = Float.pi * (1 - turn)
        let radial = max(0, sin(roll))
        let sideFrame = simd_quatf(angle: roll, axis: floorFront)
        let push = phase(turn, 0.5, 1)
        let floorHeight = max(0.21, 0.099 + 0.293 * radial)
        let sway = (stride.left.y - stride.right.y) * 0.197
        let crawlHeight = 0.104 + sqrt(0.57 * 0.57 - span * span - sway * sway)
        let y = floorHeight + (crawlHeight - floorHeight) * push
        let angle = Float.pi / 2 + (low ? 0.227 : 0)
        let body = FloorBody(hip: [sway, y, mid], frame: sideFrame * pitchOnFloor(angle),
                             tint: low ? .teal : .blue, older: !low)
        floorTrunk(body, gaze: low ? -0.563 : 0)
        for side: Float in [-1, 1] {
            let swing = side < 0 ? stride.left : stride.right
            let hand = side < 0 ? stride.right : stride.left
            let hip = body.point(0.146 * side, 0, 0)
            let knee: V3
            if turn < 1 {
                let kneeY = 0.104 + 0.146 * (1 + side) * radial
                let dz = sqrt(max(0, 0.57 * 0.57 - (hip.y - kneeY) * (hip.y - kneeY)))
                knee = [hip.x, kneeY, mid - dz]
            } else {
                let kneeX = side * (0.146 + swing.y)
                let dx = kneeX - hip.x
                let dy = sqrt(0.57 * 0.57 - span * span - dx * dx)
                knee = [kneeX, y - dy, start + swing.x]
            }
            let ankleY = 0.11 * max(0, -cos(roll)) + 0.288 * max(0, cos(roll)) + 0.241 * radial
                + 0.146 * side * radial + 0.36 * swing.y
            let dy = ankleY - knee.y
            let ankle = V3(knee.x, ankleY, knee.z - sqrt(0.553 * 0.553 - dy * dy))
            recoveryLeg(hip, knee, ankle)
            floorShoes(ankle, orientation: sideFrame * pitchOnFloor(.pi / 2))
            contact([knee.x, 0, knee.z], width: 0.409, depth: 0.411, strength: max(0.05, 0.717 - 2.7 * knee.y))
            let planted = V3(0.319 * side, 0.043 + 0.49 * hand.y, 0.686 + start + hand.x)
            if low {
                floorPalm(body, side, planted)
            } else {
                let reach = phase(turn, side < 0 ? 0.05 : 0.23, side < 0 ? 0.47 : 0.71)
                let rest = body.point(side * 0.381, -0.054, -0.045)
                let palm = floorBlend(rest, planted, reach)
                let lift = side < 0 ? hold : 0
                let wrist = floorBlend(palm, railWrist, lift)
                let axis = floorBlend(body.frame.act([0, -1, 0]), floorFront, reach) + floorRight * 0.64 * sin(.pi * reach)
                let direction = floorBlend(axis, floorRight, lift)
                let pole = V3(side * 0.51, 0.139 + 0.72 * sin(.pi * turn), -0.83)
                floorArm(body, side, to: wrist, fingers: direction, palm: -floorUp, pole: pole, grip: lift)
                contact([wrist.x, 0, wrist.z], width: 0.241, depth: 0.331, strength: 0.41 * reach * (1 - lift))
            }
        }
    }
}
#endif
