import simd
import Foundation

private let upAxis = V3(0, 1, 0)

extension Mannequin {
    var headCenter: V3 { hip + torso.act([0, 0.786, 0]) + upAxis * 0.164 }

    static func seated(_ x: Float, _ yaw: Float, _ lean: Float, _ gaze: Float) -> Self {
        Self(x: x, yaw: yaw, shirt: x < 0 ? .teal : .blue, shin: 0, thigh: .pi / 2,
             lean: lean, gaze: gaze)
    }
}

extension SceneDrawing {
    mutating func selfCheck(_ t: Float, alternate: Bool) {
        observerFloor(3.34, 2.14)
        for i in 0 ... 3 {
            let x = -1.36 + 0.16 * Float(i)
            box([x, 0.155, -0.64], [0.197, 0.13, 0.13], .clay, radius: 0.017,
                rotation: simd_quatf(angle: 0.67 * Float(i), axis: upAxis))
        }
        let inspect = phase(t, 0, 0.33)
        let offer: Float = alternate ? 0 : phase(t, 0.48, 0.97)
        let angle = 0.17 * inspect - 0.095 * offer
        let neighbour = Mannequin(x: -0.84, yaw: 0.98, shirt: .teal, shin: 0.04, thigh: 0.07, lean: 0.025, gaze: 0.08)
        person(neighbour, reach: 0.07)
        let helper = Mannequin(x: 0.84, yaw: -0.89, shirt: .blue, shin: angle, thigh: angle + 0.09,
                               lean: 0.15 * inspect, gaze: 0.83 * (inspect - offer))
        observerBody(helper, turn: -0.51 * offer, seated: false)
        for side: Float in [-1, 1] {
            leg(helper, side: side)
            arm(helper, side: side, reach: side > 0 ? 0.2 * inspect : 0.21 * inspect + 0.68 * offer,
                grip: nil, grasp: 0)
        }
    }

    mutating func uprightSeat(_ t: Float) {
        let lift = phase(t, 0.12, 0.81)
        let patient = Mannequin.seated(-0.67, 1.25, 0.52 * (1 - lift), 0.38 * (1 - lift))
        let helper = Mannequin(x: 0.89, yaw: -1.08, shirt: .blue, shin: 0.15, thigh: 0.24,
                               lean: 0.21 - 0.1 * lift, gaze: 0.54 - 0.17 * lift)
        observerFloor(3.7, 2.15)
        observerBody(patient, turn: 0.03)
        restingHands(patient)
        person(helper, reach: 0.26 + 0.26 * phase(t, 0.1, 0.65))
        speech(helper, turn: 0, amount: syllable(t, 0.08) + syllable(t, 0.7))
    }

    mutating func responseWatch(_ t: Float, alternate: Bool) {
        let time = alternate ? min(t, 0.5) : t
        let check = phase(time, 0.28, 0.46) - phase(time, 0.54, 0.68) + phase(time, 0.81, 1)
        let breath: Float = alternate ? 0 : phase(t, 0.18, 0.47) - phase(t, 0.5, 0.72) + phase(t, 0.8, 1)
        let reply: Float = alternate ? 0 : syllable(t, 0.216) + syllable(t, 0.776)
        let person = Mannequin.seated(-0.76, 0.71, -0.08, 0.07)
        let watcher = Mannequin.seated(0.84, -1.17, 0.12 + 0.17 * check, 0.064 + 0.36 * check)
        observerFloor(3.68, 2.26)
        observerBody(person, turn: 0.34, closed: alternate, breath: breath)
        restingHands(person)
        speech(person, turn: 0.34, amount: reply)
        observerBody(watcher, turn: -0.26 + 0.15 * check)
        restingHands(watcher)
        speech(watcher, turn: -0.26 + 0.15 * check, amount: syllable(time, 0.01) + syllable(time, 0.57))
    }

