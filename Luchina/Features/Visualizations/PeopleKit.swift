import simd

extension ScenePerson {
    static let roomScale: Float = 1.37

    init(_ look: Look, _ pose: BodyPose, at place: V3 = .zero, yaw: Float = 0, scale: Float = roomScale,
         shirt: SceneTint? = nil, gear: [Gear: SceneTint] = [:], expression: SceneExpression = .calm) {
        self.init(look: look, pose: pose.placed(CPRPoses.yaw(yaw), place, scale: scale), scale: scale, shirt: shirt, gear: gear)
        self.expression = expression
    }

    mutating func touch(_ side: BodyPose.Side, _ goal: V3, fingers: V3, palm: V3, elbow: V3? = nil,
                        curl: SIMD8<Float> = BodyPose.softHand, amount: Float = 1) {
        let along = simd_normalize(fingers), out = simd_normalize(palm - along * simd_dot(palm, along))
        let hand = BodyPose.Hand(wrist: goal - (along * 0.08 + out * 0.022) * scale, fingers: along, palm: out,
                                 elbow: elbow ?? pose[side].elbow, curl: curl, spread: 0.05, thumb: 0.3)
        pose[side] = .mix(pose[side], hand, amount)
        if amount > 0 { clear(side) }
    }

    mutating func grip(_ side: BodyPose.Side, _ goal: V3, fingers: V3, palm: V3, radius: Float, elbow: V3? = nil, amount: Float = 1) {
        let along = simd_normalize(fingers), out = simd_normalize(palm - along * simd_dot(palm, along))
        let hand = BodyPose.Hand(wrist: goal - along * 0.075 * scale - out * (0.016 * scale + radius), fingers: along, palm: out,
                                 elbow: elbow ?? pose[side].elbow, curl: BodyPose.closedHand, thumb: 0.9)
        pose[side] = .mix(pose[side], hand, amount)
        if amount > 0 { clear(side) }
    }

    fileprivate mutating func clear(_ side: BodyPose.Side) {
        let shoulder = joints.position("upperarm01" + side.suffix), way = pose[side].wrist - shoulder, near = 0.165 * scale
        guard simd_length(way) < near else { return }
        pose[side].wrist = shoulder + simd_normalize(way + pose.chest.act([0, 0, 0.3 * (near - simd_length(way))])) * near
    }

    mutating func forearm(_ side: BodyPose.Side, from way: V3) {
        let back = simd_normalize(way), wrist = pose[side].wrist, level = V3(back.x, 0, back.z)
        let front = simd_length(level) > 0.05 ? -simd_normalize(level) : pose[side].fingers
        let elbow = wrist + back * 0.262 * scale, shoulder = elbow + simd_normalize(V3(0, 1, 0) - 0.3 * front) * 0.255 * scale
        let turn = CPRPoses.yaw(atan2(front.x, front.z))
        (pose.pelvis, pose.chest, pose.head) = (turn, turn, turn)
        pose[side].elbow = elbow - (shoulder + wrist) / 2
        for _ in 0 ..< 3 { pose.hips += shoulder - joints.position("upperarm01" + side.suffix) }
    }

    mutating func cup(_ side: BodyPose.Side, amount: Float = 1) {
        let joints = joints, front = joints.turn("head"), out = side.sign
        touch(side, joints.position("head") + front.act(V3(0.06 * out, -0.075, 0.15) * scale), fingers: front.act([-0.1 * out, 1, 0.75]),
              palm: front.act([-out, 0, 0.35]), elbow: front.act([out, -1, 0.1]), amount: amount)
    }
}

private extension BodyPose.Foot {
    var lowest: Float {
        let sole = BodyPose.toeJoint.y + BodyPose.ankleHeight, bend = CPRPoses.tilt(-toes)
        let toes = [V3(0, -sole, 0), [0, -sole, 0.055]].map { BodyPose.toeJoint + bend.act($0) }
        return (toes + [BodyPose.heel]).map { turn.act($0).y }.min() ?? 0
    }
}

extension BodyPose {
    static let softHand = SIMD8<Float>(0.15, 0.22, 0.26, 0.3, 0.34, 0, 0, 0)
    static let looseHand = SIMD8<Float>(0.2, 0.34, 0.4, 0.44, 0.48, 0, 0, 0)
    static let closedHand = SIMD8<Float>(0.65, 1.15, 1.2, 1.2, 1.2, 0, 0, 0)
    static let ankleHeight: Float = 0.094
    static let toeJoint = V3(0, -0.049, 0.147), heel = V3(0, -ankleHeight, -0.065)

