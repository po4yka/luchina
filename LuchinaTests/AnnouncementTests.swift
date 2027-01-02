import AVFoundation
import Foundation
import SwiftUI
@testable import Luchina
import Testing

@MainActor @Suite struct AnnouncementTests {
    private let store = AnnouncementStore(folder: .temporaryDirectory.appending(path: "Application Support " + UUID().uuidString))

    private func source(seconds: Int = 2) throws -> URL {
        try FileManager.default.createDirectory(at: store.folder, withIntermediateDirectories: true)
        let url = store.folder.appending(path: "Original.wav")
        try SignalSound.wave(seconds: seconds) { sin($0 * 880 * .pi) * 0.25 }.write(to: url)
        return url
    }

    private func package(_ folder: URL) throws -> InstalledPackage {
        let files = try [SpeechModels.model, SpeechModels.voiceDetector].map { name in
            try (name, Data(contentsOf: folder.appending(path: "Files/" + name)))
        }
        let data = TestPackage(id: "speech.test", type: "speech", files: Dictionary(uniqueKeysWithValues: files), changes: ["languages": ["en"]]).manifest
        return try InstalledPackage(manifest: PackageManifest.read(data, app: "9.0.0"), folder: folder)
    }

    @Test func urgentSpeechAndUrgentResultsStayVisible() async {
        let app = AppLocale(language: .russian, region: "GE")
        let original = "The house is on fire."
        let translation = "Дом горит."
        let entry = Announcement(id: UUID(), date: .now, language: "en", duration: 3, text: original)
        let system = Translator.System(status: { _, _ in .ready }, translate: { text, source, target in
            #expect(text == original && source == "en" && target == "ru")
            return translation
        })
        let details = NoticeDetails(NoticeText(announcement: entry), translator: Translator(system: system))
        await details.translator.check(details.language, app.language.rawValue)
        await withCheckedContinuation { done in details.startTranslation(app: app) { done.resume() } }
        #expect(details.translations == [.done(translation)])
        #expect(details.text.plain == original)
    }

    @Test func urgentWordsInALaterPartDoNotHideTheAnnouncement() async {
        let app = AppLocale(language: .english, region: "001")
        let first = String(repeating: "Bitte warten. ", count: 80)
        let entry = Announcement(id: UUID(), date: .now, language: "de", duration: 80, text: first + "Feuer!")
        var requests = 0
        let system = Translator.System(status: { _, _ in .ready }, translate: { text, _, _ in
            requests += 1
            return text.contains("Feuer") ? "The house is on fire" : "Please wait."
        })
        let details = NoticeDetails(NoticeText(announcement: entry), translator: Translator(system: system))
        await details.translator.check(details.language, app.language.rawValue)
        await withCheckedContinuation { done in details.startTranslation(app: app) { done.resume() } }
        #expect(requests == 2)
        #expect(details.translations == [.done("Please wait. The house is on fire")])
    }

    @Test func importWithoutModelSavesPlayableAudioAndDeleteKeepsOriginal() async throws {
        defer { try? FileManager.default.removeItem(at: store.folder) }
        let url = try source()
        var updates: [Double] = []
        let result = try await AnnouncementAudio.process(.file(url), language: "en", package: nil, store: store) { time, _ in updates.append(time) }
        #expect(result.problem == nil && result.entry.text.isEmpty)
        #expect(updates.count > 2 && updates == updates.sorted())
        #expect(try store.list() == [result.entry])
        let audio = store.audio(result.entry.id)
        let player = try AVAudioPlayer(contentsOf: audio)
        #expect(abs(player.duration - 2) < 0.01)
        #expect(try AVAudioFile(forReading: audio).processingFormat.sampleRate == Double(speechSampleRate()))
        #expect(try store.item(result.entry.id).folder.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup == true)
        let partial = try store.prepare(UUID())
        store.removeUnfinishedImports()
        #expect(!FileManager.default.fileExists(atPath: partial.path(percentEncoded: false)))
        #expect(try store.list() == [result.entry])
        let session = AnnouncementSession(store: store)
        session.refresh()
        session.delete(result.entry)
        #expect(try store.list().isEmpty)
        #expect(!FileManager.default.fileExists(atPath: audio.path(percentEncoded: false)))
        #expect(FileManager.default.fileExists(atPath: url.path(percentEncoded: false)))
    }

    @Test func slowCaptionsDoNotHoldUpRecognitionOrReplaceCorrections() async {
        var latest: AnnouncementDecoder.Update?
        let first = Announcement.Caption(start: 0, end: 1, text: "Exit 3")
        let second = Announcement.Caption(start: 1, end: 2, text: "Do not enter")
        let corrected = Announcement.Caption(start: 0, end: 1, text: "Exit 8")
        var continuation: CheckedContinuation<Void, Never>?
        let queue = CaptionTranslations(publish: { latest = $0 }) { text, _, _ in
            if text == first.text { await withCheckedContinuation { continuation = $0 } }
            return RoutedTranslation(text: text == corrected.text ? "Выход 8" : "Не входите", trace: TranslationTrace(route: .madlad))
        }
        queue.submit(.init(language: "en", captions: [first], target: "ru"))
        for _ in 0..<1000 where continuation == nil { await Task.yield() }
        guard let resume = continuation else { queue.cancel(); Issue.record("Caption work did not start"); return }
        queue.submit(.init(language: "en", captions: [corrected, second], target: "ru"))
        #expect(latest?.captions == [corrected, second])
        #expect(latest?.translating == true)
        resume.resume()
        let completed = await queue.finish()
        #expect(!completed.translating)
        #expect(completed.captions.map(\.translation) == ["Выход 8", "Не входите"])
        #expect(completed.captions.last?.trace?.route == .madlad)
    }

