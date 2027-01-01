import simd

extension VisualScene {
    /// The examples of the guide for an adult or a child who is choking.
    var chokingStory: SceneStory? {
        switch self {
        case .coughExchange: ChokingStories.cough
        case .backSupport: ChokingStories.blows
        case .childBlows: ChokingStories.childBlows
        case .abdominalGrip: ChokingStories.abdomen
        case .childThrusts: ChokingStories.childThrusts
        case .chestGrip: ChokingStories.chest
        case .chokingCycle: ChokingStories.cycle
        default: nil
        }
    }
}

enum ChokingStories {
    private typealias C = ChokingPoses

    private static func shot(_ scene: VisualScene, _ center: V3, _ half: Float, yaw: Float, up: Float) -> SceneFocus {
        let overview = SceneViewpoint.overview(scene)
        return SceneFocus(center: center, half: half, turn: yaw - overview.yaw, tilt: up - overview.elevation)
    }
    private static func stage(_ person: C.Person, _ helper: BodyPose, middle: V3 = [0.1, 0, -0.06], point: V3, focus: SceneFocus) -> SceneStage {
        let child = person.body.rig.scale < 0.9
        return SceneStage(people: [ScenePerson(look: child ? .child : .choking, pose: person.pose, expression: child ? .calm : .effort), ScenePerson(look: .helper, pose: helper, expression: .attention)],
                   ground: (center: middle, width: 1.5, depth: 1.3), focus: focus, point: point)
    }

    /// The raised hand comes down quickly, stays on the back for a moment and goes up again. `part` is from 0 to 1 for one blow.
    private static func raise(_ part: Float) -> Float {
        part < 0.40 ? 1 - pow(max(0, part - 0.22) / 0.18, 2) : simd_smoothstep(0.52, 0.86, part)
    }
    /// A quick pull and a slower return to the start.
    private static func pull(_ part: Float) -> Float {
        part < 0.42 ? simd_smoothstep(0.24, 0.42, part) : 1 - simd_smoothstep(0.50, 0.80, part)
    }

    /// Separate blows. After each one, the helper looks at the face of the person. The trunk gives way a little.
    private static func blows(_ count: Int, _ person: C.Person) -> SceneCycle {
        SceneCycle { stage, part in
            let now = part * Float(count), one = now - min(Float(count - 1), now.rounded(.down)), up = raise(one)
            let check = simd_smoothstep(0.50, 0.70, one) * (1 - simd_smoothstep(0.84, 1, one))
            var person = person
            person.lean += 0.035 * (1 - up)
            stage.people[0].pose = person.pose
            stage.people[1].pose = C.blow(person, raise: up, look: simd_mix(back(person), face(person), V3(repeating: check)))
        }
    }

    private static func thrusts(_ count: Int, _ person: C.Person, chest: Bool) -> SceneCycle {
        SceneCycle { stage, part in
            let now = part * Float(count), share = pull(now - min(Float(count - 1), now.rounded(.down)))
            var person = person
            person.push = V3(0, chest ? 0 : 0.008, -0.012) * share
            stage.people[0].pose = person.pose
            if chest { stage.people[0].press = 0.5 * share }
            stage.people[1].pose = C.thrust(person, chest: chest, pull: share)
        }
    }

    /// Both people move together, so the hands keep their contacts.
    private static func together(_ from: C.Person, _ to: C.Person, _ helper: @escaping @Sendable (C.Person) -> BodyPose) -> SceneCycle {
        SceneCycle { stage, part in
            let now = C.Person.mix(from, to, simd_smoothstep(0, 1, part))
            stage.people[0].pose = now.pose
            stage.people[1].pose = helper(now)
        }
    }

    private static func face(_ person: C.Person) -> V3 { person.joints.point("head", person.body.face.mouth) }
    private static func back(_ person: C.Person) -> V3 { person.joints.point("spine01", person.body.back) }

    // MARK: Cough