    mutating func hang(_ swing: SIMD2<Float> = .zero) {
        let joints = BodyJoints(self, rig: .adult)
        for side in Side.allCases {
            let angle = (side == .left ? swing.x : swing.y) + 0.06, out = side.sign
            let arm = chest.act([0.13 * out, 0, 0]) + V3(0, -cos(angle), 0) + chest.act([0, 0, sin(angle)])
            self[side] = Hand(wrist: joints.position("upperarm01" + side.suffix) + simd_normalize(arm) * (0.505 - 0.04 * abs(angle)),
                              fingers: simd_normalize(arm) + chest.act([-0.06 * out, 0, 0.05]), palm: chest.act([-out, 0, -0.15]),
                              elbow: chest.act([0.35 * out, 0, -1]), curl: Self.looseHand, spread: 0.07, thumb: 0.5)
        }
    }

    static func stand(lean: Float = 0.03, weight: Float = 0, width: Float = 0.12) -> Self {
        let none = Hand(wrist: .zero, fingers: [0, -1, 0], palm: [1, 0, 0], elbow: [0, 0, -1])
        func foot(_ side: Side) -> Foot {
            Foot(ankle: [width * side.sign, ankleHeight, -0.01], turn: CPRPoses.yaw(0.12 * side.sign), knee: [0.12 * side.sign, 0, 1])
        }
        var pose = Self(hips: [0.05 * weight, 0.905 - 0.006 * abs(weight), -0.01], pelvis: simd_quatf(angle: -0.05 * weight, axis: [0, 0, 1]),
                        chest: simd_quatf(angle: 0.04 * weight, axis: [0, 0, 1]) * CPRPoses.tilt(lean), head: CPRPoses.tilt(lean + 0.06),
                        left: none, right: none, leftFoot: foot(.left), rightFoot: foot(.right))
        pose.hang()
        return pose
    }

    static func sit(_ height: Float, lean: Float = 0, feet: Float = 0.42, width: Float = 0.12) -> Self {
        var pose = stand(width: width)
        pose.hips = [0, height + 0.085, 0]
        pose.pelvis = CPRPoses.tilt(0.35 * lean - 0.1)
        pose.chest = CPRPoses.tilt(lean)
        pose.head = CPRPoses.tilt(lean * 0.6 + 0.05)
        for side in Side.allCases {
            pose[foot: side].ankle = [width * side.sign, ankleHeight, feet]
            pose[foot: side].knee = [0.1 * side.sign, 1, 0.6]
        }
        pose.restHands()
        return pose
    }

    mutating func restHands() {
        let joints = BodyJoints(self, rig: .adult)
        for side in Side.allCases {
            let hip = joints.position("upperleg01" + side.suffix), knee = joints.position("lowerleg01" + side.suffix)
            let along = simd_normalize(knee - hip), across = pelvis.act([side.sign, 0, 0]), up = simd_normalize(simd_cross(along, across)) * side.sign
            self[side] = Hand(wrist: hip + along * 0.235 + up * 0.105 - across * 0.01, fingers: along - 0.25 * across - 0.1 * up, palm: -up,
                              elbow: across - 0.5 * along - 0.4 * up, curl: Self.softHand, thumb: 0.2)
        }
    }

    static func kneel(lean: Float = 0.06, hips: Float = 0.06) -> Self {
        var pose = CPRPoses.kneel(0, knees: 0, back: hips, lean: lean)
        pose.hang()
        return pose
    }

    mutating func tuck(_ side: Side, pitch: Float = 1.15) {
        self[foot: side].turn = CPRPoses.tilt(pitch)
        self[foot: side].ankle.y = Self.ankleHeight + Self.toeJoint.y - CPRPoses.tilt(pitch).act(Self.toeJoint).y
        self[foot: side].toes = pitch
    }

    static func allFours(lean: Float = 1.42) -> Self {
        var pose = kneel(hips: 0.03)
        pose.pelvis = CPRPoses.tilt(lean - 0.12)
        pose.chest = CPRPoses.tilt(lean)
        pose.head = CPRPoses.tilt(lean - 0.3)
        let joints = BodyJoints(pose, rig: .adult)
        for side in Side.allCases {
            let shoulder = joints.position("upperarm01" + side.suffix)
            pose[side] = Hand(wrist: [shoulder.x + 0.01 * side.sign, 0.045, shoulder.z + 0.05], fingers: [0.12 * side.sign, 0, 1], palm: [0, -1, 0],
                              elbow: [0.5 * side.sign, 0, -1], curl: SIMD8(repeating: 0.02), spread: 0.08, thumb: 0.5)
        }
        return pose
    }

