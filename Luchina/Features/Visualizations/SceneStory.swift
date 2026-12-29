import Foundation
import simd

/// A person with a skinned body. The renderer sets the joints, the clothes and the shape of the chest.
struct ScenePerson {
    enum Look { case patient, helper, second }

    let look: Look
    var pose: BodyPose
    /// From 0 to 1. The breastbone goes down under the hands of the helper.
    var press: Float = 0
    /// From 0 to 1. The front of the chest rises with a breath.
    var breath: Float = 0
    /// From 0 to 1. At 1 both eyes are closed.
    var eyesClosed: Float = 0
    var bareChest = false
}

extension SceneDrawing {
    /// A person with solved joints. Objects in the hands and the renderer use the same solution.
    struct Figure {
        /// The joints that show the extent of a body. The camera keeps them in view.
        static let extent = ["head", "spine01", "root"] + BodyPose.Side.allCases.flatMap { side in
            ["upperarm01", "lowerarm01", "wrist", "finger3-3", "lowerleg01", "foot", "toe2-3"].map { $0 + side.suffix }
        }

        let person: ScenePerson
        let joints: BodyJoints

        init(_ person: ScenePerson) {
            self.person = person
            joints = BodyJoints(person.pose, rig: .adult)
        }

        var boxes: [(center: V3, half: Float)] {
            Self.extent.map { name in
                (joints.position(name), name == "head" ? 0.17 : name == "spine01" || name == "root" ? 0.15 : 0.05)
            }
        }
    }

    mutating func draw(_ stage: SceneStage) {
        focus = stage.focus
        box(stage.ground.center - [0, 0.012, 0], [stage.ground.width, 0.024, stage.ground.depth], .sand, radius: 0.010)
        for person in stage.people { self.person(person) }
        for figure in people { shade(figure.joints, floor: stage.ground.center.y) }
        for prop in stage.props {
            let place = prop.transform(people.map(\.joints))
            placed(place.turn, at: place.center) { $0.prop(prop) }
        }
    }

    /// Soft footprints under the trunk and the legs. They fade when a part of the body leaves the floor.
    private mutating func shade(_ joints: BodyJoints, floor: Float) {
        var spans: [(from: String, to: String, depth: Float)] = [("root", "neck01", 0.46)]
        for side in BodyPose.Side.allCases {
            spans.append(("upperleg01" + side.suffix, "lowerleg01" + side.suffix, 0.26))
            spans.append(("lowerleg01" + side.suffix, "foot" + side.suffix, 0.20))
        }
        for (from, to, depth) in spans {
            let a = joints.position(from), b = joints.position(to), way = b - a
            contact([(a.x + b.x) / 2, floor + 0.0008, (a.z + b.z) / 2], width: simd_length(V3(way.x, 0, way.z)) + depth * 0.7, depth: depth,
                    strength: 0.35 * min(1, max(0, (0.26 - max(a.y, b.y) + floor) / 0.12)), yaw: atan2(-way.z, way.x))
        }
    }

    private mutating func prop(_ prop: SceneProp) {
        switch prop.kind {
        case .phone: phoneProp(lit: prop.open)
        case .defibrillator: defibrillatorProp(open: prop.open)
        case .pad: padProp()
        }
    }

    /// The back of the phone is at the origin. The screen faces positive Y.
    private mutating func phoneProp(lit: Float) {
        box([0, 0.004, 0], [0.072, 0.008, 0.148], .ink, radius: 0.0035)
        box([0, 0.0084, 0], [0.066, 0.001, 0.140], lit > 0.5 ? .sky : .graphite, radius: 0.0004)
        // Three bars stand for the speaker. They appear when the call is on.
        group(visible: lit > 0.5) { drawing in
            for index in 0 ..< 3 {
                drawing.box([-0.012 + 0.012 * Float(index), 0.0094, 0.02], [0.005, 0.001, 0.016 + 0.014 * Float(index)], .porcelain, radius: 0.0004)
            }
        }
    }

    /// A schematic device: a case with a lid, one power button and one shock button. The user faces positive Z.
    private mutating func defibrillatorProp(open: Float) {
        box([0, 0.035, 0], [0.24, 0.07, 0.22], .amber, radius: 0.018)
        box([0, 0.071, 0], [0.21, 0.004, 0.19], .graphite, radius: 0.002)
        cylinder([-0.06, 0.075, 0.045], radius: 0.017, height: 0.008, .sage)
        cylinder([0.06, 0.075, 0.045], radius: 0.020, height: 0.008, .clay)
        box([0, 0.0745, -0.035], [0.12, 0.004, 0.06], .sky, radius: 0.002)
        let turn = SceneProp.lid(open: open)
        box(SceneProp.hinge + turn.act([0, 0.013, 0.106]), [0.24, 0.022, 0.212], .amber, radius: 0.010, rotation: turn)
    }

