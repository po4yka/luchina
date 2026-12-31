import Foundation
import simd

/// The skeleton of a skinned person. The rest pose faces positive Z with the soles at Y = 0.
/// The file comes from the generator of the model, so that the app and the mesh use the same joints.
struct BodyRig {
    private struct File: Decodable {
        struct Joint: Decodable {
            let name: String
            let parent: Int
            let translation: [Float]
            let rotation: [Float]
        }
        struct Shape: Decodable {
            let joint: String
            let axis: [Float]
            let curve: [[Float]]
        }
        let joints: [Joint]
        let shapes: [String: Shape]
    }

    /// A shape of the mesh that keeps the volume of a bent joint. The curve gives its weight for an angle in degrees.
    struct Shape {
        let joint: Int
        let axis: V3
        let curve: [[Float]]

        func weight(_ turn: simd_quatf) -> Float {
            let turn = turn.real < 0 ? simd_quatf(vector: -turn.vector) : turn
            let angle = 2 * atan2(simd_dot(turn.imag, axis), turn.real) * 180 / .pi
            guard let next = curve.firstIndex(where: { $0[0] >= angle }) else { return curve.last?[1] ?? 0 }
            guard next > 0 else { return curve[0][1] }
            let (a, b) = (curve[next - 1], curve[next])
            return a[1] + (b[1] - a[1]) * (angle - a[0]) / (b[0] - a[0])
        }
    }

    let names: [String]
    let parents: [Int]
    /// The transform of each joint relative to its parent at rest.
    let local: [(translation: V3, rotation: simd_quatf)]
    /// The position and turn of each joint in the space of the model at rest.
    let rest: [(position: V3, rotation: simd_quatf)]
    let shapes: [String: Shape]
    private let index: [String: Int]

    init(json: Data) throws {
        let file = try JSONDecoder().decode(File.self, from: json), joints = file.joints
        guard Set(joints.map(\.name)).count == joints.count, joints.enumerated().allSatisfy({ place, joint in
            joint.parent < place && joint.translation.count == 3 && joint.rotation.count == 4
        }), file.shapes.values.allSatisfy({ $0.axis.count == 3 && !$0.curve.isEmpty && $0.curve.allSatisfy { $0.count == 2 } })
        else { throw CocoaError(.fileReadCorruptFile) }
        names = joints.map(\.name)
        parents = joints.map(\.parent)
        local = joints.map { joint in
            (V3(joint.translation[0], joint.translation[1], joint.translation[2]),
             simd_quatf(vector: SIMD4(joint.rotation[0], joint.rotation[1], joint.rotation[2], joint.rotation[3])))
        }
        var rest: [(position: V3, rotation: simd_quatf)] = []
        for (joint, parent) in zip(local, parents) {
            if parent < 0 {
                rest.append((joint.translation, joint.rotation))
            } else {
                let base = rest[parent]
                rest.append((base.position + base.rotation.act(joint.translation), base.rotation * joint.rotation))
            }
        }
        self.rest = rest
        let index = Dictionary(uniqueKeysWithValues: names.enumerated().map { ($1, $0) })
        self.index = index
        shapes = file.shapes.compactMapValues { shape in
            index[shape.joint].map { Shape(joint: $0, axis: simd_normalize(V3(shape.axis[0], shape.axis[1], shape.axis[2])), curve: shape.curve) }
        }
    }

    func find(_ name: String) -> Int? { index[name] }

    func joint(_ name: String) -> Int {
        guard let found = index[name] else { preconditionFailure("The body model has no joint \(name)") }
        return found
    }

    func position(_ name: String) -> V3 { rest[joint(name)].position }

    /// The directions of the hand at rest.
    func palm(_ side: BodyPose.Side) -> (fingers: V3, normal: V3) {
        let s = side.suffix
        let fingers = simd_normalize(position("finger3-1" + s) - position("wrist" + s))
        let across = position("finger5-1" + s) - position("finger2-1" + s)
        return (fingers, simd_normalize(simd_cross(across, fingers)) * side.sign)
    }