    @Test func decoderFailureKeepsAudioAndEarlierTranscript() async throws {
        defer { try? FileManager.default.removeItem(at: store.folder) }
        let url = try source()
        let folder = store.folder.appending(path: "Files")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        for name in [SpeechModels.model, SpeechModels.voiceDetector] { try Data("invalid".utf8).write(to: folder.appending(path: name)) }
        let model = try package(store.folder)
        let result = try await AnnouncementAudio.process(.file(url), language: "en", package: model, store: store) { _, _ in }
        #expect(result.problem == .recognition)
        let entry = Announcement(id: result.entry.id, date: .now, language: "de", duration: result.entry.duration, text: "Guten Tag")
        try store.item(entry.id).write(entry)
        let retry = try await AnnouncementAudio.process(.saved(entry), language: "en", package: model, store: store) { _, _ in }
        #expect(retry.problem == .recognition)
        #expect(try store.list() == [entry])
    }

    @Test func damagedFileAndCancellationLeaveNoRecording() async throws {
        defer { try? FileManager.default.removeItem(at: store.folder) }
        let url = try source()
        let session = AnnouncementSession(store: store)
        session.read(url, language: "en", package: nil)
        session.leave()
        try Data("invalid".utf8).write(to: url)
        session.read(url, language: "en", package: nil)
        try await wait(session, .idle)
        #expect(session.issue == .audio(.invalid))
        #expect(try store.list().isEmpty)
    }

    @Test func microphoneStopsOnceAndFlushesTheLastBuffer() async throws {
        defer { try? FileManager.default.removeItem(at: store.folder) }
        let session = AnnouncementSession(store: store)
        let sound = SpeechSound(rate: 48000)
        @MainActor final class Stops { var count = 0 }
        let stopped = Stops()
        session.record(language: "en", package: nil, system: .init(isAllowed: { true }, record: { (sound, { @MainActor in stopped.count += 1 }) }))
        try await wait(session, .recording)
        let format = try #require(AVAudioFormat(standardFormatWithSampleRate: 48000, channels: 1))
        let block = try #require(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 24000))
        block.frameLength = block.frameCapacity
        block.floatChannelData?[0].initialize(repeating: 0.125, count: 24000)
        sound.append(AVReadOnlyAudioPCMBuffer(copying: block))
        session.interrupt()
        session.stop()
        try await wait(session, .idle)
        #expect(stopped.count == 1 && session.issue == .interrupted)
        let entry = try #require(store.list().first)
        #expect(abs(entry.duration - 0.5) < 0.01)
        #expect(session.selected == entry.id)
    }

    @Test func deniedAndLatePermissionDoNotRecord() async throws {
        let session = AnnouncementSession(store: store)
        session.record(language: "en", package: nil, system: .init(isAllowed: { false }))
        try await wait(session, .idle)
        #expect(session.issue == .denied)
        session.record(language: "en", package: nil, system: .init(isAllowed: { true }, record: {
            Issue.record("Unexpected microphone access")
            throw AnnouncementAudio.Problem.invalid
        }))
        session.leave()
        await Task.yield()
        #expect(session.phase == .idle && session.issue == nil)
    }

    @Test func rejectsLongAudioBeforeItCreatesARecording() async throws {
        defer { try? FileManager.default.removeItem(at: store.folder) }
        let url = try source()
        let format = try #require(AVAudioFormat(standardFormatWithSampleRate: 8000, channels: 1))
        let file = try AVAudioFile(forWriting: url, settings: format.settings)
        let block = try #require(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 8000))
        block.frameLength = block.frameCapacity
        block.floatChannelData?[0].initialize(repeating: 0, count: 8000)
        for _ in 0 ... Int(AnnouncementAudio.limit) { try file.write(from: block) }
        file.close()
        let session = AnnouncementSession(store: store)
        session.read(url, language: "en", package: nil)
        try await wait(session, .idle)
        #expect(session.issue == .audio(.tooLong))
        #expect(try store.list().isEmpty)
    }

    @Test func largeTextFitsTheListInEachLanguage() throws {
        func list(in view: UIView) -> UIScrollView? {
            if let scroll = view as? UIScrollView { return scroll }
            return view.subviews.lazy.compactMap { list(in: $0) }.first
        }
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        defer { window.isHidden = true }
        for language in AppLanguage.allCases {
            let app = AppLocale(language: language, region: "GE")
            let view = NavigationStack { Tool.announcements.screen() }.environment(Session()).environment(\.appLocale, app)
                .environment(\.locale, app.currentLocale).dynamicTypeSize(.accessibility3)
            let host = UIHostingController(rootView: view)
            window.rootViewController = host
            window.isHidden = false
            window.layoutIfNeeded()
            host.view.layoutIfNeeded()
            let scroll = try #require(list(in: host.view))
            #expect(scroll.bounds.width > 0 && scroll.contentSize.width <= scroll.bounds.width + 1, "\(language)")
            #expect(scroll.contentSize.height > 0)
        }
    }

    private func wait(_ session: AnnouncementSession, _ phase: AnnouncementSession.Phase) async throws {
        for _ in 0 ..< 500 where session.phase != phase { try await Task.sleep(for: .milliseconds(10)) }
        try #require(session.phase == phase)
    }
}