    /// An electrode with its cable connector. The adhesive side faces negative Y.
    /// The picture shows a chest from the front with both places. The head is toward positive Z.
    private mutating func padProp() {
        box([0, 0.0015, 0], [0.082, 0.003, 0.112], .porcelain, radius: 0.0012)
        cylinder([0, 0.0036, 0.036], radius: 0.009, height: 0.0014, .slate)
        box([0, 0.0036, -0.006], [0.046, 0.0014, 0.062], .slate, radius: 0.0006)
        box([0.012, 0.0050, 0.012], [0.013, 0.0014, 0.018], .amber, radius: 0.0006)
        box([-0.018, 0.0050, -0.014], [0.013, 0.0014, 0.018], .amber, radius: 0.0006)
    }
}

/// An object that lies in the scene or moves with a hand.
struct SceneProp {
    enum Kind { case phone, defibrillator, pad }
    enum Place {
        case scene(V3, simd_quatf)
        /// The offset and the turn from the wrist of a person, in the axes of the hand at rest.
        case hand(Int, BodyPose.Side, V3, simd_quatf)
        /// The inner side of the lid of a defibrillator at this place. The number is the distance from the middle.
        case lid(V3, Float)
    }

    static let hinge = V3(0, 0.074, -0.108)
    static func lid(open: Float) -> simd_quatf { simd_quatf(angle: -1.95 * open, axis: [1, 0, 0]) }

    let kind: Kind
    var place: Place

    /// The object lies on the open hand. Its top faces away from the palm and its far end points to the fingers.
    static func palm(_ person: Int, _ side: BodyPose.Side, along: Float, out: Float) -> Place {
        let palm = BodyRig.adult.palm(side)
        let turn = simd_quatf(simd_float3x3(columns: (simd_cross(palm.normal, -palm.fingers), palm.normal, -palm.fingers)))
        return .hand(person, side, palm.fingers * along + palm.normal * out, turn)
    }

    /// From 0 to 1. It opens the lid of the defibrillator or lights the screen of the phone.
    var open: Float = 0

    func transform(_ joints: [BodyJoints]) -> (center: V3, turn: simd_quatf) {
        switch place {
        case let .scene(center, turn): return (center, turn)
        case let .hand(person, side, offset, turn):
            let name = "wrist" + side.suffix, wrist = joints[person].turn(name)
            return (joints[person].position(name) + wrist.act(offset), wrist * turn)
        case let .lid(device, across):
            let lid = Self.lid(open: open)
            return (device + Self.hinge + lid.act([across, 0.002, 0.106]), lid * simd_quatf(angle: .pi, axis: [0, 0, 1]))
        }
    }
}

/// The camera looks at the center. The half span is the distance from the center to the top edge of a square view.
struct SceneFocus {
    var center: V3
    var half: Float
    /// The camera goes around the center by this angle. The reader can still turn the scene.
    var turn: Float = 0

    static let whole = Self(center: [0.30, 0.40, -0.16], half: 0.94)

    static func mix(_ a: Self, _ b: Self, _ t: Float) -> Self {
        // Equal steps of the zoom factor look like an even movement.
        Self(center: simd_mix(a.center, b.center, V3(repeating: t)), half: a.half * pow(b.half / a.half, t), turn: simd_mix(a.turn, b.turn, t))
    }
}

/// Everything that can move between two pauses of an example.
struct SceneStage {
    var people: [ScenePerson]
    var props: [SceneProp] = []
    /// The surface that carries everybody. Its top is at the height of the center.
    var ground = (center: V3(0.36, 0, -0.26), width: Float(1.96), depth: Float(1.32))
    /// The part of the scene that the camera shows.
    var focus = SceneFocus.whole

    /// An object that a hand puts down turns to its final side on the way and leaves the hand at the end.
    static func mix(_ a: Self, _ b: Self, _ t: Float) -> Self {
        var stage = a
        stage.focus = .mix(a.focus, b.focus, t)
        for index in a.people.indices {
            stage.people[index].pose = .mix(a.people[index].pose, b.people[index].pose, t)
            stage.people[index].press = simd_mix(a.people[index].press, b.people[index].press, t)
            stage.people[index].breath = simd_mix(a.people[index].breath, b.people[index].breath, t)
            stage.people[index].eyesClosed = simd_mix(a.people[index].eyesClosed, b.people[index].eyesClosed, t)
        }
        for index in a.props.indices {
            stage.props[index].open = simd_mix(a.props[index].open, b.props[index].open, t)
            switch (a.props[index].place, b.props[index].place) {
            case let (.lid(from, across), .lid(to, _)):
                stage.props[index].place = .lid(simd_mix(from, to, V3(repeating: t)), across)
            case (.scene, .scene), (.lid, .scene):
                let from = a.props[index].transform([]), to = b.props[index].transform([])
                // The interpolation of two equal turns has a rounding error, so an object at rest would move.
                let turn = from.turn == to.turn ? to.turn : simd_slerp(from.turn, to.turn, t)
                stage.props[index].place = .scene(simd_mix(from.center, to.center, V3(repeating: t)), turn)
            case (.hand, .scene):
                let hand = stage.props[index].transform(stage.people.map { BodyJoints($0.pose, rig: .adult) }), floor = b.props[index].transform([])
                let leaves = simd_smoothstep(0.6, 1, t)
                stage.props[index].place = .scene(simd_mix(hand.center, floor.center, V3(repeating: leaves)),
                                                  simd_slerp(hand.turn, floor.turn, simd_smoothstep(0.1, 0.8, t)))
            default: break
            }
        }
        return stage
    }

