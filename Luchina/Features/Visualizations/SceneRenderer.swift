import RealityKit
import simd
import SwiftUI
import UIKit

struct SceneViewpoint: Equatable {
    var yaw: Float
    var elevation: Float
    var zoom: Float = 1

    static func overview(_ scene: VisualScene) -> Self {
        let angles: (Float, Float) = switch scene {
        case .height: (-0.42, 0.24)
        case .compass: (0, 1.08)
        case .flashlight: (-0.58, 0.37)
        case .apartment, .meeting: (0.47, 0.68)
        case .checkInTime: (0.28, 0.68)
        case .planCopies: (0.25, 0.78)
        case .localStatus: (-0.31, 0.25)
        case .messageDraft: (0.31, 0.28)
        case .awaitReply: (0.2, 0.21)
        case .backpack: (0.41, 0.36)
        case .hand: (-0.43, 0.21)
        case .body: (1.02, 0.16)
        case .pair: (0.31, 0.28)
        case .filter: (0.24, 0.19)
        case .alarmPress: (0.76, 0.34)
        case .pipeTap: (0.42, 0.36)
        case .canOpener: (0.27, 0.96)
        case .sealPouch: (0.36, 0.38)
        case .seatedCover: (0.75, 0.29)
        case .pillowCover: (0.16, 0.72)
        case .cabinBreath: (0.47, 0.18)
        case .floorReach: (-0.17, 0.95)
        case .exitRehearsal: (0.48, 0.39)
        case .quietCorner: (0.31, 0.42)
        case .petExit: (0.41, 0.35)
        case .waterOffer: (0.15, 0.27)
        case .adultResponse: (-0.24, 0.39)
        case .adultCall: (0.42, 0.44)
        case .adultStart: (-0.55, 0.42)
        case .adultHeel, .adultRecoil: (-0.55, 0.42)
        case .adultBreaths, .adultBlocked: (0.42, 0.40)
        case .adultDefibrillator, .adultPads, .adultClear, .adultResume: (0.95, 0.60)
        case .adultUntil: (-1.7, 0.66)
        case .recoveryBreathing: (0.30, 0.42)
        case .recoveryArm: (-0.10, 0.60)
        case .recoveryCheek: (0.35, 0.60)
        case .recoveryRoll: (0.70, 0.72)
        case .recoveryNeck: (0.45, 0.50)
        case .recoveryWatch: (1.90, 0.52)
        case .childResponse: (-0.24, 0.42)
        case .childCall: (0.42, 0.44)
        case .childAirway: (0.42, 0.42)
        case .infantAirway: (0.42, 0.42)
        case .childCheck: (0.42, 0.42)
        case .childBreaths: (0.42, 0.4)
        case .infantBreaths: (0.42, 0.4)
        case .childObject: (0.42, 0.4)
        case .childPalm: (-0.55, 0.42)
        case .infantThumbs: (0.6, 0.55)
        case .childDepth: (-0.55, 0.42)
        case .infantDepth: (0.6, 0.5)
        case .childCycle: (0.42, 0.42)
        case .childDefibrillator: (0.95, 0.6)
        case .childMode: (0.95, 0.6)
        case .childClear: (0.95, 0.6)
        case .childUntil: (-0.55, 0.55)
        case .childGasps: (0.42, 0.44)
        case .childPads: (0, 0.16)
        case .infantSupport: (-0.24, 0.24)
        case .infantBack: (-0.12, 0.84)
        case .infantTurn: (-0.22, 0.83)
        case .infantHold: (0.30, 0.38)
        case .bleedContact: (-0.48, 0.69)
        case .clothContact: (0.25, 0.51)
        case .clearWrist: (-0.27, 0.7)
        case .legSupport: (0.39, 0.78)
        case .coughExchange: (1.05, 0.18)
        case .backSupport, .childBlows: (-1.3, 0.25)
        case .abdominalGrip, .childThrusts, .chestGrip: (-0.65, 0.20)
        case .chokingCycle: (-1.15, 0.25)
        case .alignedRoll: (0.20, 0.70)
        case .clearHazards: (-0.27, 1.07)
        case .freeSpace: (-0.12, 1.09)
        case .wakingCheck: (-0.38, 0.54)
        case .coolPack: (-0.38, 0.68)
        case .coverAtRest: (0.35, 0.65)
        case .uprightSeat: (0.3, 0.19)
        case .responseWatch: (0.06, 0.26)
        case .conversationCheck: (-0.18, 0.22)
        case .introduction: (0.16, 0.25)
        case .coolingWatch: (0.16, 0.27)
        case .rinseAndCall: (0.32, 0.39)
        case .handSupervision: (0.15, 0.28)
        case .infantWarmth: (-0.57, 0.27)
        case .feedingPause: (-0.35, 0.3)
        case .sharedWarmth: (-0.42, 0.69)
        case .warmConversation: (-0.14, 0.17)
        case .sharedSeat: (0.24, 0.29)
        case .freshAir: (0.26, 0.58)
        case .shelteredRoute: (0.38, 0.71)
        case .selfCheck: (-0.07, 0.23)
        case .neighbourOffer: (-0.19, 0.31)
        case .contactMatch: (0.18, 0.98)
        case .routePartner: (0.57, 0.91)
        case .watchPan: (-0.27, 0.35)
        case .petCarer: (0.21, 0.42)
        case .quakeDrop: (1.02, 0.34)
        case .tableGrip: (0.96, 0.24)
        case .aftershockHold: (1.04, 0.28)
        case .householdDrill: (0.48, 0.31)
        case .smokeCrawl: (1.23, 0.24)
        case .strideStop: (1.07, 0.24)
        case .faceCoverDrop: (1.11, 0.46)
        case .coveredRoll: (0.41, 0.55)
        case .dustCloth: (0.64, 0.16)
        case .stillSurvey: (0.42, 0.84)
        case .shelteredHead: (0.86, 0.25)
        case .soleShuffle: (0.95, 0.34)
        case .sillJump: (1.14, 0.2)
        case .landingShuffle: (0.86, 0.42)
        case .restAfterFall: (0.68, 1.01)
        case .rollToSupport: (1.04, 0.49)
        case .riseToSeat: (1.13, 0.3)
        case .hipLandmarks: (0.57, 0.68)
        case .supportedRest: (1.05, 0.18)
        case .cabinMobility: (0.94, 0.19)
        case .mealAtRest: (-0.69, 0.32)
        case .lipContour: (0.56, 0.09)
        case .irritationSites: (0.32, 0.13)
        case .armDrift: (-0.17, 0.18)
        case .oneBodySide: (0.16, 0.12)
        case .mouthCorner: (0.0, 0.04)
        case .droopingLids: (-0.08, 0.04)
        case .chestPaths: (0.08, 0.14)
        case .chestToBack: (1.46, 0.32)
        case .neckReference: (1.38, 0.08)
        case .wakefulness: (0.13, 0.08)
        case .earLandmarks: (1.02, 0.18)
        case .biteLocations: (0.41, 0.18)
        case .infantScalp: (-0.92, 0.82)
        case .infantTone: (-0.22, 0.52)
        case .childEyeContour: (-0.36, 0.07)
        case .childBreathing: (0.74, 0.36)
        case .feverLayers: (0.24, 0.91)
        case .spongeWash: (-0.23, 0.94)
        case .eyewearAside: (0.32, 0.83)
        case .eyeFlow: (0.71, 0.39)
        case .openEye: (0.22, 0.29)
        case .dustRinse: (-0.28, 0.2)
        case .coolPatch: (0.19, 0.66)
        case .looseCuff: (0.26, 0.72)
        case .heatSkin: (-0.29, 0.12)
        case .coolCloth: (0.63, 0.28)
        case .evacuationWear: (0.43, 0.23)
        case .winterLayers: (0.42, 0.18)
        case .coldDoorway: (0.42, 0.49)
        case .seatedShiver: (0.34, 0.2)
        case .underArms: (0.31, 0.25)
        case .dressedHand: (0.19, 0.46)
        case .feetAtRest: (0.62, 0.22)
        case .keyPass: (-0.11, 0.58)
        case .doorBackCheck: (-0.72, 0.29)
        case .linerChange: (0.32, 0.63)
        case .floodTin: (0.25, 0.57)
        case .tinBeforeHeat: (0.24, 0.57)
        case .storedWater: (-0.22, 0.39)
        case .wristDrops: (-0.16, 0.26)
        case .stingClear: (-0.31, 0.36)
        case .bitePressure: (0.23, 0.32)
        case .biteWash: (-0.23, 0.82)
        case .biteDressing: (-0.13, 0.48)
        case .filmEdges: (0.41, 0.39)
        case .waterproofPatch: (-0.29, 0.67)
        case .powderAway: (0.28, 0.63)
        case .chemicalCall: (0.22, 0.51)
        case .protectEye: (-0.42, 0.31)
        case .freeFinger: (-0.55, 0.66)
        case .waterCheck: (0.21, 1.05)
        case .careWash: (-0.19, 0.83)
        case .soapBetweenFingers: (0.17, 0.63)
        case .gelCoverage: (-0.22, 0.6)
        case .soapInstead: (0.2, 0.69)
        case .tapDecision: (-0.26, 0.53)
        case .wipeAndGel: (0.24, 0.74)
        case .floodSkin: (0.18, 0.66)
        case .cleanupHands: (-0.21, 0.76)
        case .separateBedding: (0.22, 0.74)
        case .workClothes: (-0.22, 0.68)
        case .emberSoak: (0.19, 0.57)
        case .beadSweep: (-0.19, 0.64)
        case .airIntakes: (0.28, 0.32)
        case .floodFloors: (-0.24, 0.2)
        case .probeLine: (0.23, 0.36)
        case .ripEscape: (-0.12, 0.94)
        case .snowBed: (0.32, 0.42)
        case .waveSeries: (-0.27, 0.59)
        case .tickLift: (-0.55, 0.21)
        case .forwardSeat: (1.01, 0.06)
        case .roomSurvey: (-0.26, 0.12)
        case .insideLatch: (0.37, 0.32)
        case .shopOrPasserby: (-0.24, 0.66)
        case .bookedTaxi: (0.19, 0.91)
        case .paperBag: (-0.24, 0.39)
        case .campDaylight: (0.37, 0.53)
        case .creekRise: (0.24, 0.5)
        case .deadLimb: (-0.36, 0.37)
        case .fallPaths: (0.27, 0.37)
        case .ridgeExposure: (-0.26, 0.36)
        case .tentAspect: (0.49, 0.61)
        case .sparkGap: (-0.32, 0.64)
        case .bearSpacing: (0.14, 0.85)
        case .fireVeto: (0.3, 0.47)
        case .coveredAir: (0.29, 0.41)
        case .fireClearance: (-0.24, 0.36)
        case .clearRing: (0.38, 0.73)
        case .toolsFirst: (-0.27, 0.48)
        case .woodLayers: (0.23, 0.55)
        case .flameLimits: (-0.25, 0.35)
        case .brushAlarm: (0.23, 0.56)
        case .fireToWater: (-0.31, 0.58)
        case .lastHeat: (0.27, 0.42)
        case .buriedGlow: (0.24, 0.23)
        case .scrapeLogs: (0.3, 0.62)
        case .pourAgain: (-0.26, 0.47)
        case .ashHover: (0.24, 0.28)
        case .rimAlarm: (0.23, 0.56)
        case .tentExit: (-0.35, 0.59)
        case .passengerHelp: (-0.19, 0.81)
        case .tentFlap: (0.28, 0.47)
        case .coolingGrill: (0.24, 0.55)
        case .levelCooksite: (-0.18, 0.79)
        case .outsideCylinder: (-0.3, 0.48)
        case .cabinAlarm: (0.3, 0.27)
        case .stoveExit: (0.34, 0.68)
        case .fluePath, .coEscape, .cylinderRetreat, .chimneySparks, .smokeRetreat, .cylinderHeat, .stairwellExit, .detectorExit: (-0.18, 0.57)
        case .alarmCheck, .generatorExhaust, .boilerSoot, .uprightBottle, .winterFlue: (0.21, 0.35)
        case .stoveSurvey: (-0.24, 0.37)
        case .stoveGap: (0.22, 0.59)
        case .stoveStarters: (-0.23, 0.45)
        case .fuelBasket: (0.26, 0.54)
        case .stoveService: (0.44, 0.32)
        case .ashLid: (-0.29, 0.43)
        case .wildfireLeave: (-0.29, 0.69)
        case .wildfireLights: (0.28, 0.45)
        case .smokeRoom: (0.13, 0.63)
        case .shelterBulletin: (-0.32, 0.81)
        case .clearLot: (0.23, 0.97)
        case .wildfireDrill: (-0.1, 0.9)
        case .buriedHeat: (-0.24, 0.29)
        case .wetRubble: (0.24, 0.35)
        case .stopDropRoll: (0.78, 0.56)
        case .sealDoor: (0.27, 0.37)
        case .windowSignal: (-0.12, 0.17)
        case .panExit: (0.25, 0.45)
        case .ovenClosed: (0.25, 0.45)
        case .packExit: (0.25, 0.45)
        case .vehicleExit: (0.25, 0.85)
        case .recirculation: (-0.16, 1.10)
        case .spillExit: (-0.31, 0.72)
        case .spreadBlocks: (0.2, 0.62)
        case .shardWrap: (0.27, 0.48)
        case .beadLift: (-0.24, 0.46)
        case .absorbentPatch: (0.27, 0.56)
        case .wasteLayers: (-0.34, 0.42)
        case .airAfterSpill: (-0.42, 0.55)
        case .innerShelter: (0.36, 0.46)
        case .coverThenMove: (0.93, 0.3)
        case .dustyCoat: (-0.48, 0.23)
        case .washAfterDust: (-0.4, 0.38)
        case .shelterWait: (0.34, 0.35)
        case .wipeSeals: (0.21, 0.51)
        case .returnNotice: (-0.26, 0.58)
        case .dryRefuge: (-0.37, 0.51)
        case .leaveTrailer: (0.25, 0.39)
        case .roadCover: (0.24, 0.56)
        case .wheelGap: (-0.18, 0.36)
        case .reportWire: (-0.26, 0.47)
        case .stormKit: (0.22, 0.54)
        case .wetEquipment: (-0.3, 0.51)
        case .crashPerimeter: (0.34, 0.72)
        case .crashWarningLights: (0.24, 0.34)
        case .crashReport: (0.14, 0.98)
        case .crashCabin: (0.31, 0.32)
        case .crashResponse: (0.25, 0.48)
        case .crashDressing: (0.16, 0.37)
        case .crashCover: (-0.26, 0.59)
        case .fieldStop: (0.24, 0.48)
        case .fieldVoice: (0.11, 0.22)
        case .fieldSurvey: (0.25, 0.96)
        case .fieldRetreat: (-0.23, 0.71)
        case .fieldHelp: (0.24, 0.38)
        case .fieldVerge: (0.28, 0.78)
        case .fieldBoundaries: (-0.23, 0.71)
        case .waterCircuits: (0.14, 0.24)
        case .separateWater: (0.15, 0.22)
        case .washStation: (0.23, 0.38)
        case .linedBucket: (0.31, 0.86)
        case .cleanBoundary: (-0.24, 0.53)
        case .shelterLayers: (-0.19, 0.42)
        case .shelterDoor: (0.14, 0.35)
        case .shelterRock: (-0.15, 0.34)
        case .tarpRunoff: (-0.38, 0.34)
        case .snowTrench: (-0.18, 0.36)
        case .shelterMarker: (-0.24, 0.82)
        case .shelterWatch: (0.15, 0.25)
        case .secondSlab: (0.32, 0.53)
        case .snowSearchTeam: (-0.33, 0.52)
        case .shovelRamp: (0.63, 0.44)
        case .breathingAccess: (-0.31, 0.39)
        case .snowInsulation: (0.29, 0.71)
        case .snowRunout: (-0.42, 0.32)
        case .partnerSnowKit: (0.29, 0.29)
        case .slideDeparture: (-0.34, 0.5)
        case .debrisAscent: (0.37, 0.42)
        case .debrisBridge: (0.47, 0.59)
        case .bankWarning: (-0.36, 0.38)
        case .slideCall: (-0.32, 0.5)
        case .slideWitness: (0.31, 0.55)
        case .slideDamage: (-0.47, 0.4)
        case .thunderShelter: (0.34, 0.36)
        case .thunderRidge: (-0.22, 0.41)
        case .thunderSeparation: (-0.18, 0.71)
        case .thunderBoat: (-0.35, 0.31)
        case .thunderRoom: (0.34, 0.46)
        case .urgentDrop: (0.23, 0.26)
        case .highArrival: (-0.25, 0.37)
        case .contourRest: (0.26, 0.38)
        case .descentTiming: (0.23, 0.27)
        case .overnightProfile: (-0.23, 0.29)
        case .coldGasp: (-0.35, 0.18)
        case .coldRecline: (0.28, 0.68)
        case .coldSupport: (-0.48, 0.39)
        case .coldLanding: (0.3, 0.44)
        case .coldHuddle: (-0.55, 0.29)
        case .coldShelter: (0.31, 0.49)
        case .coldVest: (-0.38, 0.32)
        case .iceBeacon: (-0.21, 0.4)
        case .iceVoice: (0.22, 0.63)
        case .iceReach: (0.13, 0.33)
        case .iceCast: (-0.26, 0.95)
        case .iceWait: (-0.25, 0.38)
        case .iceCollar: (-0.39, 0.25)
        case .iceLip: (0.16, 0.53)
        case .iceRoll: (-0.27, 0.7)
        case .iceScull: (0.19, 0.75)
        case .iceAftercare: (0.23, 0.44)
        case .bankBeacon: (-0.21, 0.4)
        case .bankVoice: (0.22, 0.63)
        case .bankReach: (0.13, 0.33)
        case .bankCast: (-0.26, 0.95)
        case .bankWait: (-0.25, 0.38)
        case .bankLayers: (0.21, 0.42)
        case .riverStop: (0.24, 0.63)
        case .riverPace: (-0.27, 0.8)
        case .riverBuckles: (-0.36, 0.21)
        case .riverRehearsal: (-0.21, 0.3)
        case .riverPole: (-0.68, 0.32)
        case .riverShuffle: (0.59, 0.49)
        case .riverDrift: (0.25, 0.85)
        case .riverDryLayers: (-0.36, 0.34)
        case .ripSurface: (0.24, 0.82)
        case .ripFooting: (1.1, 0.29)
        case .ripSignal: (0.18, 0.38)
        case .ripWitness: (-0.3, 0.65)
        case .ripBreakers: (0.26, 0.9)
        case .floatFirst: (0.31, 0.42)
        case .lowHead: (0.32, 0.11)
        case .lastSight: (0.25, 0.91)
        case .overboardPoint: (0.21, 0.62)
        case .invertedHull: (0.64, 0.6)
        case .jacketFit: (0.77, 0.22)
        case .sideWindow: (0.16, 0.17)
        case .unevenIce: (0.13, 0.08)
        case .floeSignal: (0.22, 0.52)
        case .petFromShore: (0.33, 0.43)
        case .tideGap: (0.42, 0.56)
        case .coastWarning: (0.24, 0.71)
        case .coastShaking: (-0.61, 0.29)
        case .coastAscent: (-0.29, 0.47)
        case .coastDamage: (-0.14, 0.84)
        case .coastTimber: (-0.41, 0.54)
        case .coastVessel: (0.22, 0.6)
        case .coastDebris: (-0.35, 0.54)
        case .trailDistance: (-0.11, 0.71)
        case .trailContact: (-0.14, 1.02)
        case .trailBearing: (0.13, 1.02)
        case .trailDrop: (0.73, 0.54)
        case .trailWarmth: (0.16, 0.34)
        case .trailReply: (0.21, 0.64)
        case .trailReturn: (-0.13, 1)
        case .signalReport: (-0.12, 1.12)
        case .signalDraft: (0.15, 1.09)
        case .signalCadence: (0.19, 0.94)
        case .signalDirection: (-0.18, 0.62)
        case .signalClearing: (0, 1.24)
        case .signalPosition: (0.12, 0.79)
        case .beaconSky: (0.36, 0.54)
        case .childLandmark: (0.23, 0.57)
        case .lastKnownPoint: (-0.09, 1.02)
        case .positionAndPin: (0.12, 0.97)
        case .compareReception: (0.07, 1.1)
        case .visibleBivouac: (0.24, 0.52)
        case .navigationKit: (-0.22, 0.91)
        case .routeOptions: (0.09, 1.14)
        case .orientMap: (0, 1.24)
        case .slabEdge: (0.15, 0.44)
        case .canyonExit: (0.28, 0.51)
        case .feetDownstream: (-0.14, 0.92)
        case .bankObserver: (0.26, 0.43)
        case .checkApproach: (0.15, 0.47)
        case .stonePath: (-0.08, 0.37)
        case .snowRegroup: (0.18, 0.43)
        case .smokeExit: (-0.14, 0.43)
        case .dryTerrace: (0.34, 0.51)
        case .shadePause: (0.08, 0.24)
        case .shadeLayers: (-0.22, 0.31)
        case .rainBarrier: (0.24, 0.31)
        case .bearDistance: (0.06, 0.47)
        case .animalCorridor: (-0.18, 0.7)
        case .waterChoice: (0.27, 0.65)
        case .campWash: (0.14, 0.7)
        case .noseTransport: (-0.28, 0.62)
        case .noseContact: (0.62, -0.1)
        case .noseInterval: (-0.07, 1.06)
        case .noseReview: (-0.08, 1.04)
        case .snakeDistance: (-0.14, 0.47)
        case .snakeUrgency: (-0.08, 0.85)
        case .snakeSupport: (-0.15, 0.74)
        case .snakeClasp: (0.54, 0.47)
        case .snakeRecall: (-0.1, 0.8)
        case .tickAllergy: (-0.08, 0.98)
        case .tickTips: (-0.3, 0.31)
        case .tickClean: (-0.38, 0.63)
        case .tickHistory: (-0.21, 0.91)
        case .tickInspection: (0.08, 0.31)
        case .tickCuff: (-0.22, 0.41)
        case .searchPriority: (-0.18, 0.83)
        case .searchNoWait: (-0.08, 0.78)
        case .searchTimes: (-0.09, 0.99)
        case .searchAlert: (0.09, 0.85)
        case .searchThreshold: (-0.38, 0.63)
        case .searchCompanion: (-0.14, 0.84)
        case .searchFolder: (-0.14, 1.02)
        case .refugeExit: (-0.23, 0.77)
        case .refugeSight: (-0.37, 0.58)
        case .refugeBarrier: (0.23, 0.48)
        case .refugeListen: (-0.14, 0.96)
        case .refugeReport: (0.13, 0.92)
        case .refugeVisitors: (-0.21, 0.66)
        case .refugeHands: (0.11, 0.13)
        case .refugeAid: (0.18, 0.68)
        case .refugeOutside: (-0.15, 0.62)
        case .refugePassage: (0.2, 0.86)
        case .refugeWait: (-0.13, 0.44)
        case .refugeLocation: (-0.07, 0.86)
        case .refugeInspection: (0.21, 0.69)
        case .refugeNoChase: (-0.14, 0.82)
        case .refugeAfter: (0.2, 0.74)
        case .refugeInjury: (-0.11, 0.84)
        case .refugeRecall: (-0.12, 0.98)
        case .refugeIssuers: (0.09, 0.79)
        case .refugeShop: (-0.26, 0.6)
        case .refugeShout: (0.1, 0.45)
        case .refugeWitnesses: (-0.22, 0.72)
        case .refugeFollowup: (0.11, 0.91)
        case .quietRequest: (-0.18, 0.33)
        case .dailyRhythm: (-0.23, 0.82)
        case .privateRecall: (0.13, 0.75)
        case .visibleHands: (0.18, 0.59)
        case .publicDestination: (-0.17, 0.54)
        case .effectsCase: (-0.29, 0.82)
        case .secondLine: (0.08, 1.08)
        case .policeLine: (-0.18, 1.04)
        case .callNotes: (0.18, 0.93)
        case .recordingNotice: (0.14, 0.97)
        case .limitedCircle: (-0.2, 0.79)
        case .litStore: (-0.12, 0.76)
        case .streetVoice: (-0.18, 0.52)
        case .onFootAlarm: (-0.21, 0.58)
        case .securedCar: (-0.57, 0.39)
        case .sharedTraces: (-0.19, 0.46)
        case .rememberedContacts: (0.13, 0.69)
        case .outsideKit: (-0.22, 0.74)
        case .privateDetails: (0.16, 0.5)
        case .publicSquare: (0.15, 0.64)
        case .twoMeetingTimes: (-0.13, 0.73)
        case .ownReturn: (0.12, 0.74)
        case .pourInView: (-0.13, 0.33)
        case .unblockedExit: (-0.16, 0.65)
        case .leaveGlass: (0.12, 0.59)
        case .callBeside: (-0.18, 0.18)
        case .escortedReturn: (0.12, 0.61)
        case .vesselCover: (-0.24, 0.34)
        case .leaveTogether: (-0.14, 0.69)
        case .roomOpenings: (-0.3, 0.38)
        case .childDestinations: (0.12, 0.76)
        case .restrictedLink: (-0.21, 0.83)
        case .supportChoices: (0.18, 0.66)
        case .lateSymptoms: (0.09, 1.02)
        case .listeningPause: (-0.17, 0.26)
        case .offerChoices: (0.1, 0.59)
        case .supportRemains: (-0.23, 0.59)
        case .imageFingerprint: (0.16, 0.9)
        case .otherDevice: (-0.24, 0.68)
        case .groundGradient, .swollenCell, .daylightArray: (-0.27, 0.85)
        case .cableHeating: (-0.82, 0.44)
        case .reverseSupply, .wetPanel, .exhaustPath, .usableCharge, .coolerSeal: (0.32, 0.33)
        case .quakeHazards: (-0.45, 0.6)
        case .wallFixing: (0.45, 0.35)
        case .shelfLatch: (0.45, 0.42)
        case .bedClear: (0.35, 0.6)
        case .sinkDrip: (0.3, 0.25)
        case .snowVent: (0.45, 0.35)
        case .sealedRoom: (0.5, 0.35)
        case .pramCover: (0.45, 0.42)
        case .clearPath: (-0.35, 0.7)
        case .emptyCot: (0.45, 0.42)
        case .snowTailpipe: (0.35, 0.45)
        case .closedBridge: (0.5, 0.5)
        case .hiddenWashout: (0.35, 0.8)
        case .behindBarrier: (0.3, 0.65)
        case .mudflowValley: (0.4, 0.55)
        case .threeRoutes: (0.2, 0.9)
        case .canDamage: (0.45, 0.42)
        case .probeCenter: (0.2, 0.25)
        case .rawBelow: (0.45, 0.42)
        case .shallowBoxes: (0.45, 0.42)
        case .cupLevel: (-0.3, 0.3)
        case .coolerPacks: (0.45, 0.42)
        case .wetInside: (0.45, 0.42)
        case .beltedCarrier: (0.45, 0.42)
        case .upperWindow: (0.45, 0.42)
        case .openSky: (0.45, 0.42)
        case .toothCrown: (-0.5, 0.2)
        case .sealedPart: (0.45, 0.42)
        case .coldCloth: (0.3, 0.3)
        case .dogTowels: (0.2, 0.5)
        }
        return Self(yaw: angles.0, elevation: angles.1)
    }

