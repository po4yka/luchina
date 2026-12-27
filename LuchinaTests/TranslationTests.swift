import Foundation
@testable import Luchina
import Testing

private let app = AppLocale(language: .english, region: "US")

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