    mutating func coolingWatch(_ t: Float) {
        observerFloor(3.8, 2.55)
        let patient = Mannequin.seated(-0.9, 0.48, -0.07, 0.08)
        observerBody(patient, turn: 0.16)
        restingHands(patient)
        let neck = patient.hip + patient.torso.act([0, 0.737, -0.045])
        box(neck, [0.48, 0.089, 0.209], .water, radius: 0.038, rotation: patient.torso)
        for sign: Float in [-1, 1] {
            let end = neck + patient.torso.act([sign * 0.191, -0.137, 0.204])
            limb(neck + patient.right * sign * 0.18, end, width: 0.118, overlap: 0.06, profile: .sleeve, tint: .water)
        }
        let helper = Mannequin.seated(0.64, -1.02, 0.16, 0.16 - 0.17 * phase(t, 0.2, 0.8))
        observerBody(helper, turn: -0.35)
        restingHand(helper, side: 1)
        let angle = 0.27 + 0.4 * sin(5 * .pi * t - 0.5)
        let pose = simd_quatf(angle: angle, axis: [0, 0, 1])
        let handle = helper.chest + helper.forward * 0.54 - helper.right * 0.173 - upAxis * 0.14
        let axis = pose.act(upAxis)
        let grip = V3(0, 0, 1)
        let palm = pose.act([1, 0, 0])
        let wrist = handle - grip * 0.119 - palm * 0.038
        reachedHand(helper, -1, wrist, grip, palm, flex: 1)
        rod(handle - axis * 0.139, handle + axis * 0.273, radius: 0.023, .wood)
        let pivot = handle + axis * 0.18
        for i in -4 ... 4 {
            let frame = simd_quatf(angle: angle + Float(i) * 0.165, axis: [0, 0, 1])
            let rib = frame.act(upAxis)
            box(pivot + rib * 0.172, [0.066, 0.325, 0.022], i.isMultiple(of: 2) ? .amber : .gold,
                radius: 0.009, rotation: frame)
            rod(pivot, pivot + rib * 0.299, radius: 0.006, .wood)
        }
    }

    mutating func warmConversation(_ t: Float) {
        let pause = phase(t, 0.1, 0.32) - phase(t, 0.39, 0.63)
        observerFloor(3.36, 2.32)
        let places = [Mannequin.seated(-0.467, 0.53, 0.09, 0.12), .seated(0.477, -0.87, 0.16, 0.08)]
        for place in places { observerSeat(place) }
        func seated(_ look: ScenePerson.Look, _ place: Mannequin, lean: Float, shirt: SceneTint, gear: [ScenePerson.Gear: SceneTint?] = [:]) -> ScenePerson {
            let height = place.hip.y - 0.151 - 0.09
            return ScenePerson(look, .sit(height / ScenePerson.roomScale, lean: lean), at: [place.hip.x, 0.09, place.hip.z], yaw: place.yaw, shirt: shirt, gear: gear)
        }
        let talk = syllable(t, 0.17) + syllable(t, 0.71), listen = phase(t, 0.2, 0.36) - phase(t, 0.6, 0.74)
        var patient = seated(.second, places[0], lean: 0.1, shirt: .teal, gear: [.jacket: .sage, .hat: .fabric, .gloves: .graphite])
        var helper = seated(.helper, places[1], lean: 0.2 + 0.08 * pause, shirt: .blue)
        let faces = [patient, helper].map { $0.joints.position("head") + [0, 0.05, 0] }
        func look(_ person: inout ScenePerson, at point: V3, from eyes: V3, nod: Float) {
            let way = point - eyes
            person.pose.head = CPRPoses.yaw(atan2(way.x, way.z)) * CPRPoses.tilt(nod)
            person.pose.gaze = point
        }
        look(&patient, at: faces[1], from: faces[0], nod: 0.06 + 0.1 * sin(.pi * phase(t, 0.36, 0.5)) + 0.1 * sin(.pi * phase(t, 0.86, 1)))
        look(&helper, at: faces[0], from: faces[1], nod: 0.04 - 0.05 * pause)
        patient.expression = .mix(.calm, .attention, listen)
        helper.expression = .mix(.relaxed, .speech, min(1, talk))
        let open = phase(t, 0.04, 0.2) - phase(t, 0.3, 0.5) + phase(t, 0.62, 0.74) - phase(t, 0.84, 1)
        let front = CPRPoses.yaw(places[1].yaw), chest = helper.joints.position("spine01")
        helper.touch(.right, chest + front.act([-0.27, -0.19, 0.5]), fingers: front.act([0.25, 0.25, 1]), palm: front.act([0.55, 1, -0.2]),
                     elbow: front.act([-0.5, -1, -0.2]), amount: open)
        person(patient, floor: 0.09)
        person(helper, floor: 0.09)
        speech(from: helper, amount: talk)
    }

