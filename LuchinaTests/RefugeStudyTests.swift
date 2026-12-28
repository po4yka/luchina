#if DEBUG
import simd
@testable import Luchina
import Testing

@Suite struct RefugeStudyTests {
    private typealias Part = SceneDrawing.Part

    private func parts(_ scene: VisualScene, _ t: Float, _ alternate: Bool = false) -> [Part] {
        scene.drawing(at: t, alternate: alternate).parts.filter(\.visible)
    }

    private func reader(_ parts: [Part]) throws -> V3 {
        try #require(parts.first { $0.shape == .turned(.jacket) && $0.tint == .amber }).center
    }

    private func call(_ parts: [Part]) -> Bool {
        parts.contains { $0.shape == .cylinder && $0.tint == .teal && $0.size.x == 0.666 }
    }

    @Test func leavingDoesNotDependOnACompanionOrTheBag() throws {
        let start = parts(.refugeExit, 0)
        let bag = try #require(start.first { $0.tint == .leather })
        var last = try reader(start)
        for step in 0 ... 48 {
            let t = Float(step) / 48
            let both = parts(.refugeExit, t)
            let single = parts(.refugeExit, t, true)
            let p = try reader(single)
            #expect(try reader(both) == p)
            #expect(p.z >= last.z && abs(p.x) < 0.28)
            #expect(single.contains { $0.tint == .leather && $0.center == bag.center })
            #expect(single.contains { $0.shape == .turned(.jacket) && $0.tint == .blue && $0.center.z < -1.3 })
            last = p
        }
        #expect(last.z > 1.2)
    }

    @Test func sightStopsAtTheWallButPassesThroughThePane() {
        for (time, glass, clear) in [(Float(0), false, true), (1, false, false), (1, true, true)] {
            let dots = parts(.refugeSight, time, glass).filter { $0.tint == .gold }
            #expect(!dots.isEmpty)
            #expect(dots.contains { $0.center.x > 1.1 } == clear)
        }
    }

    @Test func theDoorClosesBeforeTheBoltMovesAndTheCallFollows() throws {
        func handle(_ t: Float) throws -> Part {
            try #require(parts(.refugeWait, t).first { $0.tint == .amber && $0.shape == .cylinder })
        }
        let shut = try handle(0.265)
        let latched = try handle(0.47)
        #expect(abs(shut.center.z - latched.center.z) < 0.0001)
        #expect(abs(shut.center.x + 0.197 - latched.center.x) < 0.0001)
        #expect(!call(parts(.refugeWait, 0.47)))
        #expect(call(parts(.refugeWait, 0.52)))
        #expect(try handle(1).center == latched.center)
        #expect(try handle(0.08).center.z > shut.center.z + 0.47)
    }

    @Test func theCabinetDoesNotChangeTheLockOrTheRetreat() throws {
        let blocked = parts(.refugeBarrier, 1)
        let hidden = parts(.refugeBarrier, 1, true)
        #expect(try reader(blocked) == reader(hidden))
        #expect(try reader(blocked).x > 0.95)
        #expect(blocked.contains { $0.size.x == 1.438 && $0.center.z < -0.6 })
        #expect(!hidden.contains { $0.size.x == 1.438 })
        #expect(!blocked.contains { $0.tint == .amber && $0.size.x == 0.048 })
        #expect(parts(.refugeBarrier, 0).contains { $0.tint == .amber && $0.size.x == 0.048 })
    }

    @Test func onlyTheOutgoingTrackDisappearsWhenSpeechIsUnavailable() {
        for silent in [true, false] {
            #expect(!call(parts(.refugeListen, 0, silent)))
            let end = parts(.refugeListen, 1, silent)
            #expect(call(end))
            let bars = end.filter { $0.size.x == 0.092 && $0.size.z == 0.103 }
            #expect(bars.filter { $0.tint == .blue }.count == 9)
            #expect(bars.filter { $0.tint == .amber }.count == (silent ? 0 : 9))
        }
    }