    var direction: V3 {
        [sin(yaw) * cos(elevation), sin(elevation), cos(yaw) * cos(elevation)]
    }

    func magnified(by factor: Float) -> Self {
        var copy = self
        copy.zoom = min(3, max(0.75, zoom * factor))
        return copy
    }
}

extension SceneDrawing.Part {
    func layoutBounds(face: @autoclosure () -> BoundingBox = SceneMeshes.faceBounds) -> BoundingBox {
        let m = simd_float3x3(rotation)
        var origin = center
        var extent = size
        if shape == .face {
            let box = face()
            origin += rotation.act(box.center * size)
            extent *= box.extents
        }
        let half = (abs(m.columns.0) * extent.x + abs(m.columns.1) * extent.y + abs(m.columns.2) * extent.z) * 0.5
        return BoundingBox(min: origin - half, max: origin + half)
    }
}

struct SceneLayout {
    private(set) var bounds = BoundingBox()
    private(set) var moving = Set<Int>()
    private(set) var movingJoints = Set<Int>()
    private(set) var movingPeople = Set<Int>()
    private(set) var actingPeople = Set<Int>()
    private(set) var reach: [V3] = []
    private(set) var jointReach: [V3] = []
    private var travel: [BoundingBox] = []

    init(_ scene: VisualScene) {
        include(scene, joints: false)
        if scene.hasJointView { include(scene, joints: true) }
        for box in travel { bounds.formUnion(box) }
    }

