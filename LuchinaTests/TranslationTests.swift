import Foundation
@testable import Luchina
import Testing

@MainActor private final class Calls { var texts: [String] = [] }

@MainActor @Suite struct TranslationTests {
    private let calls = Calls()

    private func translator(_ pair: Translator.Pair = .ready, _ result: @escaping @Sendable (String) throws -> String = { "<" + $0 + ">" }) -> Translator {
        let calls = calls
        return Translator(system: .init(status: { _, _ in pair }, translate: { text, _, _ in calls.texts.append(text); return try result(text) }))
    }

    @Test func routesAndPreferencesAreDirectional() throws {
        let name = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let choices = TranslationChoices(defaults: defaults)
        #expect(TranslationRoute.tbilisi.supports("ka", "en"))
        #expect(!TranslationRoute.tbilisi.supports("en", "ka"))
        #expect(TranslationRoute.viaGemma.models == [.tbilisi, .translategemma])
        #expect(TranslationRoute.viaMadlad.models == [.tbilisi, .madlad])
        #expect(TranslationRoute.viaMadlad.supports("ka", "ru"))
        #expect(!TranslationRoute.viaGemma.supports("ka", "en"))
        #expect(!TranslationRoute.gemma.supports("ru", "ru"))
        #expect(TranslationRoute.madlad.supports("ru", "ka"))
        choices.select(.gemma, "ka", "ru")
        choices.select(.madlad, "ka", "ru", second: true)
        let saved = TranslationChoices(defaults: defaults)
        #expect(saved.preference("ka", "ru") == .gemma)
        #expect(saved.preference("ka", "ru", second: true) == .madlad)
        #expect(saved.preference("ru", "ka") == nil)
        choices.select(.madlad, "ka", "ru")
        #expect(choices.preference("ka", "ru", second: true) == nil)
        choices.select(.tbilisi, "ka", "ru")
        #expect(choices.preference("ka", "ru") == .madlad)
        choices.select(nil, "ka", "ru")
        #expect(choices.preference("ka", "ru") == nil)
    }

    @Test func comparisonPreservesClockAndDetectsReversedInstructions() {
        #expect(TranslationChecks.differences("15:30", "3:30 p.m.").isEmpty)
        #expect(TranslationChecks.differences("00:15", "12:15 AM").isEmpty)
        #expect(!TranslationChecks.differences("3:30 am", "3:30 pm").isEmpty)
        #expect(!TranslationChecks.differences("დარჩით", "Leave").isEmpty)
        #expect(!TranslationChecks.differences("გასასვლელი 12", "Вход 12").isEmpty)
        #expect(!TranslationChecks.differences("17 მაისამდე", "17 июня").isEmpty)
        #expect(!TranslationChecks.differences("12 ლარია", "12 USD").isEmpty)
        #expect(!TranslationChecks.differences("არ დატოვოთ", "Покиньте").isEmpty)
        #expect(TranslationChecks.differences("12 GEL", "12 ლარი").isEmpty)
    }

    @Test func georgiaKitsIncludeBothOpusDirections() {
        #expect(GeorgiaKit.compact.ids == ["opus.ka-ru", "opus.ka-en"])
        #expect(GeorgiaKit.extended.ids == GeorgiaKit.compact.ids + ["translation.translategemma"])
        #expect(GeorgiaKit.maximum.ids.reduce(Int64(0)) { $0 + TranslatorPackage.size($1) } == 7056476382)
    }

    @Test func traceSurvivesSavingAndOlderCaptionsRemainReadable() throws {
        let trace = TranslationTrace(route: .viaGemma, intermediate: "Exit 12")
        var caption = Announcement.Caption(start: 1, end: 3, text: "გასასვლელი 12", translation: "Выход 12")
        let old = try JSONEncoder().encode(caption)
        #expect(try JSONDecoder().decode(Announcement.Caption.self, from: old).trace == nil)
        caption.trace = trace
        #expect(try JSONDecoder().decode(Announcement.Caption.self, from: JSONEncoder().encode(caption)) == caption)
        let block = NoticeBlock(lines: [caption.text])
        var reading = NoticeReading(pages: [.init(blocks: [block], partial: false)], language: "ka", target: "ru",
                                    translations: [caption.translation], traces: [trace])
        #expect(reading.valid(for: 1))
        #expect(try JSONDecoder().decode(NoticeReading.self, from: JSONEncoder().encode(reading)) == reading)
        reading.traces = []
        #expect(!reading.valid(for: 1))
    }

