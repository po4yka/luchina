import CoreText
import Foundation
@testable import Luchina
import SwiftUI
import Testing

private let files = Phrasebook.read("Phrasebook")

@Test func `all 31 languages have all phrases`() throws {
    let book = Phrasebook(files: files)
    #expect(Phrasebook.languages.count == 31 && book.available == Phrasebook.languages)
    #expect(Set(book.phrases.map(\.topic)) == Set(Phrase.Topic.allCases))
}

@Test func `all phrases of all languages are visible`() throws {
    let book = Phrasebook(files: files)
    for language in book.available {
        for phrase in book.phrases { #expect(book.text(phrase, in: language) != nil, "\(language) \(phrase.id)") }
    }
}

@Test func `phrases that can delay help or cause harm are urgent`() {
    let visible = Phrasebook(files: files).phrases.filter { !$0.urgent }.map(\.id)
    #expect(visible == ["water", "night", "place", "map", "station", "family", "language", "understand", "write", "thanks"])
}

@Test func `a translation always keeps the warning`() {
    let book = Phrasebook(files: files)
    #expect(book.isTranslation("ka", for: .english) && book.isTranslation("en", for: .russian) && !book.isTranslation("en", for: .english))
}

@Test func `an invalid language file is left out`() {
    var changed = files
    changed["ka"] = Data(#"{"format":1,"language":"ka","phrases":{"yes":"დიახ"}}"#.utf8)
    changed["de"] = files["fr"]
    let book = Phrasebook(files: changed)
    #expect(!book.available.contains("ka") && !book.available.contains("de") && book.available.count == 29)
    #expect(Phrasebook(files: [:]).available.isEmpty)
}

@Test func `the current country suggests a language`() {
    let book = Phrasebook(files: files)
    #expect(book.suggestion(for: AppLocale(language: .russian, region: "GE")) == "ka")
    #expect(book.suggestion(for: AppLocale(language: .english, region: "UZ")) == "uz")
    #expect(book.suggestion(for: AppLocale(language: .english, region: "GB")) == nil)
    #expect(book.suggestion(for: AppLocale(language: .english, region: "JP")) == nil)
    #expect(book.suggestion(for: AppLocale(language: .russian, region: AppLocale.worldwide)) == nil)
}

@Test @MainActor func `each phrase has a direction and a font with all its characters`() throws {
    let book = Phrasebook(files: files)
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

@Test @MainActor func `a voice for another language is never used`() async {
    for language in Phrasebook.languages {
        guard let voice = await PhraseSpeaker.voice(for: language) else { continue }
        #expect(Locale.Language(identifier: voice.language).languageCode?.identifier == language)
    }
    #expect(PhraseSpeaker.voice(for: "ka", in: []) == nil)
}

/// Before the separate queue, these requests blocked all threads of Swift concurrency and the test never ended.
@Test func `many requests for a voice at the same time get a reply`() async {
    let count = ProcessInfo.processInfo.activeProcessorCount * 4
    let replies = await withTaskGroup(of: Void.self) { group in
        for _ in 0 ..< count { group.addTask { _ = await PhraseSpeaker.voice(for: "en") } }
        return await group.reduce(0) { replies, _ in replies + 1 }
    }
    #expect(replies == count)
}
