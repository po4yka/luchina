#if DEBUG
import Foundation
import simd

private let up = V3(0, 1, 0)
private let forward = V3(0, 0, 1)
private let lateral = V3(1, 0, 0)

extension SceneDrawing {
    mutating func feverLayers(_ t: Float) {
        let child = ChildPose(tilt: 0)
        let rise = 0.017 * (1 - cos(5.14 * t))
        childOnSupport(child, full: true, rise: rise)
        // The child stays clothed. The extra layers and the sponge have their own shelf.
        let pad = V3(child.center.x, ChildPose.support, 0)
        box(pad, [0.486, 0.007, 0.631], .fabric, radius: 0.003)
        for side: Float in [-1, 1] {
            ball(pad + [0, 0.02, 0.257 * side], [0.463, 0.113, 0.148], .fabric)
        }
        let shelf = V3(-0.26, 0.032, -0.924)
        box(shelf, [1.694, 0.064, 0.562], .wood, radius: 0.03)
        contact([shelf.x, 0, shelf.z], width: 1.844, depth: 0.634)
        let gap = 0.102 * phase(t, 0.11, 0.71)
        for i in 0 ..< 3 {
            let center = shelf + V3(0.34, 0.084 + Float(i) * 0.104, 0.046 - gap)
            box(center, [0.786, 0.104, 0.392], i == 1 ? .sage : .teal, radius: 0.048)
            box(center + [0.237, 0, 0], [0.076, 0.108, 0.394], .fabric, radius: 0.025)
        }
        let dish = shelf + V3(-0.451, 0.057, 0.044 - gap)
        cylinder(dish, radius: 0.202, height: 0.05, .sky)
        washSponge(dish + [0, 0.082, 0], scale: 1.8)
    }

    mutating func spongeWash(_ t: Float) {
        let baby = InfantPose(origin: [0, 0.235, 0], frame: simd_quatf(angle: .pi, axis: lateral))
        box([0.049, 0.04, 0], [1.416, 0.08, 0.842], .silver, radius: 0.039)
        contact([0.049, 0, 0], width: 1.628, depth: 1)
        contact([-0.399, 0.08, 0], width: 0.352, depth: 0.364)
        box([0.154, 0.093, 0], [0.827, 0.029, 0.47], .fabric, radius: 0.014)
        contact([0.086, 0.1075, 0], width: 0.661, depth: 0.341)
        clothedInfant(baby, breath: 0.009 * (1 - cos(7 * t)))
        // The visible hand is bare. The romper stays on and there is no stream above the head.
        let elbow = baby.point(-0.148, -0.092, -0.26)
        let wrist = baby.point(-0.277, -0.131, -0.231)
        let hand = wrist + simd_normalize(wrist - elbow) * 0.034
        let press = phase(t, 0.063, 0.51) - phase(t, 0.681, 0.982)
        let center = hand + V3(0.013, 0.065 + 0.156 * (1 - press), 0.16 * (1 - press))
        washSponge(center, scale: 1)
        let adultWrist = center + V3(0, 0.066, 0.088)
        let adultElbow = adultWrist + simd_normalize(V3(0.66, 0.495, 1)) * 0.37
        limb(adultElbow, adultWrist, width: AdultFigure.forearmWidth, overlap: 0.039, profile: .forearm, tint: .skin)
        rod(adultElbow, adultElbow + simd_normalize(adultWrist - adultElbow) * 0.117,
            radius: 0.091, .blue)
        fingers(wrist: adultWrist, forward: -forward, palm: -up, side: 1, flex: 0.138)
    }

    mutating func evacuationWear(_ t: Float) {
        let check = phase(t, 0.13, 0.68)
        let person = outdoorFigure(lean: 0.036 + check * 0.071, pitch: check * 0.44)
        for side: Float in [-1, 1] {
            coveredArm(person, side, bend: side > 0 ? check : 0.04)
            let ankle = person.ankle + lateral * side * 0.19
            cylinder(ankle + up * 0.131, radius: 0.105, height: 0.091, .graphite)
            cylinder(ankle + up * 0.164, radius: 0.106, height: 0.026, .brass)
        }
        let crown = person.headCenter + person.look.act([0, 0.131 + 0.138 * (1 - phase(t, 0, 0.31)), -0.014])
        ball(crown, [0.375, 0.211, 0.396], .teal, rotation: person.look)
        ball(crown + person.look.act([0, -0.045, 0.154]), [0.328, 0.037, 0.264], .teal, rotation: person.look)
    }

