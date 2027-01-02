import Foundation
@testable import Luchina
import Testing

private let start = Date(timeIntervalSince1970: 1_800_000_000)

struct LeavingTests {
    @Test func `the steps go forward only after a decision and keep their first times`() {
        var leaving = Leaving(started: start)
        leaving.advance(at: start + 1)
        #expect(leaving.stage == .before && leaving.left == nil)
        leaving.select(.prepared)
        leaving.advance(at: start + 2)
        #expect(leaving.stage == .underway && leaving.left == start + 2)
        // The time to prepare ended.
        leaving.select(.now)
        #expect(leaving.pace == .prepared)
        leaving.advance(at: start + 3)
        leaving.advance(at: start + 4)
        #expect(leaving.stage == .arrived && leaving.arrived == start + 3 && leaving.left == start + 2)
    }

    @Test func `a wrong touch can be corrected at each step`() {
        var leaving = Leaving(started: start)
        leaving.select(.now)
        leaving.advance(at: start + 1)
        leaving.advance(at: start + 2)
        leaving.goBack()
        #expect(leaving.stage == .underway && leaving.left == start + 1)
        leaving.goBack()
        #expect(leaving.stage == .before && leaving.pace == .now)
        leaving.goBack()
        #expect(leaving == Leaving(started: start))
    }

    @Test func `danger shows the guide to leave first and no step for preparation`() {
        var leaving = Leaving(started: start)
        #expect(leaving.guides.first == "leave-now")
        leaving.select(.now)
        #expect(leaving.guides.first == "leave-now")
        leaving.select(.prepared)
        #expect(leaving.guides.first == "evacuate-or-shelter")
    }

    @Test func `each stage links only to guides in the source`() {
        let files = Set(GuideLibrary.bundledFiles.keys)
        var leaving = Leaving(started: start)
        #expect(leaving.guides.allSatisfy(files.contains))
        leaving.select(.prepared)
        #expect(leaving.guides.allSatisfy(files.contains))
        for _ in 0 ..< 2 {
            leaving.advance(at: start)
            #expect(leaving.guides.allSatisfy(files.contains))
        }
    }

    @MainActor @Test func `the steps come back after a restart and contain no part of the plan`() throws {
        let folder = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = LeavingStore(folder: folder)
        store.change { $0.select(.now) }
        store.change { $0.advance() }
        #expect(!store.notSaved && LeavingStore(folder: folder).current == store.current)
        let data = try Data(contentsOf: folder.appending(path: "Data.json"))
        let object = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(Set(object.keys) == ["started", "pace", "left"])
        try store.finish()
        #expect(store.current == nil && LeavingStore(folder: folder).current == nil)
    }

    @MainActor @Test func `a full storage does not stop the steps`() throws {
        // A file at the place of the folder makes each write fail.
        let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
        try Data().write(to: folder)
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = LeavingStore(folder: folder)
        store.change { $0.select(.now) }
        store.change { $0.advance() }
        #expect(store.notSaved && store.current?.stage == .underway)
        store.load()
        #expect(store.notSaved && store.current?.stage == .underway)
        // The app writes the steps again when the storage has space.
        try FileManager.default.removeItem(at: folder)
        store.load()
        #expect(!store.notSaved && LeavingStore(folder: folder).current == store.current)
    }

    @MainActor @Test func `a damaged file does not stop a new start`() throws {
        let folder = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        try Data("{".utf8).write(to: folder.appending(path: "Data.json"))
        let store = LeavingStore(folder: folder)
        #expect(store.current == nil)
        store.change { $0.select(.prepared) }
        #expect(LeavingStore(folder: folder).current?.pace == .prepared)
    }

    @Test(arguments: AppLanguage.allCases) func `each stage has a text in each language`(_ language: AppLanguage) {
        let app = AppLocale(language: language, region: "GE")
        var leaving = Leaving(started: start)
        leaving.select(.now)
        var texts = [leaving.title(app), leaving.detail(app)]
        for _ in 0 ..< 2 {
            leaving.advance(at: start)
            texts += [leaving.title(app), leaving.detail(app)]
        }
        #expect(Set(texts).count == texts.count && texts.allSatisfy { !$0.isEmpty && !$0.contains("%") })
        if language != .english { #expect(app.text("We are leaving", table: "Leaving") != "We are leaving") }
    }
}
