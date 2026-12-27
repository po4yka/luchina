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

    @Test func onlyTheExactBundledMeetingStepHasAnExample() throws {
        let data = try #require(GuideLibrary.bundledFiles["meeting-point"])
        let list = Data(#"{"format":1,"withdrawn":[]}"#.utf8)
        let files = ["meeting-point": data]
        let library = GuideLibrary(files: files, withdrawals: list)
        let guide = try #require(library.guides.first)
        #expect(VisualScene.available(in: library) == [.height, .flashlight, .compass, .meeting])
        #expect(VisualScene.guideScene(id: guide.id, version: 1, content: guide.bundledContent, step: 0) == .meeting)
        #expect(VisualScene.guideScene(id: guide.id, version: 2, content: guide.bundledContent, step: 0) == nil)
        #expect(VisualScene.guideScene(id: guide.id, version: 1, content: guide.bundledContent, step: 1) == nil)
        #expect(VisualScene.guideScene(id: "share-status", version: 1, content: guide.bundledContent, step: 0) == nil)
        let changed = GuideLibrary(files: [guide.id: data + Data([32])], withdrawals: list)
        #expect(changed.guides.count == 1)
        #expect(VisualScene.available(in: changed) == VisualScene.examples)
        let withdrawal = Data(#"{"format":1,"withdrawn":[{"id":"meeting-point","versions":[1],"date":"2026-12-27","reason":"Test"}]}"#.utf8)
        let removed = GuideLibrary(files: files, withdrawals: withdrawal, showHidden: true)
        #expect(removed.withdrawals.contains(guide.id, guide.version))
        #expect(VisualScene.available(in: removed) == VisualScene.examples)
        #expect(VisualScene.available(in: GuideLibrary(files: files, withdrawals: Data())) == VisualScene.examples)
        #if DEBUG
        #expect(VisualScene.previews == [.backpack, .apartment, .filter, .hand, .body, .pair])
        #else
        #expect(VisualScene.previews.isEmpty)
        #endif
        #expect(Set(VisualScene.previews).isDisjoint(with: VisualScene.available(in: library)))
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
        }
    }
}
