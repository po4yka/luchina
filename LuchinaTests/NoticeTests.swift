import CoreGraphics
import Foundation
import Testing
import UIKit
@testable import Luchina

private struct NoticeCase: Sendable, CustomTestStringConvertible {
    let text: String
    let expected: [String]
    var testDescription: String { text }
}

private func facts(_ lines: String...) -> [NoticeFact] { NoticeFact.find(in: [NoticeBlock(lines: lines)]) }

@Test(arguments: [
    NoticeCase(text: "No water on 14 January 2027 from 08:00 to 18:00. Call 555 0142.",
               expected: ["date 14 January 2027", "time 08:00 to 18:00", "phone 555 0142"]),
    NoticeCase(text: "Leave by 5 pm on Thursday, January 14. Shelter: Lincoln School, 25 Main Street",
               expected: ["time 5 pm", "date Thursday, January 14", "address 25 Main Street"]),
    NoticeCase(text: "Воды не будет 14 января 2027 года с 8:00 до 18:00. Справки: 8 (495) 555-01-42, ул. Садовая, д. 5",
               expected: ["date 14 января 2027 года", "time 8:00 до 18:00", "phone 8 (495) 555-01-42", "address ул. Садовая, д. 5"]),
    NoticeCase(text: "Сбор в среду в 9 часов утра на площади Свободы.", expected: ["date среду", "time 9 часов утра", "address площади Свободы"]),
    NoticeCase(text: "Вода буде відсутня 14 січня 2027 р. з 8:00 до 18:00. Тел. (044) 555-01-42",
               expected: ["date 14 січня 2027 р.", "time 8:00 до 18:00", "phone (044) 555-01-42"]),
    NoticeCase(text: "Am 14. Januar 2027 von 8 bis 18 Uhr kein Wasser. Tel. 030/5550142, Hauptstraße 5, 10115 Berlin",
               expected: ["date 14. Januar 2027", "time 8 bis 18 Uhr", "phone 030/5550142", "address Hauptstraße 5, 10115 Berlin"]),
    NoticeCase(text: "Coupure d’eau le 14 janvier 2027 de 8h30 à 18h. Tél. 01 55 50 14 20, 12 rue de la Paix, 75002 Paris",
               expected: ["date 14 janvier 2027", "time 8h30 à 18h", "phone 01 55 50 14 20", "address 12 rue de la Paix, 75002 Paris"]),
    NoticeCase(text: "Corte de agua el 14 de enero de 2027 de 8:00 a 18:00. Tel. 915 550 142, Calle Mayor, 5, 28013 Madrid",
               expected: ["date 14 de enero de 2027", "time 8:00 a 18:00", "phone 915 550 142", "address Calle Mayor, 5, 28013 Madrid"]),
    NoticeCase(text: "Interruzione il 14 gennaio 2027 dalle ore 8.00. Tel. 06 5550142, Via Roma 5, 00184 Roma",
               expected: ["date 14 gennaio 2027", "time ore 8.00", "phone 06 5550142", "address Via Roma 5, 00184 Roma"]),
    NoticeCase(text: "Brak wody 14 stycznia 2027 r. od godz. 8 do 18:00. Tel. 22 555 01 42, ul. Marszałkowska 5, 00-624 Warszawa",
               expected: ["date 14 stycznia 2027 r.", "time godz. 8 do 18:00", "phone 22 555 01 42", "address ul. Marszałkowska 5, 00-624 Warszawa"]),
    NoticeCase(text: "14/01/2027, 14.01.27, 2027-01-14", expected: ["date 14/01/2027", "date 14.01.27", "date 2027-01-14"]),
])
private func noticeFactsInEachLanguage(_ notice: NoticeCase) {
    #expect(facts(notice.text).map { "\($0.kind) \($0.text)" } == notice.expected)
}

@Test func anUnclearValueStaysUnclear() {
    #expect(facts("Начало 14.01").map(\.kind) == [.dateOrTime])
    #expect(facts("Начало 8.30").map(\.kind) == [.time])
    #expect(facts("Начало 28.01").map(\.kind) == [.date])
}

