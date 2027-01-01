import CryptoKit
import Foundation
@testable import Luchina
import SwiftData
import Testing
import UIKit

private struct Queries: Decodable {
    /// A text and the guides that can be first, separated by a line.
    let urgent: [[String]]
    let other: [[String]]
    let none: [String]
    /// Original call queries, also for subjects that now have a guide.
    let call: [String: [String]]
    /// Who needs help, and life-threatening conditions.
    let people: [String]
    let conditions: [String]
    /// Texts that need more than one word: falls, blows and a person who chokes.
    let phrases: [[String]]

    static func load(_ language: AppLanguage) throws -> Self {
        let all = try JSONDecoder().decode([String: Self].self, from: sample("search-queries", "json"))
        return try #require(all[language.rawValue])
    }
}

private func app(_ language: AppLanguage, _ region: String = "GE") -> AppLocale { AppLocale(language: language, region: region) }

/// All bundled guides.
private let complete = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: GuideLibrary.bundledWithdrawals)
/// Only the guides about the app, as after a withdrawal of all others.
private let withdrawn = GuideLibrary(files: GuideLibrary.bundledFiles.filter { GuideLibrary.appGuides.contains($0.key) }, withdrawals: GuideLibrary.bundledWithdrawals)

/// Each group needs its own index without the withdrawn guides.
@Suite struct GuideWithdrawalTests {
    /// The app can withdraw a guide. A guide with a similar name must not replace a hidden one.
    @Test(arguments: AppLanguage.allCases)
    func aHiddenGuideGivesTheCallAndNotASimilarGuide(_ language: AppLanguage) async throws {
        try await withThrowingTaskGroup(of: Void.self) { group in
            for (answers, queries) in Dictionary(grouping: try Queries.load(language).urgent, by: { $0[1] }) {
                group.addTask {
                    // To read all files again for each group takes seconds.
                    var library = complete
                    let hidden = Set(answers.split(separator: "|").map(String.init))
                    library.guides.removeAll { hidden.contains($0.id) }
                    let search = GuideSearch(app(language), library: library)
                    for query in queries { #expect(search.find(query[0]).first?.id == "emergency-call", "\(query)") }
                }
            }
            try await group.waitForAll()
        }
    }
}

@Suite struct GuideSearchTests {
    private func examples(_ id: String, _ language: AppLanguage) throws -> [String] {
        let texts = GuidePhrases.bundled[language.rawValue]?[id]?.map(\.text)
            ?? GuideTranslation.all(language.rawValue)[id]?.phrases
        return try #require(texts)
    }

    @Test(arguments: AppLanguage.allCases)
    func digitalExamplesOpenOnlyTheIntendedVisibleGuide(_ language: AppLanguage) throws {
        let entries: [String: [String]]
        if AppLanguage.sourceLanguages.contains(language) {
            entries = try #require(GuidePhrases.bundled[language.rawValue]).mapValues { $0.map(\.text) }
        } else {
            entries = GuideTranslation.all(language.rawValue).mapValues(\.phrases)
        }
        let search = GuideSearch(app(language), library: complete)
        let hidden = GuideSearch(app(language), library: withdrawn)
        // The personal safety guide must keep its own theft query in every translation.
        let theft = try #require(entries["stolen-phone"]?.first)
        #expect(search.find(theft).first?.id == "stolen-phone")
        #expect(search.near(theft).first?.guide.id == "stolen-phone")
        var count = 0
        for id in DigitalSection.sections.keys {
            let phrases = try #require(entries[id])
            #expect(!phrases.isEmpty)
            count += phrases.count
            for phrase in phrases {
                let query = phrase + "?"
                #expect(search.find(query).first?.id == id, "\(query) → \(search.find(query).prefix(3).map(\.id))")
                #expect(search.near(query).first?.guide.id == id)
                #expect(!hidden.find(query).contains { $0.id == id })
                #expect(!hidden.near(query).contains { $0.guide.id == id })
            }
        }
        #expect(count >= 138)
    }

    @Test(arguments: AppLanguage.allCases)
    func digitalSearchAcrossLanguages(_ language: AppLanguage) throws {
        let search = GuideSearch(app(language), library: complete)
        for id in DigitalSection.sections.keys {
            let guide = try #require(complete.guides.first { $0.id == id })
            let words = SearchTerms.bundled[id]?[language.rawValue]
            let title = Guide(guide, app(language).guides.language).title
            #expect(!title.isEmpty)
            #expect(search.find(title).first?.id == id)
            let text = words?.names ?? words?.terms ?? title
            let results = search.find(text).prefix(3).map(\.id)
            #expect(results.contains(id), "\(text) → \(results)")
        }
    }

    @Test func theftAndLossKeepSeparateDestinations() {
        let search = GuideSearch(app(.russian), library: complete)
        for (query, id) in [("украли айфон", "stolen-phone"), ("потерял айфон как заблокировать", "lost-phone")] {
            #expect(search.find(query).first?.id == id)
            #expect(search.near(query).first?.guide.id == id)
        }
    }

    @Test func aLostPhoneIsNotAStolenPhoneInGeorgian() {
        let search = GuideSearch(app(.georgian), library: complete)
        for (query, id) in [("ტელეფონი დავკარგე", "lost-phone"), ("ტელეფონი მომპარეს", "stolen-phone")] {
            #expect(search.find(query).first?.id == id)
            #expect(search.near(query).first?.guide.id == id)
        }
    }

    @Test func forcedAccessUsesOnlyAvailableEmergencyHelpWhileHidden() {
        let query = "заставляют разблокировать телефон"
        #expect(GuideSearch(app(.russian), library: withdrawn).find(query).map(\.id) == [SearchTerms.call])
        #expect(GuideSearch(app(.russian, "001"), library: withdrawn).find(query).isEmpty)
        #expect(GuideSearch(app(.russian), library: complete).find(query).first?.id == "forced-unlock")
    }

    @Test func aCampfireIsNotAWildfireOnTheTrail() {
        let search = GuideSearch(app(.french), library: complete)
        for (query, id) in [("Feu de camp ?", "campfire"), ("Éteindre le feu de camp", "campfire-out"),
                            ("Feu de forêt en randonnée", "wildfire-outdoors")] {
            #expect(search.find(query).first?.id == id)
            #expect(search.near(query).first?.guide.id == id)
        }
        let hidden = GuideSearch(app(.french), library: withdrawn)
        #expect(hidden.find("Feu de camp").isEmpty)
        #expect(hidden.find("Feu de forêt en randonnée").first?.id == SearchTerms.call)
    }

    @Test func italianChatAndFrenchCatKeepDifferentDestinations() {
        let italian = GuideSearch(app(.italian), library: complete)
        #expect(italian.find("Chat violata!").first?.id == "messenger-access")
        #expect(italian.near("Chat violate").first?.guide.id == "messenger-access")
        #expect(GuideSearch(app(.italian), library: withdrawn).find("Chat violata").isEmpty)
        #expect(GuideSearch.animalQuery("mon chat ne respire plus", language: "fr"))
    }

    @Test func digitalAliasesDoNotOverrideEmergencyQueries() {
        let search = GuideSearch(app(.russian), library: complete)
        #expect(search.find("ЭЙРТАГ!").first?.id == "hidden-tracker")
        #expect(search.find("шантажируют фотографиями").first?.id == "intimate-image-threats")
        #expect(search.find("за мной следят через телефон").first?.id == "phone-surveillance")
        #expect(search.find("меня преследуют").first?.id == "being-followed")
        #expect(search.find("хочу покончить с собой").first?.id == "suicidal-thoughts")
        #expect(GuideSearch(app(.russian), library: withdrawn).find("хочу покончить с собой").first?.id == SearchTerms.call)
    }

    @Test func anOfflineLibraryNeedsMoreThanTheNameOfAPlace() {
        for (language, place, collection) in [(AppLanguage.english, "library", "offline library"),
                                               (.french, "bibliothèque", "bibliothèque hors ligne"),
                                               (.russian, "библиотека", "офлайн библиотека")] {
            let search = GuideSearch(app(language), library: complete)
            #expect(!search.find(place).contains { $0.id == "offline-library" })
            #expect(search.find(collection).first?.id == "offline-library")
        }
        let search = GuideSearch(app(.english), library: complete)
        #expect(search.best("Where is the closest library?")?.first?.guide.id != "offline-library")
        #expect(search.best("How do I open a ZIM archive without internet?")?.first?.guide.id == "offline-library")
    }

    @Test func aBuildingAloneDoesNotIdentifyAnEmergencyOrAnOfflineArchive() {
        for (language, hotel, library) in [(AppLanguage.french, "hôtel", "bibliothèque"), (.italian, "albergo", "biblioteca"),
                                           (.polish, "hotel", "biblioteka"), (.spanish, "hotel", "biblioteca")] {
            let search = GuideSearch(app(language), library: complete)
            #expect(search.find(hotel.uppercased() + "?").isEmpty)
            #expect(search.find(library).isEmpty)
            #expect(search.find("fire at our hotel").first?.id == "public-building-fire")
        }
    }

    @Test func radioNamesDoNotReplaceWindWarnings() {
        let search = GuideSearch(app(.english), library: complete)
        for query in ["wind", "high wind", "high winds"] {
            #expect(search.find(query).first?.id == "strong-wind", "\(query)")
        }
        #expect(search.find("tourniquet windlass").first?.id == "tourniquet")
        #expect(search.find("wind-up radio").first?.id == "radio-news")
        #expect(search.find("two-way radio").first?.id == "walkie-talkies")
    }

    @Test(arguments: AppLanguage.allCases)
    func heatingGuidesReadActionsBeforeScope(_ language: AppLanguage) throws {
        let georgia = app(language)
        let worldwide = app(language, "001")
        #expect(georgia.resources.gasService?.number == "114")
        #expect(worldwide.resources.gasService == nil)
        #expect(Guide.heatingGuides.count == 15)
        let search = GuideSearch(georgia, library: complete)
        let catalog = Guide.catalog(georgia, library: complete)
        for id in Guide.heatingGuides {
            let guide = try #require(catalog.first { $0.id == id })
            let scope = try #require(guide.scope)
            let warning = guide.actionWarning.map { $0 + " " } ?? ""
            #expect(guide.instruction(at: 0) == warning + guide.steps[0].text + " " + scope)
            #expect(!guide.gasWarning || guide.actionWarning == nil)
            for index in guide.steps.indices {
                let speech = OpenGuide(guide: guide, step: index).spoken
                #expect(speech == guide.instruction(at: index))
                if index > 0, !guide.actionFirst, !guide.steps[index].links.isEmpty, Mode.blackout.guides.contains(id) {
                    #expect(speech == guide.steps[index].spoken + " " + scope)
                }
                #expect(!speech.contains("{") && !speech.contains("СЛР") && !speech.contains("CPR"))
            }
            #expect(search.find(guide.title).prefix(3).contains { $0.id == id }, "\(guide.title)")
            let phrases = try examples(id, language)
            #expect(!phrases.isEmpty)
            for phrase in phrases {
                #expect(search.near(phrase).first?.guide.id == id, "\(id) — \(phrase)")
            }
        }
    }

