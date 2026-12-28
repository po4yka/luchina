import Foundation
@testable import Luchina
import Testing

private let app = AppLocale(language: .english, region: "US")

@MainActor private final class Calls { var texts: [String] = [] }

private struct EchoModel: AnswerModel {
    func write(_ prompt: any ModelPrompt) async throws -> String {
        let names = ["English", "Georgian"].filter(prompt.instructions.contains)
        return (names + [(prompt as? TranslationPrompt)?.original ?? ""]).joined(separator: " ")
    }
    func close() {}
}

@MainActor @Suite struct TranslationTests {
    private let calls = Calls()

    private func translator(_ pair: Translator.Pair = .ready, _ result: @escaping @Sendable (String) throws -> String = { "<" + $0 + ">" }) -> Translator {
        let calls = calls
        return Translator(system: .init(status: { _, _ in pair }, translate: { text, _, _ in calls.texts.append(text); return try result(text) }))
    }

    @Test func aTextIsTranslated() async {
        let translator = translator()
        await translator.check("en", "de")
        await translator.translate("  Where is the station? ", from: "en", to: "de", app: app)
        #expect(translator.pair == .ready && translator.output == .done("<Where is the station?>"))
        translator.clear()
        #expect(translator.output == .none)
    }

    /// An error in an urgent text is dangerous, so iOS never gets it.
    @Test func anUrgentTextIsNotTranslated() async {
        let translator = translator()
        await translator.check("en", "ru")
        for (text, source) in [("My father has chest pain", "en"), ("Hello. We are at the station. He is not breathing!", "en"), ("У отца боль в груди", "ru"), ("Дом горит", "ru")] {
            await translator.translate(text, from: source, to: "de", app: app)
            #expect(translator.output == .urgent, "\(text)")
        }
        #expect(calls.texts.isEmpty)
    }

    @Test(arguments: [Translator.Pair.unsupported, .needsDownload]) func nothingRunsWithoutTheLanguages(_ pair: Translator.Pair) async {
        let translator = translator(pair)
        await translator.check("en", "ka")
        await translator.translate("Hello", from: "en", to: "ka", app: app)
        #expect(translator.pair == pair && translator.output == .none && calls.texts.isEmpty)
    }

    private func withModel(_ pair: Translator.Pair, isLowPower: Bool = false) throws -> Translator {
        let manifest = try PackageManifest.read(TestPackage(id: "model.test", type: "model", files: ["a": Data("a".utf8)], changes: ["memory": 1]).manifest, app: "9.0.0")
        let package = InstalledPackage(manifest: manifest, folder: .temporaryDirectory)
        let host = AnswerModelHost(conditions: .init(isLowPower: { isLowPower }, heat: { .nominal }, isInBackground: { false }), open: { _ in EchoModel() })
        let calls = calls
        return Translator(system: .init(status: { _, _ in pair }, translate: { text, _, _ in calls.texts.append(text); return text }), host: host, model: { package })
    }

    @Test func theModelTranslatesOnlyAPairThatIOSDoesNotHave() async throws {
        let model = try withModel(.unsupported)
        await model.check("ka", "en")
        await model.translate(" Where is the station?", from: "ka", to: "en", app: app)
        #expect(model.pair == .model && model.output == .done("English Georgian Where is the station?") && calls.texts.isEmpty)
        for pair in [Translator.Pair.ready, .needsDownload] {
            let system = try withModel(pair)
            await system.check("en", "de")
            #expect(system.pair == pair)
        }
        // The model writes dangerous errors in Georgian, so the phrasebook must help there.
        for source in ["ka", "en", "ru"] {
            await model.check(source, "ka")
            await model.translate("Where is the station?", from: source, to: "ka", app: app)
            #expect(model.pair == .unsupported && model.output == .none)
        }
    }