    /// The same scene in a mirror at X = 0. The objects change place, but keep their own left and right.
    var mirrored: Self {
        var stage = self
        func flip(_ v: V3) -> V3 { [-v.x, v.y, v.z] }
        for index in people.indices { stage.people[index].pose = people[index].pose.mirrored }
        for index in props.indices {
            stage.props[index].place = switch props[index].place {
            case let .scene(center, turn): .scene(flip(center), turn.mirrored)
            case let .hand(person, side, offset, turn): .hand(person, side == .left ? .right : .left, flip(offset), turn.mirrored)
            case let .lid(device, across): .lid(flip(device), -across)
            }
        }
        stage.ground.center = flip(ground.center)
        stage.focus = SceneFocus(center: flip(focus.center), half: focus.half, turn: -focus.turn)
        return stage
    }
}

/// A movement that repeats during the travel to a pose. It gets the fraction of the travel time.
struct SceneCycle {
    let move: @Sendable (inout SceneStage, Float) -> Void
}

/// One list gives the pauses, the captions and the poses of an example. They cannot disagree.
struct SceneStory {
    struct Beat {
        /// Seconds of motion to this pose, and seconds at rest in it.
        let travel: Float
        let hold: Float
        /// A pose without a caption is a point on the way. The motion slows down there but does not stop.
        let caption: String.LocalizationValue?
        let stage: SceneStage
        /// The wrists go over the body in an arc of this height.
        var lift: Float = 0
        var cycle: SceneCycle?
    }

    private(set) var beats: [Beat]
    /// Show the mirror image of all poses. A helper then works on the other side of the patient.
    var mirror = false

    init(_ caption: String.LocalizationValue, hold: Float, _ stage: SceneStage) {
        beats = [Beat(travel: 0, hold: hold, caption: caption, stage: stage)]
    }

    /// Change the last stage and go to the result.
    mutating func go(_ travel: Float, hold: Float = 0, lift: Float = 0, _ caption: String.LocalizationValue? = nil,
                     cycle: SceneCycle? = nil, _ change: (inout SceneStage) -> Void = { _ in }) {
        var stage = beats[beats.count - 1].stage
        change(&stage)
        beats.append(Beat(travel: travel, hold: hold, caption: caption, stage: stage, lift: lift, cycle: cycle))
    }

    private var length: Float { beats.reduce(0) { $0 + $1.travel } }

    var keyPoses: [SceneKeyPose] {
        var poses: [SceneKeyPose] = [], clock: Float = 0, travel: Float = 0
        for beat in beats {
            clock += beat.travel
            travel += beat.travel
            guard let caption = beat.caption else { continue }
            poses.append(SceneKeyPose(clock / length, travel: travel, hold: beat.hold, caption))
            travel = 0
        }
        return poses
    }

    func stage(at progress: Float) -> SceneStage {
        let stage = pose(at: progress)
        return mirror ? stage.mirrored : stage
    }

    private func pose(at progress: Float) -> SceneStage {
        var time = min(max(0, progress), 1) * length
        for (index, beat) in beats.enumerated().dropFirst() {
            guard time <= beat.travel || index == beats.count - 1 else {
                time -= beat.travel
                continue
            }
            let part = min(1, time / beat.travel), eased = part * part * (3 - 2 * part)
            var stage = SceneStage.mix(beats[index - 1].stage, beat.stage, eased)
            if part == 1 { stage = beat.stage }
            let arc = V3(0, beat.lift * sin(.pi * eased), 0)
            for person in stage.people.indices where stage.people[person].look != .patient {
                stage.people[person].pose.left.wrist += arc
                stage.people[person].pose.right.wrist += arc
                // A foot that goes to another place leaves the floor.
                let from = beats[index - 1].stage.people[person].pose, to = beat.stage.people[person].pose
                func step(_ a: BodyPose.Foot, _ b: BodyPose.Foot) -> V3 {
                    V3(0, min(0.07, 0.3 * max(0, simd_distance(a.ankle, b.ankle) - 0.02)) * sin(.pi * eased), 0)
                }
                stage.people[person].pose.leftFoot.ankle += step(from.leftFoot, to.leftFoot)
                stage.people[person].pose.rightFoot.ankle += step(from.rightFoot, to.rightFoot)
                stage.people[person].pose.leftFoot.clearFloor()
                stage.people[person].pose.rightFoot.clearFloor()
            }
            if part < 1 { beat.cycle?.move(&stage, part) }
            return stage
        }
        return beats[0].stage
    }
}