/// An account, a price and a chapter must not look like a phone number or a time.
@Test(arguments: [
    "Цена 10.50 руб, пункт 3.2, ИНН 7701234567, счёт 40702810900000001234, длина 5.20 м",
    "IBAN DE89 3704 0044 0532 0130 00, Aktenzeichen 123-456-789, 10.50 €",
    "Tap water is not safe. Boil it for 1 minute. 3 litres per person. Open 24/7.",
    "99/99/2027",
])
func otherNumbersAreNoFacts(_ text: String) { #expect(facts(text).isEmpty) }

/// The app must not call a number that it does not understand, and a short number has no button.
@Test func aCallNeedsAClearNumber() {
    func call(_ text: String) -> String? { facts(text).first { $0.kind == .phone }?.call?.absoluteString }
    #expect(call("Call +49 30 5550142") == "tel:+49305550142")
    #expect(call("Tel. 030/5550142") == "tel:0305550142")
    #expect(call("Справки по телефону 8 800 555-01-42") == "tel:88005550142")
    #expect(call("Call 555-0142/43") == nil)
    #expect(facts("Звоните по телефону 112").map(\.text) == ["112"])
    #expect(call("Звоните по телефону 112") == nil)
    #expect(facts("14 January 2027").allSatisfy { $0.call == nil })
}

/// A digit of the next line or of the opening hours must not become a part of a number to call.
@Test func aCallTakesOnlyTheNumber() {
    func calls(_ lines: String...) -> [String] { NoticeFact.find(in: [NoticeBlock(lines: lines)]).compactMap { $0.call?.absoluteString } }
    #expect(calls("Infolinia 8.00-16.00").isEmpty)
    #expect(calls("Call 112 24 hours").isEmpty)
    #expect(calls("Infolinia +48 22 123 45 67", "8.00-16.00") == ["tel:+48221234567"])
    #expect(calls("Hotline: +49 30 1234567", "24 Stunden") == ["tel:+49301234567"])
    #expect(calls("Тел. 8 (495) 555-01-42", "8:00–18:00") == ["tel:84955550142"])
    #expect(calls("8 (495) 555-01-42", "8 (495) 555-01-43") == ["tel:84955550142", "tel:84955550143"])
    #expect(calls("Тел. 8 (495) 555-", "01-42").isEmpty)
    #expect(calls("Тел. 8 (495)", "555-01-42").isEmpty)
    #expect(calls("Договор номер 1234567, счёт номер 40702810").isEmpty)
    let unsure = NoticeFact.find(in: [NoticeBlock(lines: ["Call +49 30 5550142"], isUncertain: true)])
    #expect(unsure.count == 1 && unsure[0].isUncertain && unsure[0].call == nil)
}

@Test func theDayIsNoHouseNumber() {
    func values(_ text: String) -> [String] { facts(text).map { "\($0.kind) \($0.text)" } }
    #expect(values("Отключение воды на ул. Садовая 14 января") == ["address ул. Садовая", "date 14 января"])
    #expect(values("Brak wody, ul. Długa 14 stycznia") == ["date 14 stycznia"])
    #expect(values("Сбор: ул. 8 Марта, 12") == ["address ул. 8 Марта, 12"])
}

/// The iPhone also reads Arabic and Hindi.
@Test func otherDigits() {
    #expect(facts("١٤/٠١/٢٠٢٧").map(\.kind) == [.date])
    #expect(facts("٢٠٢٧-٠١-١٤").map(\.kind) == [.date])
    #expect(facts("१४.०१.२०२७").map(\.kind) == [.date])
    #expect(facts("٩٩/٩٩/٢٠٢٧").allSatisfy { $0.kind != .date })
}

@Test func rangesStayTogether() {
    #expect(facts("8.00-16.00").map(\.text) == ["8.00-16.00"])
    #expect(facts("14.01.2027-16.01.2027").map(\.text) == ["14.01.2027-16.01.2027"])
}

@MainActor @Test func aLongTextIsTranslatedCompletely() {
    let text = String(repeating: "The water stops on Monday. ", count: 100) + String(repeating: "x", count: 2500)
    let parts = NoticeDetails.parts(text)
    #expect(parts.allSatisfy { !$0.isEmpty && $0.count <= Translator.limit })
    #expect(parts.joined() == text)
    #expect(NoticeDetails.parts("Short.") == ["Short."])
}

/// The words for a danger exist only in the languages of the interface, so the app also checks the translation.
@MainActor @Test func aDangerIsNotTranslated() async throws {
    let app = AppLocale(language: .english, region: "001")
    let system = Translator.System(status: { _, _ in .ready }, translate: { text, _, _ in text.hasPrefix("Yangın") ? "The house is on fire" : "The office is open" })
    let details = NoticeDetails(NoticeText(blocks: ["Yangın var", "Ofis açık"].map { NoticeBlock(lines: [$0]) }), translator: Translator(system: system))
    details.language = "tr"
    await details.prepare(for: app, speaker: PhraseSpeaker())
    await withCheckedContinuation { done in details.startTranslation(app: app) { done.resume() } }
    #expect(details.translations == [.urgent, .done("The office is open")])
    // The list appears again after the choice of a language.
    await details.prepare(for: app, speaker: PhraseSpeaker())
    #expect(details.translations.count == 2)
    details.language = "de"
    await details.prepare(for: app, speaker: PhraseSpeaker())
    #expect(details.translations.isEmpty)
}

@Test func aFactShowsItsLines() {
    let found = facts("Water stops on 14", "January 2027 at the", "school. Call 555-0142")
    #expect(found.map(\.text) == ["14 January 2027", "555-0142"])
    #expect(found.map(\.line) == ["Water stops on 14 January 2027 at the", "school. Call 555-0142"])
}

@Suite struct NoticeRecognitionTests {
    private func line(_ text: String, _ y: Double, x: Double = 0, confidence: Float = 0.7) -> NoticeRecognition.Line {
        .init(text: text, confidence: confidence, box: CGRect(x: x, y: y, width: 0.3, height: 0.05))
    }

    @Test func tellsAnEmptyPhotoFromAnUnknownScript() {
        let region = CGRect(x: 0, y: 0.5, width: 0.3, height: 0.05)
        #expect(NoticeRecognition.result(paragraphs: [], regions: []) == .empty)
        #expect(NoticeRecognition.result(paragraphs: [], regions: [region]) == .unknownScript)
        #expect(NoticeRecognition.result(paragraphs: [[line("0000936o", 0.1, confidence: 0.53)]], regions: [region]) == .unknownScript)
        // An unclear photo of a known script still shows its text.
        guard case let .text(text) = NoticeRecognition.result(paragraphs: [[line("Water", 0.5, confidence: 0.4)]], regions: [region]) else { Issue.record(); return }
        #expect(text.blocks == [NoticeBlock(lines: ["Water"], isUncertain: true)] && text.unreadParts == 0)
    }

    @Test func weakLinesCanCoverAllTheTextAreas() {
        let weak = [line("gronswwensecar@nuwuhg", 0.8, confidence: 0.45),
                    line("cus tccot nososewyw rocgpu lys uwurhg", 0.5, confidence: 0.34),
                    line("rąCwuqowy&r₴", 0.2, confidence: 0.32)]
        let regions = weak.map(\.box)
        #expect(NoticeRecognition.result(paragraphs: [weak], regions: regions) == .unknownScript)
        // One borderline line must not make unrelated letters look like a notice.
        let borderline = [line(weak[0].text, 0.8, confidence: 0.55), weak[1], weak[2]]
        #expect(NoticeRecognition.result(paragraphs: [borderline], regions: regions) == .unknownScript)
        let readable = [line("Water supply notice", 0.8, confidence: 0.45),
                        line("There is no water at the station today.", 0.5, confidence: 0.34)]
        guard case let .text(notice) = NoticeRecognition.result(paragraphs: [readable], regions: regions) else { Issue.record(); return }
        #expect(notice.blocks == [NoticeBlock(lines: readable.map(\.text), isUncertain: true)] && notice.unreadParts == 1)
        let mixed = [line("Water supply notice", 0.8), weak[1]]
        guard case let .text(partial) = NoticeRecognition.result(paragraphs: [mixed], regions: regions) else { Issue.record(); return }
        #expect(partial.blocks.first?.isUncertain == true && partial.unreadParts == 1)
    }

    @Test func tellsAboutTheTextThatItLeftOut() {
        let regions = [0.1, 0.5].map { CGRect(x: 0, y: $0, width: 0.3, height: 0.05) }
        guard case let .text(text) = NoticeRecognition.result(paragraphs: [[line("No water", 0.5)]], regions: regions) else { Issue.record(); return }
        #expect(text.unreadParts == 1)
    }

    @Test func aTableRowStaysTogether() {
        let table = (box: CGRect(x: 0, y: 0.2, width: 1, height: 0.4), rows: [["Mill Lane", "08:00"], ["Park Road", "10:30"]])
        let paragraphs = [[line("Schedule", 0.8)], [line("Mill Lane", 0.5)], [line("08:00", 0.5, x: 0.5)], [line("Park Road", 0.3)], [line("10:30", 0.3, x: 0.5)], [line("End", 0.1)]]
        guard case let .text(text) = NoticeRecognition.result(paragraphs: paragraphs, tables: [table], regions: []) else { Issue.record(); return }
        #expect(text.blocks.map(\.text) == ["Schedule", "Mill Lane · 08:00", "Park Road · 10:30", "End"])
        #expect(text.facts.first { $0.text == "10:30" }?.line == "Park Road · 10:30")
    }

    /// The screen and `docs/NOTICES.md` name these limits. If iOS learns Georgian, change them.
    @Test func theLimitsMatchThisVersionOfIOS() {
        let codes = Set(RecognizedLanguages.codes)
        #expect(codes.isSuperset(of: ["en", "ru", "uk", "de", "fr", "es", "it", "pl", "ar", "zh", "ja", "ko", "th", "hi"]))
        #expect(codes.isDisjoint(with: ["ka", "hy", "el", "he"]))
    }

    @Test func detectsTheLanguage() {
        #expect(NoticeText.language(of: "Завтра в доме не будет холодной воды из-за ремонта трубы.") == "ru")
        #expect(NoticeText.language(of: "Morgen gibt es im ganzen Haus kein kaltes Wasser.") == "de")
        #expect(NoticeText.language(of: "14:00") == nil)
    }

    /// The recognition itself, with a drawn notice.
    @Test(arguments: [
        ("ОБЪЯВЛЕНИЕ|14 января 2027 года с 8:00 до 18:00 не будет воды.|Справки по телефону 8 (495) 555-01-42.", "ru"),
        ("Water supply notice|There is no water on 14 January 2027 from 08:00 to 18:00.|Information: 555-0142", "en"),
    ])
    func readsAPhoto(_ text: String, language: String) async throws {
        guard case let .text(notice) = try await NoticeRecognition.read(NoticeRecognition.prepare(NoticeStandIn.photo(text))) else { Issue.record(); return }
        #expect(notice.language == language && notice.unreadParts == 0)
        #expect(Set(notice.facts.map(\.kind)).isSuperset(of: [.date, .time, .phone]))
    }

    @Test func doesNotShowGeorgianAsAText() async throws {
        let photo = NoticeStandIn.photo("გაფრთხილება|წყალი არ იქნება ორშაბათს შეკეთების გამო.|წყლის გაცემა სკოლასთან.")
        let result = try await NoticeRecognition.read(NoticeRecognition.prepare(photo))
        #expect(result == .unknownScript)
        #expect(try await NoticeRecognition.read(NoticeRecognition.prepare(NoticeStandIn.photo(""))) == .empty)
    }
}

@MainActor @Test func leavingRemovesThePhoto() async {
    let reader = NoticeReader { _ in try await Task.sleep(for: .seconds(60)); return .empty }
    let work = Task { await reader.read { NoticeStandIn.photo("first") } }
    while reader.photo == nil { await Task.yield() }
    work.cancel()
    reader.cancel()
    await work.value
    #expect(reader.state == .idle && reader.photo == nil)
}

@MainActor @Test func aLateResultDoesNotReplaceTheNewPhoto() async {
    let (gate, open) = AsyncStream.makeStream(of: Void.self)
    let calls = Counter()
    let reader = NoticeReader { _ in
        if await calls.next() == 1 { for await _ in gate {} }
        return .empty
    }
    let first = Task { await reader.read { NoticeStandIn.photo("first") } }
    while await calls.count == 0 { await Task.yield() }
    await reader.read { Data("no photo".utf8) }
    #expect(reader.state == .badPhoto && reader.photo == nil)
    open.finish()
    await first.value
    #expect(reader.state == .badPhoto && reader.photo == nil)
}

private actor Counter {
    private(set) var count = 0
    func next() -> Int { count += 1; return count }
}