    /// The bundled people, or nothing if a file is missing or damaged. An example then has no story.
    static let bundled: (adult: BodyRig, child: BodyRig, infant: BodyRig)? = {
        func load(_ name: String) -> BodyRig? {
            Bundle.main.url(forResource: name, withExtension: "json").flatMap { try? Data(contentsOf: $0) }.flatMap { try? BodyRig(json: $0) }
        }
        guard let adult = load("adult"), let child = load("child"), let infant = load("infant") else { return nil }
        return (adult, child, infant)
    }()

    /// Only a story and its people use these models, and there is no story without them.
    private static var people: (adult: BodyRig, child: BodyRig, infant: BodyRig) {
        guard let bundled else { preconditionFailure("A story started without the body models") }
        return bundled
    }
    static var adult: BodyRig { people.adult }
    static var child: BodyRig { people.child }
    static var infant: BodyRig { people.infant }

    /// The size of the trunk and the limbs, as a part of the adult.
    var scale: Float { position("neck01").y / 1.457 }
}

/// A pose by its contacts. State where the hands and feet are. The joints between them follow.
struct BodyPose {
    static let level = simd_quatf(real: 1, imag: .zero)

    enum Side: CaseIterable {
        case left, right
        var suffix: String { self == .left ? "_L" : "_R" }
        /// The left side of a person who faces positive Z is at positive X.
        var sign: Float { self == .left ? 1 : -1 }
    }

    struct Hand {
        /// The center of the wrist in the scene.
        var wrist: V3
        /// The direction from the wrist to the middle knuckle.
        var fingers: V3
        /// The direction out of the palm.
        var palm: V3
        /// The elbow bends to this side.
        var elbow: V3
        /// The bend of the thumb and the four fingers in radians for each joint. Zero is the open hand at rest.
        var curl: SIMD8<Float> = .zero
        /// The angle between adjacent fingers, added to the rest pose.
        var spread: Float = 0
        /// The turn of the thumb from its place before the palm to the side of the index finger.
        var thumb: Float = 0
        /// At 1 the shoulder blade moves back until the elbow is straight. The movement is at most 4 cm.
        var firm: Float = 0
    }

    struct Foot {
        var ankle: V3
        var turn = level
        /// The knee bends to this side.
        var knee: V3
        var toes: Float = 0
    }

    /// The point between the hip joints.
    var hips: V3
    var pelvis = level
    var chest = level
    var head = level
    /// The angle in radians that the neck leans back from the line between the chest and the head.
    var nod: Float = 0
    var left: Hand
    var right: Hand
    var leftFoot: Foot
    var rightFoot: Foot
    /// The point that the eyes look at. Without it, they look straight ahead.
    var gaze: V3?

    /// The same pose after a turn about the origin and a shift.
    func placed(_ turn: simd_quatf, _ shift: V3) -> Self {
        func hand(_ hand: Hand) -> Hand {
            var hand = hand
            hand.wrist = turn.act(hand.wrist) + shift
            (hand.fingers, hand.palm, hand.elbow) = (turn.act(hand.fingers), turn.act(hand.palm), turn.act(hand.elbow))
            return hand
        }
        func foot(_ foot: Foot) -> Foot {
            Foot(ankle: turn.act(foot.ankle) + shift, turn: turn * foot.turn, knee: turn.act(foot.knee), toes: foot.toes)
        }
        return Self(hips: turn.act(hips) + shift, pelvis: turn * pelvis, chest: turn * chest, head: turn * head, nod: nod,
                    left: hand(left), right: hand(right), leftFoot: foot(leftFoot), rightFoot: foot(rightFoot), gaze: gaze.map { turn.act($0) + shift })
    }

    /// The mirror image: the left side does what the right side did. The body has the same shape on both sides.
    var mirrored: Self {
        func flip(_ v: V3) -> V3 { [-v.x, v.y, v.z] }
        func hand(_ hand: Hand) -> Hand {
            var hand = hand
            (hand.wrist, hand.fingers, hand.palm, hand.elbow) = (flip(hand.wrist), flip(hand.fingers), flip(hand.palm), flip(hand.elbow))
            return hand
        }
        func foot(_ foot: Foot) -> Foot { Foot(ankle: flip(foot.ankle), turn: foot.turn.mirrored, knee: flip(foot.knee), toes: foot.toes) }
        return Self(hips: flip(hips), pelvis: pelvis.mirrored, chest: chest.mirrored, head: head.mirrored, nod: nod,
                    left: hand(right), right: hand(left), leftFoot: foot(rightFoot), rightFoot: foot(leftFoot), gaze: gaze.map(flip))
    }

