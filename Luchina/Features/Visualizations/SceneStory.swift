import Foundation
import simd

/// What a face shows. Each weight belongs to one shape of the model, so one expression can change into another.
struct SceneExpression: Equatable {
    /// The names of the shapes in `scripts/body_faces.py`. The patient only has the last one.
    static let shapes = ["Attention", "Effort", "Speech", "RescueBreath", "Relaxed"]
    var weights = SIMD8<Float>()

    static let calm = Self(), attention = only(0), effort = only(1), speech = only(2), rescueBreath = only(3), relaxed = only(4)

    private static func only(_ index: Int) -> Self {
        var face = Self()
        face.weights[index] = 1
        return face
    }

    subscript(_ shape: String) -> Float? { Self.shapes.firstIndex(of: shape).map { weights[$0] } }
}

/// A person with a skinned body. The renderer sets the joints, the clothes and the shape of the chest.
struct ScenePerson {
    /// Each look has a model with its own face, hair and clothes. A patient lies on the back and gets help.
    enum Look: String {
        case patient, child, infant, helper, second
        /// An adult who can still act and show effort. The body is the one of the second helper in the clothes of a patient.
        case choking

        var isPatient: Bool { self != .helper && self != .second }
        var file: String { self == .patient ? "adult" : self == .choking ? "second" : rawValue }
        /// The helpers have the skeleton of the adult.
        var rig: BodyRig { self == .child ? .child : self == .infant ? .infant : .adult }
    }

    let look: Look
    var pose: BodyPose
    /// From 0 to 1. The breastbone goes down under the hands of the helper.
    var press: Float = 0
    /// From 0 to 1. The front of the chest rises with a breath.
    var breath: Float = 0
    /// From 0 to 1. At 1 both eyes are closed.
    var eyesClosed: Float = 0
    var expression = SceneExpression.calm
    var bareChest = false