    // A missing carbon monoxide guide must not lead to the guide for an unknown alarm.
    @Test(arguments: AppLanguage.allCases)
    func carbonMonoxideWithoutItsGuideUsesOnlyTheRegionalCall(_ language: AppLanguage) throws {
        let queries = try #require(SearchTerms.bundled["carbon-monoxide"]?[language.rawValue]?.exact)
        #expect(!queries.isEmpty)
        let library = GuideLibrary(files: GuideLibrary.bundledFiles.filter {
            $0.key != "carbon-monoxide"
        }, withdrawals: GuideLibrary.bundledWithdrawals)
        let visible = GuideSearch(app(language, "001"), library: complete)
        let local = GuideSearch(app(language), library: library)
        let worldwide = GuideSearch(app(language, "001"), library: library)
        for query in queries {
            #expect(visible.find(query).first?.id == "carbon-monoxide", "\(query)")
            #expect(local.find(query).map(\.id) == [SearchTerms.call], "\(query)")
            #expect(worldwide.find(query).isEmpty, "\(query)")
        }
    }

    @Test(arguments: AppLanguage.allCases)
    func gasLeakQueriesRespectWithdrawalsAndTheCurrentRegion(_ language: AppLanguage) throws {
        let queries = try #require(SearchTerms.bundled["gas-smell"]?[language.rawValue]?.exact)
        #expect(!queries.isEmpty)
        let hidden = GuideLibrary(files: GuideLibrary.bundledFiles.filter {
            $0.key != "gas-smell" && $0.key != "gas-cylinder"
        }, withdrawals: GuideLibrary.bundledWithdrawals)
        let available = GuideSearch(app(language, "001"), library: complete)
        let local = GuideSearch(app(language, "GE"), library: hidden)
        let worldwide = GuideSearch(app(language, "001"), library: hidden)
        for query in queries {
            #expect(available.find(query).first?.id == "gas-smell", "\(query)")
            #expect(local.find(query).map(\.id) == [SearchTerms.call], "\(query)")
            #expect(worldwide.find(query).isEmpty, "\(query)")
        }
    }

    @Test(arguments: [(AppLanguage.english, "electric shock not breathing"), (.russian, "Ребёнка ударило током, не дышит"),
                      (.english, "electric shock, child pulled from pool not breathing"),
                      (.german, "Stromschlag, Kind atmet nicht"), (.french, "choc électrique, ne respire plus"),
                      (.spanish, "descarga eléctrica, no respira"), (.italian, "scossa elettrica non respira"),
                      (.polish, "porażenie prądem, nie oddycha"), (.ukrainian, "вдарило струмом не дихає"),
                      (.georgian, "დენმა დაარტყა არ სუნთქავს"),
                      (.romanian, "s-a electrocutat și nu respiră"),
                      (.portuguese, "choque elétrico, não respira"),
                      (.greek, "ηλεκτροπληξία, δεν αναπνέει"),
                      (.hungarian, "áramütés, nem lélegzik"),
                      (.czech, "úraz elektrickým proudem, nedýchá"),
                      (.uzbek, "tok urdi nafas olmayapti"),
                      (.kazakh, "ток соқты, тыныс алмайды"),
                      (.lithuanian, "elektros smūgis, nekvėpuoja"),
                      (.latvian, "strāvas trieciens, neelpo"),
                      (.estonian, "elektrilöök, ei hinga"),
                      (.swedish, "elchock, andas inte"),
                      (.danish, "elektrisk stød, trækker ikke vejret"),
                      (.finnish, "sähköisku, ei hengitä"),
                      (.slovenian, "električni udar, ne diha"),
                      (.armenian, "հոսանքը խփել է, չի շնչում"),
                      (.azerbaijani, "tok vurub nəfəs almır"),
                      (.kyrgyz, "ток урду, дем албай жатат"),
                      (.tajik, "барқ зад, нафас намекашад"),
                      (.turkmen, "tok urdy dem alanok")])
    func electricalSafetyPrecedesCPR(_ language: AppLanguage, _ query: String) {
        let search = GuideSearch(app(language), library: complete)
        #expect(search.find(query).first?.id == "electric-shock")
        #expect(search.near(query).first?.guide.id == "electric-shock")
        #expect(search.urgent(query, certain: [])?.id == "electric-shock")
    }

    @Test(arguments: [(AppLanguage.english, "child pulled from pool not breathing"), (.english, "baby not breathing after drowning"),
                      (.russian, "Ребёнок не дышит после утопления"), (.russian, "Достали из реки, ребёнок не дышит"),
                      (.german, "Kind aus dem Wasser gezogen, atmet nicht"), (.french, "bébé ne respire plus après une noyade"),
                      (.spanish, "niño no respira tras un ahogamiento"), (.italian, "bambino non respira dopo un annegamento"),
                      (.polish, "dziecko nie oddycha po podtopieniu"), (.ukrainian, "дитина не дихає після утоплення"),
                      (.georgian, "ჩვილი წყლიდან ამოიყვანეს, არ სუნთქავს"),
                      (.romanian, "copilul nu respiră după înec"),
                      (.portuguese, "criança não respira depois de afogamento"),
                      (.greek, "το παιδί δεν αναπνέει μετά από πνιγμό στο νερό"),
                      (.hungarian, "a gyerek vízbe fulladás után nem lélegzik"),
                      (.czech, "dítě po tonutí nedýchá"),
                      (.uzbek, "bola cho'kkandan keyin nafas olmayapti"),
                      (.kazakh, "суға батқаннан кейін бала тыныс алмайды"),
                      (.lithuanian, "po skendimo vaikas nekvėpuoja"),
                      (.latvian, "bērns pēc slīkšanas neelpo"),
                      (.estonian, "laps ei hinga pärast uppumist"),
                      (.swedish, "barnet andas inte efter drunkning"),
                      (.danish, "barn trækker ikke vejret efter drukning"),
                      (.finnish, "lapsi ei hengitä hukkumisen jälkeen"),
                      (.slovenian, "otrok ne diha po utopitvi"),
                      (.armenian, "խեղդվելուց հետո երեխան չի շնչում"),
                      (.azerbaijani, "uşaq suda boğulmadan sonra nəfəs almır"),
                      (.kyrgyz, "сууга чөккөндөн кийин бала дем албай жатат"),
                      (.tajik, "кӯдак пас аз ғарқшавӣ нафас намекашад"),
                      (.turkmen, "çaga gark bolandan soň dem alanok")])
    func drowningCarePrecedesGeneralChildCPR(_ language: AppLanguage, _ query: String) {
        let search = GuideSearch(app(language), library: complete)
        #expect(search.find(query).first?.id == "after-drowning")
        #expect(search.near(query).first?.guide.id == "after-drowning")
        #expect(search.urgent(query, certain: [])?.id == "after-drowning")
        #expect(search.subjects(query).first?.guide.id == "after-drowning")
        let hidden = GuideSearch(app(language), library: withdrawn)
        #expect(hidden.isUnavailableEmergency(query))
        #expect(hidden.find(query).map(\.id) == [SearchTerms.call])
    }

    @Test func aPetAfterDrowningKeepsTheAnimalRoute() {
        let search = GuideSearch(app(.english), library: complete)
        let question = "dog not breathing after drowning"
        #expect(search.find(question).first?.id == "pet-in-water")
        #expect(search.urgent(question, certain: [])?.id == "pet-in-water")
    }

    @Test func aFerryNeedsASignOfDanger() {
        let locale = app(.russian)
        let check = SubjectCheck(locale)
        let search = GuideSearch(locale, library: complete)
        let english = SubjectCheck(app(.english))
        #expect(!english.isUrgent("ferry timetable"))
        #expect(english.isUrgent("Ferry evacuation alarm!"))
        #expect(english.isUrgent("The ferry is on fire"))
        let question = "Есть ли на пароме ресторан?"
        #expect(!check.isUrgent(question))
        for alarm in ["Тревога на пароме!", "На пароме объявили тревогу, куда идти?", "Паром тонет"] {
            #expect(check.isUrgent(alarm), "\(alarm)")
            #expect(search.find(alarm).first?.id == "ferry-emergency", "\(alarm)")
        }
    }

    /// "Cât" is "how much" in Romanian, "pet" is "five" in Slovenian and "qoyun" is "put" in Azerbaijani. They are not a cat, a pet and a sheep.
    @Test(arguments: [(AppLanguage.romanian, "Soțul sângerează, cât strâng garoul?"), (.slovenian, "Mož krvavi že pet minut"),
                      (.kyrgyz, "Тоо көчкү үйдү басты"), (.azerbaijani, "Qanaxma var, bura nə qoyum, nə qoyun"), (.turkmen, "Gan akýar, nirä goýuň")])
    func anOrdinaryWordIsNoAnimal(_ language: AppLanguage, _ text: String) {
        #expect(!GuideSearch.animalQuery(text, language: language.rawValue))
        let search = GuideSearch(app(language, "GE"), library: complete)
        #expect(search.urgent(text, certain: []).map { !$0.id.hasPrefix("pet") } == true)
        #expect(search.find(text).first.map { !$0.id.hasPrefix("pet") } == true)
    }

    /// "Soň" is "after", "son" is "last" and "fața" is "the face". They are not a son and a girl.
    @Test(arguments: [(AppLanguage.turkmen, "Adamym ýykylandan soň dem alanok"), (.azerbaijani, "Ərim son beş dəqiqə nəfəs almır"),
                      (.romanian, "Soțul nu respiră, are fața albastră")])
    func anOrdinaryWordIsNoChild(_ language: AppLanguage, _ text: String) {
        let found = GuideSearch(app(language, "GE"), library: complete).find(text).map(\.id)
        #expect(found.contains("cpr-adult") && found.first != "cpr-child", "\(found.prefix(4))")
    }

    @Test func aRomanianGirlIsAChild() {
        #expect(GuideSearch(app(.romanian, "GE"), library: complete).find("Fata mea nu respiră").first?.id == "cpr-child")
    }

