import Foundation

/// Stable IDs for local examples. An internal preview is never a guide instruction.
enum VisualScene: String, CaseIterable, Identifiable, Decodable {
    case height, flashlight, compass
    case meeting, checkInTime, planCopies, localStatus, messageDraft, awaitReply
    case backpack, apartment, filter, hand, body, pair
    #if DEBUG
    case alarmPress, pipeTap, canOpener, sealPouch
    case seatedCover, pillowCover, cabinBreath, floorReach
    case exitRehearsal, quietCorner, petExit, waterOffer
    case adultResponse, adultHeel, adultRecoil
    case recoveryArm, recoveryCheek, recoveryRoll
    case childResponse, childAirway, childPalm, childPads
    case infantSupport, infantBack, infantTurn, infantHold
    case bleedContact, clothContact, clearWrist, legSupport
    case coughExchange, backSupport, abdominalGrip, chestGrip
    case breathingSeal, alignedRoll, clearHazards
    case freeSpace, wakingCheck, coolPack, coverAtRest
    case uprightSeat, responseWatch, conversationCheck, introduction
    case coolingWatch, rinseAndCall, handSupervision
    case infantWarmth, feedingPause, sharedWarmth, warmConversation
    case sharedSeat, freshAir, shelteredRoute
    case selfCheck, neighbourOffer, contactMatch
    case routePartner, watchPan, petCarer
    #endif

    var id: String { rawValue }

    static let examples: [Self] = [.height, .flashlight, .compass]

    private struct Sequence: Decodable {
        let version: Int
        let content: String
        let steps: [VisualScene]
    }

