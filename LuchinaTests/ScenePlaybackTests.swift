import Foundation
@testable import Luchina
import simd
import Testing
import UIKit

@Suite struct ScenePlaybackTests {
    @Test func seekPauseReplayAndReduceMotion() {
        var player = ScenePlayback()
        player.advance(by: .seconds(1))
        #expect(player.progress == 0)
        player.toggle()
        player.advance(by: .seconds(1))
        #expect(player.progress == 0.25)
        player.slow = true
        player.advance(by: .seconds(1))
        #expect(player.progress == 0.375)
        player.stop(reducedMotion: true)
        #expect(!player.playing && player.progress == 0.5)
        player.advance(by: .seconds(20))
        #expect(player.progress == 0.5)
        player.toggle()
        player.advance(by: .seconds(9))
        #expect(!player.playing && player.progress == 1)
        player.toggle()
        #expect(player.playing && player.progress == 0)
        player.seek(0.7)
        #expect(!player.playing && player.progress == 0.7)
        player.seek(.nan)
        #expect(player.progress == 0)
        player.seek(2)
        #expect(player.progress == 1)
    }

    @Test func playbackRestsInEachPoseAndReducedMotionStopsAtTheNextOne() {
        var player = ScenePlayback([
            SceneKeyPose(0, hold: 1, "Start position"), SceneKeyPose(0.4, travel: 1, hold: 2, "Middle position"),
            SceneKeyPose(1, travel: 4, "End position"),
        ])
        player.toggle()
        var seen: [Float] = [], steps: [Int] = []
        for _ in 0 ..< 16 {
            player.advance(by: .milliseconds(500))
            seen.append(player.position)
            steps.append(player.step)
        }
        let expected: [Float] = [0, 0, 0.2, 0.4, 0.4, 0.4, 0.4, 0.4, 0.475, 0.55, 0.625, 0.7, 0.775, 0.85, 0.925, 1]
        #expect(zip(seen, expected).allSatisfy { abs($0 - $1) < 0.0001 })
        #expect(steps == [0, 0, 1, 1, 1, 1, 1, 1, 2, 2, 2, 2, 2, 2, 2, 2])
        #expect(!player.playing && player.progress == 1)
        for (progress, step, position) in [(Float(0.05), 0, Float(0)), (0.2, 1, 0.4), (0.45, 1, 0.4), (0.6, 2, 1)] {
            player.seek(progress)
            player.stop(reducedMotion: true)
            #expect(player.step == step && player.position == position)
        }
    }