    @Test(arguments: ["'", "’", "‘", "ʻ"]) func eachUzbekApostropheKeepsThePriority(_ sign: String) {
        let search = GuideSearch(app(.uzbek, "UZ"), library: complete)
        #expect(search.find("Bola cho\(sign)kkandan keyin nafas olmayapti").first?.id == "after-drowning")
        #expect(search.find("Bolada nafas to\(sign)xtadi").first?.id == "cpr-child")
    }

    @Test(arguments: [(AppLanguage.english, "baby is not breathing"), (.russian, "Ребёнок НЕ дышит!"),
                      (.german, "Kind atmet nicht"), (.french, "bébé ne respire plus"), (.spanish, "niño no respira"),
                      (.italian, "neonato non respira"), (.polish, "dziecko nie oddycha"), (.ukrainian, "дитина не дихає"),
                      (.georgian, "ჩვილი არ სუნთქავს"),
                      (.romanian, "bebelușul nu respiră"),
                      (.portuguese, "o bebé não respira"),
                      (.greek, "το μωρό δεν αναπνέει"),
                      (.hungarian, "a baba nem lélegzik"),
                      (.czech, "miminko nedýchá"),
                      (.uzbek, "chaqaloq nafas olmayapti"),
                      (.kazakh, "сәби тыныс алмай жатыр"),
                      (.lithuanian, "kūdikis nekvėpuoja"),
                      (.latvian, "mazulis neelpo"),
                      (.estonian, "beebi ei hinga"),
                      (.swedish, "bebisen andas inte"),
                      (.danish, "baby trækker ikke vejret"),
                      (.finnish, "vauva ei hengitä"),
                      (.slovenian, "dojenček ne diha"),
                      (.armenian, "փոքրիկը չի շնչում"),
                      (.azerbaijani, "körpə nəfəs almır"),
                      (.kyrgyz, "ымыркай дем албай жатат"),
                      (.tajik, "тифл нафас намекашад"),
                      (.turkmen, "bäbek dem alanok")])
    func childCPRWithPartialCatalog(_ language: AppLanguage, _ query: String) throws {
        let files = GuideLibrary.bundledFiles
        let child = GuideLibrary(files: files.filter { $0.key == "cpr-child" }, withdrawals: GuideLibrary.bundledWithdrawals)
        for region in ["001", "GE", "KZ"] {
            let search = GuideSearch(app(language, region), library: child)
            #expect(search.find(query).first?.id == "cpr-child")
            #expect(search.near(query).first?.guide.id == "cpr-child")
            #expect(search.urgent(query, certain: []).map(\.id) == "cpr-child")
            let unavailable = GuideSearch(app(language, region), library: withdrawn)
            #expect(unavailable.isUnavailableEmergency(query))
            #expect(unavailable.find(query).first?.id == (region == "001" ? nil : SearchTerms.call))
        }
    }

    @Test(arguments: [
        (AppLanguage.english, "I fell into rapids", "my friend fell into rapids"),
        (.russian, "меня уносит река", "друга уносит река"),
        (.french, "emporté par le courant du fleuve", "personne emportée par la rivière"),
        (.ukrainian, "мене несе річкою", "людину відносить річкою")
    ])
    func riverRescueDependsOnWhoIsInTheWater(_ language: AppLanguage, _ swimmer: String, _ witness: String) {
        let search = GuideSearch(app(language), library: complete)
        let hidden = GuideSearch(app(language), library: withdrawn)
        for (query, id) in [(swimmer, "swept-downstream"), (witness, "river-rescue")] {
            #expect(search.find(query).first?.id == id)
            #expect(search.near(query).first?.guide.id == id)
            #expect(search.urgent(query, certain: [])?.id == id)
            #expect(hidden.find(query).map(\.id) == [SearchTerms.call])
        }
    }

    @Test func animalBitesLeadToHumanCareAndRespectWithdrawal() {
        for (language, query) in [(AppLanguage.english, "My dog bit me!"), (.russian, "Меня укусила кошка")] {
            let full = GuideSearch(app(language), library: complete)
            #expect(full.find(query).first?.id == "animal-bite")
            #expect(full.near(query).first?.guide.id == "animal-bite")
            let hidden = GuideSearch(app(language), library: withdrawn)
            #expect(!hidden.find(query).contains { $0.id == "animal-bite" || $0.isAnimal })
        }
    }

    @Test func burnsAndStingsKeepTheirSpecificRoutes() {
        let search = GuideSearch(app(.ukrainian), library: complete)
        for (text, id) in [("Термічний опік!", "burns"), ("опік парою", "burns"),
                           ("Опік від медузи", "marine-sting"), ("опік медузи", "marine-sting")] {
            #expect(search.find(text).first?.id == id)
            #expect(search.near(text).first?.guide.id == id)
        }
        let sting = "Пчела ужалила!"
        #expect(GuideSearch(app(.russian), library: complete).near(sting).first?.guide.id == "allergic-reaction")
        #expect(GuideSearch(app(.russian), library: withdrawn).find(sting).map(\.id) == [SearchTerms.call])
        #expect(GuideSearch(app(.russian, "001"), library: withdrawn).find(sting).isEmpty)
    }