    private mutating func include(_ scene: VisualScene, joints: Bool) {
        let first = scene.drawing(at: 0, showsJoints: joints), start = first.parts
        var bodies = first.people.map { Array(repeating: BoundingBox(), count: $0.boxes.count) }
        var boxes = Array(repeating: BoundingBox(), count: start.count)
        var largest = start.map(\.size)
        let patient: Float = scene.story?.helpersMovePatient == true ? .infinity : 0.1
        for alternate in scene.comparison != nil ? [false, true] : [false] {
            for frame in 0 ... 16 {
                let drawing = frame == 0 && !alternate ? first :
                    scene.drawing(at: Float(frame) / 16, alternate: alternate, showsJoints: joints)
                let parts = drawing.parts
                for (index, part) in parts.enumerated() {
                    let initial = start[index]
                    if initial.center != part.center || initial.size != part.size ||
                        initial.rotation.vector != part.rotation.vector || initial.visible != part.visible {
                        if joints { movingJoints.insert(index) } else { moving.insert(index) }
                    } else if frame != 0 || alternate {
                        continue
                    }
                    guard part.visible else { continue }
                    largest[index] = simd_max(largest[index], part.size)
                    boxes[index].formUnion(part.layoutBounds())
                }
                for (person, figure) in drawing.people.enumerated() {
                    let far = zip(first.people[person].joints.positions, figure.joints.positions).map { simd_distance($0, $1) }.max() ?? 0
                    if far > 0.002 { movingPeople.insert(person) }
                    if far > (figure.person.look.isPatient ? patient : 0.002) { actingPeople.insert(person) }
                    guard figure.visible else { continue }
                    for (joint, box) in figure.boxes.enumerated() {
                        bodies[person][joint].formUnion(box.center - box.half)
                        bodies[person][joint].formUnion(box.center + box.half)
                    }
                }
            }
        }
        travel.append(contentsOf: (boxes + bodies.flatMap(\.self)).filter { !$0.isEmpty })
        if joints { jointReach = largest } else { reach = largest }
    }