    /// The pose between two poses. A foot or hand with the same place in both does not slide.
    static func mix(_ a: Self, _ b: Self, _ t: Float) -> Self {
        Self(hips: simd_mix(a.hips, b.hips, V3(repeating: t)), pelvis: simd_slerp(a.pelvis, b.pelvis, t),
             chest: simd_slerp(a.chest, b.chest, t), head: simd_slerp(a.head, b.head, t),
             nod: simd_mix(a.nod, b.nod, t), left: .mix(a.left, b.left, t), right: .mix(a.right, b.right, t),
             leftFoot: .mix(a.leftFoot, b.leftFoot, t), rightFoot: .mix(a.rightFoot, b.rightFoot, t),
             gaze: a.gaze.flatMap { from in b.gaze.map { simd_mix(from, $0, V3(repeating: t)) } })
    }

    /// Take the hips, the trunk and the legs on the way from one pose to another.
    /// A kneeling person moves one knee after the other. A foot that stands elsewhere leaves the floor on the way.
    mutating func walk(_ a: Self, _ b: Self, _ t: Float) {
        hips = simd_mix(a.hips, b.hips, V3(repeating: t))
        (pelvis, chest) = (simd_slerp(a.pelvis, b.pelvis, t), simd_slerp(a.chest, b.chest, t))
        (leftFoot, rightFoot) = (.mix(a.leftFoot, b.leftFoot, t), .mix(a.rightFoot, b.rightFoot, t))
        guard t > 0, t < 1 else { return }
        // Only a person who is near the floor at both ends can kneel there. The test saves the solution of the legs.
        let low = [a, b].allSatisfy { $0.hips.y < 0.62 }
        let rig = BodyRig.adult, from = BodyJoints(a, rig: rig, legsOnly: true), to = BodyJoints(b, rig: rig, legsOnly: true)
        let knees = Side.allCases.map { (from.position("lowerleg01" + $0.suffix), to.position("lowerleg01" + $0.suffix)) }
        if low, knees.allSatisfy({ $0.0.y < 0.09 && $0.1.y < 0.09 }) {
            kneel(a, b, t, knees: knees)
        } else {
            for side in Side.allCases {
                let far = simd_distance(a[foot: side].ankle, b[foot: side].ankle)
                self[foot: side].ankle.y += min(0.07, 0.3 * max(0, far - 0.02)) * sin(.pi * t)
                self[foot: side].clearFloor()
            }
        }
    }

