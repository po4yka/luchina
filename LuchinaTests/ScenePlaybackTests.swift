import Foundation
@testable import Luchina
import Testing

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
        for language in AppLanguage.guideLanguages {
            let open = Guide(document, language)
            #expect(open.steps.count == expected.count)
            for step in expected.indices {
                #expect(VisualScene.guideScene(for: open, step: step, in: library) == expected[step])
            }
            #expect(VisualScene.guideScene(for: open, step: -1, in: library) == nil)
            #expect(VisualScene.guideScene(for: open, step: expected.count, in: library) == nil)
        }

        var snapshot = Guide(document, .english)
        snapshot.version += 1
        #expect(VisualScene.guideScene(for: snapshot, step: 0, in: library) == nil)
        snapshot.version -= 1
        snapshot.bundledContent = nil
        #expect(VisualScene.guideScene(for: snapshot, step: 0, in: library) == nil)
        let changed = GuideLibrary(files: [id: data + Data([32])], withdrawals: list)
        let replacement = try #require(changed.guides.first)
        #expect(VisualScene.guideScene(for: Guide(replacement, .english), step: 0, in: changed) == nil)
        let withdrawal = Data(#"{"format":1,"withdrawn":[{"id":"\#(id)","versions":[1],"date":"2026-12-27","reason":"Test"}]}"#.utf8)
        let removed = GuideLibrary(files: files, withdrawals: withdrawal, showHidden: true)
        #expect(removed.withdrawals.contains(id, document.version))
        for current in [changed, removed, GuideLibrary(files: files, withdrawals: Data())] {
            #expect(VisualScene.available(in: current) == VisualScene.examples)
            for step in expected.indices {
                #expect(VisualScene.guideScene(for: Guide(document, .english), step: step, in: current) == nil)
            }
        }
    }

    @Test func showingHiddenGuidesNeverEnablesTheirModels() {
        let library = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: GuideLibrary.bundledWithdrawals,
                                   showHidden: true)
        #expect(VisualScene.available(in: library) == VisualScene.examples +
                [.meeting, .checkInTime, .planCopies, .localStatus, .messageDraft, .awaitReply])
        for document in library.guides where document.medical {
            let guide = Guide(document, .english)
            #expect(guide.steps.indices.allSatisfy { VisualScene.guideScene(for: guide, step: $0, in: library) == nil })
        }
        #if DEBUG
        #expect(VisualScene.previews == [.backpack, .apartment, .filter, .hand, .body, .pair])
        #else
        #expect(VisualScene.previews.isEmpty)
        #endif
        #expect(Set(VisualScene.previews).isDisjoint(with: VisualScene.available(in: library)))
    }

    @Test func studiesRequireTheExactBundledSourceInTheReviewSession() throws {
        let files = GuideLibrary.bundledFiles
        let list = GuideLibrary.bundledWithdrawals
        #expect(VisualScene.studies(in: GuideLibrary(files: files, withdrawals: list)).isEmpty)
        let review = GuideLibrary(files: files, withdrawals: list, showHidden: true)
        let studies = VisualScene.studies(in: review)
        #if DEBUG
        #expect(studies == [.alarmPress, .pipeTap, .canOpener, .sealPouch, .seatedCover, .pillowCover,
                            .cabinBreath, .floorReach, .exitRehearsal, .quietCorner, .petExit, .waterOffer,
                            .adultResponse, .adultHeel, .adultRecoil,
                            .recoveryArm, .recoveryCheek, .recoveryRoll,
                            .childResponse, .childAirway, .childPalm, .childPads,
                            .infantSupport, .infantBack, .infantTurn, .infantHold,
                            .bleedContact, .clothContact, .clearWrist, .legSupport,
                            .coughExchange, .backSupport, .abdominalGrip, .chestGrip,
                            .breathingSeal, .alignedRoll, .clearHazards,
                            .freeSpace, .wakingCheck, .coolPack, .coverAtRest,
                            .uprightSeat, .responseWatch, .conversationCheck, .introduction,
                            .coolingWatch, .rinseAndCall, .handSupervision,
                            .infantWarmth, .feedingPause, .sharedWarmth, .warmConversation,
                            .sharedSeat, .freshAir, .shelteredRoute,
                            .selfCheck, .neighbourOffer, .contactMatch,
                            .routePartner, .watchPan, .petCarer])
        #expect(studies.filter(\.firstAidStudy).count == 40)
        #expect(studies.filter(\.interactionStudy).count == 31)
        #expect(Set(studies).isDisjoint(with: VisualScene.available(in: review) + VisualScene.previews))
        let id = "stuck-in-lift"
        let original = try #require(files[id])
        let selected = [id: original]
        let exact = GuideLibrary(files: selected, withdrawals: list, showHidden: true)
        #expect(VisualScene.studies(in: exact) == [.alarmPress, .cabinBreath])
        let replacement = GuideLibrary(files: [id: original + Data([32])], withdrawals: list, showHidden: true)
        #expect(replacement.guides.count == 1)
        #expect(VisualScene.studies(in: replacement).isEmpty)
        let withdrawn = Data(#"{"format":1,"withdrawn":[{"id":"stuck-in-lift","versions":[1],"date":"2026-12-27","reason":"Test"}]}"#.utf8)
        let removed = GuideLibrary(files: selected, withdrawals: withdrawn, showHidden: true)
        #expect(removed.withdrawals.contains(id, 1))
        #expect(VisualScene.studies(in: removed).isEmpty)
        #expect(VisualScene.studies(in: GuideLibrary(files: selected, withdrawals: Data(), showHidden: true)).isEmpty)
        #else
        #expect(studies.isEmpty)
        #expect(VisualScene(rawValue: "alarmPress") == nil)
        #endif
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