    mutating func winterLayers(_ t: Float) {
        let person = outdoorFigure(lean: 0.022, pitch: 0.018)
        let cover = phase(t, 0.28, 0.8)
        let head = person.headCenter
        ball(head + up * 0.124, [0.366, 0.251, 0.403], .slate)
        cylinder(head + up * 0.078, radius: 0.196, height: 0.075, .gold)
        let scarf = head - up * (0.186 - 0.083 * cover)
        turned(scarf, [0.396, 0.114, 0.395], .knuckle, .amber)
        turned(scarf - up * 0.073, [0.412, 0.117, 0.386], .knuckle, .clay)
        box(scarf + [-0.073, -0.199, 0.19], [0.11, 0.359, 0.063], .clay, radius: 0.025)
        // The right side stays open. Both arcs share the waist and have distinct radii.
        for layer in 0 ... 1 {
            let gap = Float(layer) * (0.045 + 0.062 * (1 - phase(t, 0, 0.51)))
            for i in 0 ... 9 {
                let angle = Float(i) * 0.385 - 2.76
                let x = (0.31 + gap) * sin(angle)
                let z = (0.25 + gap) * cos(angle)
                let tile = person.hip + V3(x, 0.381, z)
                let pose = simd_quatf(angle: angle, axis: up)
                box(tile, [0.165, 0.59, 0.04], layer == 0 ? .sage : .teal, radius: 0.016, rotation: pose)
                box(tile - up * 0.271, [0.167, 0.037, 0.044], .fabric, radius: 0.011, rotation: pose)
            }
        }
        for side: Float in [-1, 1] {
            coveredArm(person, side, bend: 0.33 + 0.09 * cover, mittens: true)
            let ankle = person.ankle + lateral * side * 0.19
            cylinder(ankle + up * 0.109, radius: 0.112, height: 0.271, .rubber)
            cylinder(ankle + up * 0.236, radius: 0.118, height: 0.037, .amber)
            ball(ankle + [0, -0.024, 0.099], [0.207, 0.125, 0.384], .rubber)
        }
    }

    mutating func coolCloth(_ t: Float) {
        let bend = phase(t, 0.02, 0.54) - 0.31 * phase(t, 0.64, 0.97)
        let person = outdoorFigure(lean: 0.032, pitch: 0.24 + bend * 0.091)
        coveredArm(person, -1, bend: 0.09)
        coveredArm(person, 1, bend: bend, damp: t)
    }

    mutating func coldDoorway(_ t: Float) {
        floorSlab(width: 4.37, depth: 2.386)
        box([1.014, 0.001, 0], [2.218, 0.002, 2.284], .wood)
        box([-0.121, 0.003, 0], [0.079, 0.006, 2.22], .brass)
        box([-0.119, 1.257, -0.999], [0.174, 2.514, 0.198], .slate, radius: 0.023)
        box([0.985, 1.09, -1.02], [2.036, 2.18, 0.117], .porcelain, radius: 0.05)
        for index in 0 ... 6 {
            box([0.57 + Float(index) * 0.158, 0.551, -0.821], [0.142, 0.784, 0.17], .sand, radius: 0.06)
        }
        let gait = FootTravel(phase(t, 0.18, 0.84), distance: 2.81, count: 7)
        let origin = V3(-1.467, 0, 0.024)
        let tremor = sin(47 * t)
        walker(at: origin, gait: gait, shirt: .blue, pitch: 0.203 + 0.042 * tremor)
        // Use the same pelvic sway and vertical excursion as the walking model.
        let half = (gait.left.x - gait.right.x) * 0.5
        let sway = (gait.right.y - gait.left.y) * 0.37
        let shoulder = origin + V3(gait.advance + 0.032, 1.843 - 0.52 * half * half, -sway)
        for side: Float in [-1, 1] {
            let point = shoulder + V3(0, 0.028 + 0.036 * tremor, side * 0.282)
            ball(point, [0.249, 0.219, 0.223], .teal)
            limb(point, shoulder + [0, 0.089, side * 0.077],
                 width: 0.147, overlap: 0.021, profile: .sleeve, tint: .teal)
        }
        turned(shoulder + [0, 0.119 + 0.012 * tremor, 0], [0.336, 0.112, 0.334], .knuckle, .amber)
    }

    mutating func underArms(_ t: Float) {
        observerFloor(1.73, 2.32)
        let person = Mannequin.seated(0, 0, 0.065, 0.25)
        observerBody(person, turn: 0)
        let close = phase(t, 0.68, 0.99)
        // Open front of the wrap exposes both forearms and the supported thighs.
        box(person.hip + [0, 0.32, -0.232], [0.931, 0.86, 0.115], .sage, radius: 0.054)
        box(person.hip + [0, 0.144, 0.319], [0.731, 0.095, 0.624], .sage, radius: 0.04)
        box(person.hip + [0, -0.144, 0.682], [0.738, 0.649, 0.111], .sage, radius: 0.047)
        for side: Float in [-1, 1] {
            let p = phase(t, side > 0 ? 0.01 : 0.217, side > 0 ? 0.535 : 0.787)
            let reach = V3(0.247 * side, 0.21, 0.454)
            let target = V3(-0.144 * side, 0.503 + 0.061 * side, 0.231 - 0.049 * side)
            let wrist = person.hip + reach + (target - reach) * p + forward * (0.113 * sin(.pi * p))
            let aim = simd_normalize(V3(-side * (0.34 + p), 0.286 + 0.089 * p, 0.69 - 1.18 * p))
            reachedHand(person, side, wrist, aim, -forward, flex: 0.19, elbowPole: [side * 0.61, -1, 0.36])
            let edge = person.hip + V3(side * (0.522 - 0.061 * close), 0.322, 0.026)
            let fold = simd_quatf(angle: -side * 0.32 * close, axis: up)
            box(edge, [0.091, 0.847, 0.583], .sage, radius: 0.04, rotation: fold)
            rod(edge + fold.act([0, -0.416, 0.274]), edge + fold.act([0, 0.418, 0.274]), radius: 0.03, .teal)
        }
    }