    func framing(_ view: SceneViewpoint, aspect: Float) -> (center: V3, halfSpan: Float) {
        let right = V3(cos(view.yaw), 0, -sin(view.yaw))
        let up = simd_cross(view.direction, right)
        let origin = bounds.center
        var low = SIMD2<Float>(repeating: .infinity)
        var high = -low
        for box in travel {
            let offset = box.center - origin
            let point = SIMD2(simd_dot(offset, right), simd_dot(offset, up))
            let half = SIMD2(simd_dot(abs(right), box.extents), simd_dot(abs(up), box.extents)) * 0.5
            low = simd_min(low, point - half)
            high = simd_max(high, point + half)
        }
        let mid = (high + low) * 0.5
        let size = high - low
        let span = max(size.y, size.x / max(0.1, aspect))
        return (origin + right * mid.x + up * mid.y, 0.54 * span / view.zoom)
    }
}

extension VisualScene {
    func poses(joints: Bool = false) -> [[SceneDrawing.Part]] {
        (comparison == nil ? [false] : [false, true]).flatMap { alternate in
            (0 ... 16).map { drawing(at: Float($0) / 16, alternate: alternate, showsJoints: joints).parts }
        }
    }
}

@MainActor private struct SceneLayer {
    let root = Entity()
    private(set) var nodes: [ModelEntity] = []
    private(set) var baseSizes: [V3] = []
    let lifts: [Float]