    // Only this build can supply models. Package guides never receive a bundled content code.
    private static let sequences: [String: Sequence] = {
        guard let url = Bundle.main.url(forResource: "GuideScenes", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let records = try? JSONDecoder().decode([String: Sequence].self, from: data) else { return [:] }
        let allowed: Set<Self> = [.meeting, .checkInTime, .planCopies, .localStatus, .messageDraft, .awaitReply]
        return records.filter { id, record in
            GuideLibrary.appGuides.contains(id) && record.steps.allSatisfy(allowed.contains)
        }
    }()

    private static func scenes(for guide: GuideDocument) -> [Self] {
        guard !guide.medical, let sequence = sequences[guide.id],
              sequence.version == guide.version, sequence.content == guide.bundledContent,
              sequence.steps.count == guide.steps.count else { return [] }
        return sequence.steps
    }

    static func available(in library: GuideLibrary) -> [Self] {
        let active = Set(library.guides.flatMap(scenes))
        return examples + allCases.filter(active.contains)
    }

    #if DEBUG
    private struct StudySource: Decodable {
        let guide: String
        let step: Int
        let version: Int
        let content: String

        func matches(_ document: GuideDocument) -> Bool {
            document.medical && guide == document.id && version == document.version &&
                content == document.bundledContent && step > 0 && step <= document.steps.count
        }
    }

    private static let studySources: [String: StudySource] = {
        guard let url = Bundle.main.url(forResource: "StudySources", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let sources = try? JSONDecoder().decode([String: StudySource].self, from: data) else { return [:] }
        return sources
    }()
    #endif

    var interactionStudy: Bool {
        #if DEBUG
        switch self {
        case .coughExchange, .backSupport, .abdominalGrip, .chestGrip,
             .breathingSeal, .alignedRoll, .clearHazards,
             .freeSpace, .wakingCheck, .coolPack, .coverAtRest,
             .uprightSeat, .responseWatch, .conversationCheck, .introduction,
             .coolingWatch, .rinseAndCall, .handSupervision,
             .infantWarmth, .feedingPause, .sharedWarmth, .warmConversation,
             .sharedSeat, .freshAir, .shelteredRoute,
             .selfCheck, .neighbourOffer, .contactMatch,
             .routePartner, .watchPan, .petCarer: true
        default: false
        }
        #else
        false
        #endif
    }

    var comparison: String.LocalizationValue? {
        switch self {
        case .awaitReply: "Example with a reply"
        #if DEBUG
        case .responseWatch: "No response or chest movement"
        case .conversationCheck: "No response, chest still moving"
        case .rinseAndCall: "No helper present"
        case .shelteredRoute: "Room unavailable"
        case .selfCheck: "Unable to help"
        case .neighbourOffer: "No time to stop"
        case .watchPan: "Pan on fire"
        case .petCarer: "Leave with the dog"
        #endif
        default: nil
        }
    }

    var firstAidStudy: Bool {
        #if DEBUG
        switch self {
        case .adultResponse, .adultHeel, .adultRecoil,
             .recoveryArm, .recoveryCheek, .recoveryRoll,
             .childResponse, .childAirway, .childPalm, .childPads,
             .infantSupport, .infantBack, .infantTurn, .infantHold,
             .bleedContact, .clothContact, .clearWrist, .legSupport,
             .coughExchange, .backSupport, .abdominalGrip, .chestGrip,
             .breathingSeal, .alignedRoll, .clearHazards,
             .freeSpace, .wakingCheck, .coolPack, .coverAtRest,
             .uprightSeat, .responseWatch, .conversationCheck, .introduction,
             .coolingWatch, .rinseAndCall, .handSupervision,
             .infantWarmth, .feedingPause, .sharedWarmth, .warmConversation: true
        default: false
        }
        #else
        false
        #endif
    }

    // Kept separate from guideScene and available. A study can illustrate only part of a step.
    static func studies(in library: GuideLibrary) -> [Self] {
        #if DEBUG
        allCases.filter { scene in
            guard let source = studySources[scene.id] else { return false }
            return library.guides.contains(where: source.matches)
        }
        #else
        []
        #endif
    }

    // Check the open snapshot and the current library. A signed update can replace the guide during playback.
    static func guideScene(for guide: Guide, step: Int, in library: GuideLibrary) -> Self? {
        guard let current = library.guides.first(where: { $0.id == guide.id }),
              guide.version == current.version, guide.bundledContent == current.bundledContent else { return nil }
        let steps = scenes(for: current)
        return steps.indices.contains(step) ? steps[step] : nil
    }

    var symbol: String {
        switch self {
        case .height: "angle"
        case .flashlight: "flashlight.on.fill"
        case .compass: "safari"
        case .meeting: "mappin.and.ellipse"
        case .checkInTime: "clock"
        case .planCopies: "doc.on.doc"
        case .localStatus: "lock.iphone"
        case .messageDraft: "square.and.pencil"
        case .awaitReply: "arrow.left.arrow.right"
        case .backpack: "backpack"
        case .apartment: "house"
        case .filter: "drop"
        case .hand: "hand.raised"
        case .body: "figure.stand"
        case .pair: "person.2"
        #if DEBUG
        case .alarmPress: "hand.point.up.left.fill"
        case .pipeTap: "waveform"
        case .canOpener: "gearshape"
        case .sealPouch: "doc.on.doc"
        case .seatedCover: "chair"
        case .pillowCover: "bed.double"
        case .cabinBreath: "wind"
        case .floorReach: "hand.tap"
        case .exitRehearsal: "door.right.hand.open"
        case .quietCorner: "person.2"
        case .petExit: "pawprint"
        case .waterOffer: "drop"
        case .adultResponse: "person.wave.2"
        case .adultHeel: "hand.raised"
        case .adultRecoil: "arrow.up.and.down"
        case .recoveryArm: "figure.arms.open"
        case .recoveryCheek: "hand.raised"
        case .recoveryRoll: "arrow.turn.down.right"
        case .childResponse: "person.wave.2"
        case .childAirway: "person.crop.circle"
        case .childPalm: "hand.raised"
        case .childPads: "square.on.square"
        case .infantSupport: "hand.raised"
        case .infantBack: "hand.tap"
        case .infantTurn: "arrow.triangle.2.circlepath"
        case .infantHold: "figure.and.child.holdinghands"
        case .bleedContact: "hand.raised"
        case .clothContact: "bandage"
        case .clearWrist: "watch.analog"
        case .legSupport: "figure.stand"
        case .coughExchange, .backSupport, .abdominalGrip, .chestGrip: "person.2"
        case .breathingSeal, .alignedRoll, .clearHazards: "hands.sparkles"
        case .freeSpace, .wakingCheck, .coolPack, .coverAtRest: "hand.raised"
        case .uprightSeat, .responseWatch, .conversationCheck, .introduction: "bubble.left"
        case .coolingWatch, .rinseAndCall, .handSupervision: "person.2"
        case .infantWarmth, .feedingPause, .sharedWarmth, .warmConversation: "thermometer.snowflake"
        case .sharedSeat, .freshAir, .shelteredRoute: "car"
        case .selfCheck, .neighbourOffer, .contactMatch: "person.2"
        case .routePartner, .watchPan, .petCarer: "figure.walk"
        #endif
        }
    }

    func title(_ app: AppLocale) -> String {
        switch self {
        case .height: app.text("Object height", table: "Visualizations")
        case .flashlight: app.text("Flashlight", table: "Visualizations")
        case .compass: app.text("Compass", table: "Visualizations")
        case .meeting: app.text("Meeting points", table: "Visualizations")
        case .checkInTime: app.text("Check-in time", table: "Visualizations")
        case .planCopies: app.text("Plan copies", table: "Visualizations")
        case .localStatus: app.text("Local status", table: "Visualizations")
        case .messageDraft: app.text("SMS draft", table: "Visualizations")
        case .awaitReply: app.text("Waiting for a reply", table: "Visualizations")
        case .backpack: app.text("Packing a backpack", table: "Visualizations")
        case .apartment: app.text("Apartment", table: "Visualizations")
        case .filter: app.text("Water filter", table: "Visualizations")
        case .hand: app.text("Hand", table: "Visualizations")
        case .body: app.text("Body movement", table: "Visualizations")
        case .pair: app.text("Passing a case", table: "Visualizations")
        #if DEBUG
        case .alarmPress: app.text("Alarm button", table: "Visualizations")
        case .pipeTap: app.text("Tap on a pipe", table: "Visualizations")
        case .canOpener: app.text("Manual can opener", table: "Visualizations")
        case .sealPouch: app.text("Waterproof pouch", table: "Visualizations")
        case .seatedCover: app.text("On a chair", table: "Visualizations")
        case .pillowCover: app.text("In bed", table: "Visualizations")
        case .cabinBreath: app.text("Inside the lift", table: "Visualizations")
        case .floorReach: app.text("Within reach", table: "Visualizations")
        case .exitRehearsal: app.text("Exit rehearsal", table: "Visualizations")
        case .quietCorner: app.text("Quiet corner", table: "Visualizations")
        case .petExit: app.text("Leaving with pets", table: "Visualizations")
        case .waterOffer: app.text("A neighbour’s offer", table: "Visualizations")
        case .adultResponse: app.text("Adult response", table: "Visualizations")
        case .adultHeel: app.text("Two hands", table: "Visualizations")
        case .adultRecoil: app.text("Chest recoil", table: "Visualizations")
        case .recoveryArm: app.text("Near arm", table: "Visualizations")
        case .recoveryCheek: app.text("Cheek and knee", table: "Visualizations")
        case .recoveryRoll: app.text("Side turn", table: "Visualizations")
        case .childResponse: app.text("Child response", table: "Visualizations")
        case .childAirway: app.text("Forehead and chin", table: "Visualizations")
        case .childPalm: app.text("One hand", table: "Visualizations")
        case .childPads: app.text("Front and back", table: "Visualizations")
        case .infantSupport: app.text("Infant support", table: "Visualizations")
        case .infantBack: app.text("Between the shoulder blades", table: "Visualizations")
        case .infantTurn: app.text("Supported turn", table: "Visualizations")
        case .infantHold: app.text("In the adult’s arms", table: "Visualizations")
        case .bleedContact: app.text("Palm contact", table: "Visualizations")
        case .clothContact: app.text("Dressing", table: "Visualizations")
        case .clearWrist: app.text("Watch and ring", table: "Visualizations")
        case .legSupport: app.text("Leg support", table: "Visualizations")
        case .coughExchange: app.text("Interrupted speech", table: "Visualizations")
        case .backSupport: app.text("Support during a lean", table: "Visualizations")
        case .abdominalGrip: app.text("Abdominal hold", table: "Visualizations")
        case .chestGrip: app.text("Chest hold", table: "Visualizations")
        case .breathingSeal: app.text("Two contact areas", table: "Visualizations")
        case .alignedRoll: app.text("Supported turn after injury", table: "Visualizations")
        case .clearHazards: app.text("Space around the head", table: "Visualizations")
        case .freeSpace: app.text("Freedom of movement", table: "Visualizations")
        case .wakingCheck: app.text("After the seizure", table: "Visualizations")
        case .coolPack: app.text("Wrapped pack", table: "Visualizations")
        case .coverAtRest: app.text("Cover without lifting", table: "Visualizations")
        case .uprightSeat: app.text("Upright on a chair", table: "Visualizations")
        case .responseWatch: app.text("Face and chest", table: "Visualizations")
        case .conversationCheck: app.text("Pauses in conversation", table: "Visualizations")
        case .introduction: app.text("Person and place", table: "Visualizations")
        case .coolingWatch: app.text("Cooling during rest", table: "Visualizations")
        case .rinseAndCall: app.text("Rinse and call", table: "Visualizations")
        case .handSupervision: app.text("Hands in view", table: "Visualizations")
        case .infantWarmth: app.text("Warmth in the arms", table: "Visualizations")
        case .feedingPause: app.text("Between feeds", table: "Visualizations")
        case .sharedWarmth: app.text("Under one cover", table: "Visualizations")
        case .warmConversation: app.text("Staying close", table: "Visualizations")
        case .sharedSeat: app.text("Sharing a seat", table: "Visualizations")
        case .freshAir: app.text("Outside together", table: "Visualizations")
        case .shelteredRoute: app.text("Route to shelter", table: "Visualizations")
        case .selfCheck: app.text("After the shaking", table: "Visualizations")
        case .neighbourOffer: app.text("An offer at the door", table: "Visualizations")
        case .contactMatch: app.text("Who will call", table: "Visualizations")
        case .routePartner: app.text("Evacuation partners", table: "Visualizations")
        case .watchPan: app.text("At the stove", table: "Visualizations")
        case .petCarer: app.text("A carer for the dog", table: "Visualizations")
        #endif
        }
    }

    var hasJointView: Bool { self == .hand || self == .body || self == .pair }

    func description(_ app: AppLocale, alternate: Bool = false, showsJoints: Bool = false) -> String {
        if showsJoints {
            switch self {
            case .hand: return app.text("The fingers curl towards the palm. The thumb moves across them.", table: "Visualizations")
            case .body: return app.text("The hips move back as the knees bend. The feet stay on the platform.", table: "Visualizations")
            case .pair: return app.text("Both people hold the handles before the first person lets go.", table: "Visualizations")
            default: break
            }
        }
        return switch self {
        case .height: app.text("This example takes no measurements. The phone points first at the base of the tower, then at the top.", table: "Visualizations")
        case .flashlight: app.text("The lens, reflector, battery and cap move apart.", table: "Visualizations")
        case .compass: app.text("This example does not use the compass sensor. The housing turns while the needle stays still.", table: "Visualizations")
        case .meeting: app.text("The main meeting point is at the clock tower. The backup is at the fountain.", table: "Visualizations")
        case .checkInTime: app.text("The clock shows when to check in. The globe marks the time zone. The card identifies a contact in another region.", table: "Visualizations")
        case .planCopies: app.text("Each copy shows how long to wait and what to do next. The hourglass and the fork mark these decisions.", table: "Visualizations")
        case .localStatus: app.text("Saving the status on this phone does not send a message.", table: "Visualizations")
        case .messageDraft: app.text("Check the text and recipient. The draft stays here until you confirm.", table: "Visualizations")
        case .awaitReply:
            alternate ? app.text("A separate reply travels back to the sender.", table: "Visualizations")
                : app.text("Without a reply, the app cannot confirm delivery.", table: "Visualizations")
        case .backpack: app.text("A bottle, a radio and a flashlight go into the bag.", table: "Visualizations")
        case .apartment: app.text("The roof lifts and the front walls lower to show the rooms.", table: "Visualizations")
        case .filter: app.text("Drops pass through a cutaway filter. This model cannot show if the water is safe.", table: "Visualizations")
        case .hand: app.text("The fingers curl and the thumb moves across them.", table: "Visualizations")
        case .body: app.text("The knees bend and the arms move forward.", table: "Visualizations")
        case .pair: app.text("Two people pass a case from one to the other.", table: "Visualizations")
        #if DEBUG
        case .alarmPress: app.text("A finger presses the button and lifts off. There is no reply yet.", table: "Visualizations")
        case .pipeTap: app.text("The signal spreads from the point where the knuckles touch the pipe.", table: "Visualizations")
        case .canOpener: app.text("The hand turns the crank. The opener then goes next to the cans.", table: "Visualizations")
        case .sealPouch: app.text("The pouch closes after the copies and cash are inside.", table: "Visualizations")
        case .seatedCover: app.text("The person stays seated and covers the head and neck with both arms.", table: "Visualizations")
        case .pillowCover: app.text("The person turns face down. The pillow covers the head and neck.", table: "Visualizations")
        case .cabinBreath: app.text("The chest moves as the person breathes. The vents remain open.", table: "Visualizations")
        case .floorReach: app.text("The person reaches the alarm from the floor without standing up.", table: "Visualizations")
        case .exitRehearsal: app.text("The group practises going through the same exit together.", table: "Visualizations")
        case .quietCorner: app.text("The two people stay together with a familiar blanket, away from the exit.", table: "Visualizations")
        case .petExit: app.text("The person and the pets cross the threshold together.", table: "Visualizations")
        case .waterOffer: app.text("The neighbours talk before one of them offers to bring water.", table: "Visualizations")
        case .adultResponse: app.text("The helper looks around, then addresses the adult in a safe setting.", table: "Visualizations")
        case .adultHeel: app.text("Adult CPR model. The heels of the hands meet over the marker. The fingers interlock.", table: "Visualizations")
        case .adultRecoil: app.text("The adult model’s chest returns to the fixed line after one movement.", table: "Visualizations")
        case .recoveryArm:
            app.text("Adult with no response, normal breathing and no injury.", table: "Visualizations")
                + " " + app.text("The near arm moves out. The elbow bends and the palm turns up.", table: "Visualizations")
        case .recoveryCheek:
            app.text("Adult with no response, normal breathing and no injury.", table: "Visualizations")
                + " " + app.text("The back of the hand stays at the cheek while the far knee rises.", table: "Visualizations")
        case .recoveryRoll:
            app.text("Adult with no response, normal breathing and no injury.", table: "Visualizations")
                + " " + app.text("The adult rolls towards the helper. The hand stays at the cheek.", table: "Visualizations")
        case .childResponse: app.text("In a safe setting, the helper speaks, then gently touches the child’s shoulder.", table: "Visualizations")
        case .childAirway: app.text("School-age model. The forehead and chin move together. This is not the infant position.", table: "Visualizations")
        case .childPalm: app.text("One-hand CPR example on a child model. Only the contact point is shown.", table: "Visualizations")
        case .childPads: app.text("The guide’s lower weight group only. Two views of the same child model show the pad locations.", table: "Visualizations")
        case .infantSupport: app.text("Ineffective or absent cough. The adult’s thigh supports the forearm. The hand supports the infant’s head.", table: "Visualizations")
        case .infantBack: app.text("Infant with no effective cough. The hand shows the contact point only. No blow is simulated.", table: "Visualizations")
        case .infantTurn: app.text("If back blows did not help the conscious infant. The model shows support and hand placement only.", table: "Visualizations")
        case .infantHold: app.text("The infant is unresponsive but breathing normally. The adult watches the chest while supporting the head.", table: "Visualizations")
        case .bleedContact: app.text("The palm covers the marker on the forearm. The model does not show whether bleeding stops.", table: "Visualizations")
        case .clothContact: app.text("The dressing lies between the hand and the forearm. The arm stays still.", table: "Visualizations")
        case .clearWrist: app.text("The strap opens and the ring slides clear. The wrist stays on the support.", table: "Visualizations")
        case .legSupport: app.text("Rolled blankets move in from both sides. The knee and ankle stay still.", table: "Visualizations")
        case .coughExchange: app.text("The helper turns to the coughing adult and keeps both hands free.", table: "Visualizations")
        case .backSupport: app.text("Ineffective cough. The chest is supported. One contact, no blow.", table: "Visualizations")
        case .abdominalGrip: app.text("Back blows failed. Adult without pregnancy or obesity. The fist moves in and up.", table: "Visualizations")
        case .chestGrip: app.text("Back blows failed. Pregnancy or obesity. The fist moves back at chest level.", table: "Visualizations")
        case .breathingSeal: app.text("Compare the outline at the child’s mouth with the one around the infant’s nose and mouth.", table: "Visualizations")
        case .alignedRoll: app.text("Serious injury. The model turns only if the airway cannot stay open. The head and back move together.", table: "Visualizations")
        case .clearHazards: app.text("A hazard moves away. Soft support goes under the head. The collar opens.", table: "Visualizations")
        case .freeSpace: app.text("The helper’s hands stay clear of the mouth and moving limbs.", table: "Visualizations")
        case .wakingCheck: app.text("Full alertness is uncertain. Food and water stay aside.", table: "Visualizations")
        case .coolPack: app.text("Minor injury. Fabric stays between the cold pack and the skin.", table: "Visualizations")
        case .coverAtRest: app.text("The blanket comes down. The person stays on the floor.", table: "Visualizations")
        case .uprightSeat: app.text("The shoulders rise over the hips. The seat and both feet stay in contact.", table: "Visualizations")
        case .responseWatch: app.text("The helper looks at the face and chest in turn. The model gives no diagnosis.", table: "Visualizations")
        case .conversationCheck: app.text("The helper pauses to watch the chest. Breathing and response are separate observations.", table: "Visualizations")
        case .introduction: app.text("The speaker indicates their own chest, then the place. A pause separates the gestures.", table: "Visualizations")
        case .coolingWatch: app.text("The helper moves the fan and watches the person. No recovery is assumed.", table: "Visualizations")
        case .rinseAndCall: app.text("Chemical exposure. The water keeps flowing as the phone rises. The container stays in view.", table: "Visualizations")
        case .handSupervision: app.text("The adult watches the child’s hands. The bottle stays away from the mouth.", table: "Visualizations")
        case .infantWarmth: app.text("Last resort in severe cold. The adult stays awake and supports the infant.", table: "Visualizations")
        case .feedingPause: app.text("The infant stays in the adult’s arms during the pause.", table: "Visualizations")
        case .sharedWarmth: app.text("Help is delayed. The separate diagram shows the covered areas.", table: "Visualizations")
        case .warmConversation: app.text("The helper stays close between short phrases. No reply is assumed.", table: "Visualizations")
        case .sharedSeat: app.text("Both people move closer under the covers. The seat carries their weight.", table: "Visualizations")
        case .freshAir: app.text("Both people cross the threshold before the call signal appears outside.", table: "Visualizations")
        case .shelteredRoute: app.text("Compare the room with the sheltered side of a barrier when no room is available.", table: "Visualizations")
        case .selfCheck: app.text("The helper checks for injuries before turning to the neighbour if able.", table: "Visualizations")
        case .neighbourOffer: app.text("If time permits, the person leaving turns to ask the neighbour about help.", table: "Visualizations")
        case .contactMatch: app.text("The line links a relative and the agreed contact. No message is sent.", table: "Visualizations")
        case .routePartner: app.text("Each helper moves beside the assigned person and faces the same route.", table: "Visualizations")
        case .watchPan: app.text("The adult watches the pan. The child stays away from the heat.", table: "Visualizations")
        case .petCarer: app.text("The chosen helper stays with the dog or leaves with it.", table: "Visualizations")
        #endif
        }
    }

    func drawing(at progress: Float, alternate: Bool = false, showsJoints: Bool = false) -> SceneDrawing {
        var drawing = SceneDrawing(showsJoints: hasJointView && showsJoints)
        let p = progress.isFinite ? min(max(0, progress), 1) : 0
        // The interaction studies ease each reach, hold and release on its own interval.
        let t = interactionStudy ? p : p * p * (3 - 2 * p)
        switch self {
        case .height: drawing.height(t)
        case .flashlight: drawing.flashlight(t)
        case .compass: drawing.compass(t)
        case .meeting: drawing.meeting(t)
        case .checkInTime: drawing.checkInTime(t)
        case .planCopies: drawing.planCopies(t)
        case .localStatus: drawing.localStatus(t)
        case .messageDraft: drawing.messageDraft(t)
        case .awaitReply: drawing.awaitReply(t, withReply: alternate)
        case .backpack: drawing.backpack(t)
        case .apartment: drawing.apartment(t)
        case .filter: drawing.filter(t)
        case .hand: drawing.hand(t)
        case .body: drawing.body(t)
        case .pair: drawing.pair(t)
        #if DEBUG
        case .alarmPress: drawing.alarmPress(t)
        case .pipeTap: drawing.pipeTap(t)
        case .canOpener: drawing.canOpener(t)
        case .sealPouch: drawing.sealPouch(t)
        case .seatedCover: drawing.seatedCover(t)
        case .pillowCover: drawing.pillowCover(t)
        case .cabinBreath: drawing.cabinBreath(t)
        case .floorReach: drawing.floorReach(t)
        case .exitRehearsal: drawing.exitRehearsal(t)
        case .quietCorner: drawing.quietCorner(t)
        case .petExit: drawing.petExit(t)
        case .waterOffer: drawing.waterOffer(t)
        case .adultResponse: drawing.adultResponse(t)
        case .adultHeel: drawing.adultHeel(t)
        case .adultRecoil: drawing.adultRecoil(t)
        case .recoveryArm: drawing.recoveryArm(t)
        case .recoveryCheek: drawing.recoveryCheek(t)
        case .recoveryRoll: drawing.recoveryRoll(t)
        case .childResponse: drawing.childResponse(t)
        case .childAirway: drawing.childAirway(t)
        case .childPalm: drawing.childPalm(t)
        case .childPads: drawing.childPads(t)
        case .infantSupport: drawing.infantSupport(t)
        case .infantBack: drawing.infantBack(t)
        case .infantTurn: drawing.infantTurn(t)
        case .infantHold: drawing.infantHold(t)
        case .bleedContact: drawing.bleedContact(t)
        case .clothContact: drawing.clothContact(t)
        case .clearWrist: drawing.clearWrist(t)
        case .legSupport: drawing.legSupport(t)
        case .coughExchange: drawing.coughExchange(t)
        case .backSupport: drawing.backSupport(t)
        case .abdominalGrip: drawing.abdominalGrip(t)
        case .chestGrip: drawing.chestGrip(t)
        case .breathingSeal: drawing.breathingSeal(t)
        case .alignedRoll: drawing.alignedRoll(t)
        case .clearHazards: drawing.clearHazards(t)
        case .freeSpace: drawing.freeSpace(t)
        case .wakingCheck: drawing.wakingCheck(t)
        case .coolPack: drawing.coolPack(t)
        case .coverAtRest: drawing.coverAtRest(t)
        case .uprightSeat: drawing.uprightSeat(t)
        case .responseWatch: drawing.responseWatch(t, alternate: alternate)
        case .conversationCheck: drawing.conversationCheck(t, alternate: alternate)
        case .introduction: drawing.introduction(t)
        case .coolingWatch: drawing.coolingWatch(t)
        case .rinseAndCall: drawing.rinseAndCall(t, alternate: alternate)
        case .handSupervision: drawing.handSupervision(t)
        case .infantWarmth: drawing.infantWarmth(t)
        case .feedingPause: drawing.feedingPause(t)
        case .sharedWarmth: drawing.sharedWarmth(t)
        case .warmConversation: drawing.warmConversation(t)
        case .sharedSeat: drawing.sharedSeat(t)
        case .freshAir: drawing.freshAir(t)
        case .shelteredRoute: drawing.shelteredRoute(t, alternate: alternate)
        case .selfCheck: drawing.selfCheck(t, alternate: alternate)
        case .neighbourOffer: drawing.neighbourOffer(t, alternate: alternate)
        case .contactMatch: drawing.contactMatch(t)
        case .routePartner: drawing.routePartner(t)
        case .watchPan: drawing.watchPan(t, alternate: alternate)
        case .petCarer: drawing.petCarer(t, alternate: alternate)
        #endif
        }
        return drawing
    }
}
