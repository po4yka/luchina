import Foundation

/// Stable IDs for local examples. An example is never a guide instruction.
enum VisualScene: String, CaseIterable, Identifiable, Decodable {
    case height, flashlight, compass
    case meeting, checkInTime, planCopies, localStatus, messageDraft, awaitReply
    case backpack, apartment, filter, hand, body, pair
    case alarmPress, pipeTap, canOpener, sealPouch
    case seatedCover, pillowCover, cabinBreath, floorReach
    case exitRehearsal, quietCorner, petExit, waterOffer
    case adultResponse, adultCall, adultStart, adultHeel, adultRecoil, adultBreaths, adultBlocked
    case adultDefibrillator, adultPads, adultClear, adultResume, adultUntil
    case recoveryBreathing, recoveryArm, recoveryCheek, recoveryRoll, recoveryNeck, recoveryWatch
    case childResponse, childCall, childAirway, infantAirway, childCheck, childBreaths, infantBreaths, childObject
    case childPalm, infantThumbs, childDepth, infantDepth, childCycle, childDefibrillator, childMode, childPads, childClear
    case childUntil, childGasps
    case infantSupport, infantBack, infantTurn, infantHold
    case bleedContact, clothContact, clearWrist, legSupport
    case coughExchange, backSupport, childBlows, abdominalGrip, childThrusts, chestGrip, chokingCycle
    case alignedRoll, clearHazards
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
    case infantScalp, infantTone, childEyeContour
    case childBreathing, feverLayers, spongeWash
    case eyewearAside, eyeFlow, openEye, dustRinse
    case coolPatch, looseCuff, heatSkin, coolCloth
    case evacuationWear, winterLayers, coldDoorway, seatedShiver
    case underArms, dressedHand, feetAtRest
    case keyPass, doorBackCheck, linerChange, floodTin
    case tinBeforeHeat, storedWater, wristDrops
    case stingClear, bitePressure, biteWash, biteDressing
    case filmEdges, waterproofPatch, powderAway, chemicalCall
    case protectEye, freeFinger, waterCheck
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
    case coEscape, cylinderRetreat, chimneySparks, smokeRetreat, cylinderHeat, stairwellExit, detectorExit
    case alarmCheck, generatorExhaust, boilerSoot, uprightBottle, winterFlue
    case wildfireLeave, wildfireLights, smokeRoom, shelterBulletin, clearLot
    case wildfireDrill, buriedHeat, wetRubble
    case stopDropRoll, sealDoor, windowSignal, panExit, ovenClosed, packExit, vehicleExit, recirculation
    case spillExit, spreadBlocks, shardWrap, beadLift, absorbentPatch
    case wasteLayers, airAfterSpill
    case innerShelter, coverThenMove, dustyCoat, washAfterDust, shelterWait
    case wipeSeals, returnNotice
    case dryRefuge, leaveTrailer, roadCover, wheelGap, reportWire
    case stormKit, wetEquipment
    case crashPerimeter, crashWarningLights, crashReport, crashCabin, crashResponse
    case crashDressing, crashCover
    case fieldStop, fieldVoice, fieldSurvey, fieldRetreat, fieldHelp
    case fieldVerge, fieldBoundaries
    case waterCircuits, separateWater, washStation, linedBucket, cleanBoundary
    case shelterLayers, shelterDoor, shelterRock, tarpRunoff, snowTrench
    case shelterMarker, shelterWatch
    case secondSlab, snowSearchTeam, shovelRamp, breathingAccess, snowInsulation
    case snowRunout, partnerSnowKit
    case slideDeparture, debrisAscent, debrisBridge, bankWarning, slideCall
    case slideWitness, slideDamage
    case thunderShelter, thunderRidge, thunderSeparation, thunderBoat, thunderRoom
    case urgentDrop, highArrival, contourRest, descentTiming, overnightProfile
    case coldGasp, coldRecline, coldSupport, coldLanding, coldHuddle
    case coldShelter, coldVest
    case iceBeacon, iceVoice, iceReach, iceCast, iceWait
    case iceCollar, iceLip, iceRoll, iceScull, iceAftercare
    case bankBeacon, bankVoice, bankReach, bankCast, bankWait
    case bankLayers
    case riverStop, riverPace, riverBuckles, riverRehearsal, riverPole
    case riverShuffle, riverDrift, riverDryLayers
    case ripSurface, ripFooting, ripSignal, ripWitness, ripBreakers
    case floatFirst, lowHead, lastSight
    case overboardPoint, invertedHull, jacketFit, sideWindow
    case unevenIce, floeSignal, petFromShore, tideGap
    case coastWarning, coastShaking, coastAscent, coastDamage, coastTimber
    case coastVessel, coastDebris
    case trailDistance, trailContact, trailBearing, trailDrop, trailWarmth
    case trailReply, trailReturn
    case signalReport, signalDraft, signalCadence, signalDirection, signalClearing
    case signalPosition, beaconSky
    case childLandmark, lastKnownPoint, positionAndPin, compareReception
    case visibleBivouac, navigationKit, routeOptions, orientMap
    case slabEdge, canyonExit, feetDownstream, bankObserver
    case checkApproach, stonePath, snowRegroup, smokeExit
    case dryTerrace, shadePause, shadeLayers, rainBarrier
    case bearDistance, animalCorridor, waterChoice, campWash
    case noseTransport, noseContact, noseInterval, noseReview
    case snakeDistance, snakeUrgency, snakeSupport, snakeClasp, snakeRecall
    case tickAllergy, tickTips, tickClean, tickHistory, tickInspection
    case tickCuff
    case searchPriority, searchNoWait, searchTimes, searchAlert, searchThreshold
    case searchCompanion, searchFolder
    case refugeExit, refugeSight, refugeBarrier, refugeListen, refugeReport
    case refugeVisitors, refugeHands, refugeAid
    case refugeOutside, refugePassage, refugeWait, refugeLocation, refugeInspection
    case refugeNoChase, refugeAfter, refugeInjury, refugeRecall, refugeIssuers
    case refugeShop, refugeShout, refugeWitnesses, refugeFollowup
    case quietRequest, dailyRhythm, privateRecall, visibleHands, publicDestination
    case effectsCase
    case secondLine, policeLine, callNotes, recordingNotice, limitedCircle
    case litStore, streetVoice, onFootAlarm, securedCar
    case sharedTraces, rememberedContacts, outsideKit
    case privateDetails, publicSquare, twoMeetingTimes, ownReturn, pourInView
    case unblockedExit
    case leaveGlass, callBeside, escortedReturn, vesselCover
    case leaveTogether, roomOpenings, childDestinations
    case restrictedLink
    case supportChoices
    case lateSymptoms
    case listeningPause, offerChoices, supportRemains
    case imageFingerprint, otherDevice
    case groundGradient, reverseSupply, wetPanel, exhaustPath, cableHeating, swollenCell, usableCharge, daylightArray, coolerSeal
    case quakeHazards, wallFixing, shelfLatch, bedClear, sinkDrip, snowVent, sealedRoom, pramCover
    case clearPath, emptyCot, snowTailpipe, closedBridge, hiddenWashout, behindBarrier, mudflowValley, threeRoutes
    case canDamage, probeCenter, rawBelow, shallowBoxes, cupLevel, coolerPacks, wetInside, beltedCarrier
    case upperWindow, openSky, toothCrown, sealedPart, coldCloth, dogTowels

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
            .infantScalp, .infantTone, .childEyeContour,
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

    var bodyStudy: Bool {
        Self.bodyGroups.contains { $0.scenes.contains(self) }
    }

    static let protectionGroups: [(title: String.LocalizationValue, scenes: [Self])] = [
        ("Nosebleed", [
            .noseTransport, .noseContact, .noseInterval, .noseReview,
        ]),
        ("Snake bite", [
            .snakeDistance, .snakeUrgency, .snakeSupport, .snakeClasp, .snakeRecall,
        ]),
        ("Tick bite", [
            .tickAllergy, .tickTips, .tickClean, .tickHistory, .tickInspection, .tickCuff,
        ]),
        ("Missing child", [
            .searchPriority, .searchNoWait, .searchTimes, .searchAlert, .searchThreshold,
            .searchCompanion, .searchFolder,
        ]),
        ("Armed attack", [
            .refugeExit, .refugeSight, .refugeBarrier, .refugeListen, .refugeReport, .refugeVisitors,
            .refugeHands, .refugeAid,
        ]),
        ("Intruder at home", [
            .refugeOutside, .refugePassage, .refugeWait, .refugeLocation, .refugeInspection,
        ]),
        ("Robbery", [
            .refugeNoChase, .refugeAfter, .refugeInjury, .refugeRecall, .refugeIssuers,
        ]),
        ("Seeking help outside", [
            .refugeShop, .refugeShout, .refugeWitnesses, .refugeFollowup,
        ]),
        ("In captivity and after release", [
            .quietRequest, .dailyRhythm, .privateRecall, .visibleHands, .publicDestination, .effectsCase,
        ]),
        ("Ransom demand", [
            .secondLine, .policeLine, .callNotes, .recordingNotice, .limitedCircle,
        ]),
        ("Being followed", [
            .litStore, .streetVoice, .onFootAlarm, .securedCar,
        ]),
        ("Safety planning", [
            .sharedTraces, .rememberedContacts, .outsideKit,
        ]),
        ("Meeting in public", [
            .privateDetails, .publicSquare, .twoMeetingTimes, .ownReturn, .pourInView, .unblockedExit,
        ]),
        ("Suspect drink", [
            .leaveGlass, .callBeside, .escortedReturn, .vesselCover,
        ]),
        ("Immediate danger at home", [
            .leaveTogether, .roomOpenings, .childDestinations,
        ]),
        ("Signs of isolation", [
            .restrictedLink,
        ]),
        ("After an assault", [
            .supportChoices,
        ]),
        ("After neck pressure", [
            .lateSymptoms,
        ]),
        ("Helping someone", [
            .listeningPause, .offerChoices, .supportRemains,
        ]),
        ("Image privacy", [
            .imageFingerprint, .otherDevice,
        ]),
    ]

