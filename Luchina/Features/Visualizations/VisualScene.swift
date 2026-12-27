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
    case quakeDrop, tableGrip, aftershockHold, householdDrill
    case smokeCrawl, strideStop, faceCoverDrop, coveredRoll
    case dustCloth, stillSurvey, shelteredHead
    case soleShuffle, sillJump, landingShuffle, restAfterFall
    case rollToSupport, riseToSeat, hipLandmarks, supportedRest
    case cabinMobility, mealAtRest
    case lipContour, irritationSites, armDrift, oneBodySide
    case mouthCorner, droopingLids, chestPaths, chestToBack
    case neckReference, wakefulness, earLandmarks, biteLocations
    case ribReturn, infantScalp, infantTone, childEyeContour
    case childBreathing, feverLayers, spongeWash
    case eyewearAside, eyeFlow, openEye, dustRinse
    case coolPatch, looseCuff, heatSkin, coolCloth
    case evacuationWear, winterLayers, coldDoorway, seatedShiver
    case underArms, dressedHand, feetAtRest
    case keyPass, doorBackCheck, linerChange, floodTin
    case tinBeforeHeat, storedWater, wristDrops
    case stingClear, bitePressure, biteWash, biteDressing
    case filmEdges, waterproofPatch, powderAway, chemicalCall
    case visibleAtLip, protectEye, freeFinger, waterCheck
    case careWash, soapBetweenFingers, gelCoverage, soapInstead
    case tapDecision, wipeAndGel
    case floodSkin, cleanupHands, separateBedding, workClothes
    case emberSoak, beadSweep, airIntakes, floodFloors
    case probeLine, ripEscape, snowBed, waveSeries
    case tickLift, forwardSeat, roomSurvey, insideLatch
    case shopOrPasserby, bookedTaxi, paperBag
    case campDaylight, creekRise, deadLimb, fallPaths, ridgeExposure
    case tentAspect, sparkGap, bearSpacing
    case fireVeto, coveredAir, fireClearance, clearRing, toolsFirst
    case woodLayers, flameLimits, brushAlarm, fireToWater
    case lastHeat, buriedGlow, scrapeLogs, pourAgain, ashHover
    case rimAlarm
    case tentExit, passengerHelp, tentFlap, coolingGrill, levelCooksite
    case outsideCylinder, cabinAlarm
    case stoveExit, fluePath, stoveSurvey, stoveGap, stoveStarters
    case fuelBasket, stoveService, ashLid
    case wildfireLeave, wildfireLights, smokeRoom, shelterBulletin, clearLot
    case wildfireDrill, buriedHeat, wetRubble
    case spillExit, spreadBlocks, shardWrap, beadLift, absorbentPatch
    case wasteLayers, airAfterSpill
    case innerShelter, coverThenMove, dustyCoat, washAfterDust, shelterWait
    case wipeSeals, returnNotice
    case dryRefuge, leaveTrailer, roadCover, wheelGap, reportWire
    case stormKit, wetEquipment
    case crashPerimeter, crashIgnition, crashReport, crashCabin, crashResponse
    case crashDressing, crashCover
    case fieldStop, fieldVoice, fieldSurvey, fieldRetreat, fieldHelp
    case fieldVerge, fieldBoundaries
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

    #if DEBUG
    static let bodyGroups: [(title: String.LocalizationValue, scenes: [Self])] = [
        ("Taking cover", [
            .quakeDrop, .tableGrip, .aftershockHold, .householdDrill,
            .smokeCrawl, .strideStop, .faceCoverDrop, .coveredRoll,
            .dustCloth, .stillSurvey, .shelteredHead,
        ]),
        ("Footing and balance", [
            .soleShuffle, .sillJump, .landingShuffle, .restAfterFall,
            .rollToSupport, .riseToSeat, .hipLandmarks, .supportedRest,
            .cabinMobility, .mealAtRest,
        ]),
        ("Face, breathing and posture", [
            .lipContour, .irritationSites, .armDrift, .oneBodySide,
            .mouthCorner, .droopingLids, .chestPaths, .chestToBack,
            .neckReference, .wakefulness, .earLandmarks, .biteLocations,
        ]),
        ("Children and infants", [
            .ribReturn, .infantScalp, .infantTone, .childEyeContour,
            .childBreathing, .feverLayers, .spongeWash,
        ]),
        ("Water and skin", [
            .eyewearAside, .eyeFlow, .openEye, .dustRinse,
            .coolPatch, .looseCuff, .heatSkin, .coolCloth,
        ]),
        ("Clothing and warmth", [
            .evacuationWear, .winterLayers, .coldDoorway, .seatedShiver,
            .underArms, .dressedHand, .feetAtRest,
        ]),
    ]
    #endif

    var bodyStudy: Bool {
        #if DEBUG
        Self.bodyGroups.contains { $0.scenes.contains(self) }
        #else
        false
        #endif
    }

    #if DEBUG
    static let homeGroups: [(title: String.LocalizationValue, scenes: [Self])] = [
        ("Campsite", [
            .campDaylight, .creekRise, .deadLimb, .fallPaths, .ridgeExposure, .tentAspect, .sparkGap,
            .bearSpacing,
        ]),
        ("Campfire", [
            .fireVeto, .coveredAir, .fireClearance, .clearRing, .toolsFirst, .woodLayers, .flameLimits,
            .brushAlarm, .fireToWater,
        ]),
        ("Putting out a campfire", [
            .lastHeat, .buriedGlow, .scrapeLogs, .pourAgain, .ashHover, .rimAlarm,
        ]),
        ("Carbon monoxide at camp", [
            .tentExit, .passengerHelp, .tentFlap, .coolingGrill, .levelCooksite, .outsideCylinder,
            .cabinAlarm,
        ]),
        ("Wood stove", [
            .stoveExit, .fluePath, .stoveSurvey, .stoveGap, .stoveStarters, .fuelBasket, .stoveService,
            .ashLid,
        ]),
        ("Wildfire near home", [
            .wildfireLeave, .wildfireLights, .smokeRoom, .shelterBulletin, .clearLot, .wildfireDrill,
            .buriedHeat, .wetRubble,
        ]),
        ("Mercury spill", [
            .spillExit, .spreadBlocks, .shardWrap, .beadLift, .absorbentPatch, .wasteLayers,
            .airAfterSpill,
        ]),
        ("Radiation emergency", [
            .innerShelter, .coverThenMove, .dustyCoat, .washAfterDust, .shelterWait, .wipeSeals,
            .returnNotice,
        ]),
        ("Strong wind", [
            .dryRefuge, .leaveTrailer, .roadCover, .wheelGap, .reportWire, .stormKit, .wetEquipment,
        ]),
        ("Road crash", [
            .crashPerimeter, .crashIgnition, .crashReport, .crashCabin, .crashResponse, .crashDressing,
            .crashCover,
        ]),
        ("Suspected explosive object", [
            .fieldStop, .fieldVoice, .fieldSurvey, .fieldRetreat, .fieldHelp, .fieldVerge,
            .fieldBoundaries,
        ]),
    ]

    // A review model may isolate one condition. Keep the original scope and full step together.
    func homeSource(in library: GuideLibrary, language: AppLanguage) -> String? {
        guard homeStudy, let source = Self.studySources[id],
              let guide = library.guides.first(where: source.matches), let scope = guide.scope else { return nil }
        let step = guide.steps[source.step - 1]
        let heading = guide.render(guide.title, language) + " · \(source.step)/\(guide.steps.count)"
        return [heading, guide.render(scope, language), guide.render(step.text, language)].joined(separator: "\n\n")
    }

    static let hazardGroups: [(title: String.LocalizationValue, scenes: [Self])] = [
        ("At home and at camp", [.emberSoak, .beadSweep, .airIntakes, .floodFloors]),
        ("Snow and water", [.probeLine, .ripEscape, .snowBed, .waveSeries]),
        ("Care and home safety", [.tickLift, .forwardSeat, .roomSurvey, .insideLatch]),
        ("Personal safety", [.shopOrPasserby, .bookedTaxi, .paperBag]),
    ]

    static let handGroups: [(title: String.LocalizationValue, scenes: [Self])] = [
        ("Grips and objects", [
            .keyPass, .doorBackCheck, .linerChange, .floodTin,
            .tinBeforeHeat, .storedWater, .wristDrops,
        ]),
        ("Skin and dressings", [
            .stingClear, .bitePressure, .biteWash, .biteDressing,
            .filmEdges, .waterproofPatch, .powderAway, .chemicalCall,
        ]),
        ("Contact and clearance", [
            .visibleAtLip, .protectEye, .freeFinger, .waterCheck,
        ]),
        ("Washing and drying", [
            .careWash, .soapBetweenFingers, .gelCoverage, .soapInstead,
            .tapDecision, .wipeAndGel,
        ]),
        ("Cleaning and laundry", [
            .floodSkin, .cleanupHands, .separateBedding, .workClothes,
        ]),
    ]
    #endif

    var homeStudy: Bool {
        #if DEBUG
        Self.homeGroups.contains { $0.scenes.contains(self) }
        #else
        false
        #endif
    }

    var hazardStudy: Bool {
        #if DEBUG
        Self.hazardGroups.contains { $0.scenes.contains(self) }
        #else
        false
        #endif
    }

    var handStudy: Bool {
        #if DEBUG
        Self.handGroups.contains { $0.scenes.contains(self) }
        #else
        false
        #endif
    }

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
        case .supportedRest: "Rest on a chair"
        case .mealAtRest: "Not ready to eat"
        case .doorBackCheck: "No heat or smoke"
        case .linerChange: "Partly full at day’s end"
        case .storedWater: "Clean ladle if needed"
        case .wristDrops: "Reported too hot"
        case .stingClear: "Cause out of reach"
        case .biteWash: "Small scratch"
        case .filmEdges: "No film available"
        case .chemicalCall: "Eye exposure"
        case .visibleAtLip: "No object in reach"
        case .freeFinger: "Remove a mitten"
        case .waterCheck: "Water too hot"
        case .careWash: "Before a meal"
        case .soapInstead: "Chemical contact"
        case .tapDecision: "All use prohibited"
        case .wipeAndGel: "Without water"
        case .cleanupHands: "Swelling near a wound"
        case .snowBed: "Use leaves"
        case .waveSeries: "Officials permit return"
        case .shopOrPasserby: "Towards a passerby"
        case .bookedTaxi: "Different car details"
        case .fireVeto: "Strong wind"
        case .clearRing: "New pit permitted"
        case .brushAlarm: "Flying ember"
        case .fireToWater: "Hot ash"
        case .buriedGlow: "Snowfall"
        case .pourAgain: "Cold, no smoke or steam"
        case .ashHover: "No heat felt"
        case .rimAlarm: "Embers beyond the rim"
        case .tentExit: "Caravan exit"
        case .cabinAlarm: "No alarm sound"
        case .stoveExit: "Confusion as well"
        case .stoveStarters: "Use newspaper"
        case .wildfireLeave: "Bag out of reach"
        case .smokeRoom: "Order to leave"
        case .shelterBulletin: "Opening notice withdrawn"
        case .wildfireDrill: "Other practice route"
        case .buriedHeat: "Return permitted"
        case .beadLift: "Two pieces of cardboard"
        case .absorbentPatch: "Whole curtain"
        case .airAfterSpill: "Illness during ventilation"
        case .innerShelter: "Basement view"
        case .washAfterDust: "No washing facilities"
        case .shelterWait: "Officials allow exit"
        case .returnNotice: "Later return notice"
        case .dryRefuge: "Possible flooding"
        case .roadCover: "No car nearby"
        case .wheelGap: "No sturdy building"
        case .wetEquipment: "Standing in water"
        case .crashPerimeter: "Fire at the scene"
        case .crashIgnition: "No first aid kit"
        case .crashReport: "Three cars, opposite direction"
        case .crashCabin: "Fire inside the car"
        case .crashResponse: "The person replies"
        case .crashDressing: "No embedded object"
        case .fieldRetreat: "Uncertain ground"
        case .fieldVerge: "Warning on the road"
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
        case .stillSurvey, .restAfterFall, .rollToSupport, .riseToSeat,
             .hipLandmarks, .supportedRest, .mealAtRest, .lipContour,
             .irritationSites, .armDrift, .oneBodySide, .mouthCorner,
             .droopingLids, .chestPaths, .chestToBack, .neckReference,
             .wakefulness, .earLandmarks, .biteLocations, .ribReturn,
             .infantScalp, .infantTone, .childEyeContour, .childBreathing,
             .feverLayers, .spongeWash, .eyewearAside, .eyeFlow,
             .openEye, .dustRinse, .coolPatch, .looseCuff,
             .heatSkin, .seatedShiver, .underArms, .dressedHand,
             .feetAtRest: true
        case .wristDrops, .stingClear, .bitePressure, .biteWash,
             .biteDressing, .filmEdges, .waterproofPatch, .powderAway,
             .chemicalCall, .visibleAtLip, .protectEye, .freeFinger,
             .waterCheck, .careWash, .soapBetweenFingers, .gelCoverage,
             .soapInstead, .tapDecision, .wipeAndGel, .floodSkin,
             .cleanupHands, .separateBedding, .workClothes: true
        case .tickLift, .forwardSeat: true
        case .tentExit, .passengerHelp, .stoveExit, .airAfterSpill, .washAfterDust, .crashResponse,
             .crashDressing, .crashCover: true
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
        case .quakeDrop: "house"
        case .tableGrip: "table.furniture"
        case .aftershockHold: "table.furniture"
        case .householdDrill: "person.2"
        case .smokeCrawl: "smoke"
        case .strideStop: "figure.walk"
        case .faceCoverDrop: "figure.fall"
        case .coveredRoll: "arrow.triangle.2.circlepath"
        case .dustCloth: "wind"
        case .stillSurvey: "scope"
        case .shelteredHead: "shield"
        case .soleShuffle: "shoeprints.fill"
        case .sillJump: "car"
        case .landingShuffle: "car.side"
        case .restAfterFall: "figure.fall"
        case .rollToSupport: "chair"
        case .riseToSeat: "chair"
        case .hipLandmarks: "figure.fall"
        case .supportedRest: "chair"
        case .cabinMobility: "car"
        case .mealAtRest: "fork.knife"
        case .lipContour: "face.smiling"
        case .irritationSites: "eye"
        case .armDrift: "figure.arms.open"
        case .oneBodySide: "figure.stand"
        case .mouthCorner: "face.smiling"
        case .droopingLids: "eye"
        case .chestPaths: "heart"
        case .chestToBack: "lungs"
        case .neckReference: "person"
        case .wakefulness: "eye"
        case .earLandmarks: "ear"
        case .biteLocations: "scope"
        case .ribReturn: "lungs"
        case .infantScalp: "figure.child"
        case .infantTone: "figure.child"
        case .childEyeContour: "eye"
        case .childBreathing: "lungs"
        case .feverLayers: "bed.double"
        case .spongeWash: "drop"
        case .eyewearAside: "eyeglasses"
        case .eyeFlow: "eye"
        case .openEye: "eye"
        case .dustRinse: "eye"
        case .coolPatch: "drop"
        case .looseCuff: "drop"
        case .heatSkin: "sun.max"
        case .coolCloth: "drop"
        case .evacuationWear: "figure.stand"
        case .winterLayers: "snowflake"
        case .coldDoorway: "door.left.hand.open"
        case .seatedShiver: "snowflake"
        case .underArms: "figure.arms.open"
        case .dressedHand: "bandage"
        case .feetAtRest: "shoeprints.fill"
        case .keyPass: "key"
        case .doorBackCheck: "door.left.hand.closed"
        case .linerChange: "trash"
        case .floodTin: "list.clipboard"
        case .tinBeforeHeat: "flame"
        case .storedWater: "waterbottle"
        case .wristDrops: "drop"
        case .stingClear: "hand.point.up"
        case .bitePressure: "hand.raised"
        case .biteWash: "drop"
        case .biteDressing: "bandage"
        case .filmEdges: "rectangle"
        case .waterproofPatch: "bandage"
        case .powderAway: "hand.raised"
        case .chemicalCall: "phone"
        case .visibleAtLip: "person.crop.circle"
        case .protectEye: "eye"
        case .freeFinger: "hand.raised"
        case .waterCheck: "drop"
        case .careWash: "waterbottle"
        case .soapBetweenFingers: "hands.and.sparkles"
        case .gelCoverage: "drop.fill"
        case .soapInstead: "bubbles.and.sparkles"
        case .tapDecision: "spigot"
        case .wipeAndGel: "hands.and.sparkles"
        case .floodSkin: "drop"
        case .cleanupHands: "hammer"
        case .separateBedding: "tshirt"
        case .workClothes: "washer"
        case .emberSoak: "drop.fill"
        case .beadSweep: "flashlight.on.fill"
        case .airIntakes: "fanblades"
        case .floodFloors: "stairs"
        case .probeLine: "mountain.2"
        case .ripEscape: "water.waves"
        case .snowBed: "leaf"
        case .waveSeries: "waveform.path"
        case .tickLift: "magnifyingglass"
        case .forwardSeat: "chair"
        case .roomSurvey: "bed.double"
        case .insideLatch: "door.left.hand.closed"
        case .shopOrPasserby: "storefront.fill"
        case .bookedTaxi: "car.fill"
        case .paperBag: "bag.fill"
        case .campDaylight: "sun.max"
        case .creekRise: "water.waves"
        case .deadLimb: "tree"
        case .fallPaths: "mountain.2"
        case .ridgeExposure: "cloud.bolt"
        case .tentAspect: "tent"
        case .sparkGap: "sparkles"
        case .bearSpacing: "ruler"
        case .fireVeto: "wind"
        case .coveredAir: "tent"
        case .fireClearance: "arrow.up.and.down"
        case .clearRing: "circle.dashed"
        case .toolsFirst: "waterbottle"
        case .woodLayers: "tree"
        case .flameLimits: "ruler"
        case .brushAlarm: "phone"
        case .fireToWater: "drop"
        case .lastHeat: "flame"
        case .buriedGlow: "cloud.rain"
        case .scrapeLogs: "arrow.left.arrow.right"
        case .pourAgain: "arrow.triangle.2.circlepath"
        case .ashHover: "hand.raised"
        case .rimAlarm: "phone"
        case .tentExit: "tent"
        case .passengerHelp: "cross.case"
        case .tentFlap: "tent.2"
        case .coolingGrill: "clock"
        case .levelCooksite: "tent.2"
        case .outsideCylinder: "cylinder"
        case .cabinAlarm: "speaker.wave.2"
        case .stoveExit: "door.left.hand.open"
        case .fluePath: "window.casement"
        case .stoveSurvey: "house"
        case .stoveGap: "ruler"
        case .stoveStarters: "newspaper"
        case .fuelBasket: "basket"
        case .stoveService: "door.left.hand.closed"
        case .ashLid: "cylinder"
        case .wildfireLeave: "figure.walk"
        case .wildfireLights: "lightbulb"
        case .smokeRoom: "window.casement"
        case .shelterBulletin: "cable.connector"
        case .clearLot: "house"
        case .wildfireDrill: "point.topleft.down.to.point.bottomright.curvepath"
        case .buriedHeat: "tree"
        case .wetRubble: "tshirt"
        case .spillExit: "door.left.hand.open"
        case .spreadBlocks: "nosign"
        case .shardWrap: "hand.raised.fill"
        case .beadLift: "eyedropper"
        case .absorbentPatch: "scissors"
        case .wasteLayers: "bag.fill"
        case .airAfterSpill: "wind"
        case .innerShelter: "building.2"
        case .coverThenMove: "figure.fall"
        case .dustyCoat: "jacket"
        case .washAfterDust: "shower.fill"
        case .shelterWait: "clock"
        case .wipeSeals: "takeoutbag.and.cup.and.straw"
        case .returnNotice: "radio"
        case .dryRefuge: "house.fill"
        case .leaveTrailer: "building"
        case .roadCover: "car.fill"
        case .wheelGap: "steeringwheel"
        case .reportWire: "bolt.trianglebadge.exclamationmark"
        case .stormKit: "battery.100.bolt"
        case .wetEquipment: "powerplug.fill"
        case .crashPerimeter: "exclamationmark.triangle"
        case .crashIgnition: "engine.combustion"
        case .crashReport: "arrow.left.arrow.right"
        case .crashCabin: "car.side"
        case .crashResponse: "person.2"
        case .crashDressing: "bandage"
        case .crashCover: "person.2"
        case .fieldStop: "hand.raised"
        case .fieldVoice: "person.wave.2"
        case .fieldSurvey: "eye"
        case .fieldRetreat: "arrow.left"
        case .fieldHelp: "person.wave.2"
        case .fieldVerge: "car.side"
        case .fieldBoundaries: "building.2"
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
        case .quakeDrop: app.text("Hands and knees", table: "Visualizations")
        case .tableGrip: app.text("Moving with the table", table: "Visualizations")
        case .aftershockHold: app.text("A second tremor", table: "Visualizations")
        case .householdDrill: app.text("Rehearsal in pairs", table: "Visualizations")
        case .smokeCrawl: app.text("Below the smoke", table: "Visualizations")
        case .strideStop: app.text("The last step", table: "Visualizations")
        case .faceCoverDrop: app.text("Hands over the face", table: "Visualizations")
        case .coveredRoll: app.text("Rolling from side to side", table: "Visualizations")
        case .dustCloth: app.text("A cloth in a small space", table: "Visualizations")
        case .stillSurvey: app.text("Within sight", table: "Visualizations")
        case .shelteredHead: app.text("Space above the head", table: "Visualizations")
        case .soleShuffle: app.text("Sliding feet", table: "Visualizations")
        case .sillJump: app.text("Clear of the car", table: "Visualizations")
        case .landingShuffle: app.text("After landing", table: "Visualizations")
        case .restAfterFall: app.text("A pause after a fall", table: "Visualizations")
        case .rollToSupport: app.text("From the floor to a support", table: "Visualizations")
        case .riseToSeat: app.text("From one knee to the seat", table: "Visualizations")
        case .hipLandmarks: app.text("Hip and groin", table: "Visualizations")
        case .supportedRest: app.text("Rest with support", table: "Visualizations")
        case .cabinMobility: app.text("Movement in the seat", table: "Visualizations")
        case .mealAtRest: app.text("A separate tray", table: "Visualizations")
        case .lipContour: app.text("Lip contour", table: "Visualizations")
        case .irritationSites: app.text("Eyes, nose and throat", table: "Visualizations")
        case .armDrift: app.text("Holding both arms up", table: "Visualizations")
        case .oneBodySide: app.text("One side of the body", table: "Visualizations")
        case .mouthCorner: app.text("Corners of the mouth", table: "Visualizations")
        case .droopingLids: app.text("Drooping eyelids", table: "Visualizations")
        case .chestPaths: app.text("From chest to jaw", table: "Visualizations")
        case .chestToBack: app.text("From chest to back", table: "Visualizations")
        case .neckReference: app.text("Head and shoulder", table: "Visualizations")
        case .wakefulness: app.text("Eyes closing", table: "Visualizations")
        case .earLandmarks: app.text("Around the ear", table: "Visualizations")
        case .biteLocations: app.text("Four sites on the body", table: "Visualizations")
        case .ribReturn: app.text("Two chest profiles", table: "Visualizations")
        case .infantScalp: app.text("Infant scalp", table: "Visualizations")
        case .infantTone: app.text("Infant posture", table: "Visualizations")
        case .childEyeContour: app.text("A child’s eye sockets", table: "Visualizations")
        case .childBreathing: app.text("A child’s breathing", table: "Visualizations")
        case .feverLayers: app.text("Clothes stay on", table: "Visualizations")
        case .spongeWash: app.text("Sponge on the hand", table: "Visualizations")
        case .eyewearAside: app.text("Glasses beside the basin", table: "Visualizations")
        case .eyeFlow: app.text("First water contact", table: "Visualizations")
        case .openEye: app.text("The open eye", table: "Visualizations")
        case .dustRinse: app.text("No rubbing", table: "Visualizations")
        case .coolPatch: app.text("Water on the forearm", table: "Visualizations")
        case .looseCuff: app.text("The loose cuff", table: "Visualizations")
        case .heatSkin: app.text("Dry and damp skin", table: "Visualizations")
        case .coolCloth: app.text("A damp sleeve", table: "Visualizations")
        case .evacuationWear: app.text("Sleeves and shoes", table: "Visualizations")
        case .winterLayers: app.text("Winter layers", table: "Visualizations")
        case .coldDoorway: app.text("Across the threshold", table: "Visualizations")
        case .seatedShiver: app.text("Shivering while seated", table: "Visualizations")
        case .underArms: app.text("Hands under the arms", table: "Visualizations")
        case .dressedHand: app.text("The raised hand", table: "Visualizations")
        case .feetAtRest: app.text("Both feet at rest", table: "Visualizations")
        case .keyPass: app.text("A key in the palm", table: "Visualizations")
        case .doorBackCheck: app.text("Back of the hand", table: "Visualizations")
        case .linerChange: app.text("Changing the liner", table: "Visualizations")
        case .floodTin: app.text("Record before peeling", table: "Visualizations")
        case .tinBeforeHeat: app.text("Before heating", table: "Visualizations")
        case .storedWater: app.text("Taking water", table: "Visualizations")
        case .wristDrops: app.text("Drops on the wrist", table: "Visualizations")
        case .stingClear: app.text("Sting at the surface", table: "Visualizations")
        case .bitePressure: app.text("Cloth under the palm", table: "Visualizations")
        case .biteWash: app.text("Bite or scratch", table: "Visualizations")
        case .biteDressing: app.text("Two separate pads", table: "Visualizations")
        case .filmEdges: app.text("Free edges of the film", table: "Visualizations")
        case .waterproofPatch: app.text("Wash and cover", table: "Visualizations")
        case .powderAway: app.text("Dry particles", table: "Visualizations")
        case .chemicalCall: app.text("Chemical burn", table: "Visualizations")
        case .visibleAtLip: app.text("Visible at the lip", table: "Visualizations")
        case .protectEye: app.text("Clear of the eye", table: "Visualizations")
        case .freeFinger: app.text("A loose ring", table: "Visualizations")
        case .waterCheck: app.text("Two hands in turn", table: "Visualizations")
        case .careWash: app.text("Before and after care", table: "Visualizations")
        case .soapBetweenFingers: app.text("Between the fingers", table: "Visualizations")
        case .gelCoverage: app.text("Gel on both hands", table: "Visualizations")
        case .soapInstead: app.text("Past the dispenser", table: "Visualizations")
        case .tapDecision: app.text("Permission to use the tap", table: "Visualizations")
        case .wipeAndGel: app.text("After using the toilet", table: "Visualizations")
        case .floodSkin: app.text("After contact with floodwater", table: "Visualizations")
        case .cleanupHands: app.text("After cleanup", table: "Visualizations")
        case .separateBedding: app.text("Clothes and bedding", table: "Visualizations")
        case .workClothes: app.text("Work clothes", table: "Visualizations")
        case .emberSoak: app.text("Water on embers", table: "Visualizations")
        case .beadSweep: app.text("Light along the floor", table: "Visualizations")
        case .airIntakes: app.text("Outside air", table: "Visualizations")
        case .floodFloors: app.text("Above rising water", table: "Visualizations")
        case .probeLine: app.text("Snow section", table: "Visualizations")
        case .ripEscape: app.text("Across the current", table: "Visualizations")
        case .snowBed: app.text("Bed on snow", table: "Visualizations")
        case .waveSeries: app.text("Later waves", table: "Visualizations")
        case .tickLift: app.text("A straight lift", table: "Visualizations")
        case .forwardSeat: app.text("Leaning forward", table: "Visualizations")
        case .roomSurvey: app.text("Two spaces in a room", table: "Visualizations")
        case .insideLatch: app.text("An inside bolt", table: "Visualizations")
        case .shopOrPasserby: app.text("Two ways to reach people", table: "Visualizations")
        case .bookedTaxi: app.text("Compare the taxi with the booking", table: "Visualizations")
        case .paperBag: app.text("Clothes in a paper bag", table: "Visualizations")
        case .campDaylight: app.text("Before dusk", table: "Visualizations")
        case .creekRise: app.text("Flood marks", table: "Visualizations")
        case .deadLimb: app.text("Below a dead branch", table: "Visualizations")
        case .fallPaths: app.text("Below the slope", table: "Visualizations")
        case .ridgeExposure: app.text("Exposed ground", table: "Visualizations")
        case .tentAspect: app.text("Wind and slope", table: "Visualizations")
        case .sparkGap: app.text("Sparks and fabric", table: "Visualizations")
        case .bearSpacing: app.text("Two distances", table: "Visualizations")
        case .fireVeto: app.text("When fire is ruled out", table: "Visualizations")
        case .coveredAir: app.text("Enclosed shelters", table: "Visualizations")
        case .fireClearance: app.text("Space above a fire", table: "Visualizations")
        case .clearRing: app.text("The cleared circle", table: "Visualizations")
        case .toolsFirst: app.text("Water and shovel first", table: "Visualizations")
        case .woodLayers: app.text("Layers of dry wood", table: "Visualizations")
        case .flameLimits: app.text("Height and width", table: "Visualizations")
        case .brushAlarm: app.text("Fire in vegetation", table: "Visualizations")
        case .fireToWater: app.text("Before leaving camp", table: "Visualizations")
        case .lastHeat: app.text("Heat after the flame", table: "Visualizations")
        case .buriedGlow: app.text("Heat under the surface", table: "Visualizations")
        case .scrapeLogs: app.text("Edge of the shovel", table: "Visualizations")
        case .pourAgain: app.text("Water, then stir", table: "Visualizations")
        case .ashHover: app.text("Above the ash", table: "Visualizations")
        case .rimAlarm: app.text("Beyond the fire ring", table: "Visualizations")
        case .tentExit: app.text("Out of the tent", table: "Visualizations")
        case .passengerHelp: app.text("The passenger seat", table: "Visualizations")
        case .tentFlap: app.text("Open entrance", table: "Visualizations")
        case .coolingGrill: app.text("After cooking", table: "Visualizations")
        case .levelCooksite: app.text("Cooking in the open", table: "Visualizations")
        case .outsideCylinder: app.text("Outdoor gas supply", table: "Visualizations")
        case .cabinAlarm: app.text("Alarm test", table: "Visualizations")
        case .stoveExit: app.text("Out of the stove room", table: "Visualizations")
        case .fluePath: app.text("Window and flue", table: "Visualizations")
        case .stoveSurvey: app.text("Two stove rooms", table: "Visualizations")
        case .stoveGap: app.text("Space by the stove", table: "Visualizations")
        case .stoveStarters: app.text("Dry kindling", table: "Visualizations")
        case .fuelBasket: app.text("Split wood", table: "Visualizations")
        case .stoveService: app.text("Stove door travel", table: "Visualizations")
        case .ashLid: app.text("Covered ash container", table: "Visualizations")
        case .wildfireLeave: app.text("Leaving without delay", table: "Visualizations")
        case .wildfireLights: app.text("Location and lights", table: "Visualizations")
        case .smokeRoom: app.text("Smoke or an order to leave", table: "Visualizations")
        case .shelterBulletin: app.text("Bulletin and charging", table: "Visualizations")
        case .clearLot: app.text("Clear zone and hose", table: "Visualizations")
        case .wildfireDrill: app.text("Two practice routes", table: "Visualizations")
        case .buriedHeat: app.text("Heat below ground", table: "Visualizations")
        case .wetRubble: app.text("Clothing and dust", table: "Visualizations")
        case .spillExit: app.text("Clear of the spill", table: "Visualizations")
        case .spreadBlocks: app.text("How mercury spreads", table: "Visualizations")
        case .shardWrap: app.text("Glass in a towel", table: "Visualizations")
        case .beadLift: app.text("Beads and tape", table: "Visualizations")
        case .absorbentPatch: app.text("Carpet or curtain", table: "Visualizations")
        case .wasteLayers: app.text("Outer waste bag", table: "Visualizations")
        case .airAfterSpill: app.text("After the cleanup", table: "Visualizations")
        case .innerShelter: app.text("Walls around shelter", table: "Visualizations")
        case .coverThenMove: app.text("Behind cover", table: "Visualizations")
        case .dustyCoat: app.text("Outer layer and bag", table: "Visualizations")
        case .washAfterDust: app.text("Dust on hair and skin", table: "Visualizations")
        case .shelterWait: app.text("Waiting for clearance", table: "Visualizations")
        case .wipeSeals: app.text("Sealed food container", table: "Visualizations")
        case .returnNotice: app.text("Two permissions", table: "Visualizations")
        case .dryRefuge: app.text("Flood risk below", table: "Visualizations")
        case .leaveTrailer: app.text("Before the gusts", table: "Visualizations")
        case .roadCover: app.text("Off the roadside", table: "Visualizations")
        case .wheelGap: app.text("Grip and distance", table: "Visualizations")
        case .reportWire: app.text("Wire on the ground", table: "Visualizations")
        case .stormKit: app.text("Before the wind rises", table: "Visualizations")
        case .wetEquipment: app.text("Water and electricity", table: "Visualizations")
        case .crashPerimeter: app.text("Approaching traffic", table: "Visualizations")
        case .crashIgnition: app.text("Two engines at rest", table: "Visualizations")
        case .crashReport: app.text("Details from the road", table: "Visualizations")
        case .crashCabin: app.text("Cabin and helmet", table: "Visualizations")
        case .crashResponse: app.text("Response at the scene", table: "Visualizations")
        case .crashDressing: app.text("Space between pads", table: "Visualizations")
        case .crashCover: app.text("A companion stays", table: "Visualizations")
        case .fieldStop: app.text("An object in the distance", table: "Visualizations")
        case .fieldVoice: app.text("Warning by voice", table: "Visualizations")
        case .fieldSurvey: app.text("Looking from one spot", table: "Visualizations")
        case .fieldRetreat: app.text("Confirmed path", table: "Visualizations")
        case .fieldHelp: app.text("Calling out from a stop", table: "Visualizations")
        case .fieldVerge: app.text("Road and shoulder", table: "Visualizations")
        case .fieldBoundaries: app.text("Beyond the boundary", table: "Visualizations")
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
        case .quakeDrop: app.text("From standing, the person lowers onto hands and knees in place.", table: "Visualizations")
        case .tableGrip: app.text("One hand follows the table leg. The other arm covers the head and neck.", table: "Visualizations")
        case .aftershockHold: app.text("The hand stays on the table leg as the table shifts again.", table: "Visualizations")
        case .householdDrill: app.text("Two adults lower themselves in turn. Each has a separate support.", table: "Visualizations")
        case .smokeCrawl: app.text("Hands and knees take turns supporting the body. The face stays low.", table: "Visualizations")
        case .strideStop: app.text("The last foot lands. Both feet stay still as the helper speaks.", table: "Visualizations")
        case .faceCoverDrop: app.text("The hips lower to the floor. Both hands cover the face.", table: "Visualizations")
        case .coveredRoll: app.text("The shoulders and hips roll together. Both hands stay over the face.", table: "Visualizations")
        case .dustCloth: app.text("The hand brings the cloth to the nose and mouth. The eyes remain visible.", table: "Visualizations")
        case .stillSurvey: app.text("Markers show visible areas. The body stays still and hidden areas remain unknown.", table: "Visualizations")
        case .shelteredHead: app.text("As the slab shakes, the forearms cover the head and neck. The hips stay in place.", table: "Visualizations")
        case .soleShuffle: app.text("Near a fallen line, both soles stay on the ground as the feet slide away.", table: "Visualizations")
        case .sillJump: app.text("Only for an unavoidable exit. Both feet leave the car before they touch the ground.", table: "Visualizations")
        case .landingShuffle: app.text("The feet slide together away from the car without leaving the ground.", table: "Visualizations")
        case .restAfterFall: app.text("The focus moves along the body. The person stays on the floor.", table: "Visualizations")
        case .rollToSupport: app.text("Only if uninjured and able to rise. The person rolls onto one side and moves on hands and knees to a fixed support.", table: "Visualizations")
        case .riseToSeat: app.text("Only if uninjured and able to rise. One foot takes the load, then the seat supports the pelvis.", table: "Visualizations")
        case .hipLandmarks: app.text("The markers distinguish two areas after a fall. The legs stay on the floor.", table: "Visualizations")
        case .supportedRest: app.text("The back stays supported. Compare bent knees on the floor with the chair position.", table: "Visualizations")
        case .cabinMobility: app.text("The arms bend first, then the legs move. The pelvis stays on the seat.", table: "Visualizations")
        case .mealAtRest: app.text("The tray can slide closer when the person feels able to eat. The person remains seated.", table: "Visualizations")
        case .lipContour: app.text("The lips swell beyond the reference outline.", table: "Visualizations")
        case .irritationSites: app.text("The marks show separate areas of irritation.", table: "Visualizations")
        case .armDrift: app.text("Both arms rise. One arm then drops below the other.", table: "Visualizations")
        case .oneBodySide: app.text("The marks show the arm and leg on the same side.", table: "Visualizations")
        case .mouthCorner: app.text("One corner of the mouth falls below the reference line.", table: "Visualizations")
        case .droopingLids: app.text("The upper eyelids drop. A separate example shows double vision.", table: "Visualizations")
        case .chestPaths: app.text("Lines show where chest pain may spread.", table: "Visualizations")
        case .chestToBack: app.text("The line shows how chest pain may spread to the back.", table: "Visualizations")
        case .neckReference: app.text("The ear and shoulder stay in place during speech nearby.", table: "Visualizations")
        case .wakefulness: app.text("After a head injury, the eyes close again.", table: "Visualizations")
        case .earLandmarks: app.text("The marks show the nose, ear and area behind the ear.", table: "Visualizations")
        case .biteLocations: app.text("One marker shows the hand, foot, face and scalp in turn. The person stays still.", table: "Visualizations")
        case .ribReturn: app.text("The child and adolescent models have separate guides. Each chest returns to its own starting level.", table: "Visualizations")
        case .infantScalp: app.text("The outline shows an example of swelling on an infant’s head.", table: "Visualizations")
        case .infantTone: app.text("The infant’s arms relax. The head stays supported.", table: "Visualizations")
        case .childEyeContour: app.text("The outline shows how the eyes can appear sunken.", table: "Visualizations")
        case .childBreathing: app.text("The chest moves while the child’s back stays supported.", table: "Visualizations")
        case .feverLayers: app.text("The child rests on the bed. The sponge and extra covers stay to one side.", table: "Visualizations")
        case .spongeWash: app.text("Boil water notice. A damp sponge touches the infant’s hand, away from the mouth.", table: "Visualizations")
        case .eyewearAside: app.text("The glasses stay aside while both hands turn under the tap.", table: "Visualizations")
        case .eyeFlow: app.text("The stream reaches the eye before the guide symbol appears.", table: "Visualizations")
        case .openEye: app.text("The lids stay apart while water passes over the eye.", table: "Visualizations")
        case .dustRinse: app.text("Dust only. The hand stays clear of the eye during the rinse.", table: "Visualizations")
        case .coolPatch: app.text("After the fire is out, water crosses the marked area. The mark remains visible.", table: "Visualizations")
        case .looseCuff: app.text("Water keeps flowing as the loose cuff moves away from the marked area.", table: "Visualizations")
        case .heatSkin: app.text("The two examples show dry and damp skin in heatstroke.", table: "Visualizations")
        case .coolCloth: app.text("Water runs down the loose sleeve as the elbow bends.", table: "Visualizations")
        case .evacuationWear: app.text("The elbow bends to show the end of the sleeve. Both shoes stay on the ground.", table: "Visualizations")
        case .winterLayers: app.text("The scarf covers the mouth. A cutaway shows the space between layers.", table: "Visualizations")
        case .coldDoorway: app.text("The person moves indoors. The shoulders still tremble after the crossing.", table: "Visualizations")
        case .seatedShiver: app.text("The shoulders shake. The feet stay on the floor.", table: "Visualizations")
        case .underArms: app.text("Both forearms cross. The hands settle under the opposite arms inside the wrap.", table: "Visualizations")
        case .dressedHand: app.text("The towel lifts away. A light dressing stays on the hand as the forearm rises.", table: "Visualizations")
        case .feetAtRest: app.text("The seat supports the body. Neither foot starts a step.", table: "Visualizations")
        case .keyPass: app.text("The trusted person takes the key. The owner points to the supplies and the device.", table: "Visualizations")
        case .doorBackCheck: app.text("The back of the hand touches the door. Heat or smoke keeps it closed.", table: "Visualizations")
        case .linerChange: app.text("The inner bag is tied before it is lifted. A new one goes in its place.", table: "Visualizations")
        case .floodTin: app.text("For an intact all-metal factory can, the record comes first. Two more steps follow cleaning.", table: "Visualizations")
        case .tinBeforeHeat: app.text("The label comes off. Washing and disinfection precede opening. The heat stays off.", table: "Visualizations")
        case .storedWater: app.text("The container tips to pour. In both examples the fingers stay above the water.", table: "Visualizations")
        case .wristDrops: app.text("The bottle tilts above the wrist. The drops do not show the temperature.", table: "Visualizations")
        case .stingClear: app.text("The finger moves sideways if the sting is accessible. The skin stays still.", table: "Visualizations")
        case .bitePressure: app.text("Heavy bleeding. The palm presses a clean cloth against the marked bite.", table: "Visualizations")
        case .biteWash: app.text("No heavy bleeding. Water and soap pass over the mark as the forearm turns.", table: "Visualizations")
        case .biteDressing: app.text("After washing, the drying pad lifts away. A clean dressing covers the same spot.", table: "Visualizations")
        case .filmEdges: app.text("The thermal burn has cooled. If film is available, it lies loosely on top.", table: "Visualizations")
        case .waterproofPatch: app.text("The waterproof plaster follows the wash with soap and clean water.", table: "Visualizations")
        case .powderAway: app.text("The glove moves the fabric and dry particles away before the rinse.", table: "Visualizations")
        case .chemicalCall: app.text("The emergency call symbol appears first. The skin and eye examples are separate.", table: "Visualizations")
        case .visibleAtLip: app.text("No chest rise in a child. Only a visible, easily reached object moves out. No blind search.", table: "Visualizations")
        case .protectEye: app.text("The object stays in place. The hand withdraws without touching the eye. The phone represents urgent help.", table: "Visualizations")
        case .freeFinger: app.text("Indoors in warmth, the hand rests on a support. A loose ring or mitten slides off without pulling the arm.", table: "Visualizations")
        case .waterCheck: app.text("Help is distant and refreezing is unlikely. The unaffected hand checks first. The other stays clear of hot water.", table: "Visualizations")
        case .careWash: app.text("The hands return to the basin after care. The drinking water stays separate.", table: "Visualizations")
        case .soapBetweenFingers: app.text("The hands rub the backs, finger gaps and nail edges before rinsing. Playback does not measure the wash time.", table: "Visualizations")
        case .gelCoverage: app.text("Without water, hand sanitizer spreads from the palm to the fingers. The wet sheen fades as the hands rub.", table: "Visualizations")
        case .soapInstead: app.text("The hands move to soap and water. The sanitizer dispenser stays still.", table: "Visualizations")
        case .tapDecision: app.text("The tap opens only after local officials allow handwashing. With a ban on all use it stays closed.", table: "Visualizations")
        case .wipeAndGel: app.text("Water rinses off the soap. Without water, the hands use a wet wipe and then sanitizer.", table: "Visualizations")
        case .floodSkin: app.text("Soap covers the wrist and both hands. Clean water flows from a separate tap.", table: "Visualizations")
        case .cleanupHands: app.text("The hands turn in the lather. The used tools stay on a separate tray.", table: "Visualizations")
        case .separateBedding: app.text("After the hands turn in the lather, the soiled clothes and bedding go into a separate wash.", table: "Visualizations")
        case .workClothes: app.text("The hands turn in the lather. Work clothes go into a separate hot wash.", table: "Visualizations")
        case .emberSoak: app.text("Water reaches both dark and glowing embers. Their temperature is unknown.", table: "Visualizations")
        case .beadSweep: app.text("At most one thermometer’s worth of mercury. The cardboard brings the beads together. A low beam reveals another bead in a gap.", table: "Visualizations")
        case .airIntakes: app.text("The window, door and flue damper close. The fan that draws air from outside stops.", table: "Visualizations")
        case .floodFloors: app.text("An evacuation order takes priority. As water rises, the marker follows the stairs to the highest floor. The enclosed attic stays separate.", table: "Visualizations")
        case .probeLine: app.text("The transceiver moves downhill from the flag. The cutaway shows probe depth in a single example. This is not search training.", table: "Visualizations")
        case .ripEscape: app.text("The bottom is out of reach. The marker moves parallel to the beach until the pull stops, then turns diagonally toward shore and away from the current.", table: "Visualizations")
        case .snowBed: app.text("The cutaway shows a layer of evergreen branches or leaves between the closed coat and the snow. It gives no temperature or thickness limit.", table: "Visualizations")
        case .waveSeries: app.text("In this example the second wave reaches farther inland. The return barrier stays closed until officials permit return. The model gives no forecast.", table: "Visualizations")
        case .tickLift: app.text("The tips close near the skin. The tick rises with them. Its body keeps the same width.", table: "Visualizations")
        case .forwardSeat: app.text("The seated person leans forward with the head inclined and mouth open. Both feet stay on the floor.", table: "Visualizations")
        case .roomSurvey: app.text("After the call to the police, the lines show two examples only. Look under the bed and inside the cupboard. The belongings stay in place.", table: "Visualizations")
        case .insideLatch: app.text("A room prepared in advance. The door closes before the bolt slides into the frame. A phone, torch, first aid kit and water stay inside.", table: "Visualizations")
        case .shopOrPasserby: app.text("The marker leads into an open shop or to a passerby. Both paths avoid the narrow phone box.", table: "Visualizations")
        case .bookedTaxi: app.text("Shapes stand for the car details in the booking and on the taxi. Compare them before getting in. They cannot confirm a licence.", table: "Visualizations")
        case .paperBag: app.text("An unwashed shirt goes into a paper bag. The cutaway shows it inside. The other objects stay in place.", table: "Visualizations")
        case .campDaylight: app.text("The tent rises after the ground check, while the sun is still up.", table: "Visualizations")
        case .creekRise: app.text("The island floods. Water can rise above the driftwood.", table: "Visualizations")
        case .deadLimb: app.text("The lines connect dead wood to the ground below.", table: "Visualizations")
        case .fallPaths: app.text("The example paths end below the cliff and snow slope.", table: "Visualizations")
        case .ridgeExposure: app.text("The ridge and the centre of the field stay empty in a storm.", table: "Visualizations")
        case .tentAspect: app.text("The entrance faces away from the wind. The pillow marks the uphill end.", table: "Visualizations")
        case .sparkGap: app.text("The tent stands apart from the fire and cooking area. The sketch has no scale.", table: "Visualizations")
        case .bearSpacing: app.text("Both distances start at the sleeping area. The guide gives the minimums.", table: "Visualizations")
        case .fireVeto: app.text("Both examples leave the ground intact and the matches unused.", table: "Visualizations")
        case .coveredAir: app.text("No fire inside. Clear air cannot rule out carbon monoxide.", table: "Visualizations")
        case .fireClearance: app.text("The vertical guide spans three flame heights. The side gap is separate.", table: "Visualizations")
        case .clearRing: app.text("The marked diameter extends beyond the rim. Only the second example shows permitted digging.", table: "Visualizations")
        case .toolsFirst: app.text("Both tools arrive before the flame. The adult stays beside the pit.", table: "Visualizations")
        case .woodLayers: app.text("Fine tinder reaches the centre before the sticks and larger pieces.", table: "Visualizations")
        case .flameLimits: app.text("Two guides frame the fire. Discarded items stay apart.", table: "Visualizations")
        case .brushAlarm: app.text("Either event reveals the emergency call symbol. No call is made.", table: "Visualizations")
        case .fireToWater: app.text("The pack stays in place. The water and shovel move to the pit.", table: "Visualizations")
        case .lastHeat: app.text("The flame and smoke fade. The heat symbol remains above the ash.", table: "Visualizations")
        case .buriedGlow: app.text("The section shows an ember beneath a wet surface.", table: "Visualizations")
        case .scrapeLogs: app.text("The blade stirs the wet ash and scrapes embers off the wood.", table: "Visualizations")
        case .pourAgain: app.text("Heat can remain after stirring. The example sets no number of repeats.", table: "Visualizations")
        case .ashHover: app.text("The back of the hand stays clear of the ash. The model cannot sense heat.", table: "Visualizations")
        case .rimAlarm: app.text("The fire crosses the rim or throws embers. The phone shows the call symbol only.", table: "Visualizations")
        case .tentExit: app.text("Both people move into the open air.", table: "Visualizations")
        case .passengerHelp: app.text("Someone else takes the wheel in this example.", table: "Visualizations")
        case .tentFlap: app.text("The flap opens. Portable appliances stay outside.", table: "Visualizations")
        case .coolingGrill: app.text("The grill stays outside. Gas can still escape for hours.", table: "Visualizations")
        case .levelCooksite: app.text("The line measures the gap between the tent and the caravan.", table: "Visualizations")
        case .outsideCylinder: app.text("The gas supply closes before the cylinder moves.", table: "Visualizations")
        case .cabinAlarm: app.text("The arcs represent a sound after the test button goes in.", table: "Visualizations")
        case .stoveExit: app.text("Both people leave. The call symbol shows the urgent case.", table: "Visualizations")
        case .fluePath: app.text("The stove goes out. The window opens. The flue stays open.", table: "Visualizations")
        case .stoveSurvey: app.text("A detector in each room and a separate chimney inspection.", table: "Visualizations")
        case .stoveGap: app.text("The gap starts at the outer face of the stove.", table: "Visualizations")
        case .stoveStarters: app.text("Dry sticks or newspaper move through the stove opening.", table: "Visualizations")
        case .fuelBasket: app.text("Only the dry split logs go in the basket. Appearance alone cannot show dryness.", table: "Visualizations")
        case .stoveService: app.text("The door opens for the log and closes behind it.", table: "Visualizations")
        case .ashLid: app.text("Ash enters the metal container before the lid meets the rim.", table: "Visualizations")
        case .wildfireLeave: app.text("Both departures start at once, even with the bag out of reach.", table: "Visualizations")
        case .wildfireLights: app.text("Lights mark the blocked house. No rescue is confirmed.", table: "Visualizations")
        case .smokeRoom: app.text("Staying inside applies to smoke alone without an order to leave.", table: "Visualizations")
        case .shelterBulletin: app.text("The cable connects independently of the shelter notice.", table: "Visualizations")
        case .clearLot: app.text("The zone starts at the wall. The hose extends from the tap.", table: "Visualizations")
        case .wildfireDrill: app.text("Both practice routes lead the household and pet to one place.", table: "Visualizations")
        case .buriedHeat: app.text("Heat can remain below the surface even after permission to return.", table: "Visualizations")
        case .wetRubble: app.text("The clothing is in place before the water reaches the debris.", table: "Visualizations")
        case .spillExit: app.text("The family and pet leave without crossing the beads.", table: "Visualizations")
        case .spreadBlocks: app.text("Bars mark four things to avoid. The beads stay still.", table: "Visualizations")
        case .shardWrap: app.text("Gloved hands fold the paper around the glass before it enters the bag.", table: "Visualizations")
        case .beadLift: app.text("The larger beads go onto damp paper. Tape lifts the smaller ones.", table: "Visualizations")
        case .absorbentPatch: app.text("Only the affected carpet patch moves. The curtain comes away whole.", table: "Visualizations")
        case .wasteLayers: app.text("The closed bag and used gloves go into a second bag before labelling.", table: "Visualizations")
        case .airAfterSpill: app.text("The window stays open. The child and pet stay outside the room.", table: "Visualizations")
        case .innerShelter: app.text("The person and pet move behind the inner walls, away from windows.", table: "Visualizations")
        case .coverThenMove: app.text("The person lies face down. The route appears only after the wave passes.", table: "Visualizations")
        case .dustyCoat: app.text("The outer layer goes into the bag without passing over the face.", table: "Visualizations")
        case .washAfterDust: app.text("Compare soap and water with a clean damp cloth when washing is not possible.", table: "Visualizations")
        case .shelterWait: app.text("The clock alone does not open the exit. Immediate danger is a separate case.", table: "Visualizations")
        case .wipeSeals: app.text("The damp cloth wipes the closed can and goes into a separate bag.", table: "Visualizations")
        case .returnNotice: app.text("The departure notice alone does not allow a return.", table: "Visualizations")
        case .dryRefuge: app.text("If flooding is possible, the route ends in an interior room above ground.", table: "Visualizations")
        case .leaveTrailer: app.text("The person reaches the solid building before the wind picks up.", table: "Visualizations")
        case .roadCover: app.text("With no solid building nearby, compare a car and cover away from trees and lines.", table: "Visualizations")
        case .wheelGap: app.text("Both hands hold the wheel as speed falls and the gap to the truck grows.", table: "Visualizations")
        case .reportWire: app.text("The person stops well short of the fallen wire. The phone only illustrates a report.", table: "Visualizations")
        case .stormKit: app.text("The outdoor chair moves inside while the phone charges and supplies come together.", table: "Visualizations")
        case .wetEquipment: app.text("Wet equipment or standing in water rules out touching the equipment.", table: "Visualizations")
        case .crashPerimeter: app.text("The marker stops short of the vehicles when there is a fire.", table: "Visualizations")
        case .crashIgnition: app.text("Both shafts stop before the kit opens to reveal gloves.", table: "Visualizations")
        case .crashReport: app.text("Match the pin, direction and vehicle count to the diagram.", table: "Visualizations")
        case .crashCabin: app.text("The danger inside changes. The separate helmet example stays the same.", table: "Visualizations")
        case .crashResponse: app.text("Only the example with no reply continues to the breathing check.", table: "Visualizations")
        case .crashDressing: app.text("The pads leave a gap. Only the view without an object shows pressure at the centre.", table: "Visualizations")
        case .crashCover: app.text("The cover settles while the helper stays beside the person.", table: "Visualizations")
        case .fieldStop: app.text("The stop sign rises. The gap to the object stays open.", table: "Visualizations")
        case .fieldVoice: app.text("The voice carries between two people. Both keep their feet still.", table: "Visualizations")
        case .fieldSurvey: app.text("The gaze turns towards the road. The ground between remains uncertain.", table: "Visualizations")
        case .fieldRetreat: app.text("The marker moves back only on the confirmed safe path.", table: "Visualizations")
        case .fieldHelp: app.text("The call goes out. The observer stays clear of the uncertain area.", table: "Visualizations")
        case .fieldVerge: app.text("The car stops before a warning sign. It stays off the shoulder.", table: "Visualizations")
        case .fieldBoundaries: app.text("The building, vehicle, object and pit stay beyond the line.", table: "Visualizations")
        #endif
        }
    }

    func drawing(at progress: Float, alternate: Bool = false, showsJoints: Bool = false) -> SceneDrawing {
        var drawing = SceneDrawing(showsJoints: hasJointView && showsJoints)
        let p = progress.isFinite ? min(max(0, progress), 1) : 0
        // These studies ease each reach, hold and release on its own interval.
        let t = interactionStudy || bodyStudy || handStudy || hazardStudy || homeStudy ? p : p * p * (3 - 2 * p)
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
        case .quakeDrop: drawing.quakeDrop(t)
        case .tableGrip: drawing.tableGrip(t)
        case .aftershockHold: drawing.aftershockHold(t)
        case .householdDrill: drawing.householdDrill(t)
        case .smokeCrawl: drawing.smokeCrawl(t)
        case .strideStop: drawing.strideStop(t)
        case .faceCoverDrop: drawing.faceCoverDrop(t)
        case .coveredRoll: drawing.coveredRoll(t)
        case .dustCloth: drawing.dustCloth(t)
        case .stillSurvey: drawing.stillSurvey(t)
        case .shelteredHead: drawing.shelteredHead(t)
        case .soleShuffle: drawing.soleShuffle(t)
        case .sillJump: drawing.sillJump(t)
        case .landingShuffle: drawing.landingShuffle(t)
        case .restAfterFall: drawing.restAfterFall(t)
        case .rollToSupport: drawing.rollToSupport(t)
        case .riseToSeat: drawing.riseToSeat(t)
        case .hipLandmarks: drawing.hipLandmarks(t)
        case .supportedRest: drawing.supportedRest(t, alternate: alternate)
        case .cabinMobility: drawing.cabinMobility(t)
        case .mealAtRest: drawing.mealAtRest(t, alternate: alternate)
        case .lipContour: drawing.lipContour(t)
        case .irritationSites: drawing.irritationSites(t)
        case .armDrift: drawing.armDrift(t)
        case .oneBodySide: drawing.oneBodySide(t)
        case .mouthCorner: drawing.mouthCorner(t)
        case .droopingLids: drawing.droopingLids(t)
        case .chestPaths: drawing.chestPaths(t)
        case .chestToBack: drawing.chestToBack(t)
        case .neckReference: drawing.neckReference(t)
        case .wakefulness: drawing.wakefulness(t)
        case .earLandmarks: drawing.earLandmarks(t)
        case .biteLocations: drawing.biteLocations(t)
        case .ribReturn: drawing.ribReturn(t)
        case .infantScalp: drawing.infantScalp(t)
        case .infantTone: drawing.infantTone(t)
        case .childEyeContour: drawing.childEyeContour(t)
        case .childBreathing: drawing.childBreathing(t)
        case .feverLayers: drawing.feverLayers(t)
        case .spongeWash: drawing.spongeWash(t)
        case .eyewearAside: drawing.eyewearAside(t)
        case .eyeFlow: drawing.eyeFlow(t)
        case .openEye: drawing.openEye(t)
        case .dustRinse: drawing.dustRinse(t)
        case .coolPatch: drawing.coolPatch(t)
        case .looseCuff: drawing.looseCuff(t)
        case .heatSkin: drawing.heatSkin(t)
        case .coolCloth: drawing.coolCloth(t)
        case .evacuationWear: drawing.evacuationWear(t)
        case .winterLayers: drawing.winterLayers(t)
        case .coldDoorway: drawing.coldDoorway(t)
        case .seatedShiver: drawing.seatedShiver(t)
        case .underArms: drawing.underArms(t)
        case .dressedHand: drawing.dressedHand(t)
        case .feetAtRest: drawing.feetAtRest(t)
        case .keyPass: drawing.keyPass(t)
        case .doorBackCheck: drawing.doorBackCheck(t, alternate: alternate)
        case .linerChange: drawing.linerChange(t, alternate: alternate)
        case .floodTin: drawing.floodTin(t)
        case .tinBeforeHeat: drawing.tinBeforeHeat(t)
        case .storedWater: drawing.storedWater(t, alternate: alternate)
        case .wristDrops: drawing.wristDrops(t, alternate: alternate)
        case .stingClear: drawing.stingClear(t, alternate: alternate)
        case .bitePressure: drawing.bitePressure(t)
        case .biteWash: drawing.biteWash(t, alternate: alternate)
        case .biteDressing: drawing.biteDressing(t)
        case .filmEdges: drawing.filmEdges(t, alternate: alternate)
        case .waterproofPatch: drawing.waterproofPatch(t)
        case .powderAway: drawing.powderAway(t)
        case .chemicalCall: drawing.chemicalCall(t, alternate: alternate)
        case .visibleAtLip: drawing.visibleAtLip(t, alternate: alternate)
        case .protectEye: drawing.protectEye(t)
        case .freeFinger: drawing.freeFinger(t, alternate: alternate)
        case .waterCheck: drawing.waterCheck(t, alternate: alternate)
        case .careWash: drawing.careWash(t, alternate: alternate)
        case .soapBetweenFingers: drawing.soapBetweenFingers(t)
        case .gelCoverage: drawing.gelCoverage(t)
        case .soapInstead: drawing.soapInstead(t, alternate: alternate)
        case .tapDecision: drawing.tapDecision(t, alternate: alternate)
        case .wipeAndGel: drawing.wipeAndGel(t, alternate: alternate)
        case .floodSkin: drawing.floodSkin(t)
        case .cleanupHands: drawing.cleanupHands(t, alternate: alternate)
        case .separateBedding: drawing.separateBedding(t)
        case .workClothes: drawing.workClothes(t)
        case .emberSoak: drawing.emberSoak(t)
        case .beadSweep: drawing.beadSweep(t)
        case .airIntakes: drawing.airIntakes(t)
        case .floodFloors: drawing.floodFloors(t)
        case .probeLine: drawing.probeLine(t)
        case .ripEscape: drawing.ripEscape(t)
        case .snowBed: drawing.snowBed(t, alternate: alternate)
        case .waveSeries: drawing.waveSeries(t, alternate: alternate)
        case .tickLift: drawing.tickLift(t)
        case .forwardSeat: drawing.forwardSeat(t)
        case .roomSurvey: drawing.roomSurvey(t)
        case .insideLatch: drawing.insideLatch(t)
        case .shopOrPasserby: drawing.shopOrPasserby(t, alternate: alternate)
        case .bookedTaxi: drawing.bookedTaxi(t, alternate: alternate)
        case .paperBag: drawing.paperBag(t)
        case .campDaylight: drawing.campDaylight(t)
        case .creekRise: drawing.creekRise(t)
        case .deadLimb: drawing.deadLimb(t)
        case .fallPaths: drawing.fallPaths(t)
        case .ridgeExposure: drawing.ridgeExposure(t)
        case .tentAspect: drawing.tentAspect(t)
        case .sparkGap: drawing.sparkGap(t)
        case .bearSpacing: drawing.bearSpacing(t)
        case .fireVeto: drawing.fireVeto(t, alternate: alternate)
        case .coveredAir: drawing.coveredAir(t)
        case .fireClearance: drawing.fireClearance(t)
        case .clearRing: drawing.clearRing(t, alternate: alternate)
        case .toolsFirst: drawing.toolsFirst(t)
        case .woodLayers: drawing.woodLayers(t)
        case .flameLimits: drawing.flameLimits(t)
        case .brushAlarm: drawing.brushAlarm(t, alternate: alternate)
        case .fireToWater: drawing.fireToWater(t, alternate: alternate)
        case .lastHeat: drawing.lastHeat(t)
        case .buriedGlow: drawing.buriedGlow(t, alternate: alternate)
        case .scrapeLogs: drawing.scrapeLogs(t)
        case .pourAgain: drawing.pourAgain(t, alternate: alternate)
        case .ashHover: drawing.ashHover(t, alternate: alternate)
        case .rimAlarm: drawing.rimAlarm(t, alternate: alternate)
        case .tentExit: drawing.tentExit(t, alternate: alternate)
        case .passengerHelp: drawing.passengerHelp(t)
        case .tentFlap: drawing.tentFlap(t)
        case .coolingGrill: drawing.coolingGrill(t)
        case .levelCooksite: drawing.levelCooksite(t)
        case .outsideCylinder: drawing.outsideCylinder(t)
        case .cabinAlarm: drawing.cabinAlarm(t, alternate: alternate)
        case .stoveExit: drawing.stoveExit(t, alternate: alternate)
        case .fluePath: drawing.fluePath(t)
        case .stoveSurvey: drawing.stoveSurvey(t)
        case .stoveGap: drawing.stoveGap(t)
        case .stoveStarters: drawing.stoveStarters(t, alternate: alternate)
        case .fuelBasket: drawing.fuelBasket(t)
        case .stoveService: drawing.stoveService(t)
        case .ashLid: drawing.ashLid(t)
        case .wildfireLeave: drawing.wildfireLeave(t, alternate: alternate)
        case .wildfireLights: drawing.wildfireLights(t)
        case .smokeRoom: drawing.smokeRoom(t, alternate: alternate)
        case .shelterBulletin: drawing.shelterBulletin(t, alternate: alternate)
        case .clearLot: drawing.clearLot(t)
        case .wildfireDrill: drawing.wildfireDrill(t, alternate: alternate)
        case .buriedHeat: drawing.buriedHeat(t, alternate: alternate)
        case .wetRubble: drawing.wetRubble(t)
        case .spillExit: drawing.spillExit(t)
        case .spreadBlocks: drawing.spreadBlocks(t)
        case .shardWrap: drawing.shardWrap(t)
        case .beadLift: drawing.beadLift(t, alternate: alternate)
        case .absorbentPatch: drawing.absorbentPatch(t, alternate: alternate)
        case .wasteLayers: drawing.wasteLayers(t)
        case .airAfterSpill: drawing.airAfterSpill(t, alternate: alternate)
        case .innerShelter: drawing.innerShelter(t, alternate: alternate)
        case .coverThenMove: drawing.coverThenMove(t)
        case .dustyCoat: drawing.dustyCoat(t)
        case .washAfterDust: drawing.washAfterDust(t, alternate: alternate)
        case .shelterWait: drawing.shelterWait(t, alternate: alternate)
        case .wipeSeals: drawing.wipeSeals(t)
        case .returnNotice: drawing.returnNotice(t, alternate: alternate)
        case .dryRefuge: drawing.dryRefuge(t, alternate: alternate)
        case .leaveTrailer: drawing.leaveTrailer(t)
        case .roadCover: drawing.roadCover(t, alternate: alternate)
        case .wheelGap: drawing.wheelGap(t, alternate: alternate)
        case .reportWire: drawing.reportWire(t)
        case .stormKit: drawing.stormKit(t)
        case .wetEquipment: drawing.wetEquipment(t, alternate: alternate)
        case .crashPerimeter: drawing.crashPerimeter(t, alternate: alternate)
        case .crashIgnition: drawing.crashIgnition(t, alternate: alternate)
        case .crashReport: drawing.crashReport(t, alternate: alternate)
        case .crashCabin: drawing.crashCabin(t, alternate: alternate)
        case .crashResponse: drawing.crashResponse(t, alternate: alternate)
        case .crashDressing: drawing.crashDressing(t, alternate: alternate)
        case .crashCover: drawing.crashCover(t)
        case .fieldStop: drawing.fieldStop(t)
        case .fieldVoice: drawing.fieldVoice(t)
        case .fieldSurvey: drawing.fieldSurvey(t)
        case .fieldRetreat: drawing.fieldRetreat(t, alternate: alternate)
        case .fieldHelp: drawing.fieldHelp(t)
        case .fieldVerge: drawing.fieldVerge(t, alternate: alternate)
        case .fieldBoundaries: drawing.fieldBoundaries(t)
        #endif
        }
        return drawing
    }
}