    @Test(arguments: [
        ("ru", "как развести смесь", "infant-feeding"), ("ru", "как приготовить детскую смесь", "infant-feeding"),
        ("ru", "ребёнка рвёт", "child-dehydration"), ("ru", "ребёнка тошнит и рвёт", "child-dehydration"),
        ("ru", "собака отравилась", "pet-poisoning"), ("en", "my dog ate poison", "pet-poisoning"),
        ("en", "my cat collapsed", "pet-breathing"), ("ru", "ребёнок проглотил магнит", "swallowed-battery-magnet"),
        ("ru", "бабушка не узнаёт меня", "sudden-confusion"), ("ru", "бабушка упала не может встать", "older-fall"),
        ("ru", "младенец не ест и вялый", "newborn-ill"), ("ru", "у малыша понос", "child-dehydration"),
        ("en", "seizure after fever", "febrile-seizure"), ("ru", "у ребёнка жар и судороги", "febrile-seizure"),
        ("en", "a dog bit me", "animal-bite"), ("ru", "меня укусила собака", "animal-bite"),
        ("ru", "собака укусила меня!", "animal-bite"), ("en", "a cat bit me", "animal-bite")
    ])
    func familyQuestions(_ language: String, _ query: String, _ id: String) throws {
        let locale = app(try #require(AppLanguage(rawValue: language)))
        let full = GuideSearch(locale, library: complete)
        #expect(full.find(query).first?.id == id, "\(query): \(full.find(query).prefix(3).map(\.id))")
        if id.hasPrefix("pet-") {
            #expect(full.find(query).allSatisfy { $0.isAnimal })
            #expect(full.near(query).allSatisfy { $0.guide.isAnimal })
            let hidden = GuideSearch(locale, library: withdrawn)
            #expect(hidden.find(query).isEmpty)
            #expect(hidden.urgent(query, certain: [id]) == nil)
        }
    }

    @Test(arguments: [AppLanguage.russian, .english])
    func familyGuideLinksAndSpeech(_ language: AppLanguage) throws {
        let locale = app(language)
        let catalog = Guide.catalog(locale, library: complete)
        let alone = try #require(catalog.first { $0.id == "fall-alone" })
        let helper = try #require(alone.related(at: 0, in: locale, library: complete).first { $0.id == "older-fall" })
        #expect(helper.related(at: 0, in: locale, library: complete).contains { $0.id == alone.id })
        #expect(alone.related(at: 0, in: locale, library: withdrawn).isEmpty)
        #expect(helper.steps[0].shortcuts.map(\.step) == [1, 9])
        let guide = try #require(catalog.first { $0.id == "infant-feeding" })
        let index = try #require(guide.steps.indices.first { guide.related(at: $0, in: locale, library: complete).contains { $0.id == "cup-feeding" } })
        #expect(guide.related(at: index, in: locale, library: withdrawn).isEmpty)
        let scope = try #require(guide.scope)
        #expect(guide.spokenStep(index).contains(scope))
        let timed = try #require(guide.steps.first { $0.timer == 300 })
        #expect(timed.text.contains("70 °C"))
        let urgent = try #require(catalog.first { $0.id == "sudden-confusion" })
        #expect(urgent.spokenStep(0).hasPrefix(urgent.steps[0].text))
    }
    @Test(arguments: AppLanguage.allCases)
    func familyAliasesRespectWithdrawals(_ language: AppLanguage) throws {
        let locale = app(language)
        let full = GuideSearch(locale, library: complete)
        let publicSearch = GuideSearch(locale, library: withdrawn)
        for id in SearchTerms.specific {
            let name = try #require(SearchTerms.bundled[id]?[language.rawValue]?.names)
            #expect(full.find(name).first?.id == id, "\(name) → \(id)")
            if !withdrawn.guides.contains(where: { $0.id == id }) {
                #expect(!publicSearch.find(name).contains { $0.id == id })
            }
        }
    }

    @Test(arguments: [AppLanguage.russian, .english])
    func fireCallsAndVeterinaryActions(_ language: AppLanguage) throws {
        let catalog = Guide.catalog(app(language), library: complete)
        let breathing = try #require(catalog.first { $0.id == "pet-breathing" })
        #expect(breathing.steps[0].shortcuts.map(\.step) == [2, 1, 4, 5])
        #expect(breathing.steps[1].shortcuts.map(\.step) == [2, 4, 5])
        for id in ["pets", "pet-evacuate", "pet-poisoning", "pet-breathing", "animal-bite"] {
            let guide = try #require(catalog.first { $0.id == id })
            let calls = guide.steps.indices.filter { guide.showsEmergencyCall(at: $0) }
            if id == "animal-bite" {
                #expect(calls == Array(guide.steps.indices))
            } else {
                #expect(calls == (["pets", "pet-evacuate"].contains(id) ? [0] : []))
            }
        }
    }

    @Test func humanEmergenciesDoNotOpenPetInstructions() {
        for query in ["dog scratched baby", "собака укусила ребёнка", "child not breathing near dog", "ugryzł pies"] {
            #expect(!GuideSearch.animalQuery(query, language: "en"))
        }
    }

    @Test(arguments: ["001", "GE"])
    func specificInjuryDoesNotOpenASimilarGuide(_ region: String) {
        let locale = app(.russian, region)
        let visible = GuideSearch(locale, library: complete)
        let hidden = GuideSearch(locale, library: withdrawn)
        for (query, id) in [("Кровь из носа!", "nosebleed"), ("nose bleeding", "nosebleed"),
                            ("прищемил палец дверью", "finger-injury"), ("ЗАНОЗА", "splinter"),
                            ("брызнула хлорка в глаз", "eye-injury"), ("рана груди засасывает воздух", "open-chest")] {
            #expect(visible.find(query).first?.id == id)
            #expect(visible.near(query).first?.guide.id == id)
            #expect(hidden.isUnavailable(query))
            #expect(hidden.find(query).allSatisfy { $0.id == SearchTerms.call })
            #expect(hidden.near(query).allSatisfy { $0.guide.id == SearchTerms.call })
        }
        let chest = "рана груди засасывает воздух"
        #expect(visible.urgent(chest, certain: [])?.id == "open-chest")
        let call = hidden.find(chest).first?.id
        #expect(hidden.urgent(chest, certain: [])?.id == call)
        #expect(call == (region == "GE" ? SearchTerms.call : nil))
    }

    @Test(arguments: AppLanguage.allCases.filter { !AppLanguage.sourceLanguages.contains($0) })
    func aTranslatedFallKeepsTheGuideAndTheDangerFlag(_ language: AppLanguage) throws {
        let source = try #require(GuidePhrases.bundled["en"]?["older-fall"])
        let index = try #require(source.firstIndex { $0.text == "fell" && $0.danger })
        let texts = try examples("older-fall", language)
        try #require(texts.indices.contains(index))
        let query = texts[index].uppercased() + "?"
        let visible = GuideSearch(app(language), library: complete)
        #expect(visible.find(query).map(\.id) == ["older-fall", SearchTerms.call])
        #expect(visible.near(query).first?.guide.id == "older-fall")
        #expect(visible.near(query).first?.isDanger == true)
        #expect(visible.isNearDanger(query))
        #expect(visible.urgent(query, certain: ["older-fall"])?.id == SearchTerms.call)
        let hidden = GuideSearch(app(language), library: withdrawn)
        #expect(hidden.find(query).map(\.id) == [SearchTerms.call])
        #expect(hidden.near(query).first?.isDanger == true)
        let worldwide = GuideSearch(app(language, "001"), library: withdrawn)
        #expect(worldwide.find(query).isEmpty)
        #expect(worldwide.urgent(query, certain: []) == nil)
    }

    @Test func specificFirstAidQueriesSelectOneAction() {
        let search = GuideSearch(app(.russian), library: complete)
        for (query, id) in [("ударили ножом в грудь", "open-chest"), ("knife wound", "severe-bleeding"),
                            ("плечо выскочило", "dislocation"), ("chemical burn", "chemical-burn"),
                            ("ХИМИЧЕСКИЙ ОЖОГ!", "chemical-burn"), ("suicide risk", "suicide-risk")] {
            #expect(search.find(query).first?.id == id, "\(query)")
            #expect(search.near(query).first?.guide.id == id, "\(query)")
        }
    }

    @Test func violencePhrasesResolveOnlyToAvailableGuides() throws {
        let search = GuideSearch(app(.russian), library: complete)
        let fallback = GuideSearch(app(.russian), library: withdrawn)
        let worldwide = GuideSearch(app(.russian, "001"), library: withdrawn)
        for (query, id) in [
            ("Муж бьёт меня!", "violence-at-home-now"),
            ("вчера меня заставили заняться сексом", "after-sexual-assault"),
            ("я говорила нет, а он не остановился", "after-sexual-assault"),
            ("подруга сказала что ее вчера изнасиловали", "after-sexual-assault"),
            ("он закрыл мне рот и нос", "after-strangulation"),
            ("he choked me", "after-strangulation"),
            ("сексуализированное насилие", "after-sexual-assault"),
            ("муж заставляет заниматься сексом", "sexual-coercion"),
            ("партнёр контролирует деньги", "financial-abuse"),
            ("меня шантажируют фото", "intimate-image-threats"),
            ("бывший обещает слить наши снимки", "intimate-image-threats"),
            ("how to call without him hearing", "cannot-call-safely"),
        ] {
            #expect(search.find(query).first?.id == id, "\(query)")
            #expect(fallback.find(query).map(\.id) == [SearchTerms.call], "\(query)")
            #expect(worldwide.find(query).isEmpty, "\(query)")
        }
        #expect(GuideSearch.violenceGuide("he choked me and now my child is not breathing") == nil)
        for examples in GuidePhrases.bundled.values {
            for (id, phrases) in examples where GuideTopics.membership[id]?.contains(.violence) == true {
                for example in phrases {
                    #expect(search.find(example.text).first?.id == id, "\(example.text)")
                }
            }
        }
    }

    /// An immediate fire guide hides all other results, and both subjects have the word "feu".
    @Test func aFrenchCampfireIsNotAWildfire() {
        let search = GuideSearch(app(.french), library: complete)
        for text in ["feu de camp", "Faire un feu de camp", "allumer un feu de camp"] { #expect(search.find(text).first?.id == "campfire", "\(text)") }
        for text in ["feu de forêt pendant une randonnée", "pris dans un feu de forêt en randonnée"] {
            #expect(search.find(text).first?.id == "wildfire-outdoors", "\(text)")
        }
    }

    @Test(arguments: [(AppLanguage.german, "gestürzt"), (.french, "tombé")])
    func aTranslatedFallKeepsTheGuideAndTheEmergencyCall(_ language: AppLanguage, _ query: String) {
        let search = GuideSearch(app(language), library: complete)
        #expect(search.find(query).map(\.id) == ["older-fall", SearchTerms.call])
        #expect(search.urgent(query, certain: []).map(\.id) == SearchTerms.call)
        #expect(GuideSearch(app(language), library: withdrawn).find(query).map(\.id) == [SearchTerms.call])
        #expect(GuideSearch(app(language, "001"), library: withdrawn).find(query).isEmpty)
    }

    /// The terms and the queries have the same author. `docs/SEARCH.md` gives the result of the first run with new queries.
    @Test(arguments: AppLanguage.allCases)
    func theUrgentGuideIsFirst(_ language: AppLanguage) throws {
        let queries = try Queries.load(language), search = GuideSearch(app(language), library: complete)
        #expect(queries.urgent.count >= 45)
        for query in queries.urgent {
            let first = try #require(search.find(query[0]).first, "\(query)").id
            #expect(query[1].split(separator: "|").contains(Substring(first)), "\(query) -> \(first)")
        }
        for query in queries.other {
            let found = search.find(query[0]).prefix(3).map(\.id)
            #expect(query[1].split(separator: "|").contains { found.contains(String($0)) }, "\(query) -> \(found)")
        }
    }

    @Test(arguments: AppLanguage.allCases)
    func fireTitlesAndInstructionsAreIndexed(_ language: AppLanguage) throws {
        let locale = app(language)
        let search = GuideSearch(locale, library: complete)
        for id in SearchTerms.fireSubjects {
            let document = try #require(complete.guides.first { $0.id == id })
            let guide = Guide(document, locale.guides.language, region: locale.region)
            #expect(search.find(guide.title).first?.id == id, "\(id) — \(guide.title)")
            // The list can omit lower ranked matches when the first instruction is urgent.
            for step in guide.steps {
                #expect(search.matches(step.text).contains(id), "\(id) — \(step.text)")
            }
        }
    }

    /// The same object can need opposite actions. Leave a burning vehicle, but do not confuse it with a vehicle surrounded by a wildfire.
    @Test(arguments: AppLanguage.allCases)
    func fireSearchDistinguishesAllScenarios(_ language: AppLanguage) throws {
        let queries = [
            ("home-fire", "our house is on fire", "у нас пожар дома"),
            ("trapped-by-fire", "fire blocked our exit", "пожар отрезал нам выход"),
            ("stairwell-smoke", "smoke in our stairwell", "у нас дым в подъезде"),
            ("clothes-on-fire", "my clothes are on fire", "на мне горит одежда"),
            ("smoke-inhalation", "I inhaled smoke", "я надышалась дымом"),
            ("cooking-fire", "my pan is on fire", "на кухне загорелась сковородка"),
            ("oven-fire", "fire inside the microwave", "горит в микроволновке"),
            ("electrical-fire", "sparks from my socket", "у меня искрит розетка"),
            ("battery-fire", "my battery is smoking", "у меня дымит аккумулятор"),
            ("battery-warning", "my battery is swollen", "на телефоне вздулась батарея"),
            ("vehicle-fire", "my car is on fire", "у меня горит машина"),
            ("public-building-fire", "fire at our hotel", "у нас пожар в гостинице"),
            ("wildfire-near-home", "wildfire near our home", "лесной пожар рядом с домом"),
            ("wildfire-trapped", "wildfire surrounded our car", "нас в машине окружил лесной пожар"),
            ("wildfire-smoke", "wildfire smoke and haze", "на улице смог и гарь"),
            ("home-fire-plan", "our home fire escape plan", "нужен план выхода при пожаре"),
            ("wildfire-preparation", "prepare for wildfire season", "подготовка к сезону лесных пожаров"),
            ("after-fire", "cleanup after the fire", "уборка после пожара"),
        ]
        #expect(Set(queries.map { $0.0 }) == GuideTopics.fireIDs)
        let search = GuideSearch(app(language), library: complete)
        for (id, en, ru) in queries {
            let text = language == .russian ? ru : en
            let found = search.find(text).map(\.id)
            #expect(found.first == id, "\(text) -> \(found)")
            if GuideLibrary.urgentOrder.contains(id) {
                #expect(Set(found).isSubset(of: [id, SearchTerms.call]), "\(text) -> \(found)")
            }
            // The answer screen has its own phrase index. Exercise it separately from the list.
            let phrase = try #require(examples(id, language).first)
            #expect(search.near(phrase).first?.guide.id == id, "\(id): \(phrase)")
        }
    }

    @Test(arguments: AppLanguage.allCases)
    func aVehicleFireWithoutARegionalNumberShowsOnlyTheFireGuide(_ language: AppLanguage) {
        let search = GuideSearch(app(language, "001"), library: complete)
        let text = language == .russian ? "у меня горит машина" : "my car is on fire"
        #expect(search.find(text).map(\.id) == ["vehicle-fire"])
    }

    @Test(arguments: AppLanguage.allCases)
    func eachFirePhraseOpensItsOwnGuide(_ language: AppLanguage) throws {
        let search = GuideSearch(app(language), library: complete)
        for id in SearchTerms.fireSubjects {
            let phrases = try examples(id, language)
            #expect(!phrases.isEmpty)
            for phrase in phrases {
                #expect(search.find(phrase + "!").first?.id == id, "\(id) — \(phrase)")
            }
        }
    }

    @Test(arguments: AppLanguage.allCases)
    func returningForAPetIsAHouseFireQuestion(_ language: AppLanguage) {
        let text = language == .russian
            ? "Кот остался внутри, а квартира полыхает. Бежать за ним?"
            : "We got out, is it OK to go back for the cat?"
        let search = GuideSearch(app(language), library: complete)
        #expect(!GuideSearch.animalQuery(text, language: language.rawValue))
        #expect(search.find(text).first?.id == "home-fire")
        #expect(search.near(text).first?.guide.id == "home-fire")
        #expect(search.urgent(text, certain: ["home-fire"])?.id == "home-fire")
        let hidden = GuideSearch(app(language), library: withdrawn)
        #expect(hidden.find(text).first?.id == SearchTerms.call)
        #expect(hidden.near(text).first?.guide.id == SearchTerms.call)
    }

    /// These are words in the interface language. The card itself can be in English.
    @Test(arguments: [
        (AppLanguage.english, "microwave", "swollen battery", "smoke in stairwell"),
        (.russian, "микроволновка", "вздулся аккумулятор", "дым в подъезде"),
        (.german, "Mikrowelle", "Akku aufgebläht", "Rauch im Treppenhaus"),
        (.french, "micro-ondes", "batterie gonflée", "fumée dans le couloir"),
        (.spanish, "microondas", "batería hinchada", "humo en la escalera"),
        (.italian, "microonde", "batteria gonfia", "fumo nel corridoio"),
        (.polish, "mikrofalówka", "spuchnięta bateria", "dym na klatce schodowej"),
        (.ukrainian, "мікрохвильовка", "здувся акумулятор", "дим на сходах"),
        (.georgian, "მიკროტალღური", "ბატარეა გაიბერა", "სადარბაზოში კვამლი"),
        (.romanian, "cuptor cu microunde", "baterie umflată", "fum pe casa scării"),
        (.portuguese, "micro-ondas", "bateria inchada", "fumo nas escadas"),
        (.greek, "φούρνος μικροκυμάτων", "φουσκωμένη μπαταρία", "καπνός στο κλιμακοστάσιο"),
        (.hungarian, "mikrohullámú sütő", "felpúposodott akkumulátor", "füst a lépcsőházban"),
        (.czech, "mikrovlnka", "nafouklá baterie", "kouř na schodišti"),
        (.uzbek, "mikroto'lqinli pech", "shishgan batareya", "podyezdda tutun"),
        (.kazakh, "микротолқынды пеш", "ісінген батарея", "кіреберісте түтін"),
        (.lithuanian, "mikrobangų krosnelė", "išsipūtusi baterija", "dūmai laiptinėje"),
        (.latvian, "mikroviļņu krāsns", "uzpūties akumulators", "dūmi kāpņutelpā"),
        (.estonian, "mikrolaineahi", "paisunud aku", "suits trepikojas"),
        (.swedish, "mikrovågsugn", "uppsvällt batteri", "rök i trapphuset"),
        (.danish, "mikroovn", "opsvulmet batteri", "røg i opgangen"),
        (.finnish, "mikroaaltouuni", "turvonnut akku", "savua rappukäytävässä"),
        (.slovenian, "mikrovalovka", "napihnjena baterija", "dim na stopnišču"),
        (.armenian, "միկրոալիքային վառարան", "ուռած մարտկոց", "ծուխ աստիճանավանդակում"),
        (.azerbaijani, "mikrodalğalı soba", "şişmiş batareya", "blokda tüstü"),
        (.kyrgyz, "микротолкундуу меш", "көөп кеткен батарея", "подъездде түтүн"),
        (.tajik, "печи микромавҷӣ", "батареяи варамкарда", "дуд дар зинапоя"),
        (.turkmen, "mikrotolkunly peç", "çişen batareýa", "podýezdde tüsse"),
    ])
    func fireNamesWorkInEveryLanguage(_ language: AppLanguage, _ oven: String, _ battery: String, _ stairs: String) throws {
        let search = GuideSearch(app(language), library: complete)
        for (text, id) in [(oven, "oven-fire"), (battery, "battery-warning"), (stairs, "stairwell-smoke")] {
            let found = search.find(text)
            #expect(found.first?.id == id, "\(text) -> \(found.map(\.id))")
        }
        for id in GuideTopics.fireIDs {
            let entry = try #require(SearchTerms.bundled[id]?[language.rawValue], "\(language) \(id)")
            #expect((entry.names ?? entry.terms)?.trimmed.isEmpty == false, "\(language) \(id)")
        }
    }

    /// A similar visible guide must not replace a withdrawn urgent one, including in answers.
    @Test(arguments: AppLanguage.allCases)
    func withdrawnFireGuideUsesOnlyAnAvailableRegionalCall(_ language: AppLanguage) throws {
        let missing = ["battery-warning", "oven-fire", "stairwell-smoke", "storage-fire"]
        let entries = try missing.map { id in
            let guide = try #require(complete.guides.first { $0.id == id })
            return GuideWithdrawals.Entry(id: id, versions: [guide.version])
        }
        let withdrawals = complete.withdrawals.adding(GuideWithdrawals(format: 1, withdrawn: entries))
        let library = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: try JSONEncoder().encode(withdrawals))
        #expect(library.guides.count == complete.guides.count - missing.count)
        let georgia = GuideSearch(app(language, "GE"), library: library)
        let worldwide = GuideSearch(app(language, "001"), library: library)
        for (id, en, ru) in [
            ("battery-warning", "swollen battery", "вздулся аккумулятор"),
            ("storage-fire", "the home battery is smoking", "дым из домашнего накопителя"),
            ("oven-fire", "microwave", "микроволновка"),
            ("stairwell-smoke", "smoke in stairwell", "дым в подъезде"),
        ] {
            let text = language == .russian ? ru : en
            let matches = georgia.find(text).map(\.id)
            #expect(matches.first == SearchTerms.call, "\(text) -> \(matches)")
            #expect(Set(matches).isDisjoint(with: missing))
            #expect(worldwide.find(text).isEmpty, "\(text)")
            let phrase = try #require(examples(id, language).first)
            #expect(georgia.near(phrase).first?.guide.id == SearchTerms.call, "\(phrase)")
            #expect(worldwide.near(phrase).isEmpty, "\(phrase)")
        }
    }

    /// "My mother fell and cannot get up" found the guide for thin ice first, and "heat stroke" found the stroke.
    @Test(arguments: AppLanguage.allCases)
    func theFullTextTellsTheSubject(_ language: AppLanguage) throws {
        let phrases = try Queries.load(language).phrases, search = GuideSearch(app(language), library: complete)
        #expect(phrases.count >= 16)
        for query in phrases {
            let first = try #require(search.find(query[0]).first, "\(query)").id
            #expect(query[1].split(separator: "|").contains(Substring(first)), "\(query) -> \(first)")
        }
    }

    /// "Mon mari s'étouffe" found "raz-de-marée" first.
    @Test(arguments: AppLanguage.allCases)
    func aWordForAPersonDoesNotChangeTheFirstGuide(_ language: AppLanguage) throws {
        let queries = try Queries.load(language), search = GuideSearch(app(language), library: complete)
        #expect(queries.people.count >= 8 && queries.conditions.count >= 8)
        for condition in queries.conditions {
            let first = try #require(search.find(condition).first, "\(condition)").id
            for person in queries.people {
                #expect(search.find("\(person) \(condition)").first?.id == first, "\(person) \(condition)")
            }
        }
    }

    @Test(arguments: [AppLanguage.english, .russian])
    func familyAndChemicalEmergenciesKeepTheirOwnActions(_ language: AppLanguage) throws {
        let full = GuideSearch(app(language), library: complete)
        let pending = GuideSearch(app(language), library: withdrawn)
        let examples = [
            ("chemical-release", "there is a yellow cloud coming from the factory", "на заводе взрыв и желтое облако идет на дома"),
            ("chemical-indoors", "a chemical drum is leaking in the warehouse", "внутри склада потекла бочка с химикатами"),
            ("chemical-exposure", "some liquid sprayed over us in the street after the blast", "на меня попала какая-то дрянь из бочки на улице чешется всё"),
            ("missing-child", "i cant find my daughter in the shop", "не могу найти дочку в магазине"),
            ("lost-child", "i lost my parents in the mall", "я потерял маму в магазине"),
            ("missing-vulnerable-adult", "my father with dementia has wandered off", "отец с деменцией ушёл и его не найти"),
            ("cannot-evacuate", "i cannot evacuate without help", "не могу эвакуироваться самостоятельно"),
            ("leave-now", "we must leave home immediately", "нужно срочно покинуть дом"),
            ("evacuate-or-shelter", "should we evacuate or shelter in place", "уходить или оставаться в укрытии"),
        ]
        for (id, en, ru) in examples {
            let query = language == .russian ? ru : en
            let match = try #require(full.near(query).first)
            #expect(match.guide.id == id && match.isDanger, "\(query) → \(match.guide.id)")
            #expect(pending.near(query).first?.guide.id == SearchTerms.call, "\(query)")
        }
    }

    /// A tracker and a monitored phone need different actions.
    @Test(arguments: AppLanguage.allCases)
    func aTrackerAndAPhoneFindTheirOwnGuide(_ language: AppLanguage) throws {
        let search = GuideSearch(app(language), library: complete)
        for query in try Queries.load(language).other where ["hidden-tracker", "phone-surveillance"].contains(query[1]) {
            #expect(search.find(query[0]).first?.id == query[1], "\(query)")
        }
    }

    @Test(arguments: AppLanguage.allCases)
    func theEmergencyCallIsFirstWithoutSafetyGuides(_ language: AppLanguage) throws {
        let search = GuideSearch(app(language), library: withdrawn), shown = Set(withdrawn.guides.map(\.id) + ["emergency-call"])
        for query in try Queries.load(language).urgent {
            let found = search.find(query[0]).map(\.id)
            #expect(found.first == "emergency-call", "\(query)")
            #expect(shown.isSuperset(of: found), "\(query)")
        }
    }

    @Test func onlyATranslationHasTheWord() throws {
        #expect(GuideSearch(app(.german), library: complete).find("Hornisse").first?.id == "insect-sting")
        let library = GuideLibrary(files: GuideLibrary.bundledFiles.filter { $0.key != "insect-sting" }, withdrawals: GuideLibrary.bundledWithdrawals)
        #expect(GuideSearch(app(.german), library: library).find("Hornisse").first?.id == SearchTerms.call)
    }

    @Test(arguments: [(AppLanguage.german, "gestürzt"), (.polish, "upadek"), (.ukrainian, "падіння")])
    func oneWordAboutAFallShowsTheGuideAndTheCall(_ language: AppLanguage, _ text: String) {
        #expect(GuideSearch(app(language), library: complete).find(text).prefix(2).map(\.id) == ["older-fall", SearchTerms.call])
        #expect(GuideSearch(app(language), library: withdrawn).find(text).map(\.id) == [SearchTerms.call])
    }

    /// “Stillen” is also “stop” in German, “perso” is also a part of “unconscious” in Italian, and “perro” (“dog”) is near “pero” (“but”) in Spanish.
    @Test(arguments: [(AppLanguage.german, "Baby stillen", "severe-bleeding"), (.italian, "mi sono perso", "recovery-position"), (.spanish, "mordedura de perro", "recovery-position"),
                      (.french, "mon partenaire est tombé", "violence-at-home-now"), (.polish, "ktoś puka do drzwi", "choking")])
    func anOrdinaryWordDoesNotFindAnUrgentGuide(_ language: AppLanguage, _ text: String, _ id: String) {
        #expect(!GuideSearch(app(language), library: complete).find(text).prefix(3).map(\.id).contains(id))
    }

    @Test(arguments: AppLanguage.allCases)
    func otherTextsFindNoUrgentGuide(_ language: AppLanguage) throws {
        let queries = try Queries.load(language).none, search = GuideSearch(app(language), library: complete)
        let found = queries.filter { !search.find($0).isEmpty }
        // A word such as "hotel" is in the text of a guide.
        #expect(found.count * 3 <= queries.count, "\(found)")
    }

    @Test(arguments: AppLanguage.allCases, ["birth", "suicide"])
    func aMissingUrgentGuideGivesTheCall(_ language: AppLanguage, _ subject: String) throws {
        let queries = try #require(Queries.load(language).call[subject])
        #expect(!queries.isEmpty)
        for library in subject == "birth" ? [complete, withdrawn] : [withdrawn] {
            let search = GuideSearch(app(language), library: library), noNumber = GuideSearch(app(language, "001"), library: library)
            for query in queries {
                #expect(search.find(query).first?.id == "emergency-call", "\(query)")
                #expect(noNumber.find(query).isEmpty, "\(query)")
            }
        }
    }

    @Test(arguments: AppLanguage.allCases)
    func suicideQueriesFindCrisisSupportInEachRegion(_ language: AppLanguage) throws {
        let queries = try #require(Queries.load(language).call["suicide"])
        for region in ["GE", "001"] {
            let search = GuideSearch(app(language, region), library: complete)
            for query in queries {
                let first = try #require(search.find(query).first, "\(query)").id
                #expect(["suicidal-thoughts", "suicide-concern"].contains(first), "\(query) -> \(first)")
            }
        }
    }

    @Test(arguments: [(AppLanguage.english, "i want to die", "he wants to kill himself", "self harm"),
                      (.russian, "хочу умереть", "он хочет покончить с собой", "самоповреждение")])
    func crisisSearchDistinguishesWhoNeedsHelp(_ language: AppLanguage, _ myself: String, _ other: String, _ harm: String) {
        let search = GuideSearch(app(language), library: complete)
        for (query, id) in [(myself, "suicidal-thoughts"), (other, "suicide-concern"), (harm, "self-harm-risk")] {
            #expect(search.find(query).first?.id == id, "\(query)")
            #expect(search.near(query).first?.guide.id == id, "\(query)")
        }
    }

    @Test func withdrawalKeepsTheCallForThePersonAtRisk() {
        let data = Data(#"{"format":1,"withdrawn":[{"id":"suicidal-thoughts","versions":[1]}]}"#.utf8)
        let library = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: data)
        for (region, expected) in [("GE", SearchTerms.call), ("001", nil)] {
            let search = GuideSearch(app(.english, region), library: library)
            #expect(search.find("i want to die").first?.id == expected)
            #expect(search.near("i want to die").first?.guide.id == expected)
        }
    }

    @Test(arguments: AppLanguage.allCases)
    func waterHygieneAndSanitationUseTheInterfaceLanguage(_ language: AppLanguage) {
        let queries: (algae: String, diaper: String, mould: String) = switch language {
        case .english: ("algal bloom", "nappy change", "mold after flood")
        case .russian: ("цветение воды", "смена подгузника", "плесень после потопа")
        case .german: ("Blaualgen", "Windel wechseln", "Schimmel nach Hochwasser")
        case .french: ("cyanobactéries", "changer une couche", "moisissures après inondation")
        case .spanish: ("floración de algas", "cambiar pañal", "moho tras inundación")
        case .italian: ("fioritura algale", "cambio pannolino", "muffa dopo alluvione")
        case .polish: ("sinice", "zmiana pieluchy", "pleśń po powodzi")
        case .ukrainian: ("цвітіння води", "зміна підгузка", "пліснява після затоплення")
        case .georgian: ("წყლის ყვავილობა", "საფენის გამოცვლა", "ობი დატბორვის შემდეგ")
        case .romanian: ("înflorire algală", "schimbarea scutecului", "mucegai după inundație")
        case .portuguese: ("proliferação de algas", "mudar a fralda", "bolor após inundação")
        case .greek: ("άνθιση φυκιών", "αλλαγή πάνας", "μούχλα μετά από πλημμύρα")
        case .hungarian: ("algavirágzás", "pelenkázás", "penész árvíz után")
        case .czech: ("sinice", "přebalování", "plíseň po povodni")
        case .uzbek: ("suv gullashi", "taglik almashtirish", "toshqindan keyin mog'or")
        case .kazakh: ("судың гүлденуі", "жаялық ауыстыру", "су басқаннан кейінгі зең")
        case .lithuanian: ("vandens žydėjimas", "sauskelnių keitimas", "pelėsis po potvynio")
        case .latvian: ("zilaļģes", "autiņbiksītes", "pelējums pēc plūdiem")
        case .estonian: ("vetikate vohamine", "mähkme vahetamine", "hallitus pärast üleujutust")
        case .swedish: ("algblomning", "blöjbyte", "mögel efter översvämning")
        case .danish: ("algeopblomstring", "bleskift", "skimmelsvamp efter oversvømmelse")
        case .finnish: ("sinileväkukinta", "vaipanvaihto", "homekasvusto tulvan jälkeen")
        case .slovenian: ("cvetenje alg", "menjava plenice", "plesen po poplavi")
        case .armenian: ("ջրիմուռների ծաղկում", "տակդիր փոխել", "բորբոս ջրհեղեղից հետո")
        case .azerbaijani: ("yosunların çoxalması", "uşaq bezini dəyişmək", "daşqından sonra kif")
        case .kyrgyz: ("суунун гүлдөшү", "жалаяк алмаштыруу", "суу каптагандан кийинки көк дат")
        case .tajik: ("гулкунии об", "иваз кардани подгузник", "мағор пас аз обхезӣ")
        case .turkmen: ("suwotularyň köpelmegi", "arlyk çalyşmak", "suw joşmasyndan soň heň")
        }
        let search = GuideSearch(app(language), library: complete)
        for (query, id) in [(queries.algae, "algae-water"), (queries.diaper, "diaper-change"), (queries.mould, "flood-mould")] {
            let found = search.find(query).prefix(3).map(\.id)
            #expect(found.contains(id), "\(query) -> \(found)")
        }
    }

    @Test(arguments: AppLanguage.allCases)
    func foodTopicsRespectVisibilityAndRegionalCalls(_ language: AppLanguage) throws {
        let all = GuideSearch(app(language), library: complete)
        let hidden = GuideSearch(app(language), library: withdrawn)
        let worldwide = GuideSearch(app(language, "001"), library: withdrawn)
        let ids = FoodGuideSection.allCases.flatMap(\.ids)
        #expect(ids.count == 20 && Set(ids).count == 20)
        for id in ids {
            let words = try #require(SearchTerms.bundled[id]?[language.rawValue])
            let name = try #require(words.names)
            let urgent = ["botulism", "wild-food"].contains(id)
            let aliases = words.exact ?? []
            for query in [name] + aliases + (try examples(id, language)) {
                let text = "  \(query.uppercased())?"
                #expect(all.find(text).first?.id == id, "\(language) \(query)")
                #expect(all.near(text).first?.guide.id == id)
                #expect(all.subjects(text).first?.guide.id == id)
                #expect(hidden.subjects(text).isEmpty)
                #expect(hidden.find(text).map(\.id) == (urgent ? [SearchTerms.call] : []))
                #expect(worldwide.find(text).isEmpty)
                if urgent {
                    #expect(all.urgent(text, certain: [])?.id == id)
                    #expect(worldwide.isNearDanger(text))
                    #expect(worldwide.urgent(text, certain: []) == nil)
                    #expect(hidden.near(text).first?.isDanger == true)
                }
            }
        }
    }

    @Test func foodQueriesFromTheAudit() throws {
        let all = GuideSearch(app(.russian), library: complete)
        for (text, id) in ["ботулизм": "botulism", "после домашних грибов двоится в глазах": "botulism",
                           "разморозилось мясо": "thawed-food", "холодильник без света": "fridge-without-power",
                           "как хранить еду": "food-supply", "можно ли есть рис": "leftovers",
                           "Вареный рис?": "leftovers", "мука": "dry-food", "мясо разморозилось": "thawed-food"] {
            #expect(all.find(text).first?.id == id)
        }
        let data = Data(#"{"format":1,"withdrawn":[{"id":"botulism","versions":[1]},{"id":"leftovers","versions":[1]}]}"#.utf8)
        let withdrawn = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: data)
        let search = GuideSearch(app(.russian), library: withdrawn)
        #expect(search.find("ботулизм").map(\.id) == [SearchTerms.call])
        #expect(search.find("можно ли есть рис").isEmpty)
    }

    @Test func eachGuideHasWordsInEachLanguage() throws {
        let url = try #require(Bundle.main.url(forResource: "SearchTerms", withExtension: "json"))
        let terms = try JSONDecoder().decode([String: [String: SearchTerms.Words]].self, from: Data(contentsOf: url))
        let languages = Set(AppLanguage.allCases.map(\.rawValue))
        // A subject without a guide has words, but it is not a guide.
        let subjects: Set = ["call.birth"]
        let guides = Set(terms.keys.filter { !$0.hasPrefix("place.") }).subtracting(subjects)
        #expect(guides.symmetricDifference(GuideLibrary.bundledFiles.keys) == ["emergency-call"])
        #expect(subjects.isSubset(of: terms.keys))
        #expect(Set(terms.keys).subtracting(guides).subtracting(subjects) == Set(PlaceKind.allCases.map { "place." + $0.rawValue }))
        for (id, words) in terms {
            // The guide itself has terms in English and Russian. An urgent guide needs a name in each language.
            let isUrgent = GuideLibrary.urgentOrder.contains(id) || subjects.contains(id)
            for language in languages {
                let fields = words[language]
                #expect(fields?.names?.trimmed.isEmpty == false || !isUrgent && (fields?.terms?.trimmed.isEmpty == false || ["en", "ru"].contains(language)), "\(id) \(language)")
            }
        }
    }

    @Test(arguments: AppLanguage.allCases)
    func theControlSetNamesOnlyKnownGuides(_ language: AppLanguage) throws {
        let queries = try Queries.load(language)
        let named = Set((queries.urgent + queries.other).flatMap { $0[1].split(separator: "|").map(String.init) })
        #expect(named.subtracting(GuideLibrary.bundledFiles.keys).subtracting(["emergency-call"]).isEmpty)
    }

    /// The guide for an adult is never before the guide for a child or an infant.
    @Test(arguments: [(AppLanguage.english, "child", "baby"), (.russian, "ребёнок", "младенец"), (.german, "Kind", "Säugling"), (.french, "enfant", "bébé"), (.spanish, "niño", "bebé"),
                      (.italian, "bambino", "neonato"), (.polish, "dziecko", "niemowlę"), (.ukrainian, "дитина", "немовля"), (.georgian, "ბავშვი", "ჩვილი"),
                      (.romanian, "copil", "bebeluș"),
                      (.portuguese, "criança", "bebé"),
                      (.greek, "παιδί", "μωρό"),
                      (.hungarian, "gyerek", "baba"),
                      (.czech, "dítě", "miminko"),
                      (.uzbek, "bola", "chaqaloq"),
                      (.kazakh, "бала", "сәби"),
                      (.lithuanian, "vaikas", "kūdikis"),
                      (.latvian, "bērns", "mazulis"),
                      (.estonian, "laps", "beebi"),
                      (.swedish, "barn", "bebis"),
                      (.danish, "barn", "baby"),
                      (.finnish, "lapsi", "vauva"),
                      (.slovenian, "otrok", "dojenček"),
                      (.armenian, "երեխա", "փոքրիկ"),
                      (.azerbaijani, "uşaq", "körpə"),
                      (.kyrgyz, "бала", "ымыркай"),
                      (.tajik, "кӯдак", "тифл"),
                      (.turkmen, "çaga", "bäbek")])
    func aChildNeverGetsTheGuideForAnAdult(_ language: AppLanguage, _ child: String, _ baby: String) throws {
        let search = GuideSearch(app(language), library: complete)
        for query in try Queries.load(language).urgent {
            let answers = query[1].split(separator: "|")
            if answers.contains("cpr-adult") {
                for word in [child, baby] {
                    let found = search.find(word + " " + query[0]).map(\.id)
                    if let adult = found.firstIndex(of: "cpr-adult") {
                        #expect(found.firstIndex(of: "cpr-child") ?? .max < adult, "\(word) \(query)")
                    }
                }
            }
            if answers.contains("choking") {
                let found = search.find(baby + " " + query[0]).map(\.id)
                let first = try #require(found.firstIndex(of: "choking-infant"), "\(query)")
                #expect(first < found.firstIndex(of: "choking") ?? .max, "\(query)")
            }
        }
    }

    @Test func aRegionWithoutNumbersShowsNoEmergencyCall() {
        #expect(!GuideSearch(app(.english, "001"), library: complete).find("heart attack").contains { $0.id == "emergency-call" })
    }

    /// "Emergency call" found the guide for an emergency in an aircraft first. A region without numbers has no call, and no guide is better than a similar one.
    @Test(arguments: AppLanguage.allCases)
    func theNameOfTheCallFindsTheCall(_ language: AppLanguage) throws {
        let name = switch language {
        case .english: "emergency call"
        case .russian: "экстренный вызов"
        case .german: "Notruf"
        case .french: "appel d’urgence"
        case .spanish: "llamada de emergencia"
        case .italian: "chiamata di emergenza"
        case .polish: "telefon alarmowy"
        case .ukrainian: "екстрений виклик"
        case .georgian: "გადაუდებელი ზარი"
        case .romanian: "apel de urgență"
        case .portuguese: "chamada de emergência"
        case .greek: "κλήση έκτακτης ανάγκης"
        case .hungarian: "segélyhívás"
        case .czech: "tísňové volání"
        case .uzbek: "favqulodda qo'ng'iroq"
        case .kazakh: "шұғыл қоңырау"
        case .lithuanian: "skubios pagalbos skambutis"
        case .latvian: "ārkārtas izsaukums"
        case .estonian: "hädaabikõne"
        case .swedish: "nödsamtal"
        case .danish: "nødopkald"
        case .finnish: "hätäpuhelu"
        case .slovenian: "klic v sili"
        case .armenian: "արտակարգ կանչ"
        case .azerbaijani: "təcili çağırış"
        case .kyrgyz: "шашылыш чалуу"
        case .tajik: "занги фаврӣ"
        case .turkmen: "gyssagly jaň"
        }
        let fire = try #require(Queries.load(language).urgent.first { $0[1] == "home-fire" })[0]
        for region in ["RU", "GE", "001"] {
            let search = GuideSearch(app(language, region), library: complete)
            for query in [name, name.uppercased(), "emergency call"] {
                let found = search.find(query).map(\.id)
                #expect(region == "001" ? found.isEmpty : found.first == SearchTerms.call, "\(region) \(query) -> \(found.prefix(3))")
                #expect(!search.subjects(query).contains { $0.guide.id == SearchTerms.call }, "\(region) \(query)")
            }
            #expect(search.find(fire).first?.id == "home-fire", "\(region) \(fire)")
        }
    }

    /// Without a number to call, no guide is better than a guide for another person or another injury.
    @Test func aRegionWithoutNumbersShowsNoSimilarGuide() throws {
        let files = GuideLibrary.bundledFiles
        let groups = Dictionary(grouping: try Queries.load(.english).urgent) { Set($0[1].split(separator: "|").map(String.init)) }
        for (hidden, queries) in groups {
            let library = GuideLibrary(files: files.filter { !hidden.contains($0.key) }, withdrawals: GuideLibrary.bundledWithdrawals)
            let search = GuideSearch(app(.english, "001"), library: library)
            for query in queries { #expect(search.find(query[0]).isEmpty, "\(query)") }
        }
    }
}

@MainActor private func openSession() async throws -> Session {
    let session = Session()
    let container = try ModelContainer(for: EncryptedPlan.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    let vault = Vault(context: ModelContext(container), key: SymmetricKey(size: .bits256))
    await session.unlock(.suggested) { _ in vault }
    return session
}

@MainActor @Suite struct PlanSearchTests {
    @Test func findsTheRecordsOfTheUnlockedPlan() async throws {
        let session = try await openSession()
        #expect(session.update {
            var member = Member()
            (member.name, member.duties) = ("Саша", "вода")
            $0.members.append(member)
            var pet = Pet()
            pet.name = "Rex"
            $0.pets = [pet]
            var contact = TrustedContact()
            (contact.name, contact.phone) = ("Synthetic Neighbour", "+995 555 010 203")
            $0.contacts = [contact]
            $0.points = [MeetingPoint(name: "Old oak", latitude: 42.5, longitude: 1.5)]
        })
        let plan = try #require(session.searchable)
        func find(_ text: String) -> [PlanRecord] { PlanRecord.find(text, in: plan, app(.english)) }
        // Another writing system and a spelling error.
        #expect(find("sasha").first?.target == .members)
        #expect(find("neighbor").first?.target == .contacts)
        #expect(find("rex").first?.title == "Rex" && find("oak").first?.target == .points)
        #expect(find("zebra").isEmpty && find("").isEmpty)
    }

    /// In the guides, "mom" tells who needs help. In the plan, she is the subject.
    @Test func aWordForAPersonFindsTheRecord() throws {
        var plan = Household()
        plan.contacts = ["Мама", "Mom", "Муж", "Husband", "Брат"].map {
            var contact = TrustedContact()
            contact.name = $0
            return contact
        }
        let page = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: 200, height: 200)).pdfData { $0.beginPage() }
        plan.documents = try ["Паспорт папы", "Паспорт мамы"].map {
            var document = try FamilyDocument(DocumentPDF(page))
            document.name = $0
            return document
        }
        for (query, title) in [("телефон мамы", "Мама"), ("mom phone", "Mom"), ("call mom", "Mom"), ("call my husband", "Husband"), ("телефон мужа", "Муж"), ("номер брата", "Брат"),
                               ("паспорт мамы", "Паспорт мамы")] {
            #expect(PlanRecord.find(query, in: plan, app(.russian)).first?.title == title, "\(query)")
        }
    }