    /// Coughs that bend the trunk. The strength goes from one value to the other.
    private static func coughs(_ count: Int, _ person: C.Person, from: Float, to: Float) -> SceneCycle {
        SceneCycle { stage, part in
            let now = part * Float(count), one = now - min(Float(count - 1), now.rounded(.down)), force = simd_mix(from, to, part)
            let hit = force * simd_smoothstep(0.10, 0.26, one) * (1 - simd_smoothstep(0.36, 0.80, one))
            var person = person
            person.cough = hit
            stage.people[0].pose = person.pose
            // The mouth opens with the cough.
            stage.people[0].expression.weights = simd_mix(SceneExpression.effort.weights, SceneExpression.speech.weights, SIMD8(repeating: min(1, 1.4 * hit)))
        }
    }

    static let cough: SceneStory = {
        let scene = VisualScene.coughExchange, first = C.Person(), strong = C.Person(lean: 0.38, rest: 1)
        let whole = shot(scene, [-0.16, 0.86, 0.34], 0.94, yaw: 1.05, up: 0.18), near = shot(scene, [-0.10, 1.12, 0.34], 0.66, yaw: 0.95, up: 0.20)
        var story = SceneStory("Suddenly cannot speak or cough? Suspect choking.", hold: 3, stage(first, C.opposite(first, ask: 0), middle: [-0.2, 0, 0.36], point: face(first), focus: whole))
        story.go(1.4, hold: 1.6, "Ask: “Are you choking?”") {
            $0.people[1].pose = C.opposite(first, ask: 1)
            $0.people[1].expression = .speech
            $0.focus = near
        }
        story.go(1.2, hold: 0.1) {
            $0.people[0].pose = strong.pose
            $0.people[1].pose = C.opposite(strong, ask: 0.5)
            $0.people[1].expression = .attention
            $0.point = face(strong)
        }
        story.go(4.2, hold: 0.8, "If the cough is strong, let the person cough. Do not give blows.", cycle: coughs(3, strong, from: 1, to: 1))
        story.go(4.2, hold: 0.8, "Stay and check if the cough gets weaker.", cycle: coughs(3, strong, from: 0.8, to: 0.1))
        story.go(1.2, "Never sweep the mouth blindly with a finger.") {
            $0.people[1].pose = C.opposite(strong, ask: 0)
            $0.focus = whole
        }
        return story
    }()

    // MARK: Back blows

    private static func blowStory(_ scene: VisualScene, child: Bool) -> SceneStory {
        let body = child ? C.Body.child : .adult, first = C.Person(body: body), ready = C.Person(body: body, lean: 0.35, rest: 1), bent = C.Person(body: body, lean: 1.05, rest: 1)
        let k: Float = child ? 0.70 : 1, whole = shot(scene, [0.12, child ? 0.72 : 0.86, -0.02], child ? 0.84 : 0.94, yaw: -1.3, up: 0.25), close = shot(scene, [0.06, 1.03 * k, 0.02], 0.70 * k, yaw: -1.35, up: 0.32)
        var story = SceneStory(child ? "A conscious child aged 1 year or older cannot cough well? Give back blows." : "The person is conscious but cannot cough well? Give back blows.", hold: 3,
                               stage(first, child ? C.blow(first, support: 0, strike: 0, look: face(first)) : C.wait(first, yaw: -1.10, at: [0.60, 0, -0.30]), point: face(first), focus: whole))
        story.go(0.8) { $0.people[0].pose = ready.pose }
        story.go(0.9) { $0.people[1].pose = C.blow(ready, support: 0.5, strike: 0, look: face(ready)) }
        story.go(0.8, hold: 1.8, child ? "Kneel behind the child. Support the chest with one arm." : "Stand behind and a little to one side. Support the chest with one arm.") {
            $0.people[1].pose = C.blow(ready, strike: 0, look: face(ready))
            $0.focus = shot(scene, [0.10, 0.90 * k, 0], 0.84 * k, yaw: -0.75, up: 0.22)
        }
        story.go(2, hold: 1.2, child ? "Lean the child far forward." : "Lean the person far forward.", cycle: together(ready, bent) { C.blow($0, strike: 0, look: face($0)) }) {
            $0.people[0].pose = bent.pose
            $0.people[1].pose = C.blow(bent, strike: 0, look: face(bent))
            $0.point = back(bent)
        }
        story.go(1.2, hold: 0.1) {
            $0.people[1].pose = C.blow(bent)
            $0.people[1].expression = .effort
            $0.focus = close
        }
        story.go(1.7, hold: 2.6, "Strike firmly between the shoulder blades with the heel of your hand.", cycle: blows(1, bent))
        story.go(0.7, hold: 1.4, "Check after each blow.") { $0.people[1].pose = C.blow(bent, look: face(bent)) }
        story.go(0.5) { $0.people[1].pose = C.blow(bent) }
        story.go(6.8, hold: 0.6, "Give up to 5 blows.", cycle: blows(4, bent))
        story.go(1.2, child ? "Stop if the object is out, or the child coughs well, breathes normally or cries." : "Stop if the object is out, or the person coughs well or breathes normally.") {
            $0.people[1].pose = C.blow(bent, strike: 0, look: face(bent))
            $0.people[1].expression = .attention
            $0.focus = whole
        }
        story.helpersMovePatient = true
        return story
    }