    init(_ scene: VisualScene, joints: Bool = false, reach: [V3], meshes: inout SceneMeshes) throws {
        let poses = scene.poses(joints: joints)
        lifts = SceneDrawing.lifts(in: poses)
        for (part, reach) in zip(poses[0], reach) {
            let resource = try meshes.mesh(for: part, reach: reach)
            let node = ModelEntity(mesh: resource.mesh, materials: [])
            if part.tint == .glass { node.components.set(DynamicLightShadowComponent(castsShadow: false)) }
            root.addChild(node)
            nodes.append(node)
            baseSizes.append(resource.size)
        }
    }
}

@MainActor struct SceneBody {
    let root: Entity
    private let model: ModelEntity
    private let gear: ModelEntity?
    private let order: [Int]
    private let parts: [any RealityKit.Material]
    private let gearParts: [any RealityKit.Material]

    enum Failure: Error { case noSkeleton, unknownJoint }

    private static let openSkin: [CGFloat] = [0.97, 0.90, 0.86]

    static func load(_ look: ScenePerson.Look = .patient) async throws -> Entity { try await load(file: look.file) }

    static func load(file: String) async throws -> Entity {
        guard let url = Bundle.main.url(forResource: file, withExtension: "usdz") else { throw CocoaError(.fileNoSuchFile) }
        return try await Entity(contentsOf: url)
    }