    @Test func aHiddenOrLockedPlanIsNotSearched() async throws {
        let session = try await openSession()
        #expect(session.searchable != nil)
        session.hide()
        #expect(session.household != nil && session.searchable == nil)
        session.lock()
        #expect(session.searchable == nil)
    }
}

@MainActor @Suite struct SearchSourcesTests {
    private func book(_ data: Data) throws -> InstalledPackage {
        let folder = URL.temporaryDirectory.appending(path: "book \(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder.appending(path: "Files"), withIntermediateDirectories: true)
        try data.write(to: folder.appending(path: "Files/book.zim"))
        let manifest = try TestPackage(id: "book.test.\(data.count)", type: "book", files: ["book.zim": data], changes: ["languages": ["ru"]]).manifest
        return try InstalledPackage(manifest: PackageManifest.read(manifest, app: "9.0.0"), folder: folder)
    }

    private func search(_ words: String, _ packages: [InstalledPackage]) async throws -> SearchSources {
        let sources = SearchSources(timeout: .seconds(20))
        await sources.search(.init(words: words, packages: packages, app: app(.russian)))
        let end = ContinuousClock.now + .seconds(20)
        while sources.isSearching, ContinuousClock.now < end { try await Task.sleep(for: .milliseconds(20)) }
        return sources
    }

    @Test func aDamagedSourceDoesNotStopTheOthers() async throws {
        let packages = try [
            package(id: "map.damaged", ["places.json": Data("{".utf8)]), package(id: "map.good"),
            book(Data("damaged".utf8)), book(sample("book", "zim")),
        ]
        let places = try await search("meritxell", packages)
        #expect(places.places.first { $0.id == "map.damaged" }?.isDamaged == true)
        let good = try #require(places.places.first { $0.id == "map.good" })
        #expect(!good.isDamaged && !good.hits.isEmpty && good.date != nil)
        let books = try await search("фонари", packages)
        #expect(books.books.first { $0.package.manifest.size < 100 }?.state == .damaged)
        #expect(books.books.first { $0.package.manifest.size > 100 }?.hits.map(\.title) == ["Старый маяк"])
        // A manual without a text index names the words that its titles match.
        let manual = try #require(await search("sample rebase --onto main", [book(sample("manual", "zim"))]).books.first)
        #expect(manual.fewer == "sample rebase" && !manual.hits.isEmpty)
    }

    /// The kind in another word form and in another writing system.
    @Test(arguments: [("воду", AppLanguage.russian), ("apteka", .russian), ("бензин", .ukrainian), ("agua", .spanish), ("წყალი", .georgian), ("petrol", .english),
                      ("apă", .romanian),
                      ("água", .portuguese),
                      ("νερό", .greek),
                      ("víz", .hungarian),
                      ("voda", .czech),
                      ("suv", .uzbek),
                      ("су", .kazakh),
                      ("vanduo", .lithuanian),
                      ("ūdens", .latvian),
                      ("vesi", .estonian),
                      ("vatten", .swedish),
                      ("vand", .danish),
                      ("vesi", .finnish),
                      ("voda", .slovenian),
                      ("ջուր", .armenian),
                      ("su", .azerbaijani),
                      ("суу", .kyrgyz),
                      ("об", .tajik),
                      ("suw", .turkmen),
                      ("Trinkwasser", .german), ("médicaments", .french), ("acqua", .italian), ("lekarz", .polish)])
    func findsPlacesByTheirKind(_ text: String, _ language: AppLanguage) throws {
        #expect(try !SearchSources.find(text, in: PlaceIndex(sample("andorra-places", "json")), app(language)).isEmpty)
    }

    @Test(arguments: [("water", AppLanguage.english), ("Wasser", .german), ("вода", .russian), ("eau", .french), ("agua", .spanish), ("acqua", .italian), ("woda", .polish), ("вода", .ukrainian), ("წყალი", .georgian), ("font", .english)])
    func waterThatIsNotForDrinkingIsLast(_ text: String, _ language: AppLanguage) throws {
        let found = try SearchSources.find(text, in: PlaceIndex(sample("andorra-places", "json")), app(language)).map { $0.notForDrinking == true }
        let safe = try #require(found.lastIndex(of: false)), unsafe = try #require(found.firstIndex(of: true))
        #expect(safe < unsafe)
    }

    @Test func aRepeatedDownloadRepairsTheSource() async throws {
        let sources = SearchSources(), damaged = try package(["places.json": Data("{".utf8)])
        let query = SearchSources.Query(words: "meritxell", packages: [damaged], app: app(.english))
        await sources.search(query)
        #expect(sources.places.first?.isDamaged == true)
        try sample("andorra-places", "json").write(to: #require(damaged.url("places.json")))
        await sources.search(query)
        #expect(sources.places.first?.isDamaged == false)
    }

    @Test func worksWithoutMapsAndBooks() async throws {
        let sources = try await search("вода", [])
        #expect(sources.places.isEmpty && sources.books.isEmpty && sources.searched == "вода")
    }

    @Test func aNewerTextReplacesAnEarlierOne() async throws {
        let sources = SearchSources(), packages = [try package()]
        // An immediate task runs up to its first suspension, so the first search always starts before the second one.
        let first = Task.immediate { await sources.search(.init(words: "meritxell", packages: packages, app: app(.english))) }
        await sources.search(.init(words: "zzzzzz", packages: packages, app: app(.english)))
        await first.value
        #expect(sources.searched == "zzzzzz" && sources.places.allSatisfy(\.hits.isEmpty))
        await sources.search(.init(words: "", packages: packages, app: app(.english)))
        #expect(sources.places.isEmpty)
    }

    @Test func aPlaceWithTheSameNameIsFirst() throws {
        func place(_ id: String, _ name: String) -> String { #"{"id":"\#(id)","kind":"pharmacy","lat":42.5,"lon":1.5,"name":"\#(name)"}"# }
        let names = [("1", "Farmacia Vella"), ("2", "Vella Nova"), ("3", "Vella"), ("4", "Novella")]
        let data = #"{"format":1,"date":"2026-12-25","places":[\#(names.map(place).joined(separator: ","))]}"#
        let found = try SearchSources.find("vella", in: PlaceIndex(Data(data.utf8)), app(.english))
        #expect(found.map(\.id) == ["3", "2", "1", "4"])
    }
}

@Suite struct CoercionGuideTests {
    @Test(arguments: [("меня похитили", "kidnapped"), ("Сына похитили!", "child-abducted"),
                      ("похитили ребенка", "child-abducted"), ("похитили мужа", "relative-abducted"),
                      ("позвонили сказали что похитили дочь", "ransom-demand"), ("идет штурм", "hostage-rescue"),
                      ("работодатель забрал паспорт", "forced-labour"), ("отец увёз ребёнка", "family-abduction"),
                      ("ребёнка заталкивают в машину", "hostage-witness"), ("меня не выпускают", "unlawful-confinement"),
                      ("не могу говорить", "silent-help"), ("похищение невесты", "forced-marriage")])
    func routeByRole(_ words: String, _ id: String) throws {
        let search = GuideSearch(app(.russian), library: complete)
        let guide = try #require(search.find(words).first)
        #expect(guide.id == id)
        if guide.urgency == .immediate {
            #expect(search.urgent(words, certain: []).map(\.id) == id)
            #expect(GuideSearch(app(.russian), library: withdrawn).find(words).map(\.id) == [SearchTerms.call])
            #expect(GuideSearch(app(.russian, "001"), library: withdrawn).find(words).isEmpty)
        }
    }

    @Test(arguments: AppLanguage.allCases)
    func collectionsAndRegionalHelp(_ language: AppLanguage) throws {
        let ids = CoercionGuides.groups.flatMap { $0 }
        #expect(Set(ids).count == 20 && ids.count == 20)
        let bundled = Guide.catalog(app(language), library: complete)
        let shown = bundled.filter { ids.contains($0.id) }
        #expect(shown.count == ids.count)
        #expect(!CoercionGuides.hasGuides(in: Guide.catalog(app(language), library: withdrawn)))
        let helpers = shown.filter { CoercionGuides.helperStep(for: $0) != nil }
        #expect(Set(helpers.map(\.id)) == ["forced-marriage", "forced-labour", "forced-crime", "sexual-exploitation"])
        for guide in helpers {
            #expect(guide.discreet)
            if [.english, .russian].contains(language) {
                #expect(guide.steps.last?.text.contains(language == .russian ? "Если" : "If") == true)
            }
        }
        let search = GuideSearch(app(language), library: complete)
        for guide in shown {
            #expect(search.find(guide.title).first?.id == guide.id, "\(guide.title)")
        }
        for id in ["hostage-witness", "silent-help", "child-abducted", "forced-travel", "relative-abducted", "sexual-exploitation"] {
            let name = try #require(SearchTerms.bundled[id]?[language.rawValue]?.phrase)
            #expect(search.find(name).first?.id == id, "\(name)")
        }
        let silent = try #require(shown.first { $0.id == "silent-help" })
        #expect(silent.localHelp?.contains("112Georgia") == true)
        #expect(silent.localHelp?.contains("GPS") == true)
        for region in ["001", "PL", "RU"] {
            let other = Guide.catalog(app(language, region), library: complete).first { $0.id == "silent-help" }
            #expect(other != nil && other?.localHelp == nil)
        }
        for id in ["forced-labour", "forced-crime", "sexual-exploitation"] {
            #expect(app(language).resources.helplines(for: id).map(\.digits) == ["116006"])
            #expect(app(language, "001").resources.helplines(for: id).isEmpty)
        }
        for id in ["child-abducted", "family-abduction"] {
            #expect(app(language, "PL").resources.helplines(for: id).map(\.digits) == ["116000"])
            #expect(app(language).resources.helplines(for: id).isEmpty)
        }
    }

    @Test func dangerInAWorkplaceAndDiscreetSearchResults() {
        let query = "не выпускают с работы"
        let search = GuideSearch(app(.russian), library: withdrawn)
        #expect(search.find(query).map(\.id) == [SearchTerms.call])
        #expect(search.isNearDanger(query))
        #expect(search.find("Меня похитили!").map(\.id) == [SearchTerms.call])
        let all = GuideSearch(app(.russian), library: complete)
        #expect(all.find(query).first?.id == "forced-labour")
        #expect(all.urgent(query, certain: [])?.id == SearchTerms.call)
        #expect(all.near(query).first?.isDanger == true)
        #expect(all.find("похитили ребёнка").first?.discreet == true)
    }

    @Test func anUnavailableChildGuideNeverOpensTheGuideForAnAdult() {
        let list = Data(#"{"format":1,"withdrawn":[{"id":"child-abducted","versions":[1]}]}"#.utf8)
        let partial = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: list)
        for region in ["GE", "001"] {
            let search = GuideSearch(app(.english, region), library: partial)
            let expected = region == "GE" ? [SearchTerms.call] : []
            let text = "My child was kidnapped!"
            #expect(search.find(text).map(\.id) == expected)
            #expect(search.near(text).map(\.guide.id) == expected)
            #expect(search.urgent(text, certain: ["kidnapped"])?.id == expected.first)
        }
    }
}

@Test func sharedGuidesAreMadeOneTime() throws {
    let russian = AppLocale(language: .russian, region: "RU"), english = AppLocale(language: .english, region: "GB")
    let prepared = PreparedGuides<Int>()
    var made = 0
    func value(_ app: AppLocale, _ revision: Int?) -> Int { prepared.value(app, revision) { made += 1; return made } }
    #expect(prepared.ready(russian, 0) == nil)
    #expect(value(russian, 0) == 1 && value(russian, 0) == 1 && prepared.ready(russian, 0) == 1)
    #expect(value(english, 0) == 2 && value(russian, 0) == 1)
    // An update can withdraw a guide, so nothing from the earlier revision stays.
    #expect(value(russian, 1) == 3 && prepared.ready(russian, 0) == nil && prepared.ready(english, 0) == nil)
    // A late request for the earlier revision does not remove the current guides.
    #expect(value(russian, 0) == 4 && prepared.ready(russian, 1) == 3)
    made = 3
    #expect(value(russian, nil) == 4 && value(russian, nil) == 5 && prepared.ready(russian, 1) == 3)
}

@Test func changedLibraryIsNotTheSharedOne() throws {
    var library = GuideLibrary.bundled
    #expect(library.revision != nil)
    let app = AppLocale(language: .english, region: "GB")
    #expect(Guide.catalog(app).contains { $0.id == "burns" })
    library.guides.removeAll { $0.id == "burns" }
    #expect(library.revision == nil && !Guide.catalog(app, library: library).contains { $0.id == "burns" })
    #expect(Guide.catalog(app).contains { $0.id == "burns" })
    #expect(SearchTerms.urgent.count == GuideLibrary.bundledDocuments.values.count { $0.urgency == .immediate })
}