    static let outdoorGroups: [(title: String.LocalizationValue, scenes: [Self])] = [
        ("Shelter without a tent", [
            .shelterLayers, .shelterDoor, .shelterRock, .tarpRunoff, .snowTrench, .shelterMarker,
            .shelterWatch,
        ]),
        ("Avalanche", [
            .secondSlab, .snowSearchTeam, .shovelRamp, .breathingAccess, .snowInsulation, .snowRunout,
            .partnerSnowKit,
        ]),
        ("Landslide", [
            .slideDeparture, .debrisAscent, .debrisBridge, .bankWarning, .slideCall, .slideWitness,
            .slideDamage,
        ]),
        ("Lightning", [
            .thunderShelter, .thunderRidge, .thunderSeparation, .thunderBoat, .thunderRoom,
        ]),
        ("Altitude illness", [
            .urgentDrop, .highArrival, .contourRest, .descentTiming, .overnightProfile,
        ]),
        ("Cold water", [
            .coldGasp, .coldRecline, .coldSupport, .coldLanding, .coldHuddle, .coldShelter, .coldVest,
        ]),
        ("Through the ice", [
            .iceBeacon, .iceVoice, .iceReach, .iceCast, .iceWait, .iceCollar, .iceLip, .iceRoll,
            .iceScull, .iceAftercare,
        ]),
        ("Person in the water", [
            .bankBeacon, .bankVoice, .bankReach, .bankCast, .bankWait, .bankLayers,
        ]),
        ("River crossing", [
            .riverStop, .riverPace, .riverBuckles, .riverRehearsal, .riverPole, .riverShuffle,
            .riverDrift, .riverDryLayers,
        ]),
        ("Rip current", [
            .ripSurface, .ripFooting, .ripSignal, .ripWitness, .ripBreakers,
        ]),
        ("Water and ice safety", [
            .floatFirst, .lowHead, .lastSight,
            .overboardPoint, .invertedHull, .jacketFit, .sideWindow,
            .unevenIce, .floeSignal, .petFromShore, .tideGap,
        ]),
        ("Tsunami", [
            .coastWarning, .coastShaking, .coastAscent, .coastDamage, .coastTimber, .coastVessel,
            .coastDebris,
        ]),
        ("Lost outdoors", [
            .trailDistance, .trailContact, .trailBearing, .trailDrop, .trailWarmth, .trailReply,
            .trailReturn,
        ]),
        ("Distress signals", [
            .signalReport, .signalDraft, .signalCadence, .signalDirection, .signalClearing,
            .signalPosition, .beaconSky,
        ]),
        ("Trail navigation", [
            .childLandmark, .lastKnownPoint, .positionAndPin, .compareReception, .visibleBivouac,
            .navigationKit, .routeOptions, .orientMap,
        ]),
        ("Hazards on a hike", [
            .slabEdge, .canyonExit, .feetDownstream, .bankObserver, .checkApproach,
            .stonePath, .snowRegroup,
        ]),
        ("Wildlife and camp", [
            .smokeExit, .dryTerrace, .shadePause, .shadeLayers, .rainBarrier,
            .bearDistance, .animalCorridor, .waterChoice, .campWash,
        ]),
    ]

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
        ("Gas and heating", [
            .coEscape, .cylinderRetreat, .chimneySparks, .smokeRetreat,
            .cylinderHeat, .stairwellExit, .detectorExit, .alarmCheck,
            .generatorExhaust, .boilerSoot, .uprightBottle, .winterFlue,
        ]),
        ("Wildfire near home", [
            .wildfireLeave, .wildfireLights, .smokeRoom, .shelterBulletin, .clearLot, .wildfireDrill,
            .buriedHeat, .wetRubble,
        ]),
        ("Fire and smoke", [
            .stopDropRoll, .sealDoor, .windowSignal, .panExit, .ovenClosed, .packExit, .vehicleExit, .recirculation,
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
            .crashPerimeter, .crashWarningLights, .crashReport, .crashCabin, .crashResponse, .crashDressing,
            .crashCover,
        ]),
        ("Suspected explosive object", [
            .fieldStop, .fieldVoice, .fieldSurvey, .fieldRetreat, .fieldHelp, .fieldVerge,
            .fieldBoundaries,
        ]),
        ("Water and sanitation", [.waterCircuits, .separateWater, .washStation, .linedBucket, .cleanBoundary]),
        ("Power outage", [
            .groundGradient, .reverseSupply, .wetPanel, .exhaustPath, .cableHeating, .swollenCell, .usableCharge, .daylightArray, .coolerSeal,
        ]),
        ("Safety at home", [
            .quakeHazards, .wallFixing, .shelfLatch, .bedClear, .sinkDrip, .snowVent, .sealedRoom, .pramCover,
            .clearPath, .emptyCot,
        ]),
        ("Roads and routes", [
            .snowTailpipe, .closedBridge, .hiddenWashout, .behindBarrier, .mudflowValley, .threeRoutes,
        ]),
        ("Food storage and feeding", [
            .canDamage, .probeCenter, .rawBelow, .shallowBoxes, .cupLevel, .coolerPacks, .wetInside,
        ]),
        ("Care, transport and signal", [
            .beltedCarrier, .upperWindow, .openSky, .toothCrown, .sealedPart, .coldCloth, .dogTowels,
        ]),
    ]

    func isDiscreetStudy(in library: GuideLibrary) -> Bool {
        guard let source = Self.studySources[id] else { return false }
        return library.guides.first(where: source.matches)?.discreet == true
    }

    // A review model may isolate one condition. Keep the original scope and full step together.
    func reviewSource(in library: GuideLibrary, language: AppLanguage) -> String? {
        guard let source = Self.studySources[id],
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
            .protectEye, .freeFinger, .waterCheck,
        ]),
        ("Washing and drying", [
            .careWash, .soapBetweenFingers, .gelCoverage, .soapInstead,
            .tapDecision, .wipeAndGel,
        ]),
        ("Cleaning and laundry", [
            .floodSkin, .cleanupHands, .separateBedding, .workClothes,
        ]),
    ]

    var protectionStudy: Bool {
        Self.protectionGroups.contains { $0.scenes.contains(self) }
    }

    var outdoorStudy: Bool {
        Self.outdoorGroups.contains { $0.scenes.contains(self) }
    }

    var homeStudy: Bool {
        Self.homeGroups.contains { $0.scenes.contains(self) }
    }

    var hazardStudy: Bool {
        Self.hazardGroups.contains { $0.scenes.contains(self) }
    }

    var handStudy: Bool {
        Self.handGroups.contains { $0.scenes.contains(self) }
    }

    var interactionStudy: Bool {
        switch self {
        case .coughExchange, .backSupport, .childBlows, .abdominalGrip, .childThrusts, .chestGrip, .chokingCycle,
             .alignedRoll, .clearHazards,
             .freeSpace, .wakingCheck, .coolPack, .coverAtRest,
             .uprightSeat, .responseWatch, .conversationCheck, .introduction,
             .coolingWatch, .rinseAndCall, .handSupervision,
             .infantWarmth, .feedingPause, .sharedWarmth, .warmConversation,
             .sharedSeat, .freshAir, .shelteredRoute,
             .selfCheck, .neighbourOffer, .contactMatch,
             .routePartner, .watchPan, .petCarer: true
        default: false
        }
    }

    var comparison: String.LocalizationValue? {
        switch self {
        case .awaitReply: "Example with a reply"
        case .responseWatch: "No response or chest movement"
        case .conversationCheck: "No response, chest still moving"
        case .rinseAndCall: "No helper present"
        case .shelteredRoute: "Room unavailable"
        case .selfCheck: "Unable to help"
        case .neighbourOffer: "No time to stop"
        case .watchPan: "Smoke above the pan"
        case .petCarer: "Leave with the dog"
        case .supportedRest: "Rest on a chair"
        case .mealAtRest: "Smaller sips"
        case .doorBackCheck: "Smoke only after opening"
        case .linerChange: "Partly full at day’s end"
        case .storedWater: "Clean ladle if needed"
        case .wristDrops: "Reported too hot"
        case .stingClear: "Cause out of reach"
        case .biteWash: "Small scratch"
        case .filmEdges: "No film available"
        case .chemicalCall: "Eye exposure"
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
        case .stoveExit: "Alarm sounds"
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
        case .crashWarningLights: "View from the front"
        case .crashReport: "Three cars, opposite direction"
        case .crashCabin: "Fire inside the car"
        case .crashResponse: "The person replies"
        case .crashDressing: "No embedded object"
        case .fieldRetreat: "Uncertain ground"
        case .fieldVerge: "Warning on the road"
        case .shelterLayers: "Shelter uncertain"
        case .shelterRock: "Thunderstorm"
        case .snowTrench: "Under the branch"
        case .shelterMarker: "Without a marker"
        case .shelterWatch: "Awkward grip"
        case .secondSlab: "Approach possible"
        case .snowSearchTeam: "Only one rescuer"
        case .breathingAccess: "Infant in the snow"
        case .partnerSnowKit: "Second probe missing"
        case .slideDeparture: "Evacuation order only"
        case .debrisBridge: "Mud across the road"
        case .bankWarning: "Only the stream drops"
        case .slideWitness: "Flood over the debris"
        case .thunderShelter: "Metal roof and closed windows"
        case .thunderBoat: "Inside the cabin away from metal"
        case .urgentDrop: "Descent impossible"
        case .descentTiming: "No improvement after a day"
        case .coldSupport: "Call for help"
        case .coldLanding: "Out of reach"
        case .coldHuddle: "Together"
        case .coldVest: "Cool air"
        case .iceVoice: "Unable to get out"
        case .iceReach: "Pulled towards water"
        case .iceCast: "Life ring instead"
        case .iceLip: "Edge breaks"
        case .iceAftercare: "No response and no normal breathing"
        case .bankVoice: "Gentle movements"
        case .bankReach: "Pulled towards water"
        case .bankCast: "Life ring instead"
        case .riverStop: "Blocked exit"
        case .riverPace: "Stick moves ahead"
        case .riverShuffle: "Turn back"
        case .riverDrift: "Pack snagged"
        case .ripFooting: "Bottom out of reach"
        case .ripWitness: "No lifeguard"
        case .ripBreakers: "No visible strip"
        case .coastWarning: "Official warning"
        case .coastShaking: "Aftershock"
        case .coastVessel: "In port"
        case .coastDebris: "Emergency call"
        case .trailDistance: "If walking continued"
        case .trailContact: "Call drops"
        case .trailBearing: "Tree missing"
        case .trailWarmth: "No tent"
        case .trailReply: "Voice only"
        case .trailReturn: "Overdue"
        case .signalDraft: "Registration required"
        case .signalCadence: "Torch instead"
        case .signalClearing: "V in stones"
        case .signalPosition: "Rescuers make contact"
        case .beaconSky: "No danger to life"
        case .compareReception: "Neither phone has service"
        case .orientMap: "Opposite declination"
        case .stonePath: "On the valley floor"
        case .noseTransport: "Ambulance"
        case .noseInterval: "Later stop"
        case .noseReview: "Anticoagulant use"
        case .snakeRecall: "Safe distant view"
        case .tickAllergy: "Limp child"
        case .tickClean: "Soap and water"
        case .tickHistory: "Bite unnoticed"
        case .tickCuff: "Dark fabric"
        case .searchPriority: "Inside a shop"
        case .searchAlert: "Drawn to water"
        case .searchCompanion: "Route notice"
        case .searchFolder: "Vehicle also missing"
        case .refugeExit: "Other person hesitates"
        case .refugeSight: "Through glass"
        case .refugeBarrier: "Hide the furniture"
        case .refugeListen: "Listen only"
        case .refugeVisitors: "Unsafe to warn"
        case .refugeAid: "Danger remains"
        case .refugePassage: "Exit blocked"
        case .refugeLocation: "House on the right"
        case .refugeAfter: "Person got away"
        case .refugeInjury: "Other injury"
        case .refugeIssuers: "Bank card only"
        case .refugeShop: "Shop closed"
        case .refugeWitnesses: "No witnesses"
        case .quietRequest: "Request for care"
        case .privateRecall: "Contact possible without risk"
        case .publicDestination: "Large hotel"
        case .secondLine: "After the call"
        case .policeLine: "As soon as the call ends"
        case .recordingNotice: "Phone feature unavailable"
        case .litStore: "Via two crossings"
        case .streetVoice: "Immediate danger, people nearby"
        case .onFootAlarm: "With a personal alarm"
        case .sharedTraces: "Trusted person’s phone"
        case .rememberedContacts: "Secret second phone"
        case .outsideKit: "Spare car keys"
        case .privateDetails: "Full trust"
        case .pourInView: "Origin unknown"
        case .unblockedExit: "Danger at the meeting"
        case .leaveGlass: "To a trusted person"
        case .escortedReturn: "Not well enough to travel"
        case .vesselCover: "Original bottle"
        case .roomOpenings: "Ground-floor window"
        case .childDestinations: "Room with a lock"
        case .restrictedLink: "Direct restriction"
        case .supportChoices: "Professional support"
        case .lateSymptoms: "Already examined"
        case .listeningPause: "No reply"
        case .offerChoices: "Offer company"
        case .supportRemains: "Person returns"
        default: nil
        }
    }

    var firstAidStudy: Bool {
        switch self {
        case .adultResponse, .adultCall, .adultStart, .adultHeel, .adultRecoil, .adultBreaths, .adultBlocked,
             .adultDefibrillator, .adultPads, .adultClear, .adultResume, .adultUntil,
             .recoveryBreathing, .recoveryArm, .recoveryCheek, .recoveryRoll, .recoveryNeck, .recoveryWatch,
             .childResponse, .childCall, .childAirway, .infantAirway, .childCheck, .childBreaths, .infantBreaths, .childObject,
             .childPalm, .infantThumbs, .childDepth, .infantDepth, .childCycle, .childDefibrillator, .childMode, .childPads, .childClear,
             .childUntil, .childGasps,
             .infantSupport, .infantBack, .infantTurn, .infantHold,
             .bleedContact, .clothContact, .clearWrist, .legSupport,
             .coughExchange, .backSupport, .childBlows, .abdominalGrip, .childThrusts, .chestGrip, .chokingCycle,
             .alignedRoll, .clearHazards,
             .freeSpace, .wakingCheck, .coolPack, .coverAtRest,
             .uprightSeat, .responseWatch, .conversationCheck, .introduction,
             .coolingWatch, .rinseAndCall, .handSupervision,
             .infantWarmth, .feedingPause, .sharedWarmth, .warmConversation: true
        case .stillSurvey, .restAfterFall, .rollToSupport, .riseToSeat,
             .hipLandmarks, .supportedRest, .mealAtRest, .lipContour,
             .irritationSites, .armDrift, .oneBodySide, .mouthCorner,
             .droopingLids, .chestPaths, .chestToBack, .neckReference,
             .wakefulness, .earLandmarks, .biteLocations,
             .infantScalp, .infantTone, .childEyeContour, .childBreathing,
             .feverLayers, .spongeWash, .eyewearAside, .eyeFlow,
             .openEye, .dustRinse, .coolPatch, .looseCuff,
             .heatSkin, .seatedShiver, .underArms, .dressedHand,
             .feetAtRest: true
        case .wristDrops, .stingClear, .bitePressure, .biteWash,
             .biteDressing, .filmEdges, .waterproofPatch, .powderAway,
             .chemicalCall, .protectEye, .freeFinger,
             .waterCheck, .careWash, .soapBetweenFingers, .gelCoverage,
             .soapInstead, .tapDecision, .wipeAndGel, .floodSkin,
             .cleanupHands, .separateBedding, .workClothes: true
        case .tickLift, .forwardSeat: true
        case .tentExit, .passengerHelp, .stoveExit, .airAfterSpill, .washAfterDust, .crashResponse,
             .crashDressing, .crashCover: true
        case .shelterWatch, .breathingAccess, .snowInsulation, .urgentDrop, .highArrival, .contourRest,
             .descentTiming, .overnightProfile, .coldGasp, .coldHuddle, .coldShelter, .iceCollar,
             .iceAftercare, .bankLayers: true
        case .noseTransport, .noseContact, .noseInterval, .noseReview, .snakeDistance, .snakeUrgency,
             .snakeSupport, .snakeClasp, .snakeRecall, .tickAllergy, .tickTips, .tickClean, .tickHistory,
             .tickInspection, .tickCuff, .refugeAid, .refugeInjury, .refugeFollowup, .quietRequest,
             .outsideKit, .leaveGlass, .callBeside, .escortedReturn, .vesselCover, .lateSymptoms: true
        default: false
        }
    }

    // A study can illustrate only part of a step. Keep the gallery order when several studies share a step.
    private static let studiesByGuide: [String: [Int: [Self]]] = {
        var index: [String: [Int: [Self]]] = [:]
        for scene in allCases {
            guard let source = studySources[scene.id] else { continue }
            index[source.guide, default: [:]][source.step, default: []].append(scene)
        }
        return index
    }()

    var isStudy: Bool { Self.studySources[id] != nil }

    static func studies(in library: GuideLibrary) -> [Self] {
        allCases.filter { scene in
            guard let source = studySources[scene.id] else { return false }
            return library.guides.contains(where: source.matches)
        }
    }

    // Check the open snapshot and the current library. A signed update can replace the guide during playback.
    static func guideScenes(for guide: Guide, step: Int, in library: GuideLibrary) -> [Self] {
        guard guide.steps.indices.contains(step), !guide.steps[step].isRegional,
              let current = library.guides.first(where: { $0.id == guide.id }),
              let content = current.bundledContent, guide.bundledContent == content,
              guide.version == current.version, guide.steps.count == current.steps.count else { return [] }
        if current.medical {
            let candidates = studiesByGuide[guide.id]?[step + 1] ?? []
            return candidates.filter { studySources[$0.id]?.matches(current) == true }
        }
        let steps = scenes(for: current)
        return steps.indices.contains(step) ? [steps[step]] : []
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
        case .adultCall: "phone.badge.waveform"
        case .adultStart: "lungs"
        case .adultBreaths: "wind"
        case .adultDefibrillator: "heart.text.square"
        case .adultPads: "bolt.heart"
        case .adultClear: "hand.raised.slash"
        case .adultResume: "arrow.clockwise.heart"
        case .adultUntil: "figure.wave"
        case .adultBlocked: "exclamationmark.triangle"
        case .adultRecoil: "arrow.up.and.down"
        case .recoveryBreathing: "wind"
        case .recoveryArm: "figure.arms.open"
        case .recoveryNeck: "person.bust"
        case .recoveryWatch: "eye"
        case .recoveryCheek: "hand.raised"
        case .recoveryRoll: "arrow.turn.down.right"
        case .childResponse: "person.wave.2"
        case .childCall: "phone"
        case .childAirway: "person.crop.circle"
        case .infantAirway: "person.crop.circle"
        case .childCheck: "ear"
        case .childBreaths: "lungs"
        case .infantBreaths: "lungs"
        case .childObject: "eye"
        case .childPalm: "hand.raised"
        case .infantThumbs: "hand.thumbsup"
        case .childDepth: "arrow.up.and.down"
        case .infantDepth: "arrow.up.and.down"
        case .childCycle: "repeat"
        case .childDefibrillator: "bolt.heart"
        case .childMode: "switch.2"
        case .childClear: "hand.raised.slash"
        case .childUntil: "figure.wave"
        case .childGasps: "waveform.path"
        case .childPads: "square.on.square"
        case .infantSupport: "hand.raised"
        case .infantBack: "hand.tap"
        case .infantTurn: "arrow.triangle.2.circlepath"
        case .infantHold: "figure.and.child.holdinghands"
        case .bleedContact: "hand.raised"
        case .clothContact: "bandage"
        case .clearWrist: "watch.analog"
        case .legSupport: "figure.stand"
        case .coughExchange: "bubble.left"
        case .backSupport, .childBlows: "hand.raised"
        case .abdominalGrip, .childThrusts, .chestGrip: "person.2"
        case .chokingCycle: "repeat"
        case .alignedRoll, .clearHazards: "hands.sparkles"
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
        case .mealAtRest: "drop"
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
        case .fluePath: "smoke.fill"
        case .coEscape: "door.left.hand.open"
        case .cylinderRetreat: "cylinder.fill"
        case .chimneySparks: "flame.fill"
        case .smokeRetreat: "smoke.fill"
        case .cylinderHeat: "flame.circle.fill"
        case .stairwellExit: "building.2.fill"
        case .detectorExit: "bell.fill"
        case .alarmCheck: "bell.fill"
        case .generatorExhaust: "bolt.fill"
        case .boilerSoot: "wrench.fill"
        case .uprightBottle: "cylinder.fill"
        case .winterFlue: "fireplace.fill"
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
        case .stopDropRoll: "flame"
        case .sealDoor: "door.left.hand.closed"
        case .windowSignal: "flashlight.on.fill"
        case .panExit: "frying.pan"
        case .ovenClosed: "oven"
        case .packExit: "battery.25"
        case .vehicleExit: "car.fill"
        case .recirculation: "arrow.triangle.2.circlepath"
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
        case .crashWarningLights: "exclamationmark.triangle.fill"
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
        case .waterCircuits: "heater.vertical"
        case .separateWater: "waterbottle"
        case .washStation: "spigot"
        case .linedBucket: "toilet"
        case .cleanBoundary: "rectangle.split.2x1"
        case .shelterLayers: "wind"
        case .shelterDoor: "tent"
        case .shelterRock: "mountain.2"
        case .tarpRunoff: "cloud.rain"
        case .snowTrench: "snowflake"
        case .shelterMarker: "flag.fill"
        case .shelterWatch: "person.2"
        case .secondSlab: "snowflake"
        case .snowSearchTeam: "person.2"
        case .shovelRamp: "snowflake"
        case .breathingAccess: "wind"
        case .snowInsulation: "thermometer.snowflake"
        case .snowRunout: "mountain.2"
        case .partnerSnowKit: "person.2"
        case .slideDeparture: "figure.walk"
        case .debrisAscent: "figure.walk"
        case .debrisBridge: "car"
        case .bankWarning: "exclamationmark.triangle"
        case .slideCall: "phone"
        case .slideWitness: "eye"
        case .slideDamage: "house"
        case .thunderShelter: "cloud.bolt"
        case .thunderRidge: "cloud.bolt"
        case .thunderSeparation: "person.2"
        case .thunderBoat: "water.waves"
        case .thunderRoom: "house"
        case .urgentDrop: "arrow.down"
        case .highArrival: "clock"
        case .contourRest: "person.2"
        case .descentTiming: "clock"
        case .overnightProfile: "tent"
        case .coldGasp: "lungs"
        case .coldRecline: "water.waves"
        case .coldSupport: "lifepreserver"
        case .coldLanding: "water.waves"
        case .coldHuddle: "person.2"
        case .coldShelter: "house"
        case .coldVest: "lifepreserver"
        case .iceBeacon: "phone"
        case .iceVoice: "speaker.wave.2"
        case .iceReach: "figure.water.fitness"
        case .iceCast: "lifepreserver"
        case .iceWait: "person.2"
        case .iceCollar: "lungs"
        case .iceLip: "snowflake"
        case .iceRoll: "snowflake"
        case .iceScull: "water.waves"
        case .iceAftercare: "cross.case"
        case .bankBeacon: "phone"
        case .bankVoice: "speaker.wave.2"
        case .bankReach: "figure.water.fitness"
        case .bankCast: "lifepreserver"
        case .bankWait: "person.2"
        case .bankLayers: "person.2"
        case .riverStop: "water.waves"
        case .riverPace: "figure.walk"
        case .riverBuckles: "backpack"
        case .riverRehearsal: "person.3"
        case .riverPole: "figure.hiking"
        case .riverShuffle: "figure.walk"
        case .riverDrift: "water.waves"
        case .riverDryLayers: "tshirt"
        case .ripSurface: "water.waves"
        case .ripFooting: "figure.walk"
        case .ripSignal: "hand.raised"
        case .ripWitness: "person.2"
        case .ripBreakers: "flag"
        case .floatFirst: "water.waves"
        case .lowHead: "eye"
        case .lastSight: "eye"
        case .overboardPoint: "hand.point.right"
        case .invertedHull: "sailboat"
        case .jacketFit: "person"
        case .sideWindow: "car"
        case .unevenIce: "snowflake"
        case .floeSignal: "hand.raised"
        case .petFromShore: "phone"
        case .tideGap: "water.waves"
        case .coastWarning: "water.waves"
        case .coastShaking: "figure.fall"
        case .coastAscent: "figure.hiking"
        case .coastDamage: "bolt.trianglebadge.exclamationmark"
        case .coastTimber: "hand.raised"
        case .coastVessel: "sailboat"
        case .coastDebris: "bolt.trianglebadge.exclamationmark"
        case .trailDistance: "figure.walk"
        case .trailContact: "phone"
        case .trailBearing: "map"
        case .trailDrop: "water.waves"
        case .trailWarmth: "tent"
        case .trailReply: "speaker.wave.2"
        case .trailReturn: "clock"
        case .signalReport: "list.bullet"
        case .signalDraft: "message"
        case .signalCadence: "flashlight.on.fill"
        case .signalDirection: "speaker.wave.3"
        case .signalClearing: "eye"
        case .signalPosition: "mappin"
        case .beaconSky: "antenna.radiowaves.left.and.right"
        case .childLandmark: "tree"
        case .lastKnownPoint: "clock"
        case .positionAndPin: "location"
        case .compareReception: "antenna.radiowaves.left.and.right"
        case .visibleBivouac: "tent"
        case .navigationKit: "backpack"
        case .routeOptions: "map"
        case .orientMap: "safari"
        case .slabEdge: "mountain.2"
        case .canyonExit: "water.waves"
        case .feetDownstream: "water.waves"
        case .bankObserver: "phone"
        case .checkApproach: "eye"
        case .stonePath: "mountain.2"
        case .snowRegroup: "snowflake"
        case .smokeExit: "flame"
        case .dryTerrace: "tent"
        case .shadePause: "sun.max"
        case .shadeLayers: "tshirt"
        case .rainBarrier: "cloud.rain"
        case .bearDistance: "pawprint"
        case .animalCorridor: "pawprint"
        case .waterChoice: "drop"
        case .campWash: "hands.sparkles"
        case .noseTransport: "car"
        case .noseContact: "hand.point.up"
        case .noseInterval: "clock"
        case .noseReview: "calendar"
        case .snakeDistance: "figure.walk"
        case .snakeUrgency: "phone"
        case .snakeSupport: "bed.double"
        case .snakeClasp: "lock.open"
        case .snakeRecall: "camera"
        case .tickAllergy: "cross.case"
        case .tickTips: "magnifyingglass"
        case .tickClean: "drop"
        case .tickHistory: "calendar"
        case .tickInspection: "figure.stand"
        case .tickCuff: "tshirt"
        case .searchPriority: "magnifyingglass"
        case .searchNoWait: "phone"
        case .searchTimes: "clock"
        case .searchAlert: "exclamationmark.triangle"
        case .searchThreshold: "door.left.hand.open"
        case .searchCompanion: "person.2"
        case .searchFolder: "folder"
        case .refugeExit: "figure.run"
        case .refugeSight: "eye.slash"
        case .refugeBarrier: "lock.shield"
        case .refugeListen: "ear"
        case .refugeReport: "map"
        case .refugeVisitors: "person.2"
        case .refugeHands: "hand.raised"
        case .refugeAid: "cross.case"
        case .refugeOutside: "house"
        case .refugePassage: "arrow.up.right"
        case .refugeWait: "lock"
        case .refugeLocation: "mappin.and.ellipse"
        case .refugeInspection: "magnifyingglass"
        case .refugeNoChase: "figure.stand"
        case .refugeAfter: "phone"
        case .refugeInjury: "cross.case"
        case .refugeRecall: "note.text"
        case .refugeIssuers: "creditcard"
        case .refugeShop: "storefront"
        case .refugeShout: "waveform"
        case .refugeWitnesses: "person.2"
        case .refugeFollowup: "rectangle.on.rectangle"
        case .quietRequest: "bubble.left"
        case .dailyRhythm: "clock"
        case .privateRecall: "brain"
        case .visibleHands: "hand.raised"
        case .publicDestination: "building.2"
        case .effectsCase: "suitcase"
        case .secondLine: "phone"
        case .policeLine: "shield"
        case .callNotes: "doc.on.doc"
        case .recordingNotice: "waveform"
        case .limitedCircle: "person.2"
        case .litStore: "storefront.fill"
        case .streetVoice: "phone.fill"
        case .onFootAlarm: "figure.walk"
        case .securedCar: "car.fill"
        case .sharedTraces: "desktopcomputer"
        case .rememberedContacts: "phone.fill"
        case .outsideKit: "doc.on.doc"
        case .privateDetails: "lock.fill"
        case .publicSquare: "person.3.fill"
        case .twoMeetingTimes: "clock.fill"
        case .ownReturn: "arrow.left.arrow.right"
        case .pourInView: "cup.and.saucer.fill"
        case .unblockedExit: "door.left.hand.open"
        case .leaveGlass: "person.2.fill"
        case .callBeside: "person.2"
        case .escortedReturn: "person.2.fill"
        case .vesselCover: "waterbottle.fill"
        case .leaveTogether: "figure.2"
        case .roomOpenings: "house.fill"
        case .childDestinations: "house.fill"
        case .restrictedLink: "person.3"
        case .supportChoices: "person.2"
        case .lateSymptoms: "calendar"
        case .listeningPause: "person.2"
        case .offerChoices: "person.2"
        case .supportRemains: "person.2"
        case .imageFingerprint: "doc.on.doc"
        case .otherDevice: "iphone"
        case .groundGradient: "bolt"
        case .reverseSupply: "arrow.left"
        case .wetPanel: "drop"
        case .exhaustPath: "wind"
        case .cableHeating: "cable.connector"
        case .swollenCell: "iphone"
        case .usableCharge: "battery.50"
        case .daylightArray: "sun.max"
        case .coolerSeal: "snowflake"
        case .quakeHazards: "house"
        case .wallFixing: "cabinet"
        case .shelfLatch: "lock"
        case .bedClear: "bed.double"
        case .sinkDrip: "spigot"
        case .snowVent: "wind.snow"
        case .sealedRoom: "door.left.hand.closed"
        case .pramCover: "stroller"
        case .clearPath: "figure.walk"
        case .emptyCot: "bed.double.fill"
        case .snowTailpipe: "car.rear"
        case .closedBridge: "road.lanes"
        case .hiddenWashout: "water.waves"
        case .behindBarrier: "car.side"
        case .mudflowValley: "mountain.2"
        case .threeRoutes: "arrow.triangle.branch"
        case .canDamage: "takeoutbag.and.cup.and.straw"
        case .probeCenter: "thermometer.medium"
        case .rawBelow: "refrigerator"
        case .shallowBoxes: "square.split.2x1"
        case .cupLevel: "cup.and.saucer"
        case .coolerPacks: "snowflake"
        case .wetInside: "drop"
        case .beltedCarrier: "car"
        case .upperWindow: "antenna.radiowaves.left.and.right"
        case .openSky: "dot.radiowaves.up.forward"
        case .toothCrown: "mouth"
        case .sealedPart: "cross.case"
        case .coldCloth: "bandage"
        case .dogTowels: "pawprint"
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
        case .adultCall: app.text("Call and check breathing", table: "Visualizations")
        case .adultStart: app.text("Start CPR", table: "Visualizations")
        case .adultBreaths: app.text("Rescue breaths", table: "Visualizations")
        case .adultBlocked: app.text("No chest rise", table: "Visualizations")
        case .adultDefibrillator: app.text("Bring the defibrillator", table: "Visualizations")
        case .adultPads: app.text("Pads on the chest", table: "Visualizations")
        case .adultClear: app.text("Nobody touches the person", table: "Visualizations")
        case .adultResume: app.text("Resume compressions at once", table: "Visualizations")
        case .adultUntil: app.text("When to stop CPR", table: "Visualizations")
        case .adultRecoil: app.text("Chest recoil", table: "Visualizations")
        case .recoveryBreathing: app.text("Airway and breathing", table: "Visualizations")
        case .recoveryArm: app.text("Near arm", table: "Visualizations")
        case .recoveryNeck: app.text("Still head and neck", table: "Visualizations")
        case .recoveryWatch: app.text("Watching the person", table: "Visualizations")
        case .recoveryCheek: app.text("Cheek and knee", table: "Visualizations")
        case .recoveryRoll: app.text("Side turn", table: "Visualizations")
        case .childResponse: app.text("Child response", table: "Visualizations")
        case .childCall: app.text("Emergency call for the child", table: "Visualizations")
        case .childAirway: app.text("Open the airway of a child", table: "Visualizations")
        case .infantAirway: app.text("Open the airway of an infant", table: "Visualizations")
        case .childCheck: app.text("Check the breathing of the child", table: "Visualizations")
        case .childBreaths: app.text("Rescue breaths for a child", table: "Visualizations")
        case .infantBreaths: app.text("Rescue breaths for an infant", table: "Visualizations")
        case .childObject: app.text("The chest does not rise", table: "Visualizations")
        case .childPalm: app.text("Hands on the chest of a child", table: "Visualizations")
        case .infantThumbs: app.text("Thumbs on the chest of an infant", table: "Visualizations")
        case .childDepth: app.text("Compressions for a child", table: "Visualizations")
        case .infantDepth: app.text("Compressions for an infant", table: "Visualizations")
        case .childCycle: app.text("Breaths and compressions", table: "Visualizations")
        case .childDefibrillator: app.text("A helper brings the defibrillator", table: "Visualizations")
        case .childMode: app.text("Child mode of the defibrillator", table: "Visualizations")
        case .childClear: app.text("Nobody touches the child", table: "Visualizations")
        case .childUntil: app.text("When to stop CPR", table: "Visualizations")
        case .childGasps: app.text("Gasps and signs of life", table: "Visualizations")
        case .childPads: app.text("Front and back", table: "Visualizations")
        case .infantSupport: app.text("Infant support", table: "Visualizations")
        case .infantBack: app.text("Between the shoulder blades", table: "Visualizations")
        case .infantTurn: app.text("Supported turn", table: "Visualizations")
        case .infantHold: app.text("In the adult’s arms", table: "Visualizations")
        case .bleedContact: app.text("Palm contact", table: "Visualizations")
        case .clothContact: app.text("Dressing", table: "Visualizations")
        case .clearWrist: app.text("Watch and ring", table: "Visualizations")
        case .legSupport: app.text("Leg support", table: "Visualizations")
        case .coughExchange: app.text("Cough and choking signs", table: "Visualizations")
        case .backSupport: app.text("Back blows for an adult", table: "Visualizations")
        case .childBlows: app.text("Back blows for a child", table: "Visualizations")
        case .abdominalGrip: app.text("Abdominal thrusts for an adult", table: "Visualizations")
        case .childThrusts: app.text("Abdominal thrusts for a child", table: "Visualizations")
        case .chestGrip: app.text("Chest thrusts", table: "Visualizations")
        case .chokingCycle: app.text("Blows and thrusts in turn", table: "Visualizations")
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
        case .mealAtRest: app.text("Water level", table: "Visualizations")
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
        case .stoveExit: app.text("Everybody goes outside", table: "Visualizations")
        case .fluePath: app.text("Smoke indoors", table: "Visualizations")
        case .coEscape: app.text("Carbon monoxide alarm", table: "Visualizations")
        case .cylinderRetreat: app.text("Gas leak", table: "Visualizations")
        case .chimneySparks: app.text("Chimney fire", table: "Visualizations")
        case .smokeRetreat: app.text("Smoke indoors", table: "Visualizations")
        case .cylinderHeat: app.text("Fire near a cylinder", table: "Visualizations")
        case .stairwellExit: app.text("Closed door", table: "Visualizations")
        case .detectorExit: app.text("Unknown alarm", table: "Visualizations")
        case .alarmCheck: app.text("Alarm button", table: "Visualizations")
        case .generatorExhaust: app.text("Generator outdoors", table: "Visualizations")
        case .boilerSoot: app.text("Soot", table: "Visualizations")
        case .uprightBottle: app.text("Upright cylinder", table: "Visualizations")
        case .winterFlue: app.text("Chimney brush", table: "Visualizations")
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
        case .stopDropRoll: app.text("Stop, drop and roll", table: "Visualizations")
        case .sealDoor: app.text("Seal the door gap", table: "Visualizations")
        case .windowSignal: app.text("Signal at a window", table: "Visualizations")
        case .panExit: app.text("Leave the pan in place", table: "Visualizations")
        case .ovenClosed: app.text("Closed oven door", table: "Visualizations")
        case .packExit: app.text("Move away from the battery", table: "Visualizations")
        case .vehicleExit: app.text("Away from the car and traffic", table: "Visualizations")
        case .recirculation: app.text("Air recirculation", table: "Visualizations")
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
        case .crashWarningLights: app.text("Hazard warning lights", table: "Visualizations")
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
        case .waterCircuits: app.text("Two water circuits", table: "Visualizations")
        case .separateWater: app.text("Separate containers", table: "Visualizations")
        case .washStation: app.text("Handwashing station", table: "Visualizations")
        case .linedBucket: app.text("Temporary toilet", table: "Visualizations")
        case .cleanBoundary: app.text("Clean and dirty areas", table: "Visualizations")
        case .shelterLayers: app.text("Wind and layers", table: "Visualizations")
        case .shelterDoor: app.text("Open entrance", table: "Visualizations")
        case .shelterRock: app.text("Tracks at the rock", table: "Visualizations")
        case .tarpRunoff: app.text("Rain on the fly", table: "Visualizations")
        case .snowTrench: app.text("Two snow sections", table: "Visualizations")
        case .shelterMarker: app.text("Outside the roof", table: "Visualizations")
        case .shelterWatch: app.text("Cold and coordination", table: "Visualizations")
        case .secondSlab: app.text("Above the debris", table: "Visualizations")
        case .snowSearchTeam: app.text("Signal and search", table: "Visualizations")
        case .shovelRamp: app.text("From downhill", table: "Visualizations")
        case .breathingAccess: app.text("First access", table: "Visualizations")
        case .snowInsulation: app.text("Insulation after rescue", table: "Visualizations")
        case .snowRunout: app.text("Below the steep slope", table: "Visualizations")
        case .partnerSnowKit: app.text("Each person’s kit", table: "Visualizations")
        case .slideDeparture: app.text("Leave the bag", table: "Visualizations")
        case .debrisAscent: app.text("Out of the flow path", table: "Visualizations")
        case .debrisBridge: app.text("Flow before the bridge", table: "Visualizations")
        case .bankWarning: app.text("Changes on the bank", table: "Visualizations")
        case .slideCall: app.text("Call from outside", table: "Visualizations")
        case .slideWitness: app.text("Point from outside", table: "Visualizations")
        case .slideDamage: app.text("Damage above and below", table: "Visualizations")
        case .thunderShelter: app.text("Shelter at thunder", table: "Visualizations")
        case .thunderRidge: app.text("Off the ridge", table: "Visualizations")
        case .thunderSeparation: app.text("Away from water and metal", table: "Visualizations")
        case .thunderBoat: app.text("When shore is out of reach", table: "Visualizations")
        case .thunderRoom: app.text("Inside during a storm", table: "Visualizations")
        case .urgentDrop: app.text("Vertical descent", table: "Visualizations")
        case .highArrival: app.text("Time since arrival", table: "Visualizations")
        case .contourRest: app.text("Rest at the same height", table: "Visualizations")
        case .descentTiming: app.text("When to descend", table: "Visualizations")
        case .overnightProfile: app.text("Sleeping heights", table: "Visualizations")
        case .coldGasp: app.text("Cold shock", table: "Visualizations")
        case .coldRecline: app.text("Back float", table: "Visualizations")
        case .coldSupport: app.text("After breathing settles", table: "Visualizations")
        case .coldLanding: app.text("Reachable shore", table: "Visualizations")
        case .coldHuddle: app.text("Waiting afloat", table: "Visualizations")
        case .coldShelter: app.text("After getting out", table: "Visualizations")
        case .coldVest: app.text("Before boarding", table: "Visualizations")
        case .iceBeacon: app.text("At the ice hole", table: "Visualizations")
        case .iceVoice: app.text("A voice from shore", table: "Visualizations")
        case .iceReach: app.text("A loose pole", table: "Visualizations")
        case .iceCast: app.text("Throw from shore", table: "Visualizations")
        case .iceWait: app.text("Support at the bank", table: "Visualizations")
        case .iceCollar: app.text("Air in the coat", table: "Visualizations")
        case .iceLip: app.text("Towards the tracks", table: "Visualizations")
        case .iceRoll: app.text("Low on the ice", table: "Visualizations")
        case .iceScull: app.text("If the exit fails", table: "Visualizations")
        case .iceAftercare: app.text("After rescue", table: "Visualizations")
        case .bankBeacon: app.text("Call from shore", table: "Visualizations")
        case .bankVoice: app.text("A voice from shore", table: "Visualizations")
        case .bankReach: app.text("A loose pole", table: "Visualizations")
        case .bankCast: app.text("Throw from shore", table: "Visualizations")
        case .bankWait: app.text("Support at the bank", table: "Visualizations")
        case .bankLayers: app.text("Covering the trunk", table: "Visualizations")
        case .riverStop: app.text("At the bank", table: "Visualizations")
        case .riverPace: app.text("Stick and walker", table: "Visualizations")
        case .riverBuckles: app.text("Two straps", table: "Visualizations")
        case .riverRehearsal: app.text("Practice on land", table: "Visualizations")
        case .riverPole: app.text("Three supports", table: "Visualizations")
        case .riverShuffle: app.text("Low steps", table: "Visualizations")
        case .riverDrift: app.text("Feet downstream", table: "Visualizations")
        case .riverDryLayers: app.text("Dry layers", table: "Visualizations")
        case .ripSurface: app.text("Surface drift", table: "Visualizations")
        case .ripFooting: app.text("Reach the bottom", table: "Visualizations")
        case .ripSignal: app.text("Signal from the water", table: "Visualizations")
        case .ripWitness: app.text("A witness on shore", table: "Visualizations")
        case .ripBreakers: app.text("Gap in the breakers", table: "Visualizations")
        case .floatFirst: app.text("Back float", table: "Visualizations")
        case .lowHead: app.text("Mouth at the waterline", table: "Visualizations")
        case .lastSight: app.text("Line of sight", table: "Visualizations")
        case .overboardPoint: app.text("Person overboard", table: "Visualizations")
        case .invertedHull: app.text("Capsized boat", table: "Visualizations")
        case .jacketFit: app.text("Life jacket fit", table: "Visualizations")
        case .sideWindow: app.text("Side window", table: "Visualizations")
        case .unevenIce: app.text("Uneven ice", table: "Visualizations")
        case .floeSignal: app.text("Drifting ice", table: "Visualizations")
        case .petFromShore: app.text("Pet in the water", table: "Visualizations")
        case .tideGap: app.text("Rising tide", table: "Visualizations")
        case .coastWarning: app.text("One warning", table: "Visualizations")
        case .coastShaking: app.text("During shaking", table: "Visualizations")
        case .coastAscent: app.text("Uphill and inland", table: "Visualizations")
        case .coastDamage: app.text("After damage", table: "Visualizations")
        case .coastTimber: app.text("A floating trunk", table: "Visualizations")
        case .coastVessel: app.text("Two starting points", table: "Visualizations")
        case .coastDebris: app.text("Below floodwater", table: "Visualizations")
        case .trailDistance: app.text("Gap to the trail", table: "Visualizations")
        case .trailContact: app.text("First part of a call", table: "Visualizations")
        case .trailBearing: app.text("Map and landmarks", table: "Visualizations")
        case .trailDrop: app.text("Beyond the bend", table: "Visualizations")
        case .trailWarmth: app.text("A dry layer", table: "Visualizations")
        case .trailReply: app.text("Reply across a clearing", table: "Visualizations")
        case .trailReturn: app.text("Return time", table: "Visualizations")
        case .signalReport: app.text("Before the call", table: "Visualizations")
        case .signalDraft: app.text("Emergency text draft", table: "Visualizations")
        case .signalCadence: app.text("Signal and pause", table: "Visualizations")
        case .signalDirection: app.text("After a reply", table: "Visualizations")
        case .signalClearing: app.text("Seen from above", table: "Visualizations")
        case .signalPosition: app.text("Reported position", table: "Visualizations")
        case .beaconSky: app.text("Beacon under open sky", table: "Visualizations")
        case .childLandmark: app.text("Tree as a landmark", table: "Visualizations")
        case .lastKnownPoint: app.text("Last known location", table: "Visualizations")
        case .positionAndPin: app.text("Position and destination", table: "Visualizations")
        case .compareReception: app.text("Two phones", table: "Visualizations")
        case .visibleBivouac: app.text("Shelter marker", table: "Visualizations")
        case .navigationKit: app.text("Map and headlamp", table: "Visualizations")
        case .routeOptions: app.text("Two routes", table: "Visualizations")
        case .orientMap: app.text("Needle and map north", table: "Visualizations")
        case .slabEdge: app.text("Edge of the avalanche", table: "Visualizations")
        case .canyonExit: app.text("Above the channel", table: "Visualizations")
        case .feetDownstream: app.text("Feet downstream", table: "Visualizations")
        case .bankObserver: app.text("Watch from the bank", table: "Visualizations")
        case .checkApproach: app.text("Danger on the approach", table: "Visualizations")
        case .stonePath: app.text("Rockfall path", table: "Visualizations")
        case .snowRegroup: app.text("Group in the snow", table: "Visualizations")
        case .smokeExit: app.text("Clear way out", table: "Visualizations")
        case .dryTerrace: app.text("Dry ground before dark", table: "Visualizations")
        case .shadePause: app.text("Rest in the shade", table: "Visualizations")
        case .shadeLayers: app.text("Extra layer", table: "Visualizations")
        case .rainBarrier: app.text("Rain and ground cover", table: "Visualizations")
        case .bearDistance: app.text("Distance from a bear", table: "Visualizations")
        case .animalCorridor: app.text("Open path for wildlife", table: "Visualizations")
        case .waterChoice: app.text("Water from the pack", table: "Visualizations")
        case .campWash: app.text("Hands before food", table: "Visualizations")
        case .noseTransport: app.text("Passenger seat", table: "Visualizations")
        case .noseContact: app.text("Above the nostrils", table: "Visualizations")
        case .noseInterval: app.text("After bleeding stops", table: "Visualizations")
        case .noseReview: app.text("Reasons for review", table: "Visualizations")
        case .snakeDistance: app.text("Increasing distance", table: "Visualizations")
        case .snakeUrgency: app.text("Suspected bite", table: "Visualizations")
        case .snakeSupport: app.text("Still limb", table: "Visualizations")
        case .snakeClasp: app.text("Loose clasp", table: "Visualizations")
        case .snakeRecall: app.text("Distant view", table: "Visualizations")
        case .tickAllergy: app.text("Allergy warning", table: "Visualizations")
        case .tickTips: app.text("Grip near the skin", table: "Visualizations")
        case .tickClean: app.text("Cleaning the site", table: "Visualizations")
        case .tickHistory: app.text("After a walk", table: "Visualizations")
        case .tickInspection: app.text("Clothes and skin", table: "Visualizations")
        case .tickCuff: app.text("Hem inside the sock", table: "Visualizations")
        case .searchPriority: app.text("First places to check", table: "Visualizations")
        case .searchNoWait: app.text("No waiting period", table: "Visualizations")
        case .searchTimes: app.text("Two separate times", table: "Visualizations")
        case .searchAlert: app.text("Urgent details", table: "Visualizations")
        case .searchThreshold: app.text("Room during a search", table: "Visualizations")
        case .searchCompanion: app.text("Search after the call", table: "Visualizations")
        case .searchFolder: app.text("Police folder", table: "Visualizations")
        case .refugeExit: app.text("Clear way out", table: "Visualizations")
        case .refugeSight: app.text("Line of sight", table: "Visualizations")
        case .refugeBarrier: app.text("Behind the door", table: "Visualizations")
        case .refugeListen: app.text("Listening on a call", table: "Visualizations")
        case .refugeReport: app.text("Last direction", table: "Visualizations")
        case .refugeVisitors: app.text("Before entry", table: "Visualizations")
        case .refugeHands: app.text("Both hands visible", table: "Visualizations")
        case .refugeAid: app.text("Before first aid", table: "Visualizations")
        case .refugeOutside: app.text("Outside the house", table: "Visualizations")
        case .refugePassage: app.text("Separate paths", table: "Visualizations")
        case .refugeWait: app.text("Waiting inside", table: "Visualizations")
        case .refugeLocation: app.text("Two locations", table: "Visualizations")
        case .refugeInspection: app.text("After inspection", table: "Visualizations")
        case .refugeNoChase: app.text("No pursuit", table: "Visualizations")
        case .refugeAfter: app.text("After a robbery", table: "Visualizations")
        case .refugeInjury: app.text("Help after injury", table: "Visualizations")
        case .refugeRecall: app.text("Time and direction", table: "Visualizations")
        case .refugeIssuers: app.text("Who to notify", table: "Visualizations")
        case .refugeShop: app.text("An open shop", table: "Visualizations")
        case .refugeShout: app.text("Repeated calls for help", table: "Visualizations")
        case .refugeWitnesses: app.text("Witnesses nearby", table: "Visualizations")
        case .refugeFollowup: app.text("Two care cards", table: "Visualizations")
        case .quietRequest: app.text("Before moving", table: "Visualizations")
        case .dailyRhythm: app.text("Daily routine", table: "Visualizations")
        case .privateRecall: app.text("Details in memory", table: "Visualizations")
        case .visibleHands: app.text("Hands in view", table: "Visualizations")
        case .publicDestination: app.text("After release", table: "Visualizations")
        case .effectsCase: app.text("Belongings", table: "Visualizations")
        case .secondLine: app.text("Independent check", table: "Visualizations")
        case .policeLine: app.text("Police contact", table: "Visualizations")
        case .callNotes: app.text("Call notes", table: "Visualizations")
        case .recordingNotice: app.text("Recording notice", table: "Visualizations")
        case .limitedCircle: app.text("Limited circle", table: "Visualizations")
        case .litStore: app.text("Lit shop", table: "Visualizations")
        case .streetVoice: app.text("Call and voice", table: "Visualizations")
        case .onFootAlarm: app.text("On foot", table: "Visualizations")
        case .securedCar: app.text("Windows and locks", table: "Visualizations")
        case .sharedTraces: app.text("Device traces", table: "Visualizations")
        case .rememberedContacts: app.text("Numbers by heart", table: "Visualizations")
        case .outsideKit: app.text("Outside the home", table: "Visualizations")
        case .privateDetails: app.text("Private details", table: "Visualizations")
        case .publicSquare: app.text("Public square", table: "Visualizations")
        case .twoMeetingTimes: app.text("Two times", table: "Visualizations")
        case .ownReturn: app.text("Both ways", table: "Visualizations")
        case .pourInView: app.text("Drink in view", table: "Visualizations")
        case .unblockedExit: app.text("Direct exit", table: "Visualizations")
        case .leaveGlass: app.text("Glass left in place", table: "Visualizations")
        case .callBeside: app.text("Call from beside", table: "Visualizations")
        case .escortedReturn: app.text("Going together", table: "Visualizations")
        case .vesselCover: app.text("Cover on the rim", table: "Visualizations")
        case .leaveTogether: app.text("Leave together", table: "Visualizations")
        case .roomOpenings: app.text("Ground floor", table: "Visualizations")
        case .childDestinations: app.text("Children’s route", table: "Visualizations")
        case .restrictedLink: app.text("Isolation", table: "Visualizations")
        case .supportChoices: app.text("Sources of support", table: "Visualizations")
        case .lateSymptoms: app.text("Delayed symptoms", table: "Visualizations")
        case .listeningPause: app.text("Room to answer", table: "Visualizations")
        case .offerChoices: app.text("Specific offers", table: "Visualizations")
        case .supportRemains: app.text("Staying in touch", table: "Visualizations")
        case .imageFingerprint: app.text("Digital fingerprint", table: "Visualizations")
        case .otherDevice: app.text("Another phone", table: "Visualizations")
        case .groundGradient: app.text("Step voltage", table: "Visualizations")
        case .reverseSupply: app.text("Backfeed", table: "Visualizations")
        case .wetPanel: app.text("Flooded approach", table: "Visualizations")
        case .exhaustPath: app.text("Exhaust direction", table: "Visualizations")
        case .cableHeating: app.text("Cable reel", table: "Visualizations")
        case .swollenCell: app.text("Swollen cell", table: "Visualizations")
        case .usableCharge: app.text("Battery reserve", table: "Visualizations")
        case .daylightArray: app.text("Solar panels", table: "Visualizations")
        case .coolerSeal: app.text("Fridge door", table: "Visualizations")
        case .quakeHazards: app.text("Places to avoid indoors", table: "Visualizations")
        case .wallFixing: app.text("Cupboard fixed to the wall", table: "Visualizations")
        case .shelfLatch: app.text("Latch and low shelf", table: "Visualizations")
        case .bedClear: app.text("Bed away from the window", table: "Visualizations")
        case .sinkDrip: app.text("Tap and pipe in the cold", table: "Visualizations")
        case .snowVent: app.text("Snow and the gas vent", table: "Visualizations")
        case .sealedRoom: app.text("Sealed room", table: "Visualizations")
        case .pramCover: app.text("Covered pram", table: "Visualizations")
        case .clearPath: app.text("Clear path to the door", table: "Visualizations")
        case .emptyCot: app.text("Empty cot", table: "Visualizations")
        case .snowTailpipe: app.text("Snow on the tailpipe", table: "Visualizations")
        case .closedBridge: app.text("Closed bridge", table: "Visualizations")
        case .hiddenWashout: app.text("Hole under the water", table: "Visualizations")
        case .behindBarrier: app.text("Waiting behind the barrier", table: "Visualizations")
        case .mudflowValley: app.text("Mudflow in the valley", table: "Visualizations")
        case .threeRoutes: app.text("Three routes", table: "Visualizations")
        case .canDamage: app.text("Hidden can damage", table: "Visualizations")
        case .probeCenter: app.text("Thermometer in meat", table: "Visualizations")
        case .rawBelow: app.text("Raw food on the bottom shelf", table: "Visualizations")
        case .shallowBoxes: app.text("Leftovers in shallow containers", table: "Visualizations")
        case .cupLevel: app.text("Milk level in a small cup", table: "Visualizations")
        case .coolerPacks: app.text("Milk in a cooler", table: "Visualizations")
        case .wetInside: app.text("Wet inside surfaces", table: "Visualizations")
        case .beltedCarrier: app.text("Pet carrier on a car seat", table: "Visualizations")
        case .upperWindow: app.text("Radio at an upper window", table: "Visualizations")
        case .openSky: app.text("Open sky for a satellite", table: "Visualizations")
        case .toothCrown: app.text("Permanent tooth", table: "Visualizations")
        case .sealedPart: app.text("Sealed container in ice", table: "Visualizations")
        case .coldCloth: app.text("Cloth under a cold pack", table: "Visualizations")
        case .dogTowels: app.text("Wet towels on a dog", table: "Visualizations")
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
        case .height: app.text("This example takes no measurements.", table: "Visualizations")
        case .flashlight: app.text("The lens, reflector, battery and cap move apart.", table: "Visualizations")
        case .compass: app.text("This example does not use the compass sensor.", table: "Visualizations")
        case .meeting: app.text("This square is an example, not a real place.", table: "Visualizations")
        case .checkInTime: app.text("The plan has three entries: a time, a time zone and a contact.", table: "Visualizations")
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
        case .adultResponse: app.text("In a safe place, the helper gently shakes the shoulders of the adult and asks loudly.", table: "Visualizations")
        case .adultCall: app.text("The helper calls, turns on the speaker and checks the breathing.", table: "Visualizations")
        case .adultStart: app.text("The breathing is not normal. The helper starts CPR.", table: "Visualizations")
        case .adultBreaths: app.text("Two breaths between two sets of compressions.", table: "Visualizations")
        case .adultBlocked: app.text("Neither breath raises the chest. The helper starts compressions again at once.", table: "Visualizations")
        case .adultDefibrillator: app.text("One helper continues CPR. The other one brings and opens the defibrillator.", table: "Visualizations")
        case .adultPads: app.text("One pad goes below the right collarbone, the other one on the left side.", table: "Visualizations")
        case .adultClear: app.text("Both helpers move away from the person before the shock.", table: "Visualizations")
        case .adultResume: app.text("After a shock, or if the AED says that no shock is needed, the helper starts compressions again at once.", table: "Visualizations")
        case .adultUntil: app.text("The helper continues CPR until professionals take over, or the person responds or breathes normally.", table: "Visualizations")
        case .adultHeel: app.text("The heels of the hands meet on the lower half of the breastbone. The fingers interlock.", table: "Visualizations")
        case .adultRecoil: app.text("The chest rises completely after each compression. The hands do not lean on it.", table: "Visualizations")
        case .recoveryBreathing: app.text("The helper opens the airway, watches the chest, listens and feels for the breath.", table: "Visualizations")
        case .recoveryArm:
            app.text("Adult with no response, normal breathing and no injury.", table: "Visualizations")
                + " " + app.text("The helper straightens the legs, puts the glasses and an object from the pocket aside and moves the near arm.", table: "Visualizations")
        case .recoveryCheek:
            app.text("Adult with no response, normal breathing and no injury.", table: "Visualizations")
                + " " + app.text("The back of the hand stays at the cheek while the far knee rises.", table: "Visualizations")
        case .recoveryRoll:
            app.text("Adult with no response, normal breathing and no injury.", table: "Visualizations")
                + " " + app.text("The adult rolls towards the helper. The hand stays at the cheek.", table: "Visualizations")
        case .recoveryNeck: app.text("The helper kneels behind the head of an injured person and holds the head and neck.", table: "Visualizations")
        case .recoveryWatch: app.text("The person lies on the side. The helper watches the chest and checks the response.", table: "Visualizations")
        case .childResponse: app.text("In a safe place, the helper speaks to the child, touches the child gently and watches for a response.", table: "Visualizations")
        case .childCall: app.text("The helper calls the emergency number, turns on the speaker and stays with the child.", table: "Visualizations")
        case .childAirway: app.text("The helper tilts the head of a child and lifts the chin with the fingertips on the bone.", table: "Visualizations")
        case .infantAirway: app.text("The helper tilts the head of an infant only slightly, until it is in line with the neck.", table: "Visualizations")
        case .childCheck: app.text("For no more than 10 seconds, the helper looks, listens and feels for breathing.", table: "Visualizations")
        case .childBreaths: app.text("The helper closes the nose of the child, gives 5 rescue breaths and watches the chest.", table: "Visualizations")
        case .infantBreaths: app.text("The helper covers the mouth and the nose of the infant, gives 5 rescue breaths and watches the chest.", table: "Visualizations")
        case .childObject: app.text("The helper removes a visible object that is easy to take out, corrects the position of the head and blows again.", table: "Visualizations")
        case .childPalm: app.text("The helper presses on the chest of a child with one hand, then with both hands.", table: "Visualizations")
        case .infantThumbs: app.text("The hands of the helper are around the chest of the infant. Both thumbs press on the breastbone.", table: "Visualizations")
        case .childDepth: app.text("The helper presses the chest of a child down about 5 cm and lets it rise completely.", table: "Visualizations")
        case .infantDepth: app.text("Both thumbs press the chest of an infant down about 4 cm and let it rise completely.", table: "Visualizations")
        case .childCycle: app.text("The helper gives 2 rescue breaths between series of compressions.", table: "Visualizations")
        case .childDefibrillator: app.text("One helper continues CPR. The other makes sure that help is called and brings a defibrillator.", table: "Visualizations")
        case .childMode: app.text("The second helper turns on the device and selects the mode for the weight of the child.", table: "Visualizations")
        case .childClear: app.text("Both helpers move away from the child before the shock. Then the compressions start again.", table: "Visualizations")
        case .childUntil: app.text("Continue CPR until professionals take over or the child shows clear signs of life.", table: "Visualizations")
        case .childGasps: app.text("Gasps or irregular breaths alone are not signs of life. Continue CPR.", table: "Visualizations")
        case .childPads: app.text("This example uses adult-size pads on a child in the lower weight group in the guide. Both views show the same child.", table: "Visualizations")
        case .infantSupport: app.text("Ineffective or absent cough. The adult’s thigh supports the forearm. The hand supports the infant’s head.", table: "Visualizations")
        case .infantBack: app.text("Infant with no effective cough. The hand shows the contact point only. No blow is simulated.", table: "Visualizations")
        case .infantTurn: app.text("If back blows did not help the conscious infant. The model shows support and hand placement only.", table: "Visualizations")
        case .infantHold: app.text("The infant is unresponsive but breathing normally. The adult watches the chest while supporting the head.", table: "Visualizations")
        case .bleedContact: app.text("The palm covers the marker on the forearm. The model does not show whether bleeding stops.", table: "Visualizations")
        case .clothContact: app.text("A clean dressing covers the wound. The hand presses beside the wound, not on the bone.", table: "Visualizations")
        case .clearWrist: app.text("The strap opens and the ring slides clear. The wrist stays on the support.", table: "Visualizations")
        case .legSupport: app.text("Rolled blankets move in from both sides. The knee and ankle stay still.", table: "Visualizations")
        case .coughExchange: app.text("The person holds the throat. The helper asks, lets a strong cough continue and stays near.", table: "Visualizations")
        case .backSupport: app.text("The helper supports the chest, leans the person far forward and strikes between the shoulder blades.", table: "Visualizations")
        case .childBlows: app.text("The helper kneels, supports the chest of the child, leans the child far forward and strikes between the shoulder blades.", table: "Visualizations")
        case .abdominalGrip: app.text("The helper stands behind, holds the fist above the navel and pulls in and up.", table: "Visualizations")
        case .childThrusts: app.text("The helper kneels behind the child, holds the fist above the navel and pulls in and up.", table: "Visualizations")
        case .chestGrip: app.text("For a pregnant or obese person. The fist is on the middle of the breastbone and moves straight back. The model does not show pregnancy or obesity.", table: "Visualizations")
        case .chokingCycle: app.text("The helper gives up to 5 back blows, goes behind the person and gives up to 5 abdominal thrusts.", table: "Visualizations")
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
        case .watchPan: app.text("The child stays away from the stove. When smoke appears, the burner goes off.", table: "Visualizations")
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
        case .landingShuffle: app.text("Both soles stay on the ground. One foot slides until its heel is level with the toe of the other.", table: "Visualizations")
        case .restAfterFall: app.text("The focus moves along the body. The person stays on the floor.", table: "Visualizations")
        case .rollToSupport: app.text("Only if uninjured and able to rise. The person rolls onto one side and moves on hands and knees to a fixed support.", table: "Visualizations")
        case .riseToSeat: app.text("Only if uninjured and able to rise. One foot takes the load, then the seat supports the pelvis.", table: "Visualizations")
        case .hipLandmarks: app.text("The markers distinguish two areas after a fall. The legs stay on the floor.", table: "Visualizations")
        case .supportedRest: app.text("The back stays supported. Compare bent knees on the floor with the chair position.", table: "Visualizations")
        case .cabinMobility: app.text("The arms bend first, then the legs move. The pelvis stays on the seat.", table: "Visualizations")
        case .mealAtRest: app.text("The water level drops with each sip. The pauses and amounts are illustrative.", table: "Visualizations")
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
        case .infantScalp: app.text("The outline shows an example of swelling on an infant’s head.", table: "Visualizations")
        case .infantTone: app.text("The infant’s arms relax. The head stays supported.", table: "Visualizations")
        case .childEyeContour: app.text("The outline shows how the eyes can appear sunken.", table: "Visualizations")
        case .childBreathing: app.text("The chest moves while the child’s back stays supported.", table: "Visualizations")
        case .feverLayers: app.text("The child rests on the bed. The sponge and extra covers stay to one side.", table: "Visualizations")
        case .spongeWash: app.text("Boil water notice. A damp sponge touches the infant’s hand, away from the mouth.", table: "Visualizations")
        case .eyewearAside: app.text("The glasses stay aside while both hands turn under the tap.", table: "Visualizations")
        case .eyeFlow: app.text("The stream reaches the eye before the guide symbol appears.", table: "Visualizations")
        case .openEye: app.text("The lids stay apart while water passes over the eye.", table: "Visualizations")
        case .dustRinse: app.text("Dust only. Clean fingers hold the lids open during the rinse. Nothing rubs the eye.", table: "Visualizations")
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
        case .doorBackCheck: app.text("The back of the hand touches the door and its handle. Compare smoke around the closed door with smoke behind it.", table: "Visualizations")
        case .linerChange: app.text("The inner bag is tied before it is lifted. A new one goes in its place.", table: "Visualizations")
        case .floodTin: app.text("For an intact all-metal factory can, the record comes first. Two more steps follow cleaning.", table: "Visualizations")
        case .tinBeforeHeat: app.text("Clean the lid with safe water before opening the can. Keep the heat off.", table: "Visualizations")
        case .storedWater: app.text("The container tips to pour. In both examples the fingers stay above the water.", table: "Visualizations")
        case .wristDrops: app.text("The bottle tilts above the wrist. The drops do not show the temperature.", table: "Visualizations")
        case .stingClear: app.text("The finger moves sideways if the sting is accessible. The skin stays still.", table: "Visualizations")
        case .bitePressure: app.text("Heavy bleeding. The palm presses a clean cloth against the marked bite.", table: "Visualizations")
        case .biteWash: app.text("No heavy bleeding. Water and soap pass over the mark as the forearm turns.", table: "Visualizations")
        case .biteDressing: app.text("After washing, the drying pad lifts away. A clean dressing covers the same spot.", table: "Visualizations")
        case .filmEdges: app.text("The thermal burn has cooled. If film is available, it lies loosely on top.", table: "Visualizations")
        case .waterproofPatch: app.text("The waterproof plaster follows the wash with soap and clean water.", table: "Visualizations")
        case .powderAway: app.text("The glove moves the fabric and dry particles away before the rinse.", table: "Visualizations")
        case .chemicalCall: app.text("Dry particles come off the skin before rinsing. In the eye example, rinsing starts immediately.", table: "Visualizations")
        case .protectEye: app.text("The object stays in place. The hand withdraws without touching the eye. The phone represents urgent help.", table: "Visualizations")
        case .freeFinger: app.text("Indoors in warmth, the hand rests on a support. A loose ring or mitten slides off without pulling the arm.", table: "Visualizations")
        case .waterCheck: app.text("Help is distant and there is no risk of refreezing. The unaffected hand checks first. The other stays clear of hot water.", table: "Visualizations")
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
        case .airIntakes: app.text("The window and door close and the outside air fan stops. The flue damper closes only after the fire is out and the embers are cold.", table: "Visualizations")
        case .floodFloors: app.text("An evacuation order takes priority. As water rises, the marker follows the stairs to the highest floor. The enclosed attic stays separate.", table: "Visualizations")
        case .probeLine: app.text("The transceiver moves downhill from the flag. The cutaway shows probe depth in a single example. This is not search training.", table: "Visualizations")
        case .ripEscape: app.text("If able to swim and breathe calmly, swim parallel to shore until free, then diagonally towards shore. If tired, float and signal.", table: "Visualizations")
        case .snowBed: app.text("The cutaway shows a layer of evergreen branches or leaves between the closed coat and the snow. It gives no temperature or thickness limit.", table: "Visualizations")
        case .waveSeries: app.text("In this example the second wave reaches farther inland. The return barrier stays closed until officials permit return. The model gives no forecast.", table: "Visualizations")
        case .tickLift: app.text("US and UK method. The tips close near the skin. The tick rises with them. Its body keeps the same width.", table: "Visualizations")
        case .forwardSeat: app.text("The seated person leans forward with the head inclined and mouth open. Both feet stay on the floor.", table: "Visualizations")
        case .roomSurvey: app.text("After the call to the police, the lines show two examples only. Look under the bed and inside the cupboard. The belongings stay in place.", table: "Visualizations")
        case .insideLatch: app.text("A room prepared in advance. The door closes before the bolt slides into the frame. A phone, torch, first aid kit and water stay inside.", table: "Visualizations")
        case .shopOrPasserby: app.text("The marker leads into an open shop or to a passerby. Both paths avoid the narrow phone box.", table: "Visualizations")
        case .bookedTaxi: app.text("Shapes stand for the car details in the booking and on the taxi. Compare them before getting in. They cannot confirm a licence.", table: "Visualizations")
        case .paperBag: app.text("When the person changes clothes, the unwashed shirt goes into a paper bag. Other items stay in place.", table: "Visualizations")
        case .campDaylight: app.text("The tent rises after the ground check, while the sun is still up.", table: "Visualizations")
        case .creekRise: app.text("The island floods. Water can rise above the driftwood.", table: "Visualizations")
        case .deadLimb: app.text("The lines connect dead wood to the ground below.", table: "Visualizations")
        case .fallPaths: app.text("The example paths end below the cliff and snow slope.", table: "Visualizations")
        case .ridgeExposure: app.text("The ridge and the ground by the lone tree stay empty in a storm.", table: "Visualizations")
        case .tentAspect: app.text("The entrance faces away from the wind. The pillow marks the uphill end.", table: "Visualizations")
        case .sparkGap: app.text("The tent stands apart from the fire and cooking area. The sketch has no scale.", table: "Visualizations")
        case .bearSpacing: app.text("Both distances start at the tent. The guide gives one minimum for both.", table: "Visualizations")
        case .fireVeto: app.text("Both examples leave the ground intact and the matches unused.", table: "Visualizations")
        case .coveredAir: app.text("No fire inside. Clear air cannot rule out carbon monoxide.", table: "Visualizations")
        case .fireClearance: app.text("The vertical guide spans three flame heights. The side gap is separate.", table: "Visualizations")
        case .clearRing: app.text("The clear strip starts at the rim of the pit. Only the second example shows permitted digging.", table: "Visualizations")
        case .toolsFirst: app.text("Both tools arrive before the flame. The adult stays beside the pit.", table: "Visualizations")
        case .woodLayers: app.text("Fine tinder reaches the centre before the sticks and larger pieces.", table: "Visualizations")
        case .flameLimits: app.text("Two guides frame the fire. Discarded items stay apart.", table: "Visualizations")
        case .brushAlarm: app.text("Everyone moves away from the fire first. Then the call symbol appears. No call is made.", table: "Visualizations")
        case .fireToWater: app.text("The pack stays in place. The water and shovel move to the pit.", table: "Visualizations")
        case .lastHeat: app.text("The flame and smoke fade. The heat symbol remains above the ash.", table: "Visualizations")
        case .buriedGlow: app.text("The section shows an ember beneath a wet surface.", table: "Visualizations")
        case .scrapeLogs: app.text("The blade stirs the wet ash and scrapes embers off the wood.", table: "Visualizations")
        case .pourAgain: app.text("Heat can remain after stirring. The example sets no number of repeats.", table: "Visualizations")
        case .ashHover: app.text("The back of the hand stays clear of the ash. The model cannot sense heat.", table: "Visualizations")
        case .rimAlarm: app.text("The fire crosses the rim or throws embers. People move away before the call symbol appears.", table: "Visualizations")
        case .tentExit: app.text("Both people move into the open air.", table: "Visualizations")
        case .passengerHelp: app.text("Someone else takes the wheel in this example.", table: "Visualizations")
        case .tentFlap: app.text("The flap opens. Portable appliances stay outside.", table: "Visualizations")
        case .coolingGrill: app.text("The grill stays outside. Gas can still escape for hours.", table: "Visualizations")
        case .levelCooksite: app.text("The line measures the gap between the tent and the caravan.", table: "Visualizations")
        case .outsideCylinder: app.text("The gas supply closes before the cylinder moves.", table: "Visualizations")
        case .cabinAlarm: app.text("The arcs represent a sound after the test button goes in.", table: "Visualizations")
        case .stoveExit: app.text("Both people leave and call from outside. The alarm or the symptoms are enough.", table: "Visualizations")
        case .fluePath: app.text("Both people move away before the call.", table: "Visualizations")
        case .coEscape: app.text("Both people move away before the call.", table: "Visualizations")
        case .cylinderRetreat: app.text("Both people move away before the call.", table: "Visualizations")
        case .chimneySparks: app.text("Both people move away before the call.", table: "Visualizations")
        case .smokeRetreat: app.text("Both people move away before the call.", table: "Visualizations")
        case .cylinderHeat: app.text("Both people move away before the call.", table: "Visualizations")
        case .stairwellExit: app.text("Both people move away before the call.", table: "Visualizations")
        case .detectorExit: app.text("Both people move away before the call.", table: "Visualizations")
        case .alarmCheck: app.text("The test button moves.", table: "Visualizations")
        case .generatorExhaust: app.text("The arrow points away from the house.", table: "Visualizations")
        case .boilerSoot: app.text("The marker points to soot.", table: "Visualizations")
        case .uprightBottle: app.text("The strap holds the cylinder upright.", table: "Visualizations")
        case .winterFlue: app.text("A professional cleans the cold flue.", table: "Visualizations")
        case .stoveSurvey: app.text("A detector in each room and a separate chimney inspection.", table: "Visualizations")
        case .stoveGap: app.text("The gap starts at the outer face of the stove.", table: "Visualizations")
        case .stoveStarters: app.text("Dry sticks or newspaper move through the stove opening.", table: "Visualizations")
        case .fuelBasket: app.text("Only the dry split logs go in the basket. Appearance alone cannot show dryness.", table: "Visualizations")
        case .stoveService: app.text("The door opens for the log and closes behind it.", table: "Visualizations")
        case .ashLid: app.text("Ash enters the metal container before the lid meets the rim.", table: "Visualizations")
        case .wildfireLeave: app.text("Both departures start at once, even with the bag out of reach.", table: "Visualizations")
        case .wildfireLights: app.text("The caller stays in the closed building and gives the exact location. Lights mark the house.", table: "Visualizations")
        case .smokeRoom: app.text("An air cleaner runs in the closed room. An evacuation order means leave now.", table: "Visualizations")
        case .shelterBulletin: app.text("The cable connects independently of the shelter notice.", table: "Visualizations")
        case .clearLot: app.text("The marks start at the wall. The hose unwinds from the reel and reaches all four corners.", table: "Visualizations")
        case .wildfireDrill: app.text("Both practice routes lead the household and pet to one place.", table: "Visualizations")
        case .buriedHeat: app.text("Heat can remain below the surface even after permission to return.", table: "Visualizations")
        case .wetRubble: app.text("A damp cloth wipes a light layer of cold ash from a hard surface.", table: "Visualizations")
        case .stopDropRoll: app.text("The person stops, covers the face, lies down and rolls until the flames go out.", table: "Visualizations")
        case .sealDoor: app.text("The door closes before the towel covers the gap at the bottom.", table: "Visualizations")
        case .windowSignal: app.text("The light moves behind the closed window to signal for help.", table: "Visualizations")
        case .panExit: app.text("The person leaves. The burning pan stays on the stove. Do not add water.", table: "Visualizations")
        case .ovenClosed: app.text("The person leaves with the oven door still closed.", table: "Visualizations")
        case .packExit: app.text("The person leaves without touching or carrying the burning battery.", table: "Visualizations")
        case .vehicleExit: app.text("After getting out, both people move away from the car and traffic. Distances are not to scale.", table: "Visualizations")
        case .recirculation: app.text("The outside air intake closes. Indoor air circulates inside the room.", table: "Visualizations")
        case .spillExit: app.text("The family and pet leave without crossing the beads.", table: "Visualizations")
        case .spreadBlocks: app.text("Bars mark four things to avoid. The beads stay still.", table: "Visualizations")
        case .shardWrap: app.text("Gloved hands fold the paper around the glass before it enters the bag.", table: "Visualizations")
        case .beadLift: app.text("The larger beads go onto damp paper. Tape lifts the smaller ones.", table: "Visualizations")
        case .absorbentPatch: app.text("Only the affected carpet patch moves. The curtain comes away whole.", table: "Visualizations")
        case .wasteLayers: app.text("The closed bag and used gloves go into a second bag before labelling.", table: "Visualizations")
        case .airAfterSpill: app.text("The window stays open for at least 24 hours. The child and pet stay outside the room.", table: "Visualizations")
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
        case .reportWire: app.text("The person stays more than 10 metres from the fallen wire. Each mark is one metre. The phone only illustrates a report.", table: "Visualizations")
        case .stormKit: app.text("The outdoor chair moves inside while the phone charges and supplies come together.", table: "Visualizations")
        case .wetEquipment: app.text("Wet equipment or standing in water rules out touching the equipment.", table: "Visualizations")
        case .crashPerimeter: app.text("The marker stops short of the vehicles when there is a fire.", table: "Visualizations")
        case .crashWarningLights: app.text("The switch is safely within reach in your stopped car. Both sides flash together. Other drivers may not stop.", table: "Visualizations")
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
        case .waterCircuits: app.text("Follow one pipe to the tap and the other to the radiator.", table: "Visualizations")
        case .separateWater: app.text("The crossed cup marks water that is not for drinking.", table: "Visualizations")
        case .washStation: app.text("The bucket catches used water below the tap.", table: "Visualizations")
        case .linedBucket: app.text("Two bags fit inside the bucket under the seat.", table: "Visualizations")
        case .cleanBoundary: app.text("The barrier separates used boots from clean clothes.", table: "Visualizations")
        case .shelterLayers: app.text("Compare the lee of a rock with extra layers at the same spot.", table: "Visualizations")
        case .shelterDoor: app.text("The entrance opens. The unlit stove and grill stay outside.", table: "Visualizations")
        case .shelterRock: app.text("Tracks lead to the cave. In a storm no natural shelter is safe.", table: "Visualizations")
        case .tarpRunoff: app.text("Drops run down the outer face and fall past the edge of the dry mat.", table: "Visualizations")
        case .snowTrench: app.text("Compare the trench around the trunk with the hollow under a snow-covered branch.", table: "Visualizations")
        case .shelterMarker: app.text("The roof hides the person from above. The bright marker stays visible.", table: "Visualizations")
        case .shelterWatch: app.text("A companion notices shivering or a cup slipping from a hand.", table: "Visualizations")
        case .secondSlab: app.text("A second slide blocks the approach.", table: "Visualizations")
        case .snowSearchTeam: app.text("A spare helper calls away from the searchers. Distances are not to scale.", table: "Visualizations")
        case .shovelRamp: app.text("Snow moves to the sides first, then downhill.", table: "Visualizations")
        case .breathingAccess: app.text("The breathing check starts as soon as the face is clear.", table: "Visualizations")
        case .snowInsulation: app.text("Dry layers cover the body, neck and head, leaving the face clear.", table: "Visualizations")
        case .snowRunout: app.text("The slab fractures and runs beyond the foot of the slope.", table: "Visualizations")
        case .partnerSnowKit: app.text("Each set includes a transmitting beacon, a probe and a shovel.", table: "Visualizations")
        case .slideDeparture: app.text("The exit is still safe. The person leaves the bag behind.", table: "Visualizations")
        case .debrisAscent: app.text("The person climbs the bank as debris flows downhill.", table: "Visualizations")
        case .debrisBridge: app.text("The car stays back while the flow approaches the dry bridge.", table: "Visualizations")
        case .bankWarning: app.text("The person leaves as the ground cracks and a tree tilts.", table: "Visualizations")
        case .slideCall: app.text("The call and the warning to neighbours follow the exit.", table: "Visualizations")
        case .slideWitness: app.text("The witness points out the site without entering the debris.", table: "Visualizations")
        case .slideDamage: app.text("The section reveals a broken pipe, a torn wire and a split road.", table: "Visualizations")
        case .thunderShelter: app.text("The route leads past the exposed tent into a building or a car.", table: "Visualizations")
        case .thunderRidge: app.text("The route continues past the lower trees, still exposed.", table: "Visualizations")
        case .thunderSeparation: app.text("The group spreads out away from the shore and the fence.", table: "Visualizations")
        case .thunderBoat: app.text("In the small open boat the person drops anchor and crouches low.", table: "Visualizations")
        case .thunderRoom: app.text("The person moves away from the window, wires and plumbing.", table: "Visualizations")
        case .urgentDrop: app.text("The bracket shows the drop in altitude, not the distance walked.", table: "Visualizations")
        case .highArrival: app.text("The clock starts on arrival at altitude.", table: "Visualizations")
        case .contourRest: app.text("The companions stay together at camp below the higher trail.", table: "Visualizations")
        case .descentTiming: app.text("Worsening symptoms trigger descent without waiting a day, if possible.", table: "Visualizations")
        case .overnightProfile: app.text("Tents at the same height show a pause in the ascent.", table: "Visualizations")
        case .coldGasp: app.text("The person floats on their back as breathing settles.", table: "Visualizations")
        case .coldRecline: app.text("The hips rise as the arms and legs spread.", table: "Visualizations")
        case .coldSupport: app.text("The person takes hold of a float or calls for help.", table: "Visualizations")
        case .coldLanding: app.text("With calm breathing, the person swims only if safety is within reach.", table: "Visualizations")
        case .coldHuddle: app.text("In a life jacket, the knees draw up together and the arms press against the sides.", table: "Visualizations")
        case .coldShelter: app.text("After the call, dry layers replace wet clothing under shelter.", table: "Visualizations")
        case .coldVest: app.text("Even in warm air, clothing under the life jacket is for cold water.", table: "Visualizations")
        case .iceBeacon: app.text("The caller stays on land and gives the location by the striped post.", table: "Visualizations")
        case .iceVoice: app.text("The caller stays ashore. Compare sliding out flat with floating on the back if the exit fails.", table: "Visualizations")
        case .iceReach: app.text("The helper keeps low and releases the pole if pulled towards the water.", table: "Visualizations")
        case .iceCast: app.text("One end stays on shore as the other lands beyond the person.", table: "Visualizations")
        case .iceWait: app.text("A float supports the shoulders. The face stays above water.", table: "Visualizations")
        case .iceCollar: app.text("The coat stays on as breathing settles before the call for help.", table: "Visualizations")
        case .iceLip: app.text("The arms rest on intact ice or push broken pieces aside.", table: "Visualizations")
        case .iceRoll: app.text("The body rolls away from the hole without standing up.", table: "Visualizations")
        case .iceScull: app.text("Hands and feet move gently with the face above the water.", table: "Visualizations")
        case .iceAftercare: app.text("On land, check response and breathing immediately. No response and no normal breathing means immediate resuscitation.", table: "Visualizations")
        case .bankBeacon: app.text("The caller stays on land and gives the location by the striped post.", table: "Visualizations")
        case .bankVoice: app.text("The caller stays on shore. The person in the water floats on their back with arms and legs apart.", table: "Visualizations")
        case .bankReach: app.text("The helper keeps low and releases the pole if pulled towards the water.", table: "Visualizations")
        case .bankCast: app.text("One end stays on shore as the other lands beyond the person.", table: "Visualizations")
        case .bankWait: app.text("A float supports the shoulders. The face stays above water.", table: "Visualizations")
        case .bankLayers: app.text("The person responds and breathes normally. The helper watches their breathing while covering them.", table: "Visualizations")
        case .riverStop: app.text("Branches rush past. The group stays on land.", table: "Visualizations")
        case .riverPace: app.text("Compare the stick in the fastest current with the walker on land.", table: "Visualizations")
        case .riverBuckles: app.text("The chest strap opens. The waist belt stays fastened.", table: "Visualizations")
        case .riverRehearsal: app.text("The child stays between adults as they grip one another’s clothing.", table: "Visualizations")
        case .riverPole: app.text("Both hands load the pole. It moves again only when both feet are steady.", table: "Visualizations")
        case .riverShuffle: app.text("The feet skim the bed on a downstream diagonal.", table: "Visualizations")
        case .riverDrift: app.text("The pack supports the back. A snag changes the sequence.", table: "Visualizations")
        case .riverDryLayers: app.text("On the far bank a dry layer replaces the wet one.", table: "Visualizations")
        case .ripSurface: app.text("The float moves away from the beach along the surface.", table: "Visualizations")
        case .ripFooting: app.text("Walking starts only where the feet can take weight.", table: "Visualizations")
        case .ripSignal: app.text("The ears rest in the water. One hand rises toward shore.", table: "Visualizations")
        case .ripWitness: app.text("The witness calls for help from dry land.", table: "Visualizations")
        case .ripBreakers: app.text("A rip current can be present even without a visible gap in the waves.", table: "Visualizations")
        case .floatFirst: app.text("The head tilts back as the arms spread.", table: "Visualizations")
        case .lowHead: app.text("The body is upright. The hands press down without waving.", table: "Visualizations")
        case .lastSight: app.text("The witness keeps watching the last position in line with the post.", table: "Visualizations")
        case .overboardPoint: app.text("The witness keeps pointing at the person in the water.", table: "Visualizations")
        case .invertedHull: app.text("The boat still floats. Both hands hold the rail.", table: "Visualizations")
        case .jacketFit: app.text("The fastened jacket stays below the chin when lifted at the shoulders.", table: "Visualizations")
        case .sideWindow: app.text("The seat belt releases and the side window opens immediately.", table: "Visualizations")
        case .unevenIce: app.text("Snow hides the thin ice above the current.", table: "Visualizations")
        case .floeSignal: app.text("The person signals from the middle of the ice floe.", table: "Visualizations")
        case .petFromShore: app.text("The caller stays on land while the dog is in the water.", table: "Visualizations")
        case .tideGap: app.text("The path goes under water. The person stays on high ground.", table: "Visualizations")
        case .coastWarning: app.text("One sign or an official warning starts the departure.", table: "Visualizations")
        case .coastShaking: app.text("The head and neck stay covered until the shaking stops.", table: "Visualizations")
        case .coastAscent: app.text("The signed path climbs away from the beach.", table: "Visualizations")
        case .coastDamage: app.text("The route stays clear of structures, fallen wires and the river mouth.", table: "Visualizations")
        case .coastTimber: app.text("The hands hold the trunk as it drifts with the person.", table: "Visualizations")
        case .coastVessel: app.text("The boat at sea stays in deep water. The boat in port stays moored.", table: "Visualizations")
        case .coastDebris: app.text("The cutaway reveals debris and a fallen cable. The person stays on dry ground.", table: "Visualizations")
        case .trailDistance: app.text("The walker stops. Hypothetical tracks show the increasing gap to the trail and the searcher.", table: "Visualizations")
        case .trailContact: app.text("Name and number come before the location, companions and injuries. The call can break off.", table: "Visualizations")
        case .trailBearing: app.text("The map turns under a fixed bearing. A missing tree leaves one sight line unconfirmed.", table: "Visualizations")
        case .trailDrop: app.text("The stream runs through brush to a drop. The walker stays back.", table: "Visualizations")
        case .trailWarmth: app.text("The mat unfolds in place. Without a tent, the shelter card appears.", table: "Visualizations")
        case .trailReply: app.text("The blue call comes first. The yellow reply shows the relative range of a whistle and a voice.", table: "Visualizations")
        case .trailReturn: app.text("The contact has the route and return time. The phone symbol appears only after the deadline.", table: "Visualizations")
        case .signalReport: app.text("The five items appear before the call symbol. The battery indicator is separate.", table: "Visualizations")
        case .signalDraft: app.text("The local service must accept your texts. Sending does not confirm delivery.", table: "Visualizations")
        case .signalCadence: app.text("In England and Wales a pause separates two sets of six long signals.", table: "Visualizations")
        case .signalDirection: app.text("The signal continues after the reply. The blue search marker approaches its fixed source.", table: "Visualizations")
        case .signalClearing: app.text("Bright cloth and a mirror sit beside the letters. The line spans one letter.", table: "Visualizations")
        case .signalPosition: app.text("The person stays at the reported position while it is safe.", table: "Visualizations")
        case .beaconSky: app.text("Only the example with danger to life shows an active beacon. The person stays beside it.", table: "Visualizations")
        case .childLandmark: app.text("The child stays by the tree while the spot is safe.", table: "Visualizations")
        case .lastKnownPoint: app.text("The pin and clock show where and when someone last saw the hiker.", table: "Visualizations")
        case .positionAndPin: app.text("The circle marks the current position. The flag marks the destination.", table: "Visualizations")
        case .compareReception: app.text("A cross means no signal. Bars show reception on that phone.", table: "Visualizations")
        case .visibleBivouac: app.text("The mat is inside. The bright cloth stays visible outside.", table: "Visualizations")
        case .navigationKit: app.text("A paper map, a compass, a headlamp and spare batteries lie beside the pack.", table: "Visualizations")
        case .routeOptions: app.text("Dots show the main route. Squares show an alternative.", table: "Visualizations")
        case .orientMap: app.text("The map and compass turn together. The needle aligns with the adjusted mark.", table: "Visualizations")
        case .slabEdge: app.text("Snow moves downhill as the person tries to reach the side.", table: "Visualizations")
        case .canyonExit: app.text("The hiker climbs at once and leaves the gear below.", table: "Visualizations")
        case .feetDownstream: app.text("The person floats face up with feet near the surface. Arrows show the flow.", table: "Visualizations")
        case .bankObserver: app.text("One person calls. The other keeps the swimmer in sight. Both stay on the bank.", table: "Visualizations")
        case .checkApproach: app.text("Falling rocks block the way to the injured hiker. The group stops.", table: "Visualizations")
        case .stonePath: app.text("Near the cliff the hiker waits behind a boulder. Farther out in the valley the hiker moves away immediately.", table: "Visualizations")
        case .snowRegroup: app.text("The leader stops. The group gathers as visibility drops.", table: "Visualizations")
        case .smokeExit: app.text("The group leaves the camp behind and moves away from smoke and flames.", table: "Visualizations")
        case .dryTerrace: app.text("The tent stands above the stream, away from the dead tree.", table: "Visualizations")
        case .shadePause: app.text("The hiker steps into the shade and stops walking.", table: "Visualizations")
        case .shadeLayers: app.text("The hiker rests in the shade with the jacket off.", table: "Visualizations")
        case .rainBarrier: app.text("Under cover from wind and rain, the pack separates the hiker from the cold ground.", table: "Visualizations")
        case .bearDistance: app.text("The hikers gather without approaching the bear. Distances are not to scale.", table: "Visualizations")
        case .animalCorridor: app.text("The hiker stays clear of the adult and cub. The arrow shows their way out.", table: "Visualizations")
        case .waterChoice: app.text("The hiker has safe water in the bottle. The stream and lake are untested.", table: "Visualizations")
        case .campWash: app.text("The food stays covered while the hands are washed with soap and water.", table: "Visualizations")
        case .noseTransport: app.text("Another person drives. The passenger’s medicines travel with them.", table: "Visualizations")
        case .noseContact: app.text("The pads stay below the bridge. The mouth stays open. See the step for the hold time.", table: "Visualizations")
        case .noseInterval: app.text("The restriction starts when bleeding stops. The strip has no time scale.", table: "Visualizations")
        case .noseReview: app.text("Repeated bleeding and medicines that prevent clots are separate reasons to see a doctor.", table: "Visualizations")
        case .snakeDistance: app.text("The gap between the person and the snake grows with each step.", table: "Visualizations")
        case .snakeUrgency: app.text("A suspected bite needs an emergency call at once, even without symptoms. Wait for the ambulance. In the UK, somebody else can also drive the person to the emergency department. The model makes no call.", table: "Visualizations")
        case .snakeSupport: app.text("Keep the person and the bitten limb still.", table: "Visualizations")
        case .snakeClasp: app.text("The clasp opens freely. The cuff loosens while the arm stays on the pad.", table: "Visualizations")
        case .snakeRecall: app.text("Colour and pattern can be recalled without a photo. A photo requires distance and safety.", table: "Visualizations")
        case .tickAllergy: app.text("Difficulty breathing or a child going limp each require an emergency call. See the Severe allergic reaction card.", table: "Visualizations")
        case .tickTips: app.text("The narrow tips close near the skin. They stay clear of the tick’s abdomen.", table: "Visualizations")
        case .tickClean: app.text("Compare antiseptic with soap and water. The small mark shows the same spot in both views.", table: "Visualizations")
        case .tickHistory: app.text("A rash may appear weeks after a bite. Tell the doctor about the walk even if no bite was seen.", table: "Visualizations")
        case .tickInspection: app.text("The garment moves aside. The child and pet have separate inspection areas.", table: "Visualizations")
        case .tickCuff: app.text("The trouser hem fits inside the sock. Compare the same dark speck on two fabrics.", table: "Visualizations")
        case .searchPriority: app.text("Check pools first. Check cars and trunks immediately too. Look inside large appliances. In a shop, make sure security knows and someone has called the police.", table: "Visualizations")
        case .searchNoWait: app.text("Call the police now. Ask another adult to search while you call. The model cannot dial.", table: "Visualizations")
        case .searchTimes: app.text("The first pin marks the last sighting. The other marks when the absence was noticed.", table: "Visualizations")
        case .searchAlert: app.text("The need for medicine and an attraction to water are separate details to report immediately.", table: "Visualizations")
        case .searchThreshold: app.text("The visitor stops at the entrance. Belongings stay in place and device screens stay dark.", table: "Visualizations")
        case .searchCompanion: app.text("In unfamiliar places, compare a companion with telling someone the route. The log shows places checked.", table: "Visualizations")
        case .searchFolder: app.text("The photo slot stays empty. Vehicle details appear only if a vehicle is also missing.", table: "Visualizations")
        case .refugeExit: app.text("With a safe exit, the first marker leaves without waiting. The bag stays behind.", table: "Visualizations")
        case .refugeSight: app.text("The wall blocks the view. This does not prove that it stops bullets.", table: "Visualizations")
        case .refugeBarrier: app.text("The bolt slides first. The person moves away and the phone falls silent.", table: "Visualizations")
        case .refugeListen: app.text("Only when safe to call. The blue channel stays open even if the caller cannot speak.", table: "Visualizations")
        case .refugeReport: app.text("The arrow shows the last direction seen. The round marker shows the caller.", table: "Visualizations")
        case .refugeVisitors: app.text("The warning comes from outside, only if safe. Nobody goes back to the door.", table: "Visualizations")
        case .refugeHands: app.text("The observer moves. Both hands stay visible and the feet stay in place.", table: "Visualizations")
        case .refugeAid: app.text("For severe bleeding, the aid card appears only in the safe example.", table: "Visualizations")
        case .refugeOutside: app.text("The path turns away from the door. The call symbol appears at a different place.", table: "Visualizations")
        case .refugePassage: app.text("The resident leaves only through a clear exit. The two paths never cross.", table: "Visualizations")
        case .refugeWait: app.text("If leaving is unsafe, the call is made from inside. The bolt stays closed while waiting.", table: "Visualizations")
        case .refugeLocation: app.text("The police request gives the house address first. The caller has a separate marker.", table: "Visualizations")
        case .refugeInspection: app.text("The police inspect first and say when it is safe to go in. Then outlines mark objects without moving them.", table: "Visualizations")
        case .refugeNoChase: app.text("The round marker stops. The other one moves away alone.", table: "Visualizations")
        case .refugeAfter: app.text("First comes the safe place, away from the robbery. The call starts there at once.", table: "Visualizations")
        case .refugeInjury: app.text("Medical help stays in view. Severe bleeding adds a separate card.", table: "Visualizations")
        case .refugeRecall: app.text("Once safe, separate time and direction from details of appearance. Unknown details stay blank.", table: "Visualizations")
        case .refugeIssuers: app.text("The stolen card points to its bank. The stolen document points to its issuer and to the bank.", table: "Visualizations")
        case .refugeShop: app.text("If escape is possible, compare a route to an open shop with a route to people.", table: "Visualizations")
        case .refugeShout: app.text("The cries for help are directed at witnesses. The handset means a request to call police.", table: "Visualizations")
        case .refugeWitnesses: app.text("The call from a safe place is separate from the request for witnesses to stay.", table: "Visualizations")
        case .refugeFollowup: app.text("The neck card applies even without visible marks. The calendar marks care after sexual violence.", table: "Visualizations")
        case .quietRequest: app.text("The child stays close. The request has no reply yet.", table: "Visualizations")
        case .dailyRhythm: app.text("Meals, water and rest recur. The clock gives no schedule.", table: "Visualizations")
        case .privateRecall: app.text("Sound, clothes, vehicle and place are memory cues. Nothing is recorded.", table: "Visualizations")
        case .visibleHands: app.text("During rescue, stay down and keep hands visible. Follow officers’ commands.", table: "Visualizations")
        case .publicDestination: app.text("After release, call police as soon as it is safe. Do not wait to reach the destination shown.", table: "Visualizations")
        case .effectsCase: app.text("Urgent care comes first. Keep belongings for police and ask how to hand them over.", table: "Visualizations")
        case .secondLine: app.text("The check uses a second phone or starts just after the call. No answer is assumed.", table: "Visualizations")
        case .policeLine: app.text("Police contact does not depend on a reply from the missing person.", table: "Visualizations")
        case .callNotes: app.text("An image can disappear. The example keeps the copy, messages and notes apart.", table: "Visualizations")
        case .recordingNotice: app.text("Where available, iPhone call recording notifies both parties. The recorder is a separate device.", table: "Visualizations")
        case .limitedCircle: app.text("Only the helper and police are connected. The wider contact list stays separate.", table: "Visualizations")
        case .litStore: app.text("On foot, both routes lead to people and light. Crossing is optional and takes longer.", table: "Visualizations")
        case .streetVoice: app.text("The call stays in view. A shout is added only in immediate danger with people nearby.", table: "Visualizations")
        case .onFootAlarm: app.text("With or without an alarm, the person moves away from the car, calls and shouts.", table: "Visualizations")
        case .securedCar: app.text("The windows rise as the car moves. All four doors and the boot lock. The driver speaks without holding the phone.", table: "Visualizations")
        case .sharedTraces: app.text("The history cannot be cleared completely, and messages can remain. Compare a separate device.", table: "Visualizations")
        case .rememberedContacts: app.text("The first phone disappears. The people whose numbers you remember stay in view.", table: "Visualizations")
        case .outsideKit: app.text("Papers, money, clothes and medicines go where the other person will not find them. Spare keys are optional.", table: "Visualizations")
        case .privateDetails: app.text("Compare the home and work tabs. The bank drawer stays locked even with full trust.", table: "Visualizations")
        case .publicSquare: app.text("The first meeting stays among people, away from both homes.", table: "Visualizations")
        case .twoMeetingTimes: app.text("The plan shows the place and the person. The call and the return have separate clocks.", table: "Visualizations")
        case .ownReturn: app.text("The two routes are independent of the other person. The charged phone and fare stay visible.", table: "Visualizations")
        case .pourInView: app.text("Compare a visible pour with a glass of unknown origin. Appearance cannot establish safety.", table: "Visualizations")
        case .unblockedExit: app.text("The exit needs no stop at the counter. Danger adds the emergency call.", table: "Visualizations")
        case .leaveGlass: app.text("The glass stays untouched while the person goes to staff or someone they trust.", table: "Visualizations")
        case .callBeside: app.text("The helper calls for medical help while seated beside the person. No reply is shown.", table: "Visualizations")
        case .escortedReturn: app.text("The pair leaves only if the person feels well enough and a trusted companion is there.", table: "Visualizations")
        case .vesselCover: app.text("When possible, the cover rests on the original vessel. The liquid stays inside.", table: "Visualizations")
        case .leaveTogether: app.text("If leaving is safe, the adult and children go together. Their bag stays behind.", table: "Visualizations")
        case .roomOpenings: app.text("Compare a door and a ground-floor window. The phone stays with the person.", table: "Visualizations")
        case .childDestinations: app.text("The children go to a neighbour or a room with a lock. They do not turn back to intervene.", table: "Visualizations")
        case .restrictedLink: app.text("Pressure or a direct barrier cuts the link to friends. Other links can remain.", table: "Visualizations")
        case .supportChoices: app.text("Friends, family and professional support are independent options.", table: "Visualizations")
        case .lateSymptoms: app.text("New or worse symptoms need immediate care, even after a medical visit.", table: "Visualizations")
        case .listeningPause: app.text("The listener nods once. Silence brings no new question or closer approach.", table: "Visualizations")
        case .offerChoices: app.text("A question comes first. Childcare, a lift or company remain offers.", table: "Visualizations")
        case .supportRemains: app.text("Support remains possible whether the person stays or returns.", table: "Visualizations")
        case .imageFingerprint: app.text("StopNCII requires you to be over 18 now and at least 18 in the image. Partners get a digital fingerprint. The image stays on the device.", table: "Visualizations")
        case .otherDevice: app.text("If someone can check the first phone, the help prompt appears only on the other phone.", table: "Visualizations")
        case .groundGradient: app.text("The bars show the difference between two points. No ring marks a safe distance.", table: "Visualizations")
        case .reverseSupply: app.text("The markers move from the home to the power line.", table: "Visualizations")
        case .wetPanel: app.text("Water blocks the way to the panel. Stay out.", table: "Visualizations")
        case .exhaustPath: app.text("Dots indicate direction only. Carbon monoxide is invisible.", table: "Visualizations")
        case .cableHeating: app.text("Heat builds up in the wound cable.", table: "Visualizations")
        case .swollenCell: app.text("Swelling lifts the screen. Do not press it.", table: "Visualizations")
        case .usableCharge: app.text("With a larger load the charge reaches the reserve sooner.", table: "Visualizations")
        case .daylightArray: app.text("Sunlight can energize panels during a power cut.", table: "Visualizations")
        case .coolerSeal: app.text("Keep the door closed to retain cold air.", table: "Visualizations")
        case .quakeHazards: app.text("Stay away from the window, shelves and doorway.", table: "Visualizations")
        case .wallFixing: app.text("The unfixed cupboard falls. Brackets hold the other one.", table: "Visualizations")
        case .shelfLatch: app.text("Keep heavy things low. Fit a latch on the door.", table: "Visualizations")
        case .bedClear: app.text("No heavy picture above the bed. No window beside it.", table: "Visualizations")
        case .sinkDrip: app.text("Let the tap drip. Open the cupboard.", table: "Visualizations")
        case .snowVent: app.text("If snow blocks the vent, turn the unit off.", table: "Visualizations")
        case .sealedRoom: app.text("Cover the door, vent and window. Tape every edge.", table: "Visualizations")
        case .pramCover: app.text("Dry fabric traps heat. Do not cover the pram with it.", table: "Visualizations")
        case .clearPath: app.text("Remove rugs and cables from the path.", table: "Visualizations")
        case .emptyCot: app.text("Take out the pillow, blanket, toy and bumper.", table: "Visualizations")
        case .snowTailpipe: app.text("Clear the snow before each engine start.", table: "Visualizations")
        case .closedBridge: app.text("Do not drive around the barrier or onto the bridge.", table: "Visualizations")
        case .hiddenWashout: app.text("Water can hide a missing part of the road.", table: "Visualizations")
        case .behindBarrier: app.text("Wait well away. Do not stand between the car and traffic.", table: "Visualizations")
        case .mudflowValley: app.text("Keep away from the valley floor and low places.", table: "Visualizations")
        case .threeRoutes: app.text("Plan a main route, another road and a walking route.", table: "Visualizations")
        case .canDamage: app.text("Turn each can. Reject a swollen, dented, rusty or leaking one.", table: "Visualizations")
        case .probeCenter: app.text("Put the tip in the thickest part, away from bone.", table: "Visualizations")
        case .rawBelow: app.text("Keep sealed raw meat below ready-to-eat food.", table: "Visualizations")
        case .shallowBoxes: app.text("Divide the food soon. A thin layer cools faster.", table: "Visualizations")
        case .cupLevel: app.text("Fill the cup no more than two-thirds full.", table: "Visualizations")
        case .coolerPacks: app.text("Put frozen packs around the milk. Close the lid.", table: "Visualizations")
        case .wetInside: app.text("Close the container. Shake until the solution wets every inside surface.", table: "Visualizations")
        case .beltedCarrier: app.text("Secure the carrier. A loose one moves when the car stops.", table: "Visualizations")
        case .upperWindow: app.text("Walls, hills and distance weaken the link. Test it.", table: "Visualizations")
        case .openSky: app.text("Trees, slopes and buildings can block the signal.", table: "Visualizations")
        case .toothCrown: app.text("Hold only the crown. Do not touch the root.", table: "Visualizations")
        case .sealedPart: app.text("The part must not touch the ice or freeze.", table: "Visualizations")
        case .coldCloth: app.text("Keep cloth between the cold pack and the skin.", table: "Visualizations")
        case .dogTowels: app.text("Put them around the neck, under the front legs and in the groin.", table: "Visualizations")
        }
    }

    func drawing(at progress: Float, alternate: Bool = false, showsJoints: Bool = false) -> SceneDrawing {
        var drawing = SceneDrawing(showsJoints: hasJointView && showsJoints)
        let p = progress.isFinite ? min(max(0, progress), 1) : 0
        if let story {
            drawing.draw(story.stage(at: p))
            return drawing
        }
        // These scenes ease each reach, hold and release on its own interval.
        let t = keyPoses() != nil || interactionStudy || bodyStudy || handStudy || hazardStudy || homeStudy || outdoorStudy || protectionStudy ? p : p * p * (3 - 2 * p)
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
        case .adultResponse, .adultCall, .adultStart, .adultHeel, .adultRecoil, .adultBreaths, .adultBlocked,
             .adultDefibrillator, .adultPads, .adultClear, .adultResume, .adultUntil: break
        case .recoveryBreathing, .recoveryArm, .recoveryCheek, .recoveryRoll, .recoveryNeck, .recoveryWatch, .infantHold, .alignedRoll: break
        case .childResponse, .childCall, .childAirway, .infantAirway, .childCheck, .childBreaths, .infantBreaths, .childObject, .childPalm,
             .infantThumbs, .childDepth, .infantDepth, .childCycle, .childDefibrillator, .childMode, .childClear, .childUntil, .childGasps: break
        case .childPads: drawing.childPads(t)
        case .infantSupport: drawing.infantSupport(t)
        case .infantBack: drawing.infantBack(t)
        case .infantTurn: drawing.infantTurn(t)
        case .bleedContact: drawing.bleedContact(t)
        case .clothContact: drawing.clothContact(t)
        case .clearWrist: drawing.clearWrist(t)
        case .legSupport: drawing.legSupport(t)
        case .coughExchange, .backSupport, .childBlows, .abdominalGrip, .childThrusts, .chestGrip, .chokingCycle: break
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
        case .fluePath, .coEscape, .cylinderRetreat, .chimneySparks, .smokeRetreat, .cylinderHeat, .stairwellExit, .detectorExit:
            drawing.heatingEscape(self, t)
        case .alarmCheck, .generatorExhaust, .boilerSoot, .uprightBottle, .winterFlue:
            drawing.heatingEquipment(self, t)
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
        case .stopDropRoll: drawing.stopDropRoll(t)
        case .sealDoor: drawing.sealDoor(t)
        case .windowSignal: drawing.windowSignal(t)
        case .panExit: drawing.panExit(t)
        case .ovenClosed: drawing.ovenClosed(t)
        case .packExit: drawing.packExit(t)
        case .vehicleExit: drawing.vehicleExit(t)
        case .recirculation: drawing.recirculation(t)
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
        case .crashWarningLights: drawing.crashWarningLights(t, alternate: alternate)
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
        case .waterCircuits: drawing.waterCircuits(t)
        case .separateWater: drawing.separateWater(t)
        case .washStation: drawing.washStation(t)
        case .linedBucket: drawing.linedBucket(t)
        case .cleanBoundary: drawing.cleanBoundary(t)
        case .shelterLayers: drawing.shelterLayers(t, alternate: alternate)
        case .shelterDoor: drawing.shelterDoor(t)
        case .shelterRock: drawing.shelterRock(t, alternate: alternate)
        case .tarpRunoff: drawing.tarpRunoff(t)
        case .snowTrench: drawing.snowTrench(t, alternate: alternate)
        case .shelterMarker: drawing.shelterMarker(t, alternate: alternate)
        case .shelterWatch: drawing.shelterWatch(t, alternate: alternate)
        case .secondSlab: drawing.secondSlab(t, alternate: alternate)
        case .snowSearchTeam: drawing.snowSearchTeam(t, alternate: alternate)
        case .shovelRamp: drawing.shovelRamp(t)
        case .breathingAccess: drawing.breathingAccess(t, alternate: alternate)
        case .snowInsulation: drawing.snowInsulation(t)
        case .snowRunout: drawing.snowRunout(t)
        case .partnerSnowKit: drawing.partnerSnowKit(t, alternate: alternate)
        case .slideDeparture: drawing.slideDeparture(t, alternate: alternate)
        case .debrisAscent: drawing.debrisAscent(t)
        case .debrisBridge: drawing.debrisBridge(t, alternate: alternate)
        case .bankWarning: drawing.bankWarning(t, alternate: alternate)
        case .slideCall: drawing.slideCall(t)
        case .slideWitness: drawing.slideWitness(t, alternate: alternate)
        case .slideDamage: drawing.slideDamage(t)
        case .thunderShelter: drawing.thunderShelter(t, alternate: alternate)
        case .thunderRidge: drawing.thunderRidge(t)
        case .thunderSeparation: drawing.thunderSeparation(t)
        case .thunderBoat: drawing.thunderBoat(t, alternate: alternate)
        case .thunderRoom: drawing.thunderRoom(t)
        case .urgentDrop: drawing.urgentDrop(t, alternate: alternate)
        case .highArrival: drawing.highArrival(t)
        case .contourRest: drawing.contourRest(t)
        case .descentTiming: drawing.descentTiming(t, alternate: alternate)
        case .overnightProfile: drawing.overnightProfile(t)
        case .coldGasp: drawing.coldGasp(t)
        case .coldRecline: drawing.coldRecline(t)
        case .coldSupport: drawing.coldSupport(t, alternate: alternate)
        case .coldLanding: drawing.coldLanding(t, alternate: alternate)
        case .coldHuddle: drawing.coldHuddle(t, alternate: alternate)
        case .coldShelter: drawing.coldShelter(t)
        case .coldVest: drawing.coldVest(t, alternate: alternate)
        case .iceBeacon: drawing.iceBeacon(t)
        case .iceVoice: drawing.iceVoice(t, alternate: alternate)
        case .iceReach: drawing.iceReach(t, alternate: alternate)
        case .iceCast: drawing.iceCast(t, alternate: alternate)
        case .iceWait: drawing.iceWait(t)
        case .iceCollar: drawing.iceCollar(t)
        case .iceLip: drawing.iceLip(t, alternate: alternate)
        case .iceRoll: drawing.iceRoll(t)
        case .iceScull: drawing.iceScull(t)
        case .iceAftercare: drawing.iceAftercare(t, alternate: alternate)
        case .bankBeacon: drawing.bankBeacon(t)
        case .bankVoice: drawing.bankVoice(t, alternate: alternate)
        case .bankReach: drawing.bankReach(t, alternate: alternate)
        case .bankCast: drawing.bankCast(t, alternate: alternate)
        case .bankWait: drawing.bankWait(t)
        case .bankLayers: drawing.bankLayers(t)
        case .riverStop: drawing.riverStop(t, alternate: alternate)
        case .riverPace: drawing.riverPace(t, alternate: alternate)
        case .riverBuckles: drawing.riverBuckles(t)
        case .riverRehearsal: drawing.riverRehearsal(t)
        case .riverPole: drawing.riverPole(t)
        case .riverShuffle: drawing.riverShuffle(t, alternate: alternate)
        case .riverDrift: drawing.riverDrift(t, alternate: alternate)
        case .riverDryLayers: drawing.riverDryLayers(t)
        case .ripSurface: drawing.ripSurface(t)
        case .ripFooting: drawing.ripFooting(t, alternate: alternate)
        case .ripSignal: drawing.ripSignal(t)
        case .ripWitness: drawing.ripWitness(t, alternate: alternate)
        case .ripBreakers: drawing.ripBreakers(t, alternate: alternate)
        case .floatFirst: drawing.floatFirst(t)
        case .lowHead: drawing.lowHead(t)
        case .lastSight: drawing.lastSight(t)
        case .overboardPoint: drawing.overboardPoint(t)
        case .invertedHull: drawing.invertedHull(t)
        case .jacketFit: drawing.jacketFit(t)
        case .sideWindow: drawing.sideWindow(t)
        case .unevenIce: drawing.unevenIce(t)
        case .floeSignal: drawing.floeSignal(t)
        case .petFromShore: drawing.petFromShore(t)
        case .tideGap: drawing.tideGap(t)
        case .coastWarning: drawing.coastWarning(t, alternate: alternate)
        case .coastShaking: drawing.coastShaking(t, alternate: alternate)
        case .coastAscent: drawing.coastAscent(t)
        case .coastDamage: drawing.coastDamage(t)
        case .coastTimber: drawing.coastTimber(t)
        case .coastVessel: drawing.coastVessel(t, alternate: alternate)
        case .coastDebris: drawing.coastDebris(t, alternate: alternate)
        case .trailDistance: drawing.trailDistance(t, alternate: alternate)
        case .trailContact: drawing.trailContact(t, alternate: alternate)
        case .trailBearing: drawing.trailBearing(t, alternate: alternate)
        case .trailDrop: drawing.trailDrop(t)
        case .trailWarmth: drawing.trailWarmth(t, alternate: alternate)
        case .trailReply: drawing.trailReply(t, alternate: alternate)
        case .trailReturn: drawing.trailReturn(t, alternate: alternate)
        case .signalReport: drawing.signalReport(t)
        case .signalDraft: drawing.signalDraft(t, alternate: alternate)
        case .signalCadence: drawing.signalCadence(t, alternate: alternate)
        case .signalDirection: drawing.signalDirection(t)
        case .signalClearing: drawing.signalClearing(t, alternate: alternate)
        case .signalPosition: drawing.signalPosition(t, alternate: alternate)
        case .beaconSky: drawing.beaconSky(t, alternate: alternate)
        case .childLandmark: drawing.childLandmark(t)
        case .lastKnownPoint: drawing.lastKnownPoint(t)
        case .positionAndPin: drawing.positionAndPin(t)
        case .compareReception: drawing.compareReception(t, alternate: alternate)
        case .visibleBivouac: drawing.visibleBivouac(t)
        case .navigationKit: drawing.navigationKit(t)
        case .routeOptions: drawing.routeOptions(t)
        case .orientMap: drawing.orientMap(t, alternate: alternate)
        case .slabEdge: drawing.slabEdge(t)
        case .canyonExit: drawing.canyonExit(t)
        case .feetDownstream: drawing.feetDownstream(t)
        case .bankObserver: drawing.bankObserver(t)
        case .checkApproach: drawing.checkApproach(t)
        case .stonePath: drawing.stonePath(t, alternate: alternate)
        case .snowRegroup: drawing.snowRegroup(t)
        case .smokeExit: drawing.smokeExit(t)
        case .dryTerrace: drawing.dryTerrace(t)
        case .shadePause: drawing.shadePause(t)
        case .shadeLayers: drawing.shadeLayers(t)
        case .rainBarrier: drawing.rainBarrier(t)
        case .bearDistance: drawing.bearDistance(t)
        case .animalCorridor: drawing.animalCorridor(t)
        case .waterChoice: drawing.waterChoice(t)
        case .campWash: drawing.campWash(t)
        case .noseTransport: drawing.noseTransport(t, alternate: alternate)
        case .noseContact: drawing.noseContact(t)
        case .noseInterval: drawing.noseInterval(t, alternate: alternate)
        case .noseReview: drawing.noseReview(t, alternate: alternate)
        case .snakeDistance: drawing.snakeDistance(t)
        case .snakeUrgency: drawing.snakeUrgency(t)
        case .snakeSupport: drawing.snakeSupport(t)
        case .snakeClasp: drawing.snakeClasp(t)
        case .snakeRecall: drawing.snakeRecall(t, alternate: alternate)
        case .tickAllergy: drawing.tickAllergy(t, alternate: alternate)
        case .tickTips: drawing.tickTips(t)
        case .tickClean: drawing.tickClean(t, alternate: alternate)
        case .tickHistory: drawing.tickHistory(t, alternate: alternate)
        case .tickInspection: drawing.tickInspection(t)
        case .tickCuff: drawing.tickCuff(t, alternate: alternate)
        case .searchPriority: drawing.searchPriority(t, alternate: alternate)
        case .searchNoWait: drawing.searchNoWait(t)
        case .searchTimes: drawing.searchTimes(t)
        case .searchAlert: drawing.searchAlert(t, alternate: alternate)
        case .searchThreshold: drawing.searchThreshold(t)
        case .searchCompanion: drawing.searchCompanion(t, alternate: alternate)
        case .searchFolder: drawing.searchFolder(t, alternate: alternate)
        case .refugeExit: drawing.refugeExit(t, alternate: alternate)
        case .refugeSight: drawing.refugeSight(t, alternate: alternate)
        case .refugeBarrier: drawing.refugeBarrier(t, alternate: alternate)
        case .refugeListen: drawing.refugeListen(t, alternate: alternate)
        case .refugeReport: drawing.refugeReport(t)
        case .refugeVisitors: drawing.refugeVisitors(t, alternate: alternate)
        case .refugeHands: drawing.refugeHands(t)
        case .refugeAid: drawing.refugeAid(t, alternate: alternate)
        case .refugeOutside: drawing.refugeOutside(t)
        case .refugePassage: drawing.refugePassage(t, alternate: alternate)
        case .refugeWait: drawing.refugeWait(t)
        case .refugeLocation: drawing.refugeLocation(t, alternate: alternate)
        case .refugeInspection: drawing.refugeInspection(t)
        case .refugeNoChase: drawing.refugeNoChase(t)
        case .refugeAfter: drawing.refugeAfter(t, alternate: alternate)
        case .refugeInjury: drawing.refugeInjury(t, alternate: alternate)
        case .refugeRecall: drawing.refugeRecall(t)
        case .refugeIssuers: drawing.refugeIssuers(t, alternate: alternate)
        case .refugeShop: drawing.refugeShop(t, alternate: alternate)
        case .refugeShout: drawing.refugeShout(t)
        case .refugeWitnesses: drawing.refugeWitnesses(t, alternate: alternate)
        case .refugeFollowup: drawing.refugeFollowup(t)
        case .quietRequest: drawing.quietRequest(t, alternate: alternate)
        case .dailyRhythm: drawing.dailyRhythm(t)
        case .privateRecall: drawing.privateRecall(t, alternate: alternate)
        case .visibleHands: drawing.visibleHands(t)
        case .publicDestination: drawing.publicDestination(t, alternate: alternate)
        case .effectsCase: drawing.effectsCase(t)
        case .secondLine: drawing.secondLine(t, alternate: alternate)
        case .policeLine: drawing.policeLine(t, alternate: alternate)
        case .callNotes: drawing.callNotes(t)
        case .recordingNotice: drawing.recordingNotice(t, alternate: alternate)
        case .limitedCircle: drawing.limitedCircle(t)
        case .litStore: drawing.litStore(t, alternate: alternate)
        case .streetVoice: drawing.streetVoice(t, alternate: alternate)
        case .onFootAlarm: drawing.onFootAlarm(t, alternate: alternate)
        case .securedCar: drawing.securedCar(t)
        case .sharedTraces: drawing.sharedTraces(t, alternate: alternate)
        case .rememberedContacts: drawing.rememberedContacts(t, alternate: alternate)
        case .outsideKit: drawing.outsideKit(t, alternate: alternate)
        case .privateDetails: drawing.privateDetails(t, alternate: alternate)
        case .publicSquare: drawing.publicSquare(t)
        case .twoMeetingTimes: drawing.twoMeetingTimes(t)
        case .ownReturn: drawing.ownReturn(t)
        case .pourInView: drawing.pourInView(t, alternate: alternate)
        case .unblockedExit: drawing.unblockedExit(t, alternate: alternate)
        case .leaveGlass: drawing.leaveGlass(t, alternate: alternate)
        case .callBeside: drawing.callBeside(t)
        case .escortedReturn: drawing.escortedReturn(t, alternate: alternate)
        case .vesselCover: drawing.vesselCover(t, alternate: alternate)
        case .leaveTogether: drawing.leaveTogether(t)
        case .roomOpenings: drawing.roomOpenings(t, alternate: alternate)
        case .childDestinations: drawing.childDestinations(t, alternate: alternate)
        case .restrictedLink: drawing.restrictedLink(t, alternate: alternate)
        case .supportChoices: drawing.supportChoices(t, alternate: alternate)
        case .lateSymptoms: drawing.lateSymptoms(t, alternate: alternate)
        case .listeningPause: drawing.listeningPause(t, alternate: alternate)
        case .offerChoices: drawing.offerChoices(t, alternate: alternate)
        case .supportRemains: drawing.supportRemains(t, alternate: alternate)
        case .imageFingerprint: drawing.imageFingerprint(t)
        case .otherDevice: drawing.otherDevice(t)
        case .groundGradient: drawing.groundGradient(t)
        case .reverseSupply: drawing.reverseSupply(t)
        case .wetPanel: drawing.wetPanel(t)
        case .exhaustPath: drawing.exhaustPath(t)
        case .cableHeating: drawing.cableHeating(t)
        case .swollenCell: drawing.swollenCell(t)
        case .usableCharge: drawing.usableCharge(t)
        case .daylightArray: drawing.daylightArray(t)
        case .coolerSeal: drawing.coolerSeal(t)
        case .quakeHazards: drawing.quakeHazards(t)
        case .wallFixing: drawing.wallFixing(t)
        case .shelfLatch: drawing.shelfLatch(t)
        case .bedClear: drawing.bedClear(t)
        case .sinkDrip: drawing.sinkDrip(t)
        case .snowVent: drawing.snowVent(t)
        case .sealedRoom: drawing.sealedRoom(t)
        case .pramCover: drawing.pramCover(t)
        case .clearPath: drawing.clearPath(t)
        case .emptyCot: drawing.emptyCot(t)
        case .snowTailpipe: drawing.snowTailpipe(t)
        case .closedBridge: drawing.closedBridge(t)
        case .hiddenWashout: drawing.hiddenWashout(t)
        case .behindBarrier: drawing.behindBarrier(t)
        case .mudflowValley: drawing.mudflowValley(t)
        case .threeRoutes: drawing.threeRoutes(t)
        case .canDamage: drawing.canDamage(t)
        case .probeCenter: drawing.probeCenter(t)
        case .rawBelow: drawing.rawBelow(t)
        case .shallowBoxes: drawing.shallowBoxes(t)
        case .cupLevel: drawing.cupLevel(t)
        case .coolerPacks: drawing.coolerPacks(t)
        case .wetInside: drawing.wetInside(t)
        case .beltedCarrier: drawing.beltedCarrier(t)
        case .upperWindow: drawing.upperWindow(t)
        case .openSky: drawing.openSky(t)
        case .toothCrown: drawing.toothCrown(t)
        case .sealedPart: drawing.sealedPart(t)
        case .coldCloth: drawing.coldCloth(t)
        case .dogTowels: drawing.dogTowels(t)
        }
        return drawing
    }
}