    /// The knee that carries the weight stays on its place, while the other side of the pelvis and its knee go up a little.
    private mutating func kneel(_ a: Self, _ b: Self, _ t: Float, knees: [(V3, V3)]) {
        let rig = BodyRig.adult, moves = knees.map { simd_distance($0.0, $0.1) > 0.02 }
        // The knee that is in front on the way goes first.
        let first = simd_dot(knees[0].0 - knees[1].0, knees[0].1 - knees[0].0) >= 0 ? 0 : 1
        var places: [V3] = [], ankles: [V3] = []
        for (index, side) in Side.allCases.enumerated() {
            let u = moves[0] && moves[1] ? min(1, max(0, index == first ? 2 * t : 2 * t - 1)) : t
            let rise = moves[index] ? 0.03 * sin(.pi * u) : 0
            // The knee goes to its new place only while it is up.
            let across = moves[index] ? simd_smoothstep(0.22, 0.78, u) : u
            let knee = simd_mix(knees[index].0, knees[index].1, V3(repeating: across)) + [0, rise, 0]
            let start = a[foot: side], end = b[foot: side]
            self[foot: side] = .mix(start, end, across)
            let shin = simd_mix(start.ankle - knees[index].0, end.ankle - knees[index].1, V3(repeating: across))
            places.append(knee)
            ankles.append(knee + simd_normalize(shin) * simd_distance(start.ankle, knees[index].0))
            pelvis = simd_quatf(angle: side.sign * rise / 0.2, axis: pelvis.act([0, 0, 1])) * pelvis
        }
        // The pelvis turns with the line between the knees, so the hips do not swing to a side.
        func heading(_ left: V3, _ right: V3) -> Float { atan2(right.z - left.z, left.x - right.x) }
        let turn = heading(places[0], places[1]) - simd_mix(heading(knees[0].0, knees[1].0), heading(knees[0].1, knees[1].1), t)
        // The hip joints are nearer to each other than the knees, so the turn of the pelvis is larger.
        pelvis = simd_quatf(angle: 1.3 * atan2(sin(turn), cos(turn)), axis: [0, 1, 0]) * pelvis
        let rest = Side.allCases.map { rig.position("upperleg01" + $0.suffix) }, middle = (rest[0] + rest[1]) / 2
        let joints = rest.map { pelvis.act($0 - middle) }
        let thighs = [0, 1].map { simd_distance(a.hips + a.pelvis.act(rest[$0] - middle), knees[$0].0) }
        // Move the hips by the smallest distance that puts both knees one thigh away.
        for _ in 0 ..< 8 {
            var system = simd_float3x3(diagonal: V3(repeating: 0.0005)), error = V3.zero
            for index in [0, 1] {
                let thigh = hips + joints[index] - places[index], length = simd_length(thigh), way = thigh / length
                system += simd_float3x3(columns: (way * way.x, way * way.y, way * way.z))
                error += (length - thighs[index]) * way
            }
            hips -= system.inverse * error
        }
        for (index, side) in Side.allCases.enumerated() {
            self[foot: side].ankle = ankles[index]
            self[foot: side].knee = places[index] - (hips + joints[index] + ankles[index]) / 2
        }
    }

    /// A hand on its way does not go farther from the shoulder than the arm is long.
    mutating func keepHandsInReach() {
        let rig = BodyRig.adult, joints = BodyJoints(self, rig: rig)
        for side in Side.allCases {
            let names = ["upperarm01", "lowerarm01", "wrist"].map { $0 + side.suffix }, shoulder = joints.position(names[0])
            let arm = simd_distance(rig.position(names[0]), rig.position(names[1])) + simd_distance(rig.position(names[1]), rig.position(names[2]))
            let way = self[side].wrist - shoulder, far = simd_length(way)
            if far > 0.999 * arm { self[side].wrist = shoulder + way * (0.999 * arm / far) }
        }
    }

    subscript(foot side: Side) -> Foot {
        get { side == .left ? leftFoot : rightFoot }
        set { if side == .left { leftFoot = newValue } else { rightFoot = newValue } }
    }

    subscript(side: Side) -> Hand {
        get { side == .left ? left : right }
        set { if side == .left { left = newValue } else { right = newValue } }
    }
}

extension simd_quatf {
    /// The same turn after a reflection in the plane X = 0.
    var mirrored: simd_quatf { simd_quatf(ix: imag.x, iy: -imag.y, iz: -imag.z, r: real) }
}

extension BodyPose.Hand {
    static func mix(_ a: Self, _ b: Self, _ t: Float) -> Self {
        // Turn the whole hand. Separate directions could become parallel on the way.
        let from = BodyJoints.frame(a.fingers, a.palm), to = BodyJoints.frame(b.fingers, b.palm)
        let turn = simd_slerp(from, to, t)
        return Self(wrist: simd_mix(a.wrist, b.wrist, V3(repeating: t)), fingers: turn.act([1, 0, 0]), palm: turn.act([0, 1, 0]),
                    elbow: simd_mix(simd_normalize(a.elbow), simd_normalize(b.elbow), V3(repeating: t)),
                    curl: a.curl + (b.curl - a.curl) * t, spread: simd_mix(a.spread, b.spread, t), thumb: simd_mix(a.thumb, b.thumb, t), firm: simd_mix(a.firm, b.firm, t))
    }
}