    static func stretched(_ trunk: simd_quatf, hips: V3, look: simd_quatf? = nil, bend: Float = 0.05, spread: Float = 0.1, kick: Float = 0) -> Self {
        let none = Hand(wrist: .zero, fingers: [0, -1, 0], palm: [1, 0, 0], elbow: [0, 0, -1])
        var pose = Self(hips: hips, pelvis: trunk, chest: trunk, head: look ?? trunk, left: none, right: none,
                        leftFoot: Foot(ankle: .zero, knee: [0, 0, 1]), rightFoot: Foot(ankle: .zero, knee: [0, 0, 1]))
        for side in Side.allCases {
            let beat = bend + kick * side.sign, knee = bend + max(0, -kick * side.sign)
            let thigh = V3(spread * side.sign, -cos(beat), sin(beat)), shin = V3(spread * 0.6 * side.sign, -cos(beat - 2 * knee), sin(beat - 2 * knee))
            pose[foot: side] = Foot(ankle: hips + trunk.act([0.11 * side.sign, 0, 0] + 0.383 * simd_normalize(thigh) + 0.43 * simd_normalize(shin)),
                                    turn: trunk * CPRPoses.tilt(0.9 - beat), knee: trunk.act([0.15 * side.sign, 0, 1]))
        }
        pose.hang()
        return pose
    }

    static func through(_ frames: [(time: Float, pose: Self)], at time: Float, lift: Float = 0.3, scale: Float = 1) -> Self {
        guard let first = frames.first, let last = frames.last, time > first.time else { return frames[0].pose }
        guard time < last.time, let next = frames.firstIndex(where: { $0.time >= time }) else { return last.pose }
        let (from, to) = (frames[next - 1], frames[next]), span = to.time - from.time, part = (time - from.time) / span
        let eased = part * part * (3 - 2 * part)
        var pose = Self.mix(from.pose, to.pose, eased)
        func slope(_ value: (Self) -> Float, _ index: Int) -> Float {
            guard index > 0, index < frames.count - 1 else { return 0 }
            let (a, b, c) = (frames[index - 1], frames[index], frames[index + 1])
            let before = (value(b.pose) - value(a.pose)) / (b.time - a.time), after = (value(c.pose) - value(b.pose)) / (c.time - b.time)
            return before * after <= 0 ? 0 : 2 * before * after / (before + after)
        }
        func flow(_ value: (Self) -> Float) -> Float {
            let u = part, a = value(from.pose), b = value(to.pose)
            let bend = (u * u * u - 2 * u * u + u) * slope(value, next - 1) + (u * u * u - u * u) * slope(value, next)
            return a + (b - a) * eased + bend * span
        }
        func flow(_ value: @escaping (Self) -> simd_quatf) -> simd_quatf {
            let start = value(from.pose).vector
            func axis(_ index: Int) -> Float { flow { let q = value($0).vector; return (simd_dot(q, start) < 0 ? -q : q)[index] } }
            return simd_quatf(vector: simd_normalize(SIMD4(axis(0), axis(1), axis(2), axis(3))))
        }
        pose.hips = V3(flow { $0.hips.x }, flow { $0.hips.y }, flow { $0.hips.z })
        (pose.pelvis, pose.chest, pose.head) = (flow(\.pelvis), flow(\.chest), flow(\.head))
        for side in Side.allCases {
            let step = simd_distance(from.pose[foot: side].ankle, to.pose[foot: side].ankle), reach = simd_distance(from.pose[side].wrist, to.pose[side].wrist)
            let drop = { (foot: Foot) in foot.lowest * scale }, start = from.pose[foot: side], end = to.pose[foot: side]
            pose[foot: side].ankle.y = simd_mix(start.ankle.y + drop(start), end.ankle.y + drop(end), eased) - drop(pose[foot: side]) + min(0.08, lift * step) * sin(.pi * eased)
            pose[side].wrist.y += min(0.06, lift * max(0, reach - 0.12)) * sin(.pi * eased)
        }
        return pose
    }
}

struct PersonMove {
    let person: ScenePerson
    let lift: Float
    let frames: [(time: Float, pose: BodyPose)]

    init(_ frames: [(Float, ScenePerson)], lift: Float = 0.3) {
        self.lift = lift
        person = frames[0].1
        self.frames = frames.map { ($0.0, $0.1.pose) }
    }