    init(_ source: Entity, mesh: MeshResource, gear: (source: Entity, mesh: MeshResource)? = nil) throws {
        root = Entity()
        model = try Self.copy(source, mesh: mesh, to: root)
        self.gear = try gear.map { [root] in try Self.copy($0.source, mesh: $0.mesh, to: root) }
        parts = model.model?.materials ?? []
        gearParts = self.gear?.model?.materials ?? []
        order = try model.jointNames.map { path in
            guard let joint = BodyRig.bundled?.adult.find(path.split(separator: "/").last.map(String.init) ?? path) else { throw Failure.unknownJoint }
            return joint
        }
        guard self.gear == nil || self.gear?.jointNames.count == model.jointNames.count else { throw Failure.unknownJoint }
    }

    private static func copy(_ source: Entity, mesh: MeshResource, to root: Entity) throws -> ModelEntity {
        let copy = source.clone(recursive: true)
        guard let model = skinned(copy) else { throw Failure.noSkeleton }
        model.model?.mesh = mesh
        model.components.set(BlendShapeWeightsComponent(weightsMapping: BlendShapeWeightsMapping(meshResource: mesh)))
        root.addChild(copy)
        return model
    }

    var materials: [any RealityKit.Material] { model.model?.materials ?? [] }
    var gearMaterials: [any RealityKit.Material] { gear?.model?.materials ?? [] }
    var partNames: Set<String> { Set(parts.compactMap(\.name)) }
    var shapeNames: Set<String> {
        Set(model.components[BlendShapeWeightsComponent.self]?.weightSet.flatMap(\.weightNames) ?? [])
    }

    /// The virtual GPU of a CI machine stops for seconds when it bends a mesh. macOS then stops the graphics of the simulator, and the app stops with it.
    /// shortcut: on a virtual machine, people stand still in the rest pose, so check the poses on a Mac or an iPhone. Remove this when `scenes` passes in CI without it.
    nonisolated static let bends: Bool = {
        #if targetEnvironment(simulator)
        var virtual: Int32 = 0, size = MemoryLayout<Int32>.size
        return sysctlbyname("kern.hv_vmm_present", &virtual, &size, nil, 0) != 0 || virtual == 0
        #else
        return true
        #endif
    }()

    /// A mesh that does not bend has no skeleton and no shapes.
    static func mesh(_ source: Entity, bareChest: Bool, only shown: Set<String>? = nil, covered: ((String, V3) -> Bool)? = nil, bends: Bool = true) throws -> MeshResource {
        guard let model = skinned(source)?.model else { throw Failure.noSkeleton }
        let hidden = Set(model.materials.indices.filter { index in
            let name = model.materials[index].name ?? ""
            return shown.map { !$0.contains(name) } ?? (name == (bareChest ? "Shirt" : "SkinUnderShirt"))
        })
        guard !hidden.isEmpty || !bends || covered != nil else { return model.mesh }
        var contents = model.mesh.contents
        let names = model.materials.map(\.name)
        if !bends { contents.skeletons = MeshSkeletonCollection() }
        contents.models = MeshModelCollection(contents.models.map { model in
            var model = model
            model.parts = MeshPartCollection(model.parts.filter { !hidden.contains($0.materialIndex) }.map { part in
                var part = part
                if let covered, let name = names[part.materialIndex], ["Hair", "Skin"].contains(name) { trim(&part) { covered(name, $0) } }
                guard !bends else { return part }
                (part.skeletonID, part.jointInfluences) = (nil, nil)
                for name in part.blendShapeNames { part.setBlendShapeOffsets(named: name, buffer: nil) }
                return part
            })
            return model
        })
        return try MeshResource.generate(from: contents)
    }

    static func covered(by gear: Entity, _ worn: Set<ScenePerson.Gear>) throws -> ((String, V3) -> Bool)? {
        guard !worn.isDisjoint(with: [.hat, .jacket]) else { return nil }
        guard let model = skinned(gear)?.model else { throw Failure.noSkeleton }
        var hat = BoundingBox.empty
        for part in model.mesh.contents.models.flatMap({ $0.parts }) where model.materials[part.materialIndex].name == ScenePerson.Gear.hat.rawValue {
            for point in part.positions.elements { hat.formUnion(point) }
        }
        let edge = hat.min + [0, 0.02, 0]
        let arms = BodyPose.Side.allCases.map { side in ["upperarm01", "lowerarm01", "wrist"].map { BodyRig.adult.position($0 + side.suffix) } }
        func sleeved(_ point: V3) -> Bool {
            arms.contains { arm in
                let cuff = arm[2] + 0.07 * simd_normalize(arm[1] - arm[2])
                return [(arm[0], arm[1]), (arm[1], cuff)].contains { start, end in
                    let way = end - start, along = simd_dot(point - start, way) / simd_length_squared(way)
                    return along > 0 && along < 1 && simd_distance(point, start + way * along) < 0.08
                }
            }
        }
        return { part, point in
            switch part {
            case "Hair": worn.contains(.hat) && all(point .>= edge) && point.x <= hat.max.x && point.z <= hat.max.z
            case "Skin": worn.contains(.jacket) && sleeved(point)
            default: false
            }
        }
    }

    private static func trim(_ part: inout MeshResource.Part, _ covered: (V3) -> Bool) {
        guard let corners = part.triangleIndices?.elements else { return }
        let points = part.positions.elements.map(covered)
        guard points.contains(true) else { return }
        var open: [UInt32] = []
        open.reserveCapacity(corners.count)
        for start in stride(from: 0, to: corners.count, by: 3) {
            let (a, b, c) = (corners[start], corners[start + 1], corners[start + 2])
            guard !points[Int(a)] || !points[Int(b)] || !points[Int(c)] else { continue }
            open.append(a)
            open.append(b)
            open.append(c)
        }
        part.triangleIndices = MeshBuffer(open)
    }

    private static func skinned(_ entity: Entity) -> ModelEntity? {
        if let model = entity as? ModelEntity, !model.jointNames.isEmpty { return model }
        return entity.children.lazy.compactMap { skinned($0) }.first
    }

    func pose(_ figure: SceneDrawing.Figure) {
        let local = figure.joints.local, scale = figure.person.scale
        let transforms = order.map { Transform(scale: .one, rotation: local[$0].rotation, translation: local[$0].translation / scale) }
        root.isEnabled = figure.visible
        root.scale = V3(repeating: scale)
        model.jointTransforms = transforms
        gear?.jointTransforms = transforms
        for model in [model, gear].compactMap(\.self) { bend(model, figure, local) }
    }

    private func bend(_ model: ModelEntity, _ figure: SceneDrawing.Figure, _ local: [(translation: V3, rotation: simd_quatf)]) {
        guard var shapes = model.components[BlendShapeWeightsComponent.self] else { return }
        let down = max(0, -figure.joints.turn("head").inverse.act(figure.joints.turn("eye_L").act([0, 0, 1])).y)
        for set in shapes.weightSet.indices {
            for (index, name) in shapes.weightSet[set].weightNames.enumerated() {
                shapes.weightSet[set].weights[index] = switch name {
                case "ChestPress": figure.person.press
                case "ChestRise": figure.person.breath
                case "EyesClosed": max(figure.person.eyesClosed, 1.3 * down)
                default: figure.person.expression[name] ?? figure.person.look.rig.shapes[name].map { $0.weight(local[$0.joint].rotation) } ?? 0
                }
            }
        }
        model.components.set(shapes)
    }

