import AVFoundation
@testable import Luchina
import SwiftUI
import Testing

@MainActor
struct TravelPhraseTests {
    @Test func allLanguages() throws {
        let travel = try #require(TravelPhrases.bundled)
        for language in Phrasebook.languages {
            let pair = try #require(travel.pair(language, for: .russian), "\(language)")
            let entries = pair.index.topics.flatMap { pair.index.entries(for: $0) }
            let texts = entries.map { pair.render($0, translated: true) }
            #expect(Set(entries.map(\.id)).count == 490)
            #expect(Set(texts).count == 490, "\(language)")
            #expect(texts.count + Phrasebook.bundled.phrases.count == 524)
            #expect(pair.isTranslation)
        }
    }

    @Test func searchBothSidesAndRejectBrokenPack() throws {
        let travel = try #require(TravelPhrases.bundled)
        let pair = try #require(travel.pair("ka", for: .russian))
        let health = try #require(pair.index.topics.first { $0.id == "health" })
        let entries = pair.index.entries(for: health)
        for query in ["АПТЕКА", "აფთიაქი"] {
            #expect(entries.filter { pair.matches($0, query: query) }.map(\.subject) == Array(repeating: "pharmacy", count: 5))
        }
        var files = Phrasebook.read("Phrasebook/Travel")
        files["ka"] = files["de"]
        let damaged = try #require(TravelPhrases(files: files))
        #expect(damaged.pair("ka", for: .russian) == nil)
        #expect(damaged.pair("de", for: .russian) != nil)
        #expect(Phrasebook.bundled.available.contains("ka"))
    }

    @Test func priceKeepsBothSidesInAgreement() {
        #expect(TravelPhrases.price("0012,50", currency: "GEL") == "12.50 GEL")
        #expect(TravelPhrases.price("0", currency: "AMD") == "0 AMD")
        for invalid in ["", "-1", ".3", "1.", "1.123", "1.2,3", "123456789", "1e2", "1 2", "NaN"] {
            #expect(TravelPhrases.price(invalid, currency: "GEL") == nil)
        }
    }

    @Test func georgianAudioCoversEveryFixedCard() throws {
        let audio = try #require(PhraseAudio.georgian)
        let url = try #require(PhraseAudio.track)
        let track = try AVAudioFile(forReading: url)
        #expect(track.processingFormat.sampleRate == audio.rate)
        let pair = try #require(TravelPhrases.bundled?.pair("ka", for: .english))
        let entries = pair.index.topics.flatMap { pair.index.entries(for: $0) }
        let base = Phrasebook.bundled.phrases.compactMap { Phrasebook.bundled.text($0, in: "ka") }
        let body = ["head", "chest", "stomach", "back", "arm", "leg"].map { TravelPhrases.Entry(subject: $0, question: "pain") }
        for text in base + (entries + body).map({ pair.render($0, translated: true) }) {
            let clips = try #require(audio.segments(text))
            #expect(clips.allSatisfy { $0.upperBound <= track.length && !$0.isEmpty })
        }
        #expect(audio.segments(pair.local("head") + "\n?") == nil)
        let speaker = PhraseSpeaker()
        #expect(speaker.playRecording(pair.render(entries[0], translated: true), slow: true))
        #expect(speaker.isSpeaking)
        speaker.stop()
        #expect(!speaker.isSpeaking)
    }

    @Test func largeTextFitsInEveryInterface() throws {
        func list(_ view: UIView) -> UIScrollView? {
            if let scroll = view as? UIScrollView { return scroll }
            return view.subviews.lazy.compactMap { list($0) }.first
        }
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        defer { window.isHidden = true }
        for language in AppLanguage.allCases {
            let app = AppLocale(language: language, region: "GE")
            let pair = try #require(TravelPhrases.bundled?.pair("ka", for: language))
            for screen in [AnyView(PhraseTopics(pair: pair)), AnyView(PhraseBoard(pair: pair, region: app.region))] {
                let view = NavigationStack { screen }
                    .environment(Session()).environment(\.appLocale, app).environment(\.locale, app.currentLocale)
                    .dynamicTypeSize(.accessibility3)
                let host = UIHostingController(rootView: view)
                window.isHidden = true
                window.rootViewController = host
                window.isHidden = false
                window.layoutIfNeeded()
                host.view.layoutIfNeeded()
                let scroll = try #require(list(host.view))
                #expect(scroll.bounds.width > 0 && scroll.contentSize.width <= scroll.bounds.width + 1, "\(language)")
                #expect(scroll.contentSize.height > 0)
            }
        }
    }
}
