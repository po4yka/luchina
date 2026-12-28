import CoreText
import Foundation
@testable import Luchina
import SwiftUI
import Testing

private let files = Phrasebook.read("Phrasebook")
private let reviews = Phrasebook.read("Phrasebook/Reviews")

private func review(_ language: String, by: String = "owner", vendors: [String] = ["Anthropic", "OpenAI"], checked: String? = nil,
                    resolution: String = "Kept.", content: String? = nil) throws -> Data {
    let code = try PhraseReview.content(index: #require(files["index"]), language: #require(files[language]))
    let checks: [[String: Any]] = vendors.map {
        ["vendor": $0, "content": checked ?? code, "findings": [["phrase": "help", "text": "A doubt.", "resolution": resolution]]]
    }
    let decision = ["result": "approved", "by": by, "content": content ?? code]
    return try JSONSerialization.data(withJSONObject: ["content": code, "checks": checks, "decision": decision])
}

@Test func `all 22 languages have all phrases and a record for the current content`() throws {
    let book = Phrasebook(files: files, reviews: reviews)
    #expect(Phrasebook.languages.count == 22 && book.available == Phrasebook.languages)
    #expect(Set(book.phrases.map(\.topic)) == Set(Phrase.Topic.allCases))
    for language in Phrasebook.languages {
        let record = try JSONDecoder().decode(PhraseReview.self, from: #require(reviews[language]))
        #expect(try record.content == PhraseReview.content(index: #require(files["index"]), language: #require(files[language])), "\(language)")
    }
}

/// The owner approved all languages on 2026-12-28. A change of a text hides its urgent phrases until the next approval.
@Test func `urgent phrases of all languages are visible with the approval`() throws {
    let book = Phrasebook(files: files, reviews: reviews)
    #expect(Set(book.reviewed) == Set(book.available))
    for language in book.available {
        for phrase in book.phrases { #expect(book.text(phrase, in: language) != nil, "\(language) \(phrase.id)") }
    }
}

@Test func `urgent phrases stay hidden without an approval`() throws {
    let book = Phrasebook(files: files, reviews: [:])
    #expect(book.reviewed.isEmpty)
    for language in book.available {
        for phrase in book.phrases { #expect((book.text(phrase, in: language) == nil) == phrase.urgent, "\(language) \(phrase.id)") }
    }
}

@Test func `only two checks and an approval of the current content show the urgent phrases`() throws {
    let ambulance = try #require(Phrasebook(files: files, reviews: [:]).phrases.first { $0.id == "ambulance" })
    let approved = Phrasebook(files: files, reviews: ["ka": try review("ka")])
    #expect(approved.reviewed == ["ka"])
    #expect(approved.text(ambulance, in: "ka") != nil && approved.text(ambulance, in: "de") == nil)
    let wrong = [try review("ka", by: "model"), try review("ka", vendors: ["OpenAI", "openai"]), try review("ka", checked: "old"),
                 try review("ka", resolution: " "), try review("ka", content: "old"), Data("{}".utf8)]
    for record in wrong {
        #expect(Phrasebook(files: files, reviews: ["ka": record]).reviewed.isEmpty)
    }
    var changed = files
    changed["ka"]?.append(contentsOf: " ".utf8)
    #expect(Phrasebook(files: changed, reviews: ["ka": try review("ka")]).reviewed.isEmpty)
}

@Test func `phrases that can delay help or cause harm are urgent`() {
    let visible = Phrasebook(files: files, reviews: [:]).phrases.filter { !$0.urgent }.map(\.id)
    #expect(visible == ["water", "night", "place", "map", "station", "family", "language", "understand", "write", "thanks"])
}

@Test func `a translation keeps the warning also after the approval`() throws {
    let book = Phrasebook(files: files, reviews: ["ka": try review("ka"), "en": try review("en")])
    #expect(book.isTranslation("ka", for: .english) && book.isTranslation("en", for: .russian) && !book.isTranslation("en", for: .english))
}

@Test func `an invalid language file is left out`() {
    var changed = files
    changed["ka"] = Data(#"{"format":1,"language":"ka","phrases":{"yes":"დიახ"}}"#.utf8)
    changed["de"] = files["fr"]
    let book = Phrasebook(files: changed, reviews: [:])
    #expect(!book.available.contains("ka") && !book.available.contains("de") && book.available.count == 20)
    #expect(Phrasebook(files: [:], reviews: [:]).available.isEmpty)
}

@Test func `the current country suggests a language`() {
    let book = Phrasebook(files: files, reviews: [:])
    #expect(book.suggestion(for: AppLocale(language: .russian, region: "GE")) == "ka")
    #expect(book.suggestion(for: AppLocale(language: .english, region: "UZ")) == "uz")
    #expect(book.suggestion(for: AppLocale(language: .english, region: "GB")) == nil)
    #expect(book.suggestion(for: AppLocale(language: .english, region: "JP")) == nil)
    #expect(book.suggestion(for: AppLocale(language: .russian, region: AppLocale.worldwide)) == nil)
}

@Test @MainActor func `each phrase has a direction and a font with all its characters`() throws {
    let book = Phrasebook(files: files, reviews: [:], showHidden: true)
    #expect(PhraseCard.direction(of: "ar") == .rightToLeft)
    for language in book.available {
        #expect(PhraseCard.direction(of: language) == .leftToRight)
        for phrase in book.phrases {
            let text = try #require(book.text(phrase, in: language))
            let base = UIFont.systemFont(ofSize: 44, weight: .bold) as CTFont
            let font = CTFontCreateForStringWithLanguage(base, text as CFString, CFRange(location: 0, length: text.utf16.count), language as CFString)
            #expect(CTFontCopyPostScriptName(font) as String != "LastResort", "\(language) \(text)")
        }
    }
}

@Test @MainActor func `a voice for another language is never used`() {
    for language in Phrasebook.languages {
        guard let voice = PhraseSpeaker.voice(for: language) else { continue }
        #expect(Locale.Language(identifier: voice.language).languageCode?.identifier == language)
    }
    #expect(PhraseSpeaker.voice(for: "ka", in: []) == nil)
}