    var joints: BodyJoints { BodyJoints(pose, rig: look.rig) }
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
            joints = person.joints
        }

        var boxes: [(center: V3, half: Float)] {
            let scale = person.look.rig.scale
            return Self.extent.map { name in
                (joints.position(name), scale * (name == "head" ? 0.17 : name == "spine01" || name == "root" ? 0.15 : 0.05))
            }
        }
    }

    mutating func draw(_ stage: SceneStage) {
        focus = stage.focus
        box(stage.ground.center - [0, 0.012, 0], [stage.ground.width, 0.024, stage.ground.depth], .mat, radius: 0.010)
        for person in stage.people { self.person(person) }
        for figure in people { shade(figure.joints, scale: figure.person.look.rig.scale, floor: stage.ground.center.y) }
        for prop in stage.props {
            let place = prop.transform(people.map(\.joints))
            placed(place.turn, at: place.center) { $0.prop(prop) }
        }
        if let device = stage.props.first(where: { $0.kind == .defibrillator })?.transform([]).center, let patient = people.first?.joints.position("root") {
            let side: Float = patient.x < device.x ? -1 : 1
            for (index, pad) in stage.props.filter({ $0.kind == .pad }).enumerated() {
                cable(from: pad.transform(people.map(\.joints)), to: device + [0.118 * side, 0.03, -0.05 + 0.03 * Float(index)],
                      side: side, floor: stage.ground.center.y)
            }
        }
    }

    /// The cable of a pad goes up from its connector, over the shoulder of the patient and along the floor to the side of the device.
    private mutating func cable(from pad: (center: V3, turn: simd_quatf), to end: V3, side: Float, floor: Float) {
        let start = pad.center + pad.turn.act([0, 0.004, 0.045]), length = simd_distance(start, end)
        let up = start + pad.turn.act([0, 0, 0.2 * length]) + [0, 0.32 * length, 0], low = end + [0.3 * length * side, 0, 0]
        var last = start
        for step in 1 ... 14 {
            let t = Float(step) / 14, u = 1 - t
            var next = start * (u * u * u) + up * (3 * u * u * t)
            next += low * (3 * u * t * t) + end * (t * t * t)
            next.y = max(next.y, floor + 0.004)
            rod(last, next, radius: 0.0028, .graphite)
            last = next
        }
    }

    /// Soft footprints under the trunk and the legs. They fade when a part of the body leaves the floor.
    private mutating func shade(_ joints: BodyJoints, scale: Float, floor: Float) {
        var spans: [(from: String, to: String, depth: Float)] = [("root", "neck01", 0.46)]
        for side in BodyPose.Side.allCases {
            spans.append(("upperleg01" + side.suffix, "lowerleg01" + side.suffix, 0.26))
            spans.append(("lowerleg01" + side.suffix, "foot" + side.suffix, 0.20))
        }
        for (from, to, size) in spans {
            let depth = size * scale
            let a = joints.position(from), b = joints.position(to), way = b - a
            contact([(a.x + b.x) / 2, floor + 0.0008, (a.z + b.z) / 2], width: simd_length(V3(way.x, 0, way.z)) + depth * 0.7, depth: depth,
                    strength: 0.35 * min(1, max(0, (0.26 - max(a.y, b.y) + floor) / 0.12)), yaw: atan2(-way.z, way.x))
        }
    }

    private mutating func prop(_ prop: SceneProp) {
        switch prop.kind {
        case .phone: phoneProp(lit: prop.open)
        case .defibrillator: defibrillatorProp(open: prop.open)
        case .pad: padProp(bend: prop.bend)
        // A small part of a toy.
        case .bead: ball(.zero, V3(repeating: 0.015), .amber)
        case .glasses: glassesProp()
        // A thick object from a pocket.
        case .wallet: box(.zero, [0.095, 0.024, 0.075], .wood, radius: 0.007)
        }
    }

    /// The bridge is at the origin. The lenses face positive Z and the temples go back to the ears.
    private mutating func glassesProp() {
        for side: Float in [-1, 1] {
            func rim(_ step: Int) -> V3 {
                let angle = Float(step) * .pi / 6
                return [side * 0.0335 + 0.0245 * cos(angle), 0.0195 * sin(angle), -0.004 * abs(side * 0.0335 + 0.0245 * cos(angle)) / 0.058]
            }
            for step in 0 ..< 12 { rod(rim(step), rim(step + 1), radius: 0.0016, .ink) }
            rod([side * 0.058, 0.006, -0.004], [side * 0.076, 0.006, -0.020], radius: 0.0016, .ink)
            rod([side * 0.076, 0.006, -0.020], [side * 0.080, 0.002, -0.095], radius: 0.0016, .ink)
        }
        rod([-0.009, 0.004, 0], [0.009, 0.004, 0], radius: 0.0016, .ink)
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
    /// Small flat parts follow the skin, so a pad on the round side of the chest has no free edge.
    private mutating func padProp(bend: SIMD2<Float>) {
        /// The place of a point of the flat pad after the bend.
        func place(_ x: Float, _ z: Float) -> (turn: simd_quatf, center: V3) {
            func arc(_ along: Float, _ bend: Float) -> (Float, Float) {
                abs(bend) < 0.01 ? (along, 0) : (sin(along * bend) / bend, (cos(along * bend) - 1) / bend)
            }
            let (across, low) = arc(x, bend.x), (along, down) = arc(z, bend.y)
            return (simd_quatf(angle: z * bend.y, axis: [1, 0, 0]) * simd_quatf(angle: -x * bend.x, axis: [0, 0, 1]), [across, low + down, along])
        }
        func sheet(_ center: SIMD2<Float>, _ size: SIMD2<Float>, _ parts: SIMD2<Int>, height: Float, _ tint: SceneTint) {
            let part = size / SIMD2<Float>(parts)
            for column in 0 ..< parts.x {
                for row in 0 ..< parts.y {
                    let at = center - size / 2 + part * (SIMD2(Float(column), Float(row)) + 0.5), (turn, middle) = place(at.x, at.y)
                    // The overlap closes the gaps between the parts on the outer side of the bend.
                    placed(turn, at: middle) { $0.box([0, height, 0], [part.x + 0.0008, 0.0016, part.y + 0.0008], tint) }
                }
            }
        }
        sheet([0, 0], [0.082, 0.112], [6, 4], height: 0.0014, .porcelain)
        sheet([0, -0.006], [0.046, 0.062], [3, 2], height: 0.0026, .slate)
        let (turn, middle) = place(0, 0.036)
        placed(turn, at: middle) { $0.cylinder([0, 0.0026, 0], radius: 0.009, height: 0.0016, .slate) }
        sheet([0.012, 0.012], [0.013, 0.018], [1, 1], height: 0.0036, .amber)
        sheet([-0.018, -0.014], [0.013, 0.018], [1, 1], height: 0.0036, .amber)
    }
}