    @Test func theModelGetsNoUrgentTextAndStopsInLowPowerMode() async throws {
        let model = try withModel(.unsupported)
        await model.check("ka", "en")
        await model.translate("My father has chest pain", from: "ka", to: "en", app: app)
        #expect(model.output == .urgent)
        let paused = try withModel(.unsupported, isLowPower: true)
        await paused.check("ka", "en")
        await paused.translate("Where is the station?", from: "ka", to: "en", app: app)
        #expect(paused.output == .paused(.lowPower))
    }

    @Test func oneLanguageIsNotAPair() async {
        let translator = translator()
        await translator.check("en", "en")
        #expect(translator.pair == .unsupported)
    }

    @Test func aFailureAndALongTextAreSafe() async {
        struct Failure: Error {}
        let failing = translator(.ready) { _ in throw Failure() }
        await failing.check("en", "de")
        await failing.translate("Hello", from: "en", to: "de", app: app)
        #expect(failing.output == .failed)
        let translator = translator()
        await translator.check("en", "de")
        await translator.translate(String(repeating: "a", count: 5000), from: "en", to: "de", app: app)
        #expect(calls.texts.last?.count == Translator.limit)
    }

    /// iOS can answer after the user changed the text or the languages.
    @Test func aLateResultIsNotShown() async {
        let (gate, open) = AsyncStream.makeStream(of: Void.self), (started, start) = AsyncStream.makeStream(of: Void.self)
        let translator = Translator(system: .init(status: { _, _ in .ready }, translate: { _, _, _ in
            start.finish()
            for await _ in gate {}
            return "late"
        }))
        await translator.check("en", "de")
        let work = Task { await translator.translate("Where is the station?", from: "en", to: "de", app: app) }
        for await _ in started {}
        #expect(translator.output == .working)
        await translator.check("en", "fr")
        open.finish()
        await work.value
        #expect(translator.output == .none)
    }

    /// The user can select other languages while a download does not end. The new pair needs its own button.
    @Test func aDownloadThatDoesNotEndStopsNothing() async {
        let (gate, open) = AsyncStream.makeStream(of: Void.self), (started, start) = AsyncStream.makeStream(of: Void.self)
        let translator = translator(.needsDownload)
        await translator.check("en", "de")
        translator.startDownload()
        #expect(translator.download != nil)
        let work = Task {
            await translator.finishDownload {
                start.finish()
                for await _ in gate {}
                throw URLError(.timedOut)
            }
        }
        for await _ in started {}
        await translator.check("en", "fr")
        #expect(translator.pair == .needsDownload && translator.download == nil)
        translator.startDownload()
        open.finish()
        await work.value
        // The late error belongs to German.
        #expect(translator.download?.target?.languageCode?.identifier == "fr" && !translator.downloadFailed)
    }

    @Test func aDownloadEndsWithACheck() async {
        let translator = translator(.needsDownload)
        await translator.check("en", "de")
        translator.startDownload()
        await translator.finishDownload { throw URLError(.notConnectedToInternet) }
        #expect(translator.downloadFailed && translator.download == nil)
        translator.startDownload()
        #expect(!translator.downloadFailed)
        await translator.finishDownload { throw CancellationError() }
        #expect(!translator.downloadFailed && translator.download == nil && translator.pair == .needsDownload)
    }

    /// A cancelled download can end after the user selected another pair.
    @Test func aCancelledCheckChangesNothing() async {
        let translator = Translator(system: .init(status: { _, target in target == "de" ? .ready : .needsDownload }))
        await translator.check("en", "de")
        let late = Task {
            while !Task.isCancelled { await Task.yield() }
            await translator.check("en", "fr")
        }
        late.cancel()
        await late.value
        #expect(translator.pair == .ready)
    }

    /// iOS 27.3 has no Georgian. If this changes, `docs/TRANSLATION.md` must change too.
    @Test func iOSHasNoGeorgian() async throws {
        let translator = Translator()
        // The simulator supports no pair at all, so its answer about Georgian has no value.
        await translator.check("en", "de")
        guard translator.pair != .unsupported else { try Test.cancel("iOS cannot translate here") }
        await translator.check("en", "ka")
        #expect(translator.pair == .unsupported)
    }
}