    static let blows = blowStory(.backSupport, child: false), childBlows = blowStory(.childBlows, child: true)

    // MARK: Thrusts

    private static func thrustStory(_ scene: VisualScene, child: Bool = false, chest: Bool = false) -> SceneStory {
        let body = child ? C.Body.child : .adult, k: Float = child ? 0.70 : 1
        let first = C.Person(body: body, apart: 1), bent = chest ? first : C.Person(body: body, lean: 0.55, apart: 1)
        let place = bent.joints.point(chest ? "spine02" : "spine03", body.thrust(chest: chest))
        let whole = shot(scene, [0.02, child ? 0.72 : 0.86, -0.12], child ? 0.84 : 0.94, yaw: -0.65, up: 0.20), close = shot(scene, place, 0.34 * k, yaw: -0.45, up: 0.06)
        let middle = shot(scene, place + [0, 0.05, -0.05], 0.50 * k, yaw: chest ? -0.35 : -0.52, up: 0.12)
        var story = SceneStory(chest ? "The blows do not help, and the person is pregnant or obese? Give chest thrusts." : child ? "A child aged 1 year or older, and the blows do not help? Give abdominal thrusts." : "The blows do not help? Give abdominal thrusts, but not to a pregnant or obese person.", hold: 3,
                               stage(first, child ? C.thrust(first, chest: false, fist: 0, grasp: 0) : C.wait(first, yaw: 0, at: [0.12, 0, -0.66]), point: place, focus: whole))
        if !child { story.go(1.6, hold: 1.4, "Stand behind the person.") { $0.people[1].pose = C.thrust(first, chest: chest, fist: 0, grasp: 0) } }
        if !chest {
            story.go(1.6, hold: 1.5, child ? "Kneel behind the child. Lean the child forward." : "Lean the person forward.", cycle: together(first, bent) { C.thrust($0, chest: chest, fist: 0, grasp: 0) }) {
                $0.people[0].pose = bent.pose
                $0.people[1].pose = C.thrust(bent, chest: chest, fist: 0, grasp: 0)
            }
        }
        story.go(0.9) { $0.people[1].pose = C.thrust(bent, chest: chest, fist: 0.5, grasp: 0) }
        story.go(0.8, hold: 2.6, chest ? "Put your fist on the middle of the breastbone." : "Put your fist between the navel and the breastbone, not on the ribs.") {
            $0.people[1].pose = C.thrust(bent, chest: chest, grasp: 0)
            $0.focus = close
        }
        story.go(0.8) { $0.people[1].pose = C.thrust(bent, chest: chest, grasp: 0.5) }
        story.go(0.7, hold: 1.4, "Grasp it with your other hand.") { $0.people[1].pose = C.thrust(bent, chest: chest) }
        story.go(0.8, hold: 0.1) {
            $0.people[1].expression = .effort
            $0.focus = middle
        }
        story.go(1.6, hold: 1.4, chest ? "Pull firmly back." : "Pull sharply in and up.", cycle: thrusts(1, bent, chest: chest))
        story.go(6.4, hold: 0.6, chest ? "Give up to 5 chest thrusts. Check after each one." : "Give up to 5 thrusts. Check after each one.", cycle: thrusts(4, bent, chest: chest))
        story.go(0.8) {
            $0.people[1].pose = C.thrust(bent, chest: chest, fist: 0.5, grasp: 0.5)
            $0.people[1].expression = .attention
        }
        story.go(1, hold: 4, child ? "Stop if the object is out, or the child coughs well, breathes normally or cries." : "Stop if the object is out, or the person coughs well or breathes normally.") {
            $0.people[1].pose = C.thrust(bent, chest: chest, fist: 0, grasp: 0)
            $0.focus = whole
        }
        story.go(0.5, "After thrusts, a healthcare professional must examine the person.")
        story.helpersMovePatient = true
        return story
    }