    func paint(_ person: ScenePerson, mark: SceneTint?, _ material: (SceneTint) -> PhysicallyBasedMaterial) {
        let look = person.look
        func painted(_ part: any RealityKit.Material) -> any RealityKit.Material {
            let picture = part as? PhysicallyBasedMaterial
            func surface(_ tint: SceneTint, roughness: Float) -> PhysicallyBasedMaterial {
                var surface = material(tint)
                surface.metallic = 0.0
                surface.clearcoat = 0.0
                surface.roughness = .init(floatLiteral: roughness)
                surface.baseColor.texture = picture?.baseColor.texture
                if let bumps = picture?.normal { surface.normal = bumps }
                return surface
            }
            func cloth(_ tint: SceneTint) -> PhysicallyBasedMaterial {
                var cloth = surface(mark == nil ? tint : .ink, roughness: 0.92)
                cloth.sheen = .init(tint: UIColor(white: 0.32, alpha: 1))
                return cloth
            }
            switch part.name {
            case "Skin", "SkinUnderShirt", "ArmLeft", "ArmRight":
                var skin = surface(mark ?? (look.isPatient ? .skin : .helperSkin), roughness: 0.62)
                skin.specular = 0.32
                if let space = CGColorSpace(name: CGColorSpace.sRGB), let tone = skin.baseColor.tint.cgColor
                    .converted(to: space, intent: .defaultIntent, options: nil)?.components {
                    let open = zip(tone, Self.openSkin).map { $0 / $1 }
                    let top = max(1, open.max() ?? 1)
                    skin.baseColor.tint = UIColor(red: open[0] / top, green: open[1] / top, blue: open[2] / top, alpha: 1)
                }
                return skin
            case "Hair":
                let hair: SceneTint = look == .older || look == .patient ? .grayHair : look.file == "second" ? .darkHair : .chestnut
                return surface(mark == nil ? hair : .graphite, roughness: 0.55)
            case "Shirt", "SleeveLeft", "SleeveRight": return cloth(person.shirt ?? (look.isPatient ? .sage : look == .helper ? .blue : .teal))
            case "Trousers": return cloth(look == .infant ? .sage : look.isPatient ? .slate : .graphite)
            case "Shoes": return cloth(look == .helper ? .slate : .graphite)
            case "Soles": return surface(.porcelain, roughness: 0.8)
            default:
                guard let gear = part.name.flatMap(ScenePerson.Gear.init), let tint = person.gear[gear] else { return part }
                return tint.map(cloth) ?? (mark == nil ? part : cloth(.ink))
            }
        }
        model.model?.materials = parts.map(painted)
        gear?.model?.materials = gearParts.map(painted)
    }
}

@MainActor final class SceneRenderer {
    private let camera = Entity()
    private let model = Entity()
    private let scene: VisualScene
    private let layout: SceneLayout
    private let surface: SceneLayer
    private let joints: SceneLayer?
    private var bodies: [SceneBody] = []
    private var clock: Float = 0
    private var posed = false
    private var life: EventSubscription?
    /// The time since the last pose of a person at rest.
    private var rest: Float = 0
    var visible = true {
        didSet { if visible != oldValue { model.isEnabled = visible } }
    }
    private var shadows: [ModelEntity] = []
    private var floor: ModelEntity?
    private var materials: [SceneTint: PhysicallyBasedMaterial] = [:]
    private var colors: [SceneTint?] = []
    private var darkMode: Bool?
    private var contrast = false
    private var view: SceneViewpoint?
    private var ratio: Float = 0
    private var pose: SceneDrawing
    private var progress: Float?
    private var alternate = false
    private var highlight: Bool?

    init(_ scene: VisualScene) async throws {
        self.scene = scene
        guard BodyRig.bundled != nil else { throw SceneBody.Failure.noSkeleton }
        let studio = try await SceneStudio.light()
        model.components.set(ImageBasedLightComponent(source: .single(studio)))
        model.components.set(ImageBasedLightReceiverComponent(imageBasedLight: model))
        layout = SceneLayout(scene)
        pose = scene.drawing(at: 0)
        var meshes = SceneMeshes()
        surface = try SceneLayer(scene, reach: layout.reach, meshes: &meshes)
        if scene.hasJointView {
            joints = try SceneLayer(scene, joints: true, reach: layout.jointReach, meshes: &meshes)
        } else {
            joints = nil
        }
        model.addChild(surface.root)
        if let joints {
            joints.root.isEnabled = false
            model.addChild(joints.root)
        }
        if !pose.people.isEmpty {
            var sources: [String: Entity] = [:], meshes: [String: MeshResource] = [:]
            func part(_ file: String, bareChest: Bool = false, only shown: Set<String>? = nil, wearing gear: (source: Entity, worn: Set<ScenePerson.Gear>)? = nil) async throws -> (source: Entity, mesh: MeshResource) {
                var source = sources[file]
                if source == nil { source = try await SceneBody.load(file: file) }
                guard let source else { throw SceneBody.Failure.noSkeleton }
                sources[file] = source
                let key = "\(file) \(bareChest) \(shown?.sorted() ?? []) \(gear?.worn.map(\.rawValue).sorted() ?? [])"
                let mesh = try meshes[key] ?? SceneBody.mesh(source, bareChest: bareChest, only: shown, covered: gear.flatMap { try SceneBody.covered(by: $0.source, $0.worn) }, bends: SceneBody.bends)
                meshes[key] = mesh
                return (source, mesh)
            }
            for person in pose.people.map(\.person) {
                let worn = Set(person.gear.keys), covering = worn.intersection([.hat, .jacket])
                let gear = worn.isEmpty ? nil : try await part("gear", only: Set(worn.map(\.rawValue)))
                let body = try await part(person.look.file, bareChest: person.bareChest, only: person.shown,
                                          wearing: covering.isEmpty ? nil : gear.map { ($0.source, covering) })
                bodies.append(try SceneBody(body.source, mesh: body.mesh, gear: gear))
            }
            for body in bodies { model.addChild(body.root) }
        }
        if let material = await SceneStudio.floor() {
            let box = layout.bounds
            let node = ModelEntity(mesh: .generatePlane(width: 1, depth: 1), materials: [material])
            node.components.set(DynamicLightShadowComponent(castsShadow: false))
            node.scale = [box.extents.x * 1.4, 1, box.extents.z * 1.4]
            node.position = [box.center.x, box.min.y - 0.004, box.center.z]
            model.addChild(node)
            floor = node
        }
        // A stopped load has no shadow. Start again instead of a scene without it.
        try Task.checkCancellation()
        colors = Array(repeating: nil, count: max(surface.nodes.count, joints?.nodes.count ?? 0))
        if !pose.contacts.isEmpty, let material = await SceneDrawing.Contact.material() {
            let plane = MeshResource.generatePlane(width: 1, depth: 1)
            for _ in pose.contacts {
                let node = ModelEntity(mesh: plane, materials: [material])
                node.components.set(DynamicLightShadowComponent(castsShadow: false))
                model.addChild(node)
                shadows.append(node)
            }
        }
    }