    @Test func theObserverMovesButBothPalmsStayVisible() throws {
        let start = parts(.refugeHands, 0)
        let palms = start.filter { $0.shape == .turned(.palm) }
        #expect(palms.count == 2)
        #expect(palms.allSatisfy { abs($0.center.x) > 0.5 && $0.rotation.act([0, 0, 1]).z > 0.99 })
        for t: Float in [0.25, 0.5, 0.75, 1] {
            let pose = parts(.refugeHands, t)
            for profile in [SceneProfile.palm, .outsole] {
                #expect(start.filter { $0.shape == .turned(profile) }.map(\.center) ==
                    pose.filter { $0.shape == .turned(profile) }.map(\.center))
            }
        }
        let a = try #require(start.first { $0.tint == .sky && $0.size.x == 0.172 })
        let b = try #require(parts(.refugeHands, 1).first { $0.tint == .sky && $0.size.x == 0.172 })
        #expect(a.center.x > 0.7 && b.center.x < -0.7)
    }

    @Test func accessToAidAndTheBleedingCardHaveDifferentConditions() {
        func hasCard(_ parts: [Part]) -> Bool {
            parts.contains { $0.tint == .porcelain && $0.size.z == 1.539 }
        }
        #expect(!hasCard(parts(.refugeAid, 0)))
        #expect(hasCard(parts(.refugeAid, 1)))
        #expect(!hasCard(parts(.refugeAid, 1, true)))
        #expect(hasCard(parts(.refugeInjury, 1)))
        #expect(!hasCard(parts(.refugeInjury, 1, true)))
        #expect(parts(.refugeInjury, 1, true).contains { $0.size.x == 1.116 && $0.tint == .teal })
        #expect(parts(.refugeFollowup, 1).filter { $0.size.z == 1.539 }.count == 2)
    }

    @Test func theObserverStaysOutsideAndTheBlockedExitIsNeverUsed() throws {
        for step in (0 ... 32).reversed() {
            let t = Float(step) / 32
            let outside = parts(.refugeOutside, t)
            let p = try reader(outside)
            #expect(p.z > 0.39)
            if call(outside) { #expect(p.x > 1.45) }
            #expect(try reader(parts(.refugePassage, t, true)).z < -1)
        }
        #expect(try reader(parts(.refugePassage, 1)).z > 1)
        #expect(try reader(parts(.refugeShop, 1, true)).x > 1)
        #expect(try reader(parts(.refugeShop, 1)).z < -1)
    }

    @Test func reportsDoNotRelocatePeopleOrObjects() throws {
        #expect(try reader(parts(.refugeLocation, 1)) == reader(parts(.refugeLocation, 1, true)))
        #expect(try reader(parts(.refugeReport, 0)) == reader(parts(.refugeReport, 1)))
        let start = parts(.refugeInspection, 0)
        let end = parts(.refugeInspection, 1)
        #expect(start.filter { $0.tint == .leather }.map(\.center) == end.filter { $0.tint == .leather }.map(\.center))
        #expect(!start.contains { $0.tint == .amber })
        #expect(end.filter { $0.tint == .amber }.count == 8)
    }

    @Test func theCallAfterARobberyStartsAtTheSafePlace() throws {
        for alternate in [true, false] {
            let safe = try reader(parts(.refugeAfter, 1, alternate))
            var calls = 0
            for frame in 0 ... 64 {
                let pose = parts(.refugeAfter, Float(frame) / 64, alternate)
                guard call(pose) else { continue }
                calls += 1
                #expect(try simd_distance(reader(pose), safe) < 0.0001)
            }
            #expect(calls > 8 && calls < 40)
        }
    }

    @Test func theHouseAddressComesBeforeThePlaceOfTheCaller() throws {
        for alternate in [true, false] {
            func marker(_ t: Float, _ tint: SceneTint, _ width: Float) throws -> V3 {
                try #require(parts(.refugeLocation, t, alternate).first { $0.tint == tint && abs($0.size.x - width) < 0.0001 }).center
            }
            #expect(try marker(0.5, .clay, 0.388) == marker(1, .clay, 0.388))
            #expect(try marker(0.5, .amber, 0.344) == marker(0, .amber, 0.344))
            #expect(try marker(1, .clay, 0.388).z < marker(1, .amber, 0.344).z)
        }
    }

    @Test func aStolenDocumentAlsoPointsToTheBank() {
        // The arrow from the document crosses to the side of the bank. The card arrow stays at -1.09.
        func crossing(_ alternate: Bool) -> Int {
            parts(.refugeIssuers, 1, alternate).filter { $0.tint == .amber && abs($0.center.x) < 0.7 }.count
        }
        #expect(crossing(false) == 3)
        #expect(crossing(true) == 0)
    }

    @Test func theWitnessCannotBeAConditionForAnEmergencyCall() {
        for alternate in [true, false] {
            #expect(call(parts(.refugeWitnesses, 0.28, alternate)))
            #expect(call(parts(.refugeWitnesses, 1, alternate)))
        }
        #expect(!parts(.refugeVisitors, 1, true).contains { $0.tint == .amber })
        #expect(parts(.refugeVisitors, 1).contains { $0.tint == .amber })
        #expect(!parts(.refugeShout, 0.14).contains { $0.size.x == 0.854 })
        #expect(parts(.refugeShout, 0.76).contains { $0.size.x == 0.854 })
    }

    @Test func theReaderDoesNotFollowTheDepartingToken() throws {
        let a = parts(.refugeNoChase, 0.34)
        let b = parts(.refugeNoChase, 1)
        #expect(try reader(a) == reader(b))
        let first = try #require(a.first { $0.size.x == 0.31 })
        let last = try #require(b.first { $0.size.x == 0.31 })
        #expect(last.center.x - first.center.x > 1.6)
        #expect(parts(.refugeIssuers, 1, true).filter { $0.size.x == 1.185 }.count == 1)
        #expect(parts(.refugeIssuers, 1).filter { $0.size.x == 1.185 }.count == 2)
        #expect(parts(.refugeRecall, 1).filter { $0.size.x == 1.214 }.count == 6)
    }
}
#endif