    mutating func feetAtRest(_ t: Float) {
        let settle = phase(t, 0.07, 0.81)
        let person = Mannequin.seated(0, 0, 0.213 - 0.261 * settle, 0.462 - 0.34 * settle)
        observerFloor(1.715, 2.229)
        observerBody(person, turn: 0)
        restingHands(person)
        for side: Float in [-1, 1] {
            let center = person.ankle + V3(side * 0.19, -0.107, 0.089)
            box(center, [0.241, 0.004, 0.456], .brass, radius: 0.001)
        }
    }
}

private extension SceneDrawing {
    mutating func washSponge(_ point: V3, scale: Float) {
        box(point, V3(0.144, 0.064, 0.101) * scale, .gold, radius: 0.027 * scale)
        for i: Float in [-1, 0, 1] {
            ball(point + V3(i * 0.037, 0.011, 0.048) * scale, V3(repeating: 0.011 * scale), .amber)
        }
    }

    mutating func outdoorFigure(lean: Float, pitch: Float) -> Mannequin {
        observerFloor(1.58, 1.413)
        let person = Mannequin(x: 0, yaw: 0, shirt: .blue, shin: 0.068, thigh: 0.105, lean: lean, gaze: pitch)
        observerBody(person, turn: 0, seated: false)
        for side: Float in [-1, 1] { leg(person, side: side) }
        return person
    }

    mutating func coveredArm(
        _ person: Mannequin, _ side: Float, bend: Float, mittens: Bool = false, damp: Float? = nil
    ) {
        let upper = simd_normalize(V3(side * (mittens ? 0.388 : 0.169), -1, 0.061 + 0.36 * bend))
        let angle = 0.19 + 1.64 * bend
        let direction = V3(0, -cos(angle), sin(angle))
        let normal = V3(0, sin(angle), cos(angle))
        let shoulder = person.shoulder(side: side, reach: 0.1)
        let elbow = shoulder + upper * AdultFigure.upperArm
        let wrist = elbow + direction * AdultFigure.forearm
        let cuff = wrist - direction * 0.038
        ball(shoulder, V3(repeating: 0.214), person.shirt)
        limb(shoulder, elbow, width: 0.22, overlap: 0.144, profile: .sleeve, tint: person.shirt)
        ball(elbow, V3(repeating: 0.182), person.shirt)
        limb(elbow, wrist, width: AdultFigure.forearmWidth, overlap: 0.041, profile: .forearm, tint: .skin)
        limb(elbow, cuff, width: 0.196, overlap: 0.075, profile: .sleeve, tint: person.shirt)
        rod(cuff - direction * 0.028, cuff + direction * 0.016, radius: 0.09, .fabric)
        rod(cuff, cuff + direction * 0.012, radius: 0.092, .amber)
        if mittens {
            ball(wrist + direction * 0.084, [0.167, 0.278, 0.104], .amber,
                 rotation: simd_quatf(from: up, to: direction))
            ball(wrist + direction * 0.063 + normal * 0.064, [0.112, 0.127, 0.095], .gold)
        } else {
            fingers(wrist: wrist, forward: direction, palm: -lateral * side, side: side, flex: 0.13)
        }
        if let damp {
            // Small patches conform to the sleeve. Water falls down from its lower edge.
            for j in 0 ..< 4 {
                let wet = phase(damp, 0.025 * Float(j), 0.36 + Float(j) * 0.087)
                let point = elbow + direction * (0.058 + Float(j) * 0.055)
                let offset = lateral * (0.088 - Float(j) * 0.004)
                let frame = simd_quatf(from: up, to: direction)
                ball(point + offset, [0.026, 0.027 + 0.114 * wet, 0.014 + 0.099 * wet], .water, rotation: frame)
                let fall = (2.41 * damp + Float(j) / 4).truncatingRemainder(dividingBy: 1)
                let drip = point + lateral * 0.06 - up * (0.051 + 0.496 * fall)
                ball(drip, [0.029, 0.054, 0.029], .sky)
            }
        }
    }
}
#endif