    @Test func rejectsUnverifiedModelFiles() async throws {
        let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        try Data("{}".utf8).write(to: folder.appending(path: "index.json"))
        let runtime = TravelInference()
        await #expect(throws: TranslationFailure.invalid) {
            try await runtime.translate("თბილისი", from: "ka", to: "en", model: .tbilisi, folder: folder)
        }
        await #expect(throws: TranslationFailure.unavailable) {
            try await runtime.translate("Tbilisi", from: "en", to: "ka", model: .tbilisi, folder: folder)
        }
    }

    @Test func aTextIsTranslated() async {
        let translator = translator()
        await translator.check("en", "de")
        await translator.translate("  Where is the station? ", from: "en", to: "de")
        #expect(translator.pair == .ready && translator.output == .done("<Where is the station?>"))
        translator.clear()
        #expect(translator.output == .none)
    }

    @Test func aConversationKeepsTheSentencesOfBothPeople() async {
        let conversation = Conversation(translator: translator())
        let first = await conversation.add("Where is the station?", from: "en", to: "de")
        #expect(first?.translation == "<Where is the station?>" && conversation.heard == nil)
        _ = await conversation.add("Um 15:30 Uhr.", from: "de", to: "en")
        #expect(conversation.turns.map(\.source) == ["de", "en"] && Set(conversation.turns.map(\.id)).count == 2)
        let urgent = await conversation.add("He is not breathing", from: "en", to: "de")
        #expect(urgent?.translation == "<He is not breathing>" && conversation.heard == nil)
        #expect(conversation.turns.first == urgent && conversation.turns.count == 3 && calls.texts.count == 3)
        conversation.stop()
        #expect(conversation.translator.output == .none && conversation.turns.first == urgent)
        conversation.delete()
        #expect(conversation.translator.output == .none && conversation.heard == nil && conversation.turns.isEmpty)
    }

    @Test func aStoppedSentenceIsNotInTheConversation() async {
        let conversation = Conversation(translator: translator())
        let work = Task { await conversation.add("Where is the station?", from: "en", to: "de") }
        work.cancel()
        #expect(await work.value == nil && conversation.turns.isEmpty && conversation.heard == nil && calls.texts.isEmpty)
    }

    @Test func anUrgentTextUsesTheSameLengthLimit() async {
        let translator = translator()
        let text = "Fire! " + String(repeating: "We are at the station. ", count: 50) + "He is not breathing"
        await translator.check("en", "de")
        await translator.translate(text, from: "en", to: "de")
        let sent = String(text.prefix(Translator.limit))
        #expect(translator.output == .done("<" + sent + ">") && calls.texts == [sent])
    }

    @Test func urgentTextsReachTheTranslator() async {
        let translator = translator()
        for (text, source) in [("My father has chest pain", "en"), ("Hello. We are at the station. He is not breathing!", "en"), ("У отца боль в груди", "ru"), ("Дом горит", "ru")] {
            await translator.check(source, "de")
            await translator.translate(text, from: source, to: "de")
            #expect(translator.output == .done("<" + text + ">") && calls.texts.last == text)
        }
        #expect(calls.texts.count == 4)
    }

    @Test func aFailedUrgentTurnKeepsTheOriginal() async {
        let conversation = Conversation(translator: translator(.ready) { _ in "" })
        let original = "Дом горит"
        let turn = await conversation.add(original, from: "ru", to: "en")
        conversation.stop()
        #expect(turn == nil && conversation.turns.isEmpty)
        #expect(conversation.translator.output == .failed && conversation.heard?.text == original)
        #expect(calls.texts == [original])
    }

    @Test func everyLanguageHasATranslationWarning() {
        let english = AppLocale(language: .english, region: "001").translationWarning
        #expect(english.contains("It can contain errors."))
        for language in AppLanguage.allCases {
            let warning = AppLocale(language: language, region: "GE").translationWarning
            #expect(!warning.trimmed.isEmpty && (language == .english || warning != english), "\(language)")
        }
    }

    @Test(arguments: [Translator.Pair.unsupported, .needsDownload]) func nothingRunsWithoutTheLanguages(_ pair: Translator.Pair) async {
        let translator = translator(pair)
        await translator.check("en", "ka")
        await translator.translate("The house is on fire", from: "en", to: "ka")
        #expect(translator.pair == pair && translator.output == .none && calls.texts.isEmpty)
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
        await failing.translate("Hello", from: "en", to: "de")
        #expect(failing.output == .failed)
        let translator = translator()
        await translator.check("en", "de")
        await translator.translate(String(repeating: "a", count: 5000), from: "en", to: "de")
        #expect(calls.texts.last?.count == Translator.limit)
    }

    @Test func aLateResultIsNotShown() async {
        let (gate, open) = AsyncStream.makeStream(of: Void.self), (started, start) = AsyncStream.makeStream(of: Void.self)
        let translator = Translator(system: .init(status: { _, _ in .ready }, translate: { _, _, _ in
            start.finish()
            for await _ in gate {}
            return "late"
        }))
        await translator.check("en", "de")
        let work = Task { await translator.translate("Where is the station?", from: "en", to: "de") }
        for await _ in started {}
        #expect(translator.output == .working)
        await translator.check("en", "fr")
        open.finish()
        await work.value
        #expect(translator.output == .none)
    }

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

    @Test func iOSHasNoGeorgian() async throws {
        let translator = Translator()
        await translator.check("en", "de")
        guard translator.pair != .unsupported else { try Test.cancel("iOS cannot translate here") }
        await translator.check("en", "ka")
        #expect(translator.pair == .unsupported)
    }
}