extension BodyPose.Foot {
    /// Raise a foot that turns on the way, so that the toes and the heel stay above the floor at zero.
    mutating func clearFloor() {
        let lowest = [V3(0, -0.055, 0.17), V3(0, -0.07, 0.10), V3(0, -0.07, -0.05), V3(0, 0.02, 0.12)].map { turn.act($0).y }.min() ?? 0
        ankle.y += max(0, -ankle.y - lowest)
    }

    static func mix(_ a: Self, _ b: Self, _ t: Float) -> Self {
        Self(ankle: simd_mix(a.ankle, b.ankle, V3(repeating: t)), turn: simd_slerp(a.turn, b.turn, t),
             knee: simd_mix(simd_normalize(a.knee), simd_normalize(b.knee), V3(repeating: t)), toes: simd_mix(a.toes, b.toes, t))
    }
}

/// The solved joints. `positions` and `turns` are in the scene. `local` goes to the skinned mesh.
struct BodyJoints {
    private(set) var positions: [V3]
    /// The turn of each joint from its rest pose.
    private(set) var turns: [simd_quatf]
    private let rig: BodyRig

    /// With `legsOnly`, the trunk, the arms and the head stay at rest. Use it to find a knee.
    init(_ pose: BodyPose, rig: BodyRig, legsOnly: Bool = false) {
        self.rig = rig
        positions = rig.rest.map(\.position)
        turns = Array(repeating: BodyPose.level, count: rig.names.count)
        let hipJoints = BodyPose.Side.allCases.map { rig.position("upperleg01" + $0.suffix) }
        let root = rig.joint("root")
        turns[root] = pose.pelvis
        positions[root] = pose.hips - pose.pelvis.act((hipJoints[0] + hipJoints[1]) / 2 - rig.rest[root].position)
        for name in ["pelvis_L", "pelvis_R"] { set(name, pose.pelvis) }
        if legsOnly {
            for side in BodyPose.Side.allCases { leg(side == .left ? pose.leftFoot : pose.rightFoot, side) }
            return
        }
        // Each vertebra takes a part of the turn between the pelvis and the chest.
        for (step, name) in ["spine05", "spine04", "spine03", "spine02", "spine01"].enumerated() {
            set(name, simd_slerp(pose.pelvis, pose.chest, Float(step + 1) / 5))
        }
        for (step, name) in ["neck01", "neck02", "neck03", "head"].enumerated() {
            let turn = simd_slerp(pose.chest, pose.head, Float(step + 1) / 4)
            set(name, name == "head" ? turn : simd_quatf(angle: -pose.nod, axis: turn.act([1, 0, 0])) * turn)
        }
        for name in rig.names where rig.parents[rig.joint(name)] >= rig.joint("head") && !name.contains("finger") { follow(name) }
        if let gaze = pose.gaze { look(at: gaze) }
        for side in BodyPose.Side.allCases {
            arm(pose[side], side)
            leg(side == .left ? pose.leftFoot : pose.rightFoot, side)
        }
        follow()
    }

    func position(_ name: String) -> V3 { positions[rig.joint(name)] }
    /// The place in the scene of a point that moves with a joint. Give the point in the rest pose of the model.
    func point(_ name: String, _ rest: V3) -> V3 {
        let index = rig.joint(name)
        return positions[index] + turns[index].act(rest - rig.rest[index].position)
    }
    func turn(_ name: String) -> simd_quatf { turns[rig.joint(name)] }

    /// The transforms relative to the parents, in the order of the skeleton.
    var local: [(translation: V3, rotation: simd_quatf)] {
        rig.names.indices.map { index in
            let own = turns[index] * rig.rest[index].rotation
            let parent = rig.parents[index]
            guard parent >= 0 else { return (positions[index], own) }
            return (rig.local[index].translation, (turns[parent] * rig.rest[parent].rotation).inverse * own)
        }
    }

    /// Set the turn of a joint and place it on its parent.
    private mutating func set(_ name: String, _ turn: simd_quatf) {
        let index = rig.joint(name)
        turns[index] = turn
        place(index)
    }

    private mutating func place(_ index: Int) {
        let parent = rig.parents[index]
        guard parent >= 0 else { return }
        positions[index] = positions[parent] + turns[parent].act(rig.rest[index].position - rig.rest[parent].position)
    }