    func install(in content: inout RealityViewCameraContent) {
        content.camera = .virtual
        for light in Self.lights(at: layout.bounds.center, size: simd_length(layout.bounds.extents),
                                 side: scene.story?.mirror == true ? -1 : 1) { content.add(light) }
        content.add(camera)
        content.add(model)
        guard pose.people.contains(where: { !$0.person.look.isArms }) else { return }
        life = content.subscribe(to: SceneEvents.Update.self) { [weak self] event in
            MainActor.assumeIsolated { self?.live(Float(event.deltaTime)) }
        }
    }

    private func live(_ elapsed: Float) {
        guard visible, let progress else { return }
        let still = UIAccessibility.isReduceMotionEnabled
        guard !still || clock != 0 else { return }
        clock = still ? 0 : clock + min(elapsed, 0.1)
        defer { posed = false }
        rest += elapsed
        // The movement at rest is slow. 30 poses in a second look the same as 60 and use less energy.
        guard still || (!posed && rest > 0.03) else { return }
        rest = 0
        for (body, figure) in zip(bodies, alive(at: progress) ?? pose.people) { body.pose(figure) }
    }

    private func alive(at time: Float) -> [SceneDrawing.Figure]? {
        guard clock != 0 else { return nil }
        if let story = scene.story { return story.stage(at: time, clock: clock).people.map { SceneDrawing.Figure($0) } }
        return pose.people.enumerated().map { index, figure in
            var person = figure.person
            person.live(clock, own: Float(index) * 2.3)
            var alive = SceneDrawing.Figure(person)
            alive.visible = figure.visible
            return alive
        }
    }

    static func lights(at target: V3, size: Float, side: Float) -> [Entity] {
        let key = DirectionalLight()
        key.light.intensity = 1450
        key.light.color = UIColor(red: 1, green: 0.96, blue: 0.91, alpha: 1)
        key.look(at: target, from: target + [-3.4 * side, 6.2, 3.2], relativeTo: nil)
        key.shadow = .init(shadowProjection: .fixed(zNear: 0.1, zFar: 14, orthographicScale: size * 2.5),
                           depthBias: 1.5)
        let rim = PointLight()
        rim.position = target + [2.4 * side, 2.1, -2.7]
        rim.light.color = UIColor(red: 0.76, green: 0.88, blue: 1, alpha: 1)
        rim.light.intensity = 1500
        rim.light.attenuationRadius = 9
        let fill = DirectionalLight()
        fill.light.intensity = 900
        fill.look(at: target, from: target + [2.2 * side, 3.4, 3], relativeTo: nil)
        return [key, rim, fill]
    }

    func render(at time: Float, view: SceneViewpoint, aspect: Float, dark: Bool, contrast: Bool, highlight: Bool,
                alternate: Bool, showsJoints: Bool, clock: Float? = nil) {
        let diagram = showsJoints && joints != nil
        let switched = pose.showsJoints != diagram
        let changed = darkMode != dark || self.contrast != contrast
        let moved = switched || progress != time || self.alternate != alternate
        let repaint = changed || self.highlight != highlight
        if changed {
            darkMode = dark
            self.contrast = contrast
            materials.removeAll(keepingCapacity: true)
            floor?.components.set(OpacityComponent(opacity: contrast ? 0 : dark ? 0.45 : 0.13))
        }
        if moved || repaint {
            if moved {
                if switched || progress != nil || time != 0 || alternate {
                    pose = scene.drawing(at: time, alternate: alternate, showsJoints: diagram)
                }
                self.alternate = alternate
                updateContacts()
            }
            let layer = diagram ? (joints ?? surface) : surface
            let motion = diagram ? layout.movingJoints : layout.moving
            for (index, part) in pose.parts.enumerated() {
                let node = layer.nodes[index]
                if moved && node.isEnabled != part.visible { node.isEnabled = part.visible }
                let moving = motion.contains(index)
                if switched || progress == nil || (moved && moving) {
                    node.transform = Transform(scale: (part.size + 2 * layer.lifts[index]) / layer.baseSizes[index],
                                               rotation: part.rotation, translation: part.center)
                }
                let tint: SceneTint = highlight ? (moving ? .amber : .still) : part.tint
                if switched || changed || colors[index] != tint {
                    let surface = materials[tint] ?? tint.material(dark: dark, contrast: contrast)
                    materials[tint] = surface
                    node.model?.materials = [surface]
                    colors[index] = tint
                }
            }
            if let clock { self.clock = clock }
            let alive = moved || progress == nil ? alive(at: time) : nil
            for (index, (body, figure)) in zip(bodies, pose.people).enumerated() {
                if moved || progress == nil {
                    body.pose(alive?[index] ?? figure)
                    posed = true
                }
                if repaint {
                    let mark: SceneTint? = highlight ? (layout.actingPeople.contains(index) ? .amber : .porcelain) : nil
                    body.paint(figure.person, mark: mark) { tint in
                        let surface = materials[tint] ?? tint.material(dark: dark, contrast: contrast)
                        materials[tint] = surface
                        return surface
                    }
                }
            }
            if switched {
                surface.root.isEnabled = !diagram
                joints?.root.isEnabled = diagram
            }
            self.highlight = highlight
            progress = time
        }
        if self.view != view || ratio != aspect || (moved && pose.focus != nil) {
            self.view = view
            ratio = aspect
            frame(view, aspect: aspect)
        }
    }

    private func updateContacts() {
        for (node, contact) in zip(shadows, pose.contacts) {
            let transform = Transform(scale: [contact.width, 1, contact.depth],
                                      rotation: simd_quatf(angle: contact.yaw, axis: [0, 1, 0]),
                                      translation: contact.center + [0, 0.0015, 0])
            if node.transform != transform { node.transform = transform }
            if node.components[OpacityComponent.self]?.opacity != contact.strength {
                node.components.set(OpacityComponent(opacity: contact.strength))
            }
        }
    }

    private func frame(_ view: SceneViewpoint, aspect: Float) {
        let (target, halfSpan) = pose.focus.map { ($0.center, $0.half / min(1, max(0.1, aspect)) / view.zoom) }
            ?? layout.framing(view, aspect: aspect)
        var view = view
        view.yaw += pose.focus?.turn ?? 0
        view.elevation += pose.focus?.tilt ?? 0
        var lens = OrthographicCameraComponent()
        lens.scaleDirection = .vertical
        lens.scale = halfSpan
        camera.components.set(lens)
        camera.look(at: target, from: target + view.direction * 8, relativeTo: nil)
    }
}
