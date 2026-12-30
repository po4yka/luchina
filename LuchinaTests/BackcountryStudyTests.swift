import Foundation
@testable import Luchina
import simd
import Testing

@Suite struct BackcountryStudyTests {
    @Test func onlyTheIntendedStepOpensEachNewOutdoorExample() throws {
        let links: [(String, Int, VisualScene)] = [
            ("lost-child-outdoors", 0, .childLandmark),
            ("separated-hiker", 1, .lastKnownPoint),
            ("report-coordinates", 0, .positionAndPin),
            ("wilderness-no-signal", 1, .compareReception),
            ("await-rescue", 1, .visibleBivouac),
            ("hiking-kit", 0, .navigationKit),
            ("trip-plan", 0, .routeOptions),
            ("map-compass", 1, .orientMap),
            ("avalanche-self", 0, .slabEdge),
            ("canyon-flood", 0, .canyonExit),
            ("swept-downstream", 0, .feetDownstream),
            ("river-rescue", 0, .bankObserver),
            ("stranded-injury", 0, .checkApproach),
            ("rockfall", 0, .stonePath),
            ("whiteout", 0, .snowRegroup),
            ("trail-wildfire", 0, .smokeExit),
            ("forest-night", 0, .dryTerrace),
            ("out-of-water", 0, .shadePause),
            ("exposed-heat", 0, .shadeLayers),
            ("wet-clothes", 0, .rainBarrier),
            ("bear-encounter", 0, .bearDistance),
            ("wild-animals", 0, .animalCorridor),
            ("find-water", 0, .waterChoice),
            ("camp-hygiene", 0, .campWash),
        ]
        let review = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: GuideLibrary.bundledWithdrawals)
        #expect(Set(links.map { $0.2 }).count == 24)
        for (id, selected, scene) in links {
            let document = try #require(review.guides.first { $0.id == id })
            let guide = Guide(document, .georgian)
            #expect(OutdoorTopic.allIDs.contains(id))
            #expect(guide.steps.indices.contains(selected))
            #expect(scene.reviewSource(in: review, language: .english) != nil)
            for step in guide.steps.indices {
                let examples = VisualScene.guideScenes(for: guide, step: step, in: review)
                #expect(examples == (step == selected ? [scene] : []))
                #expect(examples.allSatisfy { $0.isStudy })
            }
        }
    }

    @Test func outdoorStepsKeepAllExamplesAndExcludeRegionalReplacements() throws {
        let library = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: GuideLibrary.bundledWithdrawals)
        func examples(_ id: String, _ step: Int, region: String = AppLocale.worldwide) throws -> [VisualScene] {
            let document = try #require(library.guides.first { $0.id == id })
            let guide = Guide(document, .english, region: region)
            return VisualScene.guideScenes(for: guide, step: step - 1, in: library)
        }
        #expect(try examples("camp-site", 1) == [.campDaylight])
        #expect(try examples("fell-through-ice", 2) == [.iceVoice])
        #expect(try examples("avalanche", 3) == [.probeLine])
        #expect(try examples("clothes-on-fire", 1) == [.strideStop, .faceCoverDrop, .coveredRoll, .stopDropRoll])
        #expect(try examples("clothes-on-fire", 2).isEmpty)
        #expect(try examples("tsunami", 6) == [.coastVessel])
        #expect(try examples("tsunami", 6, region: "US").isEmpty)
        #expect(try examples("water-supply", 2) == [.separateWater])
    }

    @Test func onlyTheOutdoorRouteOpensASheet() throws {
        let library = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: GuideLibrary.bundledWithdrawals)
        for id in ["hiking-kit", "cpr-adult", "water-supply"] {
            let document = try #require(library.guides.first { $0.id == id })
            var guide = Guide(document, .english)
            #expect(!guide.showsOutdoorSheet)
            guide.openedFromOutdoors = true
            #expect(guide.showsOutdoorSheet == (id != "water-supply"))
            guide.discreet = true
            #expect(!guide.showsOutdoorSheet)
        }
    }

    @Test func anOpenStepLosesItsExampleOnUpdateOrWithdrawal() throws {
        let id = "map-compass"
        let data = try #require(GuideLibrary.bundledFiles[id])
        func library(_ bytes: Data, withdrawals: Data = GuideLibrary.bundledWithdrawals) -> GuideLibrary {
            GuideLibrary(files: [id: bytes], withdrawals: withdrawals)
        }
        let original = library(data)
        let snapshot = Guide(try #require(original.guides.first), .english)
        #expect(VisualScene.guideScenes(for: snapshot, step: 1, in: original) == [.orientMap])
        for step in [-1, snapshot.steps.count] {
            #expect(VisualScene.guideScenes(for: snapshot, step: step, in: original).isEmpty)
        }
        let replacement = library(data + Data([32]))
        let updated = Guide(try #require(replacement.guides.first), .english)
        #expect(VisualScene.guideScenes(for: snapshot, step: 1, in: replacement).isEmpty)
        #expect(VisualScene.guideScenes(for: updated, step: 1, in: replacement).isEmpty)
        var changed = snapshot
        changed.version += 1
        #expect(VisualScene.guideScenes(for: changed, step: 1, in: original).isEmpty)
        changed = snapshot
        changed.bundledContent = nil
        #expect(VisualScene.guideScenes(for: changed, step: 1, in: original).isEmpty)
        let list = Data(#"{"format":1,"withdrawn":[{"id":"map-compass","versions":[\#(snapshot.version)],"date":"2026-12-29","reason":"Test"}]}"#.utf8)
        let withdrawn = library(data, withdrawals: list)
        #expect(withdrawn.withdrawals.contains(id, snapshot.version))
        #expect(VisualScene.guideScenes(for: snapshot, step: 1, in: withdrawn).isEmpty)
        #expect(VisualScene.orientMap.reviewSource(in: withdrawn, language: .english) == nil)
        #expect(!VisualScene.studies(in: withdrawn).contains(.orientMap))
    }

    @Test(arguments: [false, true])
    func theNeedleStaysFixedAndTheCorrectedMarkTurnsWithTheMap(_ alternate: Bool) throws {
        let north = V3(0, 0, -1)
        let expected = simd_quatf(angle: alternate ? 0.29 : -0.29, axis: [0, 1, 0]).act(north)
        for i in 0 ... 24 {
            let parts = VisualScene.orientMap.drawing(at: Float(i) / 24, alternate: alternate).parts
            let needle = try #require(parts.first { $0.tint == .amber && $0.shape == .cylinder })
            let mark = try #require(parts.first { $0.tint == .teal && $0.size == [0.019, 0.019, 0.29] })
            let sheet = try #require(parts.first { $0.tint == .sand })
            let direction = needle.rotation.act([0, 1, 0])
            #expect(simd_distance(direction, expected) < 0.0001)
            #expect(simd_distance(mark.rotation.act(north), sheet.rotation.act(expected)) < 0.0001)
            if i == 24 { #expect(simd_distance(direction, mark.rotation.act(north)) < 0.0001) }
        }
    }

    @Test(arguments: [VisualScene.feetDownstream, .bankObserver])
    func theFeetLeadInTheCurrentAndNeitherFootStandsOnTheBed(_ scene: VisualScene) throws {
        for i in 0 ... 24 {
            let parts = scene.drawing(at: Float(i) / 24).parts
            let hip = try #require(parts.first { $0.size == [0.515, 0.302, 0.368] })
            let soles = parts.filter { $0.shape == .turned(.outsole) }
            #expect(soles.count == 2)
            #expect(soles.allSatisfy { $0.center.x > hip.center.x + 0.9 && $0.center.y > 0.7 })
            if scene == .bankObserver {
                let boots = parts.filter { $0.tint == .rubber && $0.shape != .turned(.outsole) }
                #expect(boots.count == 4)
                #expect(boots.allSatisfy { $0.center.z < -1.305 && $0.center.y > 1.358 })
            }
        }
    }

    @Test func hikersDoNotApproachTheBearOrBlockTheEscapePath() {
        for scene in [VisualScene.bearDistance, .animalCorridor] {
            let initial = scene.drawing(at: 0).parts.filter { $0.tint == .rubber }.map(\.center)
            #expect(!initial.isEmpty && initial.allSatisfy { $0.x < -1.4 })
            for i in 0 ... 24 {
                let parts = scene.drawing(at: Float(i) / 24).parts
                #expect(parts.filter { $0.tint == .rubber }.map(\.center) == initial)
                #expect(parts.filter { $0.tint == .ink }.allSatisfy { $0.center.x > 0.5 })
            }
        }
    }

    @Test func receptionSymbolsChangeOnOnlyTheSecondPhone() {
        func crosses(_ alternate: Bool) -> [V3] {
            VisualScene.compareReception.drawing(at: 0.5, alternate: alternate).parts
                .filter { $0.visible && $0.tint == .clay }.map(\.center)
        }
        #expect(crosses(false).count == 2 && crosses(false).allSatisfy { $0.x < 0 })
        #expect(crosses(true).count == 4 && crosses(true).filter { $0.x < 0 } == crosses(false))
    }
}