    private mutating func follow(_ name: String) { set(name, turns[rig.parents[rig.joint(name)]]) }

    /// Joints without a rule keep the turn of the parent. Parents come before children in the file.
    private mutating func follow() {
        for index in rig.names.indices { place(index) }
    }

    /// The eyes turn to a point, not farther than a person does without the head.
    private mutating func look(at point: V3) {
        let head = turn("head")
        for name in ["eye_L", "eye_R"] {
            var local = head.inverse.act(simd_normalize(point - position(name)))
            // Lower than this, the lower lid would hide the iris.
            local.y = max(local.y, -0.26 * simd_length(V3(local.x, 0, local.z)))
            local = simd_normalize(local)
            let full = simd_quatf(from: [0, 0, 1], to: local)
            set(name, head * simd_slerp(BodyPose.level, full, min(1, 0.45 / max(0.001, full.angle))))
        }
    }

    private mutating func arm(_ hand: BodyPose.Hand, _ side: BodyPose.Side) {
        let s = side.suffix, chest = turn("spine01")
        // The shoulder girdle goes a little with the arm. A straight reach needs it.
        set("clavicle" + s, chest)
        set("shoulder01" + s, chest)
        set("upperarm01" + s, chest)
        let restArm = chest.act(simd_normalize(rig.position("lowerarm01" + s) - rig.position("upperarm01" + s)))
        let reach = simd_normalize(hand.wrist - position("upperarm01" + s))
        let lift = simd_quatf(from: restArm, to: reach)
        let girdle = simd_slerp(BodyPose.level, lift, min(0.22, 0.38 / max(0.001, lift.angle)))
        set("clavicle" + s, girdle * chest)
        set("shoulder01" + s, girdle * chest)
        if hand.firm > 0 {
            let length = simd_distance(rig.position("upperarm01" + s), rig.position("lowerarm01" + s))
                + simd_distance(rig.position("lowerarm01" + s), rig.position("wrist" + s))
            for _ in 0 ..< 3 {
                for name in ["shoulder01", "upperarm01"] { place(rig.joint(name + s)) }
                let start = position("clavicle" + s), shoulder = position("upperarm01" + s)
                let missing = 0.997 * length - simd_distance(shoulder, hand.wrist)
                guard missing > 0.0005 else { break }
                let axis = simd_normalize(simd_cross(shoulder - start, shoulder - hand.wrist))
                let push = simd_quatf(angle: hand.firm * min(missing, 0.04) / simd_distance(shoulder, start), axis: axis)
                set("clavicle" + s, push * self.turn("clavicle" + s))
                set("shoulder01" + s, turns[rig.joint("clavicle" + s)])
            }
        }
        let turn = palmTurn(hand, side)
        limb(["upperarm01", "upperarm02", "lowerarm01", "lowerarm02", "wrist"].map { $0 + s }, to: hand.wrist, bend: hand.elbow, end: turn)
        fingers(hand, side)
    }

    private mutating func leg(_ foot: BodyPose.Foot, _ side: BodyPose.Side) {
        let s = side.suffix
        limb(["upperleg01", "upperleg02", "lowerleg01", "lowerleg02", "foot"].map { $0 + s }, to: foot.ankle, bend: foot.knee, end: foot.turn)
        let across = foot.turn.act([1, 0, 0])
        for name in rig.names where name.hasPrefix("toe") && name.hasSuffix(s) {
            let first = name.contains("-1")
            set(name, first ? simd_quatf(angle: -foot.toes, axis: across) * foot.turn : turns[rig.parents[rig.joint(name)]])
        }
    }

    /// The turn from the rest pose that gives the hand this direction.
    private func palmTurn(_ hand: BodyPose.Hand, _ side: BodyPose.Side) -> simd_quatf {
        let rest = rig.palm(side)
        return Self.frame(hand.fingers, hand.palm) * Self.frame(rest.fingers, rest.normal).inverse
    }