    mutating func conversationCheck(_ t: Float, alternate: Bool) {
        let look = phase(t, 0.32, 0.61) - phase(t, 0.71, 0.94)
        observerFloor(3.73, 2.19)
        let patient = Mannequin.seated(-0.59, 0.81, -0.07, 0.032 + 0.09 * phase(t, 0.14, 0.33))
        let helper = Mannequin.seated(0.585, -0.9, 0.18 + 0.15 * look, 0.01 + 0.37 * look)
        let breath = (1 - cos(2 * .pi * t)) / 2
        observerBody(patient, turn: 0.23, closed: alternate, breath: breath)
        restingHands(patient)
        observerBody(helper, turn: -0.47 + 0.12 * look)
        restingHands(helper)
        speech(helper, turn: -0.47, amount: syllable(t, 0.01) + (alternate ? 0 : syllable(t, 0.79)))
        cylinder([-1.44, 0.945, 0.53], radius: 0.106, height: 0.32, .glass)
        cylinder([-1.44, 0.955, 0.53], radius: 0.107, height: 0.135, .amber)
        cylinder([-1.44, 1.136, 0.53], radius: 0.081, height: 0.066, .blue)
        box([-1.44, 0.745, 0.53], [0.39, 0.08, 0.39], .wood, radius: 0.017)
        cylinder([-1.44, 0.3975, 0.53], radius: 0.053, height: 0.615, .graphite)
        cylinder([-1.44, 0.113, 0.53], radius: 0.186, height: 0.046, .graphite)
        contact([-1.44, 0.09, 0.53], width: 0.427, depth: 0.427)
    }

    mutating func introduction(_ t: Float) {
        let indicate = phase(t, 0.45, 0.82)
        let patient = Mannequin.seated(-0.88, 0.65, 0.09, 0.09)
        let helper = Mannequin.seated(0.57, -0.72, 0.07, 0.09)
        observerFloor(3.88, 2.15)
        observerBody(patient, turn: 0.38)
        restingHands(patient)
        observerBody(helper, turn: -0.44 + 0.38 * indicate)
        restingHand(helper, side: -1)
        let touch = phase(t, 0, 0.29)
        let a = helper.hip + helper.torso.act([0.237, 0.205, 0.289])
        let b = helper.hip + helper.torso.act([0.179, 0.483, 0.252])
        let c = helper.chest + V3(0.57, -0.02, 0.2)
        let wrist = a + (b - a) * touch + (c - b) * indicate
            + helper.forward * (0.22 * sin(.pi * indicate))
        let direction = simd_normalize(-helper.right * (1 - indicate) + upAxis * 0.58 + V3(indicate, 0, 0))
        reachedHand(helper, 1, wrist, direction, -helper.forward, flex: 0.15,
                    elbowPole: helper.right * 0.3 + helper.forward * 0.2 - upAxis)
        let house = V3(1.54, 1.707, -0.38)
        box(house, [0.454, 0.415, 0.081], .porcelain, radius: 0.035)
        box(house + [0, -0.088, 0.051], [0.136, 0.221, 0.022], .teal, radius: 0.01)
        for side: Float in [-1, 1] {
            rod(house + [0.27 * side, 0.19, 0], house + [0, 0.409, 0], radius: 0.042, .brass)
        }
        speech(helper, turn: -0.44 + 0.38 * indicate, amount: syllable(t, 0.12) + syllable(t, 0.69))
    }
}