    func at(_ time: Float) -> ScenePerson {
        var person = person
        person.pose = .through(frames, at: time, lift: lift, scale: person.scale)
        for side in BodyPose.Side.allCases { person.clear(side) }
        return person
    }
}

struct PersonWalk {
    let distance: Float
    var steps = 5
    var lead = BodyPose.Side.left
    var width: Float = 0.085
    var clearance: Float = 0.05

    private func turn(_ pitch: Float, _ side: BodyPose.Side) -> simd_quatf { CPRPoses.yaw(0.09 * side.sign) * CPRPoses.tilt(pitch) }

    private func foot(_ side: BodyPose.Side, _ beat: Float) -> BodyPose.Foot {
        let length = distance / Float(steps), moves = { (step: Int) in step.isMultiple(of: 2) == (side == lead) }
        func place(_ landed: Int) -> V3 { [width * side.sign, BodyPose.ankleHeight, landed < 0 ? 0 : min(distance, Float(landed + 1) * length)] }
        func rolled(_ place: V3, _ pitch: Float) -> V3 {
            let pivot = pitch > 0 ? BodyPose.toeJoint : BodyPose.heel
            return place + turn(0, side).act(pivot) - turn(pitch, side).act(pivot)
        }
        let step = min(steps, max(0, Int(beat))), part = beat - Float(step)
        func landing(before step: Int) -> V3 { place(stride(from: step - 1, through: 0, by: -1).first(where: moves) ?? -1) }
        let strike: Float = step == steps ? 0 : -0.24
        guard moves(step) else {
            let now = landing(before: step), leaves: Float = step < steps ? 0.5 : 0
            let flat = step > 0 ? -0.24 * (1 - phase(part, 0, 0.3)) : 0
            let pitch = flat + leaves * phase(part, 0.55, 1.1)
            return .init(ankle: rolled(now, pitch), turn: turn(pitch, side), knee: [0.1 * side.sign, 0, 1], toes: max(0, pitch))
        }
        let from = landing(before: step), to = place(step), off: Float = step == 0 ? 0.28 : 0.5, start = step == 0 ? 0 : off * phase(1, 0.55, 1.1)
        let roll = phase(part, 0, 0.12), swing = phase(part, 0.06, 1)
        let pitch = part < 0.12 ? start + (off - start) * roll : off + (strike - off) * phase(part, 0.12, 0.9)
        var ankle = simd_mix(rolled(from, max(0, pitch)), rolled(to, min(0, pitch)), V3(repeating: swing))
        ankle.y += clearance * pow(sin(.pi * phase(part, 0.05, 1)), 2)
        return .init(ankle: ankle, turn: turn(pitch, side), knee: [0.1 * side.sign, 0, 1], toes: max(0, pitch) * (1 - phase(part, 0.1, 0.5)))
    }

    func pose(_ t: Float, lean: Float = 0.05) -> BodyPose {
        let beat = min(1, max(0, t)) * Float(steps + 1), length = distance / Float(steps)
        let gait = FootTravel(min(1, max(0, t)), distance: distance, count: steps)
        var pose = BodyPose.stand(lean: lean)
        (pose.leftFoot, pose.rightFoot) = (foot(.left, beat), foot(.right, beat))
        let going = phase(beat, 0, 0.9) * (1 - phase(beat, Float(steps) + 0.1, Float(steps) + 1))
        let wave = cos(.pi * beat) * going, sway = sin(.pi * beat) * going * -lead.sign
        pose.hips = [0.022 * sway, 0, gait.advance - 0.01]
        let low = BodyPose.Side.allCases.map { side -> Float in
            let ankle = pose[foot: side].ankle, way = pose.hips + [0.11 * side.sign, 0, 0] - ankle
            return ankle.y + (0.812 * 0.812 - way.x * way.x - way.z * way.z).squareRoot()
        }
        pose.hips.y = -log(low.reduce(exp(-60 * 0.92)) { $0 + exp(-60 * $1) }) / 60
        let twist = min(1, length / 0.5) * wave * lead.sign
        pose.pelvis = CPRPoses.yaw(0.10 * twist) * simd_quatf(angle: -0.03 * sway, axis: [0, 0, 1])
        pose.chest = CPRPoses.yaw(-0.09 * twist) * CPRPoses.tilt(lean)
        pose.head = CPRPoses.tilt(lean + 0.03)
        pose.hang(SIMD2(1, -1) * 0.42 * twist)
        return pose
    }
}