    static let abdomen = thrustStory(.abdominalGrip), chest = thrustStory(.chestGrip, chest: true), childThrusts = thrustStory(.childThrusts, child: true)

    // MARK: Blows and thrusts in turn

    static let cycle: SceneStory = {
        let scene = VisualScene.chokingCycle, low = C.Person(lean: 1.05, rest: 1), high = C.Person(lean: 0.55, apart: 1)
        let whole = shot(scene, [0.12, 0.84, -0.04], 0.92, yaw: -1.15, up: 0.25), front = shot(scene, [0.06, 0.84, -0.10], 0.92, yaw: -0.52, up: 0.20)
        let aside: V3 = [0.12, 0, -0.72]
        /// The person changes the lean first. Then the helper goes around to the other place.
        func change(_ story: inout SceneStory, _ caption: String.LocalizationValue, toThrusts: Bool) {
            let from = toThrusts ? low : high, to = toThrusts ? high : low
            func ready(_ person: C.Person, _ thrusts: Bool) -> BodyPose { thrusts ? C.thrust(person, chest: false, fist: 0, grasp: 0) : C.blow(person, support: 0, strike: 0) }
            func near(_ person: C.Person, _ thrusts: Bool) -> BodyPose { thrusts ? C.thrust(person, chest: false, fist: 0.5, grasp: 0.5) : C.blow(person, support: 0.5, strike: 0) }
            story.go(0.6) {
                $0.people[1].pose = near(from, !toThrusts)
                $0.people[1].expression = .attention
            }
            story.go(0.6) { $0.people[1].pose = ready(from, !toThrusts) }
            story.go(1.1) { $0.people[1].pose = C.wait(from, yaw: 0, at: aside) }
            story.go(0.8) {
                $0.people[0].pose = to.pose
                $0.people[1].pose = C.wait(to, yaw: 0, at: aside)
                $0.point = toThrusts ? to.joints.point("spine03", to.body.belly) : back(to)
                $0.focus = toThrusts ? front : whole
            }
            // A short rest: the hands go around the trunk only after the helper is in place.
            story.go(0.9, hold: 0.1) { $0.people[1].pose = ready(to, toThrusts) }
            story.go(0.6) { $0.people[1].pose = near(to, toThrusts) }
            story.go(0.8, hold: 0.6, caption) {
                $0.people[1].pose = toThrusts ? C.thrust(to, chest: false) : C.blow(to)
                $0.people[1].expression = .effort
            }
        }
        var story = SceneStory("Alternate up to 5 back blows and up to 5 thrusts.", hold: 3, stage(low, C.blow(low), point: back(low), focus: whole))
        story.go(8.5, hold: 0.5, "Check after each blow.", cycle: blows(5, low)) { $0.people[1].expression = .effort }
        change(&story, "If the blows do not help, give abdominal thrusts, or chest thrusts to a pregnant or obese person.", toThrusts: true)
        story.go(8, hold: 0.5, "Check after each thrust.", cycle: thrusts(5, high, chest: false))
        change(&story, "If the thrusts do not help, start with the blows again.", toThrusts: false)
        story.go(1, hold: 4.5, "Stop if the object is out, or the person coughs well or breathes normally.") {
            $0.people[1].pose = C.blow(low, strike: 0, look: face(low))
            $0.people[1].expression = .attention
        }
        story.go(0.5, "If the person does not respond, stop the blows and thrusts: go to the CPR step for an adult or for a child.")
        story.helpersMovePatient = true
        return story
    }()
}
