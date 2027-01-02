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

    /// iOS can answer after the user changed the text or the languages.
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