/// An object that lies in the scene or moves with a hand.
struct SceneProp {
    enum Kind { case phone, defibrillator, pad, bead, glasses, wallet }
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
    /// The curvature of a pad across and along, in 1/m. A pad is flat before it is on the skin.
    var bend: SIMD2<Float> = .zero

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
    /// The camera goes up or down by this angle, so that no body is before the contact.
    var tilt: Float = 0

    static let whole = Self(center: [0.30, 0.40, -0.16], half: 0.94)

    static func mix(_ a: Self, _ b: Self, _ t: Float) -> Self {
        // Equal steps of the zoom factor look like an even movement.
        Self(center: simd_mix(a.center, b.center, V3(repeating: t)), half: a.half * pow(b.half / a.half, t), turn: simd_mix(a.turn, b.turn, t), tilt: simd_mix(a.tilt, b.tilt, t))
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
    /// The place where the step happens. The helpers look at it and the camera must show it.
    var point: V3?

    /// An object that a hand puts down turns to its final side on the way and leaves the hand at the end.
    static func mix(_ a: Self, _ b: Self, _ t: Float) -> Self {
        var stage = a
        stage.focus = .mix(a.focus, b.focus, t)
        if let from = a.point, let to = b.point { stage.point = simd_mix(from, to, V3(repeating: t)) }
        for index in a.people.indices {
            stage.people[index].pose = .mix(a.people[index].pose, b.people[index].pose, t)
            stage.people[index].press = simd_mix(a.people[index].press, b.people[index].press, t)
            stage.people[index].breath = simd_mix(a.people[index].breath, b.people[index].breath, t)
            stage.people[index].eyesClosed = simd_mix(a.people[index].eyesClosed, b.people[index].eyesClosed, t)
            stage.people[index].expression.weights = simd_mix(a.people[index].expression.weights, b.people[index].expression.weights, SIMD8(repeating: t))
        }
        for index in a.props.indices {
            stage.props[index].open = simd_mix(a.props[index].open, b.props[index].open, t)
            stage.props[index].bend = simd_mix(a.props[index].bend, b.props[index].bend, SIMD2(repeating: t))
            switch (a.props[index].place, b.props[index].place) {
            case let (.lid(from, across), .lid(to, _)):
                stage.props[index].place = .lid(simd_mix(from, to, V3(repeating: t)), across)
            case (.scene, .scene), (.lid, .scene):
                let from = a.props[index].transform([]), to = b.props[index].transform([])
                // The interpolation of two equal turns has a rounding error, so an object at rest would move.
                let turn = from.turn == to.turn ? to.turn : simd_slerp(from.turn, to.turn, t)
                stage.props[index].place = .scene(simd_mix(from.center, to.center, V3(repeating: t)), turn)
            case (.hand, .scene):
                let hand = stage.props[index].transform(stage.people.map(\.joints)), floor = b.props[index].transform([])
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
        stage.focus = SceneFocus(center: flip(focus.center), half: focus.half, turn: -focus.turn, tilt: focus.tilt)
        stage.point = point.map(flip)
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
        /// A pose without a caption and without a pause is a point on the way. The motion goes through it.
        let caption: String.LocalizationValue?
        let stage: SceneStage
        /// The wrists go over the body in an arc of this height.
        var lift: Float = 0
        var cycle: SceneCycle?
        /// The people who carry an object on this way.
        var carriers: Set<Int> = []
    }

    private(set) var beats: [Beat]
    /// Show the mirror image of all poses. A helper then works on the other side of the patient.
    var mirror = false
    /// The patient does not act, although the helpers move the whole body.
    var helpersMovePatient = false

    init(_ caption: String.LocalizationValue, hold: Float, _ stage: SceneStage) {
        beats = [Beat(travel: 0, hold: hold, caption: caption, stage: stage)]
    }

    /// Change the last stage and go to the result.
    mutating func go(_ travel: Float, hold: Float = 0, lift: Float = 0, _ caption: String.LocalizationValue? = nil,
                     cycle: SceneCycle? = nil, _ change: (inout SceneStage) -> Void = { _ in }) {
        let last = beats[beats.count - 1].stage
        var stage = last
        change(&stage)
        beats.append(Beat(travel: travel, hold: hold, caption: caption, stage: stage, lift: lift, cycle: cycle, carriers: Self.carriers(last, stage)))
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

    /// `clock` is the time in seconds that moves the living details. Without it, the helpers are still.
    func stage(at progress: Float, clock: Float? = nil) -> SceneStage {
        var stage = pose(at: progress)
        if let clock { stage.live(clock) }
        return mirror ? stage.mirrored : stage
    }

    /// The beats that one movement goes through, the first pose at its start and its length in seconds.
    private struct Run {
        let beats: ClosedRange<Int>
        let length: Float

        /// The part of the movement that a body part has done. It starts `after` seconds late and ends `early` seconds before the others.
        func clock(_ time: Float, after: Float, early: Float, soft: Bool = false) -> Float {
            let u = min(1, max(0, (time - after) / (length - after - early)))
            // The second curve starts as quickly and slows down longer, so a hand arrives softly.
            return length * (soft ? u * u * (6 + u * (3 * u - 8)) : u * u * (3 - 2 * u))
        }
    }

    /// The beat and the fraction of its travel after this time of the movement.
    private func place(_ clock: Float, in run: Run) -> (index: Int, part: Float) {
        var clock = clock
        for index in run.beats where index < run.beats.upperBound {
            guard clock > beats[index].travel else { return (index, clock / beats[index].travel) }
            clock -= beats[index].travel
        }
        let last = run.beats.upperBound
        return (last, min(1, clock / beats[last].travel))
    }

    private func pose(at progress: Float) -> SceneStage {
        var time = min(max(0, progress), 1) * length, first = 1
        for (index, beat) in beats.enumerated().dropFirst() {
            // The movement goes on through a point on the way. A repeated movement starts from rest, so it needs its own run.
            guard beat.caption != nil || beat.hold > 0 || index == beats.count - 1
                    || (beat.cycle == nil && beats[index + 1].cycle != nil) else { continue }
            let run = Run(beats: first ... index, length: beats[first ... index].reduce(0) { $0 + $1.travel })
            guard time <= run.length || index == beats.count - 1 else {
                time -= run.length
                first = index + 1
                continue
            }
            return stage(of: run, at: min(time, run.length))
        }
        return beats[0].stage
    }

    /// The eyes go first, then the head, the trunk and the arms. All arrive before the movement ends, the hands last.
    private func stage(of run: Run, at time: Float) -> SceneStage {
        let lag = min(0.12, run.length * 0.12)
        let eyes = place(run.clock(time, after: 0, early: 3 * lag), in: run)
        let head = place(run.clock(time, after: 0.5 * lag, early: 2 * lag), in: run)
        let trunk = place(run.clock(time, after: 1.5 * lag, early: lag), in: run)
        let reach = place(run.clock(time, after: 2.5 * lag, early: 0, soft: true), in: run)
        let end = beats[run.beats.upperBound].stage, over = time >= run.length
        var stage = over ? end : SceneStage.mix(beats[reach.index - 1].stage, beats[reach.index].stage, reach.part)
        // The camera takes the whole time.
        let view = place(run.clock(time, after: 0, early: 0), in: run)
        stage.focus = .mix(beats[view.index - 1].stage.focus, beats[view.index].stage.focus, view.part)
        for person in stage.people.indices where !stage.people[person].look.isPatient {
            func ends(_ place: (index: Int, part: Float)) -> (from: BodyPose, to: BodyPose) {
                (beats[place.index - 1].stage.people[person].pose, beats[place.index].stage.people[person].pose)
            }
            // The hands of a person who moves back leave with the trunk. A late hand would be too far from the shoulder.
            let start = beats[run.beats.lowerBound - 1].stage.people[person].pose, way = end.people[person].pose.hips - start.hips
            let back = simd_dot(way, (start.left.wrist + start.right.wrist) / 2 - start.hips) < -0.02
            let arms = back ? trunk : reach
            // A person who carries an object moves as one with it.
            let carries = run.beats.contains { beats[$0].carriers.contains(person) }
            var pose = stage.people[person].pose
            if !over {
                if back, !carries {
                    let hands = ends(arms)
                    (pose.left, pose.right) = (.mix(hands.from.left, hands.to.left, arms.part), .mix(hands.from.right, hands.to.right, arms.part))
                }
                let body = ends(carries ? arms : trunk), face = ends(carries ? arms : head)
                pose.walk(body.from, body.to, carries ? arms.part : trunk.part)
                pose.head = simd_slerp(face.from.head, face.to.head, carries ? arms.part : head.part)
                pose.nod = simd_mix(face.from.nod, face.to.nod, carries ? arms.part : head.part)
                // Hands that stay in place do not go up with the hands of another person.
                let hands = ends(arms), rest = hands.from.left.wrist == hands.to.left.wrist && hands.from.right.wrist == hands.to.right.wrist
                let arc = V3(0, rest ? 0 : beats[arms.index].lift * sin(.pi * arms.part), 0)
                pose.left.wrist += arc
                pose.right.wrist += arc
                if !carries { pose.keepHandsInReach() }
            }
            // A pose can have its own place for the eyes.
            func aim(_ beat: Int) -> V3? { beats[beat].stage.people[person].pose.gaze ?? beats[beat].stage.point }
            if let from = aim(eyes.index - 1), let to = aim(eyes.index) {
                pose.gaze = simd_mix(from, to, V3(repeating: eyes.part))
            }
            // Who presses looks at their own hands.
            if pose.left.firm > 0 || pose.right.firm > 0 { pose.gaze = (pose.left.wrist + pose.right.wrist) / 2 - [0, 0.04, 0] }
            stage.people[person].pose = pose
        }
        // A repeated movement keeps its own even time.
        let now = place(time, in: run)
        if !over, now.part < 1, let cycle = beats[now.index].cycle {
            let eyes = stage.people.map(\.pose.gaze)
            cycle.move(&stage, now.part)
            // The eyes do not jump when a repeated movement says nothing about them.
            for person in eyes.indices where stage.people[person].pose.gaze == nil { stage.people[person].pose.gaze = eyes[person] }
        }
        return stage
    }

    /// The people whose wrist is at an object that goes to another place.
    private static func carriers(_ from: SceneStage, _ to: SceneStage) -> Set<Int> {
        guard !to.props.isEmpty else { return [] }
        let joints = [from, to].map { $0.people.map(\.joints) }
        var found = Set<Int>()
        for prop in to.props.indices {
            let a = from.props[prop].transform(joints[0]).center, b = to.props[prop].transform(joints[1]).center
            guard simd_distance(a, b) > 0.02 else { continue }
            for person in to.people.indices where BodyPose.Side.allCases.contains(where: { side in
                min(simd_distance(joints[0][person].position("wrist" + side.suffix), a),
                    simd_distance(joints[1][person].position("wrist" + side.suffix), b)) < 0.2
            }) { found.insert(person) }
        }
        return found
    }
}

extension SceneStage {
    /// Small movements of a waiting helper: breath, a shift of weight, the head and a rare blink.
    /// A patient with open eyes only blinks. A patient without breath stays completely still.
    mutating func live(_ clock: Float) {
        for index in people.indices where !people[index].look.isPatient || people[index].eyesClosed == 0 {
            let own = Float(index) * 2.3
            // A blink takes 0.16 seconds.
            let blink = (clock + own * 1.7).truncatingRemainder(dividingBy: 4.6)
            people[index].eyesClosed = max(people[index].eyesClosed, max(0, 1 - abs(blink - 0.08) / 0.08))
            guard !people[index].look.isPatient else { continue }
            func wave(_ period: Float) -> Float { sin(2 * .pi * clock / period + own) }
            var pose = people[index].pose
            // Straight arms that press stay as they are.
            if pose.left.firm == 0, pose.right.firm == 0 {
                pose.chest = simd_quatf(angle: 0.010 * wave(3.9), axis: pose.chest.act([1, 0, 0])) * pose.chest
                pose.hips += pose.pelvis.act([0.004 * wave(7.3), 0, 0])
            }
            pose.head = simd_quatf(angle: 0.014 * wave(5.7), axis: [0, 1, 0]) * pose.head
            people[index].pose = pose
            // Who speaks opens and closes the mouth slowly.
            people[index].expression.weights[2] *= 0.6 + 0.4 * wave(0.9)
        }
    }
}
