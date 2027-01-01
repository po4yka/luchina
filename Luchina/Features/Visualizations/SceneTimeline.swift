import Foundation

/// A pose where the example rests, with a caption for what to look at.
struct SceneKeyPose {
    /// The position in the motion of the scene, from 0 to 1.
    let position: Float
    /// Seconds of motion from the previous pose.
    let travel: Float
    /// Seconds at rest before the motion continues.
    let hold: Float
    let caption: String.LocalizationValue

    init(_ position: Float, travel: Float = 0, hold: Float = 0, _ caption: String.LocalizationValue) {
        self.position = position
        self.travel = travel
        self.hold = hold
        self.caption = caption
    }

    static let uniform = [
        Self(0, "Start position"), Self(0.5, travel: 2, "Middle position"), Self(1, travel: 2, "End position"),
    ]
}

extension VisualScene {
    /// The scene must be at rest in each of these poses. Both variants of a comparison use the same times.
    func keyPoses(alternate: Bool = false) -> [SceneKeyPose]? {
        if let story { return story.keyPoses }
        return switch self {
        case .height: [
            .init(0, hold: 1, "The phone points at the base of the tower."),
            .init(1, travel: 2.6, "The phone points at the top of the tower."),
        ]
        case .flashlight: [
            .init(0, hold: 0.8, "The flashlight is assembled."),
            .init(0.5, travel: 2, hold: 1.2, "The cap comes off and the battery slides out."),
            .init(1, travel: 2, "The lens, seal and reflector come off the front."),
        ]
        case .compass: [
            .init(0, hold: 1.2, "The needle points north, between the marks on the case."),
            .init(0.5, travel: 2.2, hold: 2, "The case makes a quarter turn. The needle still points north."),
            .init(1, travel: 1.6, "The case turns again. The needle does not move."),
        ]
        case .meeting: [
            .init(0, hold: 1.4, "The main meeting point is at the clock tower."),
            .init(0.5, travel: 1.4, hold: 2, "The backup meeting point is at the fountain."),
            .init(1, travel: 1.4, "If you cannot use the main point, go to the backup."),
        ]
        case .checkInTime: [
            .init(0, hold: 0.8, "The three entries are still empty."),
            .init(0.335, travel: 1.6, hold: 1, "The clock shows when to check in."),
            .init(0.67, travel: 1.6, hold: 1, "The globe marks the time zone."),
            .init(1, travel: 1.6, "The card identifies a contact in another region."),
        ]
        case .planCopies: [
            .init(0, hold: 1, "Three copies of the plan are in one stack."),
            .init(0.5, travel: 2.2, hold: 1, "The first person has a copy."),
            .init(1, travel: 2.2, "Each person has a copy of the same plan."),
        ]
        case .localStatus: [
            .init(0, hold: 0.8, "The status is not saved yet."),
            .init(0.6, travel: 2.2, hold: 1.2, "The status is saved on this phone."),
            .init(1, travel: 1.4, "Only you can see the entry."),
        ]
        case .messageDraft: [
            .init(0, hold: 0.8, "The draft has no recipient yet."),
            .init(0.3, travel: 1.8, hold: 1, "Check the text."),
            .init(1, travel: 3, "Select the recipient. Nothing is sent yet."),
        ]
        case .awaitReply: [
            .init(0, hold: 0.8, "The message is on the sender’s phone."),
            .init(0.48, travel: 2, hold: 1.8, alternate ? "The message reaches the recipient."
                : "The message has left. The app does not know if it arrived."),
            .init(1, travel: 2.4, alternate ? "The reply confirms receipt."
                : "There is no reply. Receipt is not confirmed."),
        ]
        default: nil
        }
    }

    /// The same poses with the time to read each caption. A quiet reader needs about a second for 20 characters, and a translation can be longer.
    /// The first and the last pose have no time limit.
    func keyPoses(readIn app: AppLocale) -> [SceneKeyPose]? {
        guard let poses = keyPoses() else { return nil }
        // Both variants of a comparison use the same times.
        let others = comparison == nil ? poses : keyPoses(alternate: true) ?? poses
        return zip(poses, others).map { pose, other in
            guard pose.position > 0, pose.position < 1 else { return pose }
            let letters = [pose.caption, other.caption].map { app.text($0, table: "Visualizations").count }.max() ?? 0
            return SceneKeyPose(pose.position, travel: pose.travel, hold: max(pose.hold, Float(letters) / 20 - pose.travel), pose.caption)
        }
    }
}

/// `progress` is the fraction of the playing time. The poses convert it into the position of the scene.
struct ScenePlayback {
    private let poses: [SceneKeyPose]
    private let duration: Float
    private(set) var progress: Float = 0
    private(set) var playing = false
    var slow = false

    init(_ poses: [SceneKeyPose]? = nil) {
        self.poses = poses ?? SceneKeyPose.uniform
        duration = self.poses.reduce(0) { $0 + $1.travel + $1.hold }
    }

    /// The index of the pose at rest, or of the pose that comes next during a motion.
    var step: Int { poses.indices.first { progress <= departure($0) } ?? poses.count - 1 }

    var position: Float {
        let end = poses[step].position
        guard step > 0 else { return end }
        let start = poses[step - 1].position
        let left = departure(step - 1)
        return start + (end - start) * min(1, (progress - left) / (arrival(step) - left))
    }

    mutating func toggle() {
        if progress == 1 { progress = 0 }
        playing.toggle()
    }

    mutating func seek(_ value: Float) {
        playing = false
        progress = value.isFinite ? min(1, max(0, value)) : 0
    }

    mutating func seek(step: Int) { seek(arrival(step)) }

    mutating func advance(by elapsed: Duration) {
        guard playing, elapsed > .zero else { return }
        let delta = elapsed.components
        let seconds = Float(delta.seconds) + Float(delta.attoseconds) / 1e18
        progress = min(1, progress + seconds / (slow ? 2 * duration : duration))
        if progress == 1 { playing = false }
    }

    mutating func stop(reducedMotion: Bool = false) {
        playing = false
        if reducedMotion { seek(step: step) }
    }

    private func departure(_ index: Int) -> Float {
        poses[...index].reduce(0) { $0 + $1.travel + $1.hold } / duration
    }

    private func arrival(_ index: Int) -> Float {
        (poses[..<index].reduce(0) { $0 + $1.travel + $1.hold } + poses[index].travel) / duration
    }
}