extension SceneDrawing {
    mutating func observerFloor(_ width: Float, _ depth: Float) {
        box([0, 0.04, 0], [width, 0.1, depth], .silver, radius: 0.048)
        contact([0, -0.01, 0], width: width + 0.41, depth: depth + 0.32)
    }

    mutating func observerBody(
        _ model: Mannequin, turn: Float, seated: Bool = true, closed: Bool = false, breath: Float = 0
    ) {
        let rotation = simd_quatf(angle: turn, axis: upAxis) * model.look
        let neck = model.hip + model.torso.act([0, 0.657, 0])
        rod(neck, model.headCenter, radius: 0.084, .skin)
        face(at: model.headCenter, look: rotation, tiedHair: model.shirt == .blue, closedEyes: closed)
        recoveryTorso(model.hip, model.torso, model.shirt, pelvis: model.facing, breath: breath)
        guard seated else { return }
        observerSeat(model)
        for side: Float in [-1, 1] { leg(model, side: side) }
    }

    private mutating func observerSeat(_ model: Mannequin) {
        let seat = model.hip - upAxis * 0.2 + model.forward * 0.078
        box(seat, [0.832, 0.098, 0.727], .wood, radius: 0.031, rotation: model.facing)
        let back = seat - model.forward * 0.325
        let recline = min(0, asin(simd_dot(model.torso.act(upAxis), model.forward)))
        let board = model.facing * simd_quatf(angle: 0.82 * recline, axis: [1, 0, 0])
        box(back + board.act([0, 0.425, 0]), [0.81, 0.802, 0.074], .slate, radius: 0.031, rotation: board)
        for side: Float in [-1, 1] {
            for end: Float in [-1, 1] {
                let foot = seat + model.right * side * 0.324 + model.forward * end * 0.286
                cylinder([foot.x, 0.3015, foot.z], radius: 0.039, height: 0.423, .graphite)
                contact([foot.x, 0.09, foot.z], width: 0.137, depth: 0.137)
            }
        }
    }

    mutating func reachedHand(_ model: Mannequin, _ side: Float, _ wrist: V3,
                              _ forward: V3, _ normal: V3, flex: Float = 0.1, elbowPole: V3? = nil) {
        let shoulder = model.shoulder(side: side, reach: 0.22)
        let away = model.right * side
        let pole = away * 0.65 - model.forward * 0.75 - upAxis * 0.36
        recoveryArm(shoulder, wrist, pole: elbowPole ?? pole, model.shirt)
        let palm = simd_normalize(normal - forward * simd_dot(forward, normal))
        fingers(wrist: wrist, forward: forward, palm: palm, side: side, flex: flex)
    }

    mutating func restingHand(_ model: Mannequin, side: Float) {
        let target = model.hip + model.right * (side * 0.176) + model.forward * 0.333 + upAxis * 0.168
        reachedHand(model, side, target, model.forward, -upAxis)
    }

    mutating func restingHands(_ model: Mannequin) {
        for side: Float in [-1, 1] { restingHand(model, side: side) }
    }

    func syllable(_ t: Float, _ start: Float) -> Float {
        phase(t - start, 0, 0.084) - phase(t - start, 0.137, 0.206)
    }

    mutating func speech(_ model: Mannequin, turn: Float, amount: Float) {
        let frame = simd_quatf(angle: turn, axis: upAxis) * model.look
        speech(model.headCenter + frame.act([0, -0.068, 0.175]), frame, amount)
    }

    mutating func speech(from person: ScenePerson, amount: Float) {
        let joints = person.joints, frame = joints.turn("head")
        speech(joints.position("head") + frame.act(V3(0, -0.041, 0.15) * person.scale), frame, amount)
    }

    private mutating func speech(_ mouth: V3, _ frame: simd_quatf, _ amount: Float) {
        for i in 0 ... 2 {
            let p = mouth + frame.act([0, 0, 0.074 * Float(i + 1)])
            let open = max(0.001, amount - Float(i) * 0.173)
            group(visible: open > 0.04) { draw in
                draw.ball(p, [0.035, 0.16 * open, 0.035], .amber, rotation: frame)
            }
        }
    }
}