    @Test func eachOpenSceneRestsInItsKeyPosesAndLeavesTimeToRead() throws {
        let library = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: GuideLibrary.bundledWithdrawals)
        for scene in VisualScene.available(in: library) {
            for alternate in scene.comparison == nil ? [false] : [false, true] {
                let poses = try #require(scene.keyPoses(alternate: alternate), "\(scene)")
                let times = try #require(scene.keyPoses())
                #expect(poses.map(\.position) == times.map(\.position) && poses.map(\.travel) == times.map(\.travel)
                    && poses.map(\.hold) == times.map(\.hold), "\(scene)")
                #expect(poses.first?.position == 0 && poses.first?.travel == 0, "\(scene)")
                #expect(poses.last?.position == 1 && poses.last?.hold == 0, "\(scene)")
                #expect(zip(poses, poses.dropFirst()).allSatisfy { $0.position < $1.position && $1.travel > 0 }, "\(scene)")
                for pose in poses {
                    let rest = scene.drawing(at: pose.position, alternate: alternate).parts
                    for near in [pose.position - 0.004, pose.position + 0.004] {
                        let parts = scene.drawing(at: near, alternate: alternate).parts
                        #expect(zip(rest, parts).allSatisfy {
                            simd_distance($0.center, $1.center) < 0.004 && simd_distance($0.size, $1.size) < 0.004
                        }, "\(scene) moves at \(pose.position)")
                    }
                }
                // The caption changes when the motion starts. A quiet reader needs about a second for 20 characters.
                for language in AppLanguage.allCases {
                    let app = AppLocale(language: language, region: "GE"), times = try #require(scene.keyPoses(readIn: app), "\(scene)")
                    for (pose, time) in zip(poses, times).dropFirst().dropLast() {
                        let caption = app.text(pose.caption, table: "Visualizations")
                        #expect(Float(caption.count) / 20 <= time.travel + time.hold + 0.001, "\(scene) \(language) \(caption)")
                        #expect(time.position == pose.position && time.travel == pose.travel && time.hold >= pose.hold)
                    }
                }
            }
        }
    }

    @Test(arguments: ["meeting-point", "share-status"])
    func onlyCurrentBundledStepsHaveScenes(_ id: String) throws {
        let expected: [VisualScene] = id == "meeting-point"
            ? [.meeting, .checkInTime, .planCopies] : [.localStatus, .messageDraft, .awaitReply]
        let data = try #require(GuideLibrary.bundledFiles[id])
        let list = Data(#"{"format":1,"withdrawn":[]}"#.utf8)
        let files = [id: data]
        let library = GuideLibrary(files: files, withdrawals: list)
        let document = try #require(library.guides.first)
        #expect(VisualScene.available(in: library) == VisualScene.examples + expected)
        for language in AppLanguage.allCases {
            let open = Guide(document, language)
            #expect(open.steps.count == expected.count)
            for step in expected.indices {
                #expect(VisualScene.guideScenes(for: open, step: step, in: library) == [expected[step]])
            }
            #expect(VisualScene.guideScenes(for: open, step: -1, in: library).isEmpty)
            #expect(VisualScene.guideScenes(for: open, step: expected.count, in: library).isEmpty)
        }

        var snapshot = Guide(document, .english)
        snapshot.version += 1
        #expect(VisualScene.guideScenes(for: snapshot, step: 0, in: library).isEmpty)
        snapshot.version -= 1
        snapshot.bundledContent = nil
        #expect(VisualScene.guideScenes(for: snapshot, step: 0, in: library).isEmpty)
        let changed = GuideLibrary(files: [id: data + Data([32])], withdrawals: list)
        let replacement = try #require(changed.guides.first)
        #expect(VisualScene.guideScenes(for: Guide(replacement, .english), step: 0, in: changed).isEmpty)
        let withdrawal = Data(#"{"format":1,"withdrawn":[{"id":"\#(id)","versions":[\#(document.version)],"date":"2026-12-29","reason":"Test"}]}"#.utf8)
        let removed = GuideLibrary(files: files, withdrawals: withdrawal)
        #expect(removed.withdrawals.contains(id, document.version))
        for current in [changed, removed, GuideLibrary(files: files, withdrawals: Data())] {
            #expect(VisualScene.available(in: current) == VisualScene.examples)
            for step in expected.indices {
                #expect(VisualScene.guideScenes(for: Guide(document, .english), step: step, in: current).isEmpty)
            }
        }
    }

    @Test func studiesStayOnTheirRegisteredSteps() throws {
        let library = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: GuideLibrary.bundledWithdrawals)
        let studies = VisualScene.studies(in: library)
        struct Source: Decodable { let guide: String, step: Int }
        let url = try #require(Bundle.main.url(forResource: "StudySources", withExtension: "json"))
        let sources = try JSONDecoder().decode([String: Source].self, from: Data(contentsOf: url))
        let grouped = Dictionary(grouping: studies) { sources[$0.id]?.guide ?? "" }
        for language in AppLanguage.allCases {
            var found: [VisualScene] = []
            for document in library.guides where document.medical {
                let guide = Guide(document, language)
                let registered = grouped[guide.id] ?? []
                for index in guide.steps.indices {
                    let expected = registered.filter { sources[$0.id]?.step == index + 1 }
                    let models = VisualScene.guideScenes(for: guide, step: index, in: library)
                    #expect(models == expected, "\(guide.id) step \(index + 1)")
                    found += models
                }
            }
            #expect(found.count == studies.count)
            #expect(Set(found) == Set(studies))
        }
        #expect(VisualScene.available(in: library) == VisualScene.examples +
                [.meeting, .checkInTime, .planCopies, .localStatus, .messageDraft, .awaitReply])
        #expect(VisualScene.previews == [.backpack, .apartment, .filter, .hand, .body, .pair])
        #expect(Set(VisualScene.previews).isDisjoint(with: VisualScene.available(in: library)))
    }

    @Test func regionalAndReplacedStepsCannotShowTheOriginalStudy() throws {
        let id = "earthquake"
        let file = try #require(GuideLibrary.bundledFiles[id])
        let files = [id: file]
        let list = Data(#"{"format":1,"withdrawn":[]}"#.utf8)
        let library = GuideLibrary(files: files, withdrawals: list)
        let document = try #require(library.guides.first)
        let regional = Guide(document, .russian, region: "GE")
        #expect(regional.steps[0].isRegional)
        #expect(VisualScene.guideScenes(for: regional, step: 0, in: library).isEmpty)
        #expect(VisualScene.guideScenes(for: regional, step: 5, in: library) == [.seatedCover])
        var open = Guide(document, .russian)
        #expect(VisualScene.guideScenes(for: open, step: 0, in: library) == [.quakeDrop])
        let changed = GuideLibrary(files: [id: file + Data([32])], withdrawals: list)
        let update = try #require(changed.guides.first)
        #expect(VisualScene.guideScenes(for: Guide(update, .russian), step: 0, in: changed).isEmpty)
        let removed = Data(#"{"format":1,"withdrawn":[{"id":"earthquake","versions":[\#(document.version)],"date":"2026-12-30","reason":"Test"}]}"#.utf8)
        for current in [changed, GuideLibrary(files: files, withdrawals: removed), GuideLibrary(files: files, withdrawals: Data())] {
            #expect(VisualScene.guideScenes(for: open, step: 0, in: current).isEmpty)
        }
        open.version += 1
        #expect(VisualScene.guideScenes(for: open, step: 0, in: library).isEmpty)
        open.version -= 1
        open.bundledContent = nil
        #expect(VisualScene.guideScenes(for: open, step: 0, in: library).isEmpty)
    }

    // The app hides a study when its guide changes. The study returns after a new comparison renews its source.
    @Test func studiesRequireTheExactBundledSource() throws {
        let files = GuideLibrary.bundledFiles
        let list = GuideLibrary.bundledWithdrawals
        let review = GuideLibrary(files: files, withdrawals: list)
        let studies = VisualScene.studies(in: review)
        let all: [VisualScene] = [.alarmPress, .pipeTap, .canOpener, .sealPouch, .seatedCover, .pillowCover,
                            .cabinBreath, .floorReach, .exitRehearsal, .quietCorner, .petExit, .waterOffer,
                            .adultResponse, .adultCall, .adultStart, .adultHeel, .adultRecoil, .adultBreaths, .adultBlocked,
                            .adultDefibrillator, .adultPads, .adultClear, .adultResume, .adultUntil,
                            .recoveryBreathing, .recoveryArm, .recoveryCheek, .recoveryRoll, .recoveryNeck, .recoveryWatch,
                            .childResponse, .childCall, .childAirway, .infantAirway, .childCheck,
                            .childBreaths, .infantBreaths, .childObject, .childPalm, .infantThumbs,
                            .childDepth, .infantDepth, .childCycle, .childDefibrillator, .childMode,
                            .childPads, .childClear, .childUntil, .childGasps,
                            .infantSupport, .infantBack, .infantTurn, .infantHold,
                            .bleedContact, .clothContact, .clearWrist, .legSupport,
                            .coughExchange, .backSupport, .childBlows, .abdominalGrip, .childThrusts, .chestGrip, .chokingCycle,
                            .alignedRoll, .clearHazards,
                            .freeSpace, .wakingCheck, .coolPack, .coverAtRest,
                            .uprightSeat, .responseWatch, .conversationCheck, .introduction,
                            .coolingWatch, .rinseAndCall, .handSupervision,
                            .infantWarmth, .feedingPause, .sharedWarmth, .warmConversation,
                            .sharedSeat, .freshAir, .shelteredRoute,
                            .selfCheck, .neighbourOffer, .contactMatch,
                            .routePartner, .watchPan, .petCarer,
                            .quakeDrop, .tableGrip, .aftershockHold, .householdDrill,
                            .smokeCrawl, .strideStop, .faceCoverDrop, .coveredRoll,
                            .dustCloth, .stillSurvey, .shelteredHead, .soleShuffle,
                            .sillJump, .landingShuffle, .restAfterFall, .rollToSupport,
                            .riseToSeat, .hipLandmarks, .supportedRest, .cabinMobility,
                            .mealAtRest, .lipContour, .irritationSites, .armDrift,
                            .oneBodySide, .mouthCorner, .droopingLids, .chestPaths,
                            .chestToBack, .neckReference, .wakefulness, .earLandmarks,
                            .biteLocations, .infantScalp, .infantTone,
                            .childEyeContour, .childBreathing, .feverLayers, .spongeWash,
                            .eyewearAside, .eyeFlow, .openEye, .dustRinse,
                            .coolPatch, .looseCuff, .heatSkin, .coolCloth,
                            .evacuationWear, .winterLayers, .coldDoorway, .seatedShiver,
                            .underArms, .dressedHand, .feetAtRest,
                            .keyPass, .doorBackCheck, .linerChange, .floodTin,
                            .tinBeforeHeat, .storedWater, .wristDrops, .stingClear,
                            .bitePressure, .biteWash, .biteDressing, .filmEdges,
                            .waterproofPatch, .powderAway, .chemicalCall,
                            .protectEye, .freeFinger, .waterCheck, .careWash,
                            .soapBetweenFingers, .gelCoverage, .soapInstead, .tapDecision,
                            .wipeAndGel, .floodSkin, .cleanupHands, .separateBedding,
                            .workClothes,
                            .emberSoak, .beadSweep, .airIntakes, .floodFloors,
                            .probeLine, .ripEscape, .snowBed, .waveSeries,
                            .tickLift, .forwardSeat, .roomSurvey, .insideLatch,
                            .shopOrPasserby, .bookedTaxi, .paperBag,
                            .campDaylight, .creekRise, .deadLimb, .fallPaths, .ridgeExposure,
                            .tentAspect, .sparkGap, .bearSpacing,
                            .fireVeto, .coveredAir, .fireClearance, .clearRing, .toolsFirst, .woodLayers,
                            .flameLimits, .brushAlarm, .fireToWater,
                            .lastHeat, .buriedGlow, .scrapeLogs, .pourAgain, .ashHover, .rimAlarm,
                            .tentExit, .passengerHelp, .tentFlap, .coolingGrill, .levelCooksite,
                            .outsideCylinder, .cabinAlarm,
                            .stoveExit, .fluePath, .stoveSurvey, .stoveGap, .stoveStarters, .fuelBasket,
                            .stoveService, .ashLid,
                            .coEscape, .cylinderRetreat, .chimneySparks, .smokeRetreat,
                            .cylinderHeat, .stairwellExit, .detectorExit, .alarmCheck,
                            .generatorExhaust, .boilerSoot, .uprightBottle, .winterFlue,
                            .wildfireLeave, .wildfireLights, .smokeRoom, .shelterBulletin, .clearLot,
                            .wildfireDrill, .buriedHeat, .wetRubble,
                            .stopDropRoll, .sealDoor, .windowSignal, .panExit, .ovenClosed, .packExit, .vehicleExit, .recirculation,
                            .spillExit, .spreadBlocks, .shardWrap, .beadLift, .absorbentPatch,
                            .wasteLayers, .airAfterSpill,
                            .innerShelter, .coverThenMove, .dustyCoat, .washAfterDust, .shelterWait,
                            .wipeSeals, .returnNotice,
                            .dryRefuge, .leaveTrailer, .roadCover, .wheelGap, .reportWire, .stormKit,
                            .wetEquipment,
                            .crashPerimeter, .crashWarningLights, .crashReport, .crashCabin, .crashResponse,
                            .crashDressing, .crashCover,
                            .fieldStop, .fieldVoice, .fieldSurvey, .fieldRetreat, .fieldHelp,
                            .fieldVerge, .fieldBoundaries,
                            .waterCircuits, .separateWater, .washStation, .linedBucket, .cleanBoundary,
                            .shelterLayers, .shelterDoor, .shelterRock, .tarpRunoff, .snowTrench,
                            .shelterMarker, .shelterWatch,
                            .secondSlab, .snowSearchTeam, .shovelRamp, .breathingAccess, .snowInsulation,
                            .snowRunout, .partnerSnowKit,
                            .slideDeparture, .debrisAscent, .debrisBridge, .bankWarning, .slideCall,
                            .slideWitness, .slideDamage,
                            .thunderShelter, .thunderRidge, .thunderSeparation, .thunderBoat,
                            .thunderRoom,
                            .urgentDrop, .highArrival, .contourRest, .descentTiming, .overnightProfile,
                            .coldGasp, .coldRecline, .coldSupport, .coldLanding, .coldHuddle,
                            .coldShelter, .coldVest,
                            .iceBeacon, .iceVoice, .iceReach, .iceCast, .iceWait, .iceCollar, .iceLip,
                            .iceRoll, .iceScull, .iceAftercare,
                            .bankBeacon, .bankVoice, .bankReach, .bankCast, .bankWait, .bankLayers,
                            .riverStop, .riverPace, .riverBuckles, .riverRehearsal, .riverPole,
                            .riverShuffle, .riverDrift, .riverDryLayers,
                            .ripSurface, .ripFooting, .ripSignal, .ripWitness, .ripBreakers,
                            .floatFirst, .lowHead, .lastSight,
                            .overboardPoint, .invertedHull, .jacketFit, .sideWindow,
                            .unevenIce, .floeSignal, .petFromShore, .tideGap,
                            .coastWarning, .coastShaking, .coastAscent, .coastDamage, .coastTimber,
                            .coastVessel, .coastDebris,
                            .trailDistance, .trailContact, .trailBearing, .trailDrop, .trailWarmth,
                            .trailReply, .trailReturn,
                            .signalReport, .signalDraft, .signalCadence, .signalDirection,
                            .signalClearing, .signalPosition, .beaconSky,
                            .childLandmark, .lastKnownPoint, .positionAndPin, .compareReception,
                            .visibleBivouac, .navigationKit, .routeOptions, .orientMap,
                            .slabEdge, .canyonExit, .feetDownstream, .bankObserver,
                            .checkApproach, .stonePath, .snowRegroup, .smokeExit,
                            .dryTerrace, .shadePause, .shadeLayers, .rainBarrier,
                            .bearDistance, .animalCorridor, .waterChoice, .campWash,
                            .noseTransport, .noseContact, .noseInterval, .noseReview,
                            .snakeDistance, .snakeUrgency, .snakeSupport, .snakeClasp, .snakeRecall,
                            .tickAllergy, .tickTips, .tickClean, .tickHistory, .tickInspection, .tickCuff,
                            .searchPriority, .searchNoWait, .searchTimes, .searchAlert, .searchThreshold,
                            .searchCompanion, .searchFolder,
                            .refugeExit, .refugeSight, .refugeBarrier, .refugeListen, .refugeReport,
                            .refugeVisitors, .refugeHands, .refugeAid,
                            .refugeOutside, .refugePassage, .refugeWait, .refugeLocation,
                            .refugeInspection,
                            .refugeNoChase, .refugeAfter, .refugeInjury, .refugeRecall, .refugeIssuers,
                            .refugeShop, .refugeShout, .refugeWitnesses, .refugeFollowup,
                            .quietRequest, .dailyRhythm, .privateRecall, .visibleHands,
                            .publicDestination, .effectsCase,
                            .secondLine, .policeLine, .callNotes, .recordingNotice, .limitedCircle,
                            .litStore, .streetVoice, .onFootAlarm, .securedCar,
                            .sharedTraces, .rememberedContacts, .outsideKit,
                            .privateDetails, .publicSquare, .twoMeetingTimes, .ownReturn, .pourInView,
                            .unblockedExit,
                            .leaveGlass, .callBeside, .escortedReturn, .vesselCover,
                            .leaveTogether, .roomOpenings, .childDestinations,
                            .restrictedLink,
                            .supportChoices,
                            .lateSymptoms,
                            .listeningPause, .offerChoices, .supportRemains,
                            .imageFingerprint, .otherDevice,
                            .groundGradient, .reverseSupply, .wetPanel, .exhaustPath, .cableHeating, .swollenCell, .usableCharge, .daylightArray, .coolerSeal,
                            .quakeHazards, .wallFixing, .shelfLatch, .bedClear, .sinkDrip, .snowVent, .sealedRoom, .pramCover,
                            .clearPath, .emptyCot, .snowTailpipe, .closedBridge, .hiddenWashout, .behindBarrier, .mudflowValley, .threeRoutes,
                            .canDamage, .probeCenter, .rawBelow, .shallowBoxes, .cupLevel, .coolerPacks, .wetInside, .beltedCarrier,
                            .upperWindow, .openSky, .toothCrown, .sealedPart, .coldCloth, .dogTowels]
        #expect(all.filter(\.firstAidStudy).count == 176)
        #expect(all.filter(\.interactionStudy).count == 33)
        let body = all.filter(\.bodyStudy)
        #expect(body.count == 54)
        #expect(body == VisualScene.bodyGroups.flatMap(\.scenes))
        #expect(body.filter { $0.comparison != nil } == [.supportedRest, .mealAtRest])
        let hands = all.filter(\.handStudy)
        #expect(hands.count == 28)
        #expect(hands == VisualScene.handGroups.flatMap(\.scenes))
        #expect(hands.filter { $0.comparison != nil }.count == 15)
        let hazards = all.filter(\.hazardStudy)
        #expect(hazards.count == 15)
        #expect(hazards == VisualScene.hazardGroups.flatMap(\.scenes))
        #expect(hazards.filter { $0.comparison != nil } == [.snowBed, .waveSeries, .shopOrPasserby, .bookedTaxi])
        let home = all.filter(\.homeStudy)
        #expect(home.count == 145)
        #expect(home == VisualScene.homeGroups.flatMap(\.scenes))
        #expect(home.filter { $0.comparison != nil }.count == 36)
        let outdoor = all.filter(\.outdoorStudy)
        #expect(outdoor.count == 123)
        #expect(outdoor == VisualScene.outdoorGroups.flatMap(\.scenes))
        #expect(outdoor.filter { $0.comparison != nil }.count == 54)
        let protection = all.filter(\.protectionStudy)
        #expect(protection.count == 83)
        #expect(protection == VisualScene.protectionGroups.flatMap(\.scenes))
        #expect(protection.filter { $0.comparison != nil }.count == 51)
        let hidden = GuideLibrary(files: [:], withdrawals: list)
        for scene in all {
            #expect(scene.reviewSource(in: hidden, language: .english) == nil)
        }
        struct Source: Decodable { let guide: String, step: Int, version: Int, content: String }
        let url = try #require(Bundle.main.url(forResource: "StudySources", withExtension: "json"))
        let sources = try JSONDecoder().decode([String: Source].self, from: Data(contentsOf: url))
        #expect(Set(sources.keys) == Set(all.map(\.id)))
        let codes = files.mapValues { GuideReview.content($0) }
        let current = all.filter { scene in
            guard let source = sources[scene.id], let guide = review.guides.first(where: { $0.id == source.guide }) else {
                return false
            }
            return codes[source.guide] == source.content && source.version == guide.version
                && guide.steps.indices.contains(source.step - 1)
        }
        #expect(studies == current)
        let restored: [(String, [(VisualScene, Int)])] = [
            ("intimate-image-threats", [(.otherDevice, 2), (.imageFingerprint, 7)]),
            ("person-in-water", [(.bankVoice, 2), (.bankWait, 5)]),
            ("fell-through-ice", [(.iceVoice, 2), (.iceWait, 5), (.iceAftercare, 6)]),
            ("ice-self-rescue", [(.iceCollar, 1), (.iceLip, 2), (.iceRoll, 3), (.iceScull, 4)]),
            ("after-drowning", [(.bankLayers, 2)]),
            ("self-rescue-water", [(.floatFirst, 1)]),
            ("spot-drowning", [(.lowHead, 1)]),
            ("submerged-person", [(.lastSight, 2)]),
            ("swept-downstream", [(.feetDownstream, 1)]),
            ("man-overboard", [(.overboardPoint, 1)]),
            ("capsized-boat", [(.invertedHull, 2)]),
            ("life-jacket", [(.jacketFit, 2)]),
            ("sinking-car", [(.sideWindow, 1)]),
            ("ice-safety", [(.unevenIce, 1)]),
            ("drifting-ice", [(.floeSignal, 3)]),
            ("pet-in-water", [(.petFromShore, 2)]),
            ("cut-off-by-tide", [(.tideGap, 2)]),
            ("cpr-adult", [(.adultResponse, 1), (.adultCall, 2), (.adultStart, 3), (.adultHeel, 4), (.adultRecoil, 5),
                           (.adultBreaths, 6), (.adultBlocked, 7), (.adultDefibrillator, 8), (.adultPads, 9),
                           (.adultClear, 10), (.adultResume, 11), (.adultUntil, 12)]),
            ("cpr-child", [(.childResponse, 1), (.childCall, 2), (.childAirway, 3), (.infantAirway, 3), (.childCheck, 4),
                           (.childBreaths, 5), (.infantBreaths, 5), (.childObject, 6), (.childPalm, 7), (.infantThumbs, 7),
                           (.childDepth, 8), (.infantDepth, 8), (.childCycle, 9), (.childDefibrillator, 10), (.childMode, 11),
                           (.childPads, 12), (.childClear, 13), (.childUntil, 14), (.childGasps, 15)]),
            ("recovery-position", [(.recoveryBreathing, 1), (.infantHold, 4), (.recoveryArm, 5), (.recoveryCheek, 6),
                                   (.recoveryRoll, 7), (.recoveryNeck, 8), (.alignedRoll, 9), (.recoveryWatch, 10)]),
            ("choking", [(.coughExchange, 1), (.backSupport, 3), (.childBlows, 3), (.abdominalGrip, 4), (.childThrusts, 4), (.chestGrip, 5), (.chokingCycle, 6)]),
            ("severe-bleeding", [(.bleedContact, 1)]),
            ("heart-attack", [(.responseWatch, 3)]),
            ("earthquake", [(.quakeHazards, 7), (.seatedCover, 6), (.quakeDrop, 1)]),
            ("earthquake-prepare", [(.wallFixing, 4), (.shelfLatch, 5), (.bedClear, 6), (.householdDrill, 3)]),
            ("after-earthquake", [(.aftershockHold, 4), (.selfCheck, 5)]),
            ("food-after-flood", [(.floodTin, 7)]),
            ("after-flood", [(.cleanupHands, 12)]),
            ("home-fire", [(.doorBackCheck, 2), (.smokeCrawl, 3)]),
            ("clothes-on-fire", [(.stopDropRoll, 1), (.strideStop, 1), (.faceCoverDrop, 1), (.coveredRoll, 1), (.coolPatch, 3)]),
            ("trapped-by-fire", [(.sealDoor, 2), (.windowSignal, 3)]),
            ("cooking-fire", [(.panExit, 1)]),
            ("oven-fire", [(.ovenClosed, 1)]),
            ("battery-fire", [(.packExit, 1)]),
            ("battery-warning", [(.swollenCell, 3)]),
            ("unsafe-cans", [(.canDamage, 3)]),
            ("cooking-temperatures", [(.probeCenter, 1)]),
            ("food-hygiene", [(.rawBelow, 2)]),
            ("leftovers", [(.shallowBoxes, 1)]),
            ("cup-feeding", [(.cupLevel, 2)]),
            ("expressed-milk", [(.coolerPacks, 3)]),
            ("water-containers", [(.wetInside, 7)]),
            ("pet-evacuate", [(.beltedCarrier, 3)]),
            ("radio-mesh", [(.upperWindow, 5)]),
            ("satellite-communication", [(.openSky, 5)]),
            ("tooth-injury", [(.toothCrown, 2)]),
            ("amputation", [(.sealedPart, 4)]),
            ("sprain", [(.coldCloth, 4)]),
            ("pet-heat", [(.dogTowels, 2)]),
            ("extreme-cold", [(.sinkDrip, 11), (.snowVent, 14)]),
            ("hot-weather", [(.pramCover, 10)]),
            ("fall-prevention", [(.clearPath, 2)]),
            ("infant-sleep", [(.emptyCot, 3)]),
            ("car-in-snow", [(.snowTailpipe, 3)]),
            ("flood-warning", [(.closedBridge, 7)]),
            ("flash-flood", [(.hiddenWashout, 2)]),
            ("road-breakdown", [(.behindBarrier, 2)]),
            ("volcanic-eruption", [(.mudflowValley, 2)]),
            ("vehicle-fire", [(.vehicleExit, 2)]),
            ("cook-without-power", [(.watchPan, 5), (.tinBeforeHeat, 7)]),
            ("wildfire-near-home", [(.wildfireLeave, 1), (.shelterBulletin, 2)]),
            ("wildfire-smoke", [(.smokeRoom, 2), (.chestToBack, 3), (.recirculation, 4)]),
            ("wildfire-trapped", [(.wildfireLights, 2)]),
            ("wildfire-preparation", [(.wildfireDrill, 1), (.clearLot, 2)]),
            ("after-fire", [(.buriedHeat, 1), (.wetRubble, 3)]),
            ("missing-child", [(.searchNoWait, 1), (.searchPriority, 2), (.searchTimes, 3), (.searchAlert, 4),
                               (.roomSurvey, 5), (.searchThreshold, 6), (.searchCompanion, 7), (.searchFolder, 8)]),
            ("chemical-release", [(.sealedRoom, 10), (.irritationSites, 2), (.eyewearAside, 3)]),
            ("evacuation", [(.evacuationWear, 4), (.neighbourOffer, 6)]),
            ("evacuation-plan", [(.threeRoutes, 3), (.routePartner, 8)]),
            ("go-bag", [(.sealPouch, 4)]),
            ("assisted-evacuation", [(.exitRehearsal, 1), (.keyPass, 2), (.quietCorner, 8)]),
            ("contact-plan", [(.contactMatch, 7)]),
            ("pets", [(.petExit, 2), (.petCarer, 3)]),
            ("water-supply", [(.separateWater, 2)]),
            ("heater-water", [(.waterCircuits, 4)]),
            ("handwashing-station", [(.washStation, 2)]),
            ("toilet-without-water", [(.linedBucket, 4), (.linerChange, 7), (.wipeAndGel, 8)]),
            ("sewage-spill", [(.cleanBoundary, 12), (.workClothes, 13)]),
            ("tap-water-notice", [(.spongeWash, 5), (.tapDecision, 6)]),
            ("infant-feeding", [(.feedingPause, 4), (.wristDrops, 16)]),
            ("hygiene-without-water", [(.gelCoverage, 4), (.waterproofPatch, 10)]),
        ]
        for (guide, steps) in restored {
            for (scene, step) in steps {
                let source = try #require(sources[scene.id])
                #expect(source.guide == guide)
                #expect(source.step == step)
                #expect(studies.contains(scene) == !review.withdrawals.contains(guide, source.version))
            }
        }
        // Count the promised gallery entries before filtering by content. Otherwise a stale
        // guide could remove all its examples from both sides of the comparison above.
        let additional = Set(hazards + home + outdoor + protection)
        #expect(additional.count == 366)
        for scene in all {
            let source = try #require(sources[scene.id])
            #expect(studies.contains(scene) == !review.withdrawals.contains(source.guide, source.version),
                    "Check the current step for \(scene.id)")
        }
        #expect(Set(additional.compactMap { sources[$0.id]?.guide }).count == 143)
        for scene in current {
            let id = try #require(sources[scene.id]?.guide)
            let guide = try #require(review.guides.first { $0.id == id })
            #expect(scene.isDiscreetStudy(in: review) == (guide.discreet == true))
            #expect(!scene.isDiscreetStudy(in: hidden))
            let step = try #require(sources[scene.id]?.step)
            let scope = try #require(guide.scope)
            for language in AppLanguage.allCases {
                let label = try #require(scene.reviewSource(in: review, language: language))
                #expect(label.contains(guide.render(scope, language)))
                #expect(label.hasSuffix(guide.render(guide.steps[step - 1].text, language)))
                #expect(!label.contains("{"))
                if let variants = guide.steps[step - 1].regional {
                    for (region, variant) in variants {
                        let local = Guide(guide, language, region: region)
                        #expect(local.steps[step - 1].isRegional)
                        #expect(local.steps[step - 1].text == guide.render(variant.text, language))
                        #expect(VisualScene.guideScenes(for: local, step: step - 1, in: review).isEmpty)
                    }
                }
            }
        }
        #expect(Set(studies).isDisjoint(with: VisualScene.available(in: review) + VisualScene.previews))
        guard let source = current.first.flatMap({ sources[$0.id] }) else { return }
        let id = source.guide
        let original = try #require(files[id])
        let selected = [id: original]
        let exact = GuideLibrary(files: selected, withdrawals: list)
        #expect(VisualScene.studies(in: exact) == current.filter { sources[$0.id]?.guide == id })
        let replacement = GuideLibrary(files: [id: original + Data([32])], withdrawals: list)
        #expect(replacement.guides.count == 1)
        #expect(VisualScene.studies(in: replacement).isEmpty)
        let withdrawn = Data(#"{"format":1,"withdrawn":[{"id":"\#(id)","versions":[\#(source.version)],"date":"2026-12-27","reason":"Test"}]}"#.utf8)
        let removed = GuideLibrary(files: selected, withdrawals: withdrawn)
        #expect(removed.withdrawals.contains(id, source.version))
        #expect(VisualScene.studies(in: removed).isEmpty)
        #expect(VisualScene.studies(in: GuideLibrary(files: selected, withdrawals: Data())).isEmpty)
    }

    @Test func rockfallCoverDependsOnDistanceFromTheCliff() throws {
        func jacket(_ t: Float, valley: Bool = false) throws -> V3 {
            let parts = VisualScene.stonePath.drawing(at: t, alternate: valley).parts
            return try #require(parts.first { $0.visible && $0.shape == .turned(.jacket) }).center
        }
        let near = try jacket(0.5)
        let valley = try jacket(0.5, valley: true)
        #expect(try near == jacket(1))
        #expect(near.y < valley.y)
        #expect(try valley.z > jacket(0, valley: true).z)
        #expect(try jacket(1, valley: true).z > valley.z)
    }

    @Test(arguments: (VisualScene.homeGroups + VisualScene.outdoorGroups + VisualScene.protectionGroups).flatMap(\.scenes))
    func groupedModelsHaveAnIconAndShowTheirConditionsAtRest(_ scene: VisualScene) {
        #expect(UIImage(systemName: scene.symbol) != nil)
        guard scene.comparison != nil else { return }
        // The still positions must expose the comparison even with Reduce Motion.
        let differs = [Float(0), 0.5, 1].contains { t in
            let first = scene.drawing(at: t).parts.filter(\.visible)
            let second = scene.drawing(at: t, alternate: true).parts.filter(\.visible)
            return !first.elementsEqual(second) { a, b in
                a.center == b.center && a.size == b.size && a.shape == b.shape && a.tint == b.tint
                    && a.rotation.vector == b.rotation.vector
            }
        }
        #expect(differs)
    }

    @Test(arguments: VisualScene.allCases)
    func zoomAndLocalization(_ scene: VisualScene) {
        let start = SceneViewpoint.overview(scene)
        #expect(start.magnified(by: 10).zoom == 3)
        #expect(start.magnified(by: 0).zoom == 0.75)
        for language in AppLanguage.allCases {
            let local = AppLocale(language: language, region: "GE")
            let world = AppLocale(language: language, region: "001")
            #expect(!scene.title(local).isEmpty)
            #expect(scene.description(local) == scene.description(world))
            #expect(!scene.description(local).isEmpty)
            let joints = scene.description(local, showsJoints: true)
            #expect(joints == scene.description(world, showsJoints: true))
            #expect(!joints.isEmpty)
            #expect((joints != scene.description(local)) == scene.hasJointView)
        }
    }
}