    /// The first axis is exact. The second one is only as near as possible.
    static func frame(_ first: V3, _ second: V3) -> simd_quatf {
        let x = simd_normalize(first), z = simd_normalize(simd_cross(x, second))
        return simd_quatf(simd_float3x3(columns: (x, simd_cross(z, x), z)))
    }

    /// Bend a chain of two bones. Each bone has a middle joint that takes a part of the twist.
    private mutating func limb(_ names: [String], to goal: V3, bend: V3, end: simd_quatf) {
        let rest = names.map { rig.position($0) }
        let upper = simd_distance(rest[0], rest[2]), lower = simd_distance(rest[2], rest[4])
        let restUpper = simd_normalize(rest[2] - rest[0]), restLower = simd_normalize(rest[4] - rest[2])
        let hinge = simd_cross(restUpper, restLower)
        var target = goal
        // The joints of one bone are not exactly on a line. Correct the small error that the twist makes.
        for _ in 0 ..< 4 {
            place(rig.joint(names[0]))
            let start = position(names[0]), path = target - start
            let distance = min(max(simd_length(path), abs(upper - lower) + 0.001), (upper + lower) * 0.9995)
            let forward = simd_normalize(path)
            let along = (upper * upper - lower * lower + distance * distance) / (2 * distance)
            let side = simd_normalize(bend - forward * simd_dot(bend, forward))
            let middle = start + forward * along + side * max(0, upper * upper - along * along).squareRoot()
            let first = simd_normalize(middle - start), second = simd_normalize(start + forward * distance - middle)
            let normal = simd_cross(forward, side) * -1
            let full = Self.frame(first, simd_cross(normal, first)) * Self.frame(restUpper, simd_cross(hinge, restUpper)).inverse
            let near = turns[rig.parents[rig.joint(names[0])]]
            let swing = simd_quatf(from: near.act(restUpper), to: first) * near
            set(names[0], simd_slerp(swing, full, 0.5))
            set(names[1], full)
            let fore = Self.frame(second, simd_cross(normal, second)) * Self.frame(restLower, simd_cross(hinge, restLower)).inverse
            set(names[2], fore)
            let rest = end * fore.inverse
            let twist = 2 * atan2(simd_dot(rest.imag, second), rest.real)
            let near0 = twist > .pi ? twist - 2 * .pi : twist < -.pi ? twist + 2 * .pi : twist
            set(names[3], simd_quatf(angle: near0 * 0.6, axis: second) * fore)
            set(names[4], end)
            target += goal - position(names[4])
        }
    }

    private mutating func fingers(_ hand: BodyPose.Hand, _ side: BodyPose.Side) {
        let s = side.suffix, wrist = turn("wrist" + s), rest = rig.palm(side)
        let curl = simd_normalize(simd_cross(rest.fingers, rest.normal))
        for name in ["metacarpal1", "metacarpal2", "metacarpal3", "metacarpal4"] { set(name + s, wrist) }
        for finger in 1 ... 5 {
            var turn = wrist
            for joint in 1 ... 3 {
                let name = "finger\(finger)-\(joint)" + s
                let bend: simd_quatf
                if finger == 1 {
                    // The thumb goes across the palm. Its bend axis is at a right angle to the other fingers.
                    let along = simd_normalize(rig.position("finger1-3" + s) - rig.position("finger1-1" + s))
                    let across = simd_normalize(rig.position("finger5-1" + s) - rig.position("finger2-1" + s))
                    let axis = simd_normalize(simd_cross(along, simd_normalize(rest.normal * 0.55 + across)))
                    let side = simd_quatf(angle: joint == 1 ? -hand.thumb * side.sign : 0, axis: rest.fingers)
                    bend = side * simd_quatf(angle: hand.curl[0], axis: axis)
                } else {
                    let share: Float = joint == 1 ? 0.9 : joint == 2 ? 1.2 : 0.75
                    bend = simd_quatf(angle: hand.curl[finger - 1] * share, axis: curl)
                }
                let open = joint == 1 && finger > 1 ?
                    simd_quatf(angle: hand.spread * (Float(finger) - 3.5) * side.sign, axis: rest.normal) : BodyPose.level
                turn = turn * open * bend
                set(name, turn)
            }
        }
    }
}
