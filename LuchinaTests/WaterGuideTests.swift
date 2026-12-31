import Foundation
@testable import Luchina
import Testing

@Suite struct WaterGuideTests {
    private static let all = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: GuideLibrary.bundledWithdrawals)
    private static func withdrawing(_ ids: Set<String>) throws -> GuideLibrary {
        let entries = all.guides.filter { ids.contains($0.id) }.map { GuideWithdrawals.Entry(id: $0.id, versions: [$0.version]) }
        let list = all.withdrawals.adding(GuideWithdrawals(format: 1, withdrawn: entries))
        return try GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: JSONEncoder().encode(list))
    }

    @Test(arguments: [AppLanguage.russian, .english])
    func spokenInstructionsAndRoutes(_ language: AppLanguage) throws {
        for id in WaterSafetySection.allCases.flatMap(\.ids) {
            let document = try #require(Self.all.destination(id))
            #expect(document.format == 2)
            let guide = Guide(document, language)
            let first = try #require(guide.steps.first)
            let scope = try #require(guide.scope)
            #expect(guide.hasSpeechControl)
            let spoken = OpenGuide(guide: guide).spoken
            #expect(guide.actionFirst ? spoken.hasSuffix(scope) : spoken.hasPrefix(scope))
            #expect(spoken.contains(first.spoken))
            for (index, step) in guide.steps.enumerated() {
                #expect(!step.spoken.isEmpty && !step.spoken.contains("{"))
                for target in step.links + step.choices.compactMap(\.guide) {
                    #expect(Self.all.destination(target) != nil)
                }
                for choice in step.choices {
                    guard let destination = choice.step else { continue }
                    var place = OpenGuide(guide: guide, step: index)
                    #expect(!place.canAdvance)
                    place.advance(to: destination)
                    #expect(place.step == destination && destination > index)
                    place.goBack()
                    #expect(place.step == index)
                }
                if step.end { #expect(!OpenGuide(guide: guide, step: index).canAdvance) }
            }
        }
    }

    @Test(arguments: [AppLanguage.russian, .english])
    func speechKeepsTheConditionsForIceExitAndResuscitation(_ language: AppLanguage) throws {
        let ru = language == .russian
        let ice = try #require(Self.all.destination("ice-self-rescue"))
        let exit = Guide(ice, language).steps[1]
        for text in [exit.text, exit.spoken] {
            #expect(text.contains(ru ? "против течения или вбок" : "upstream or to the side"))
        }
        let routes = ["person-in-water": 6, "fell-through-ice": 6, "river-rescue": 3, "marine-injury": 1,
                      "diving-injury": 2, "water-seizure": 3, "submerged-person": 3, "drowning-symptoms": 1]
        for (id, number) in routes {
            let source = try #require(Self.all.destination(id))
            let step = Guide(source, language).steps[number - 1]
            for text in [step.text, step.spoken] {
                #expect(text.contains(ru ? "Учитывайте уже сделанные" : "counting earlier attempts"), "\(id)")
                #expect(text.contains(ru ? "без нажатий" : "without compressions"), "\(id)")
                if id == "submerged-person" || id == "drowning-symptoms" {
                    #expect(text.contains(ru ? "Если человек реагирует" : "to a responsive person"), "\(id)")
                }
            }
        }
    }

    @Test func rejectBrokenStepGraphs() throws {
        let id = "ice-self-rescue"
        let data = try #require(GuideLibrary.bundledFiles[id])
        var document = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        let steps = try #require(document["steps"] as? [[String: Any]])
        let choices = try #require(steps[1]["choices"] as? [[String: Any]])
        for target in [0, 1, 2, 5] {
            var copy = steps, invalid = choices
            invalid[0]["step"] = target
            copy[1]["choices"] = invalid
            document["steps"] = copy
            let bytes = try JSONSerialization.data(withJSONObject: document)
            #expect(throws: (any Error).self) { try GuideDocument.load(bytes, id: id) }
        }
        var copy = steps
        copy[0]["end"] = true
        document["steps"] = copy
        let unreachable = try JSONSerialization.data(withJSONObject: document)
        #expect(throws: (any Error).self) { try GuideDocument.load(unreachable, id: id) }
        document["steps"] = steps
        document["format"] = 1
        let legacy = try JSONSerialization.data(withJSONObject: document)
        #expect(throws: (any Error).self) { try GuideDocument.load(legacy, id: id) }
    }

    @Test func witnessCanReachCareOnLandEvenAfterWithdrawal() throws {
        let library = try Self.withdrawing(["after-drowning"])
        #expect(library.destination("after-drowning") == nil)
        for id in ["person-in-water", "fell-through-ice"] {
            let source = try #require(library.destination(id))
            for language in [AppLanguage.english, .russian] {
                let guide = Guide(source, language)
                for index in [0, 1, 2] {
                    let step = try #require(guide.steps[index].choices.first { $0.step == 5 }?.step)
                    var open = OpenGuide(guide: guide, step: index)
                    open.advance(to: step)
                    #expect(open.step == 5)
                    #expect(open.spoken.contains("10"))
                    #expect(open.spoken.contains("5"))
                    open.goBack()
                    #expect(open.step == index)
                }
            }
        }
    }

    @Test func throwLineWarningIsAlsoSpoken() throws {
        for id in ["person-in-water", "fell-through-ice"] {
            let source = try #require(Self.all.destination(id))
            let english = Guide(source, .english).steps[3]
            let russian = Guide(source, .russian).steps[3]
            #expect(english.spoken.contains("rope, not the bag"))
            #expect(russian.spoken.contains("верёвку, а не за мешок"))
        }
    }

    @Test func resuscitationStartsAtTheReviewedInstruction() throws {
        let source = try #require(Self.all.destination("after-drowning"))
        let guide = Guide(source, .english)
        let answers = AnswerFinder.steps([guide], AppLocale(language: .english, region: "GE"))
        #expect(answers.map(\.text) == [guide.steps[0].text])
        for index in [0, 1, 2, 3] {
            #expect(guide.steps[index].choices.compactMap(\.step).prefix(2).elementsEqual([4, 5]))
            if index > 0 {
                #expect(!guide.steps[index].continuations.contains { $0.guide.hasPrefix("cpr-") })
            }
        }
        let adult = guide.steps[4].continuations
        let child = guide.steps[5].continuations
        #expect(adult.map(\.guide) == ["cpr-adult"])
        #expect(adult.map(\.step) == [3])
        #expect(child.map(\.guide) == ["cpr-child"])
        #expect(child.map(\.step) == [6])
        let withdrawn = try Self.withdrawing(["cpr-adult", "cpr-child"])
        #expect(withdrawn.destination("after-drowning") != nil)
        for link in adult + child {
            let target = try #require(Self.all.destination(link.guide, step: link.step, content: link.content))
            var place = OpenGuide(guide: Guide(target, .english), step: link.step, entryStep: link.step)
            place.goBack()
            #expect(!place.canGoBack && place.step == link.step)
            place.advance(to: link.step + 1)
            #expect(place.canGoBack)
            place.goBack()
            #expect(!place.canGoBack && place.step == link.step)
            #expect(Self.all.destination(link.guide, step: link.step, content: "0000000000000000") == nil)
            #expect(Self.all.destination(link.guide, step: link.step) == nil)
            #expect(Self.all.destination(link.guide, step: Int.max, content: link.content) == nil)
            #expect(withdrawn.destination(link.guide, step: link.step, content: link.content) == nil)
        }
    }

    @Test(arguments: AppLanguage.allCases)
    func waterSearchRespectsVisibility(_ language: AppLanguage) throws {
        let app = AppLocale(language: language, region: "GE")
        let shown = GuideSearch(app, library: Self.all)
        let ids = WaterSafetySection.allCases.flatMap(\.ids)
        let withdrawn = try Self.withdrawing(Set(ids))
        #expect(withdrawn.destination("seizure") != nil)
        let hidden = GuideSearch(app, library: withdrawn)
        let unknownRegion = GuideSearch(AppLocale(language: language, region: "001"), library: withdrawn)
        for id in ids {
            let query = try #require(SearchTerms.bundled[id]?[language.rawValue]?.names)
            #expect(shown.find(query).first?.id == id, "\(language) \(query)")
            let expected = GuideLibrary.urgentOrder.contains(id) ? [SearchTerms.call] : []
            #expect(hidden.find(query).map(\.id) == expected, "\(language) \(query)")
            #expect(hidden.near(query).map(\.guide.id) == expected)
            #expect(unknownRegion.find(query).isEmpty)
            #expect(unknownRegion.near(query).isEmpty)
            if GuideLibrary.urgentOrder.contains(id) {
                #expect(hidden.urgent(query, certain: [])?.id == SearchTerms.call)
            }
        }
    }

    @Test func unrelatedPrefixesDoNotTriggerWaterRescue() {
        for query in ["судороги рекомендации", "кашель рекомендации", "seizure at the waterpark entrance", "search current location"] {
            #expect(WaterSearch.match(query) == nil, "\(query)")
        }
    }

    @Test func urgentSeaStingsAndRegionalAftercareStaySeparate() throws {
        let app = AppLocale(language: .russian, region: "GE")
        let search = GuideSearch(app, library: Self.all)
        let guide = Guide(try #require(Self.all.destination("marine-injury")), .russian)
        #expect(guide.steps[0].choices.compactMap(\.step) == [3, 1, 2])
        #expect(guide.steps[3].end)
        #expect(guide.steps[3].continuations.map(\.guide) == ["cpr-adult", "cpr-child"])
        #expect(guide.steps[3].continuations.map(\.step) == [3, 6])
        #expect(guide.steps[1].choices.compactMap(\.step) == [3, 2])
        #expect(guide.steps[2].end)
        let withdrawn = GuideSearch(app, library: try Self.withdrawing(["marine-injury"]))
        for query in ["unknown jellyfish sting", "ожог неизвестной медузы"] {
            #expect(search.find(query).first?.id == "marine-injury")
            #expect(search.urgent(query, certain: [])?.id == "marine-injury")
            #expect(withdrawn.find(query).first?.id == SearchTerms.call)
        }
        for query in ["stepped on sea urchin", "наступил на морского ежа"] {
            #expect(search.find(query).first?.id == "marine-sting")
        }
    }

    @Test func ukrainianScaldAndJellyfishQueriesStayDistinct() throws {
        let app = AppLocale(language: .ukrainian, region: "UA")
        let search = GuideSearch(app, library: Self.all)
        for query in ["опік", "опіки", "обпеклася окропом", "опік окропом"] {
            #expect(search.find(query).first?.id == "burns", "\(query)")
        }
        #expect(search.find("опік невідомої медузи").first?.id == "marine-injury")
        #expect(search.find("опік медузи").first?.id == "marine-sting")
        #expect(search.find("викрадення одним із батьків").first?.id == "family-abduction")
        let withdrawn = GuideSearch(app, library: try Self.withdrawing(["marine-injury"]))
        #expect(withdrawn.find("опік невідомої медузи").first?.id == SearchTerms.call)
    }

    @Test func rolesAndConditionsDecideTheFirstAction() {
        let queries = [
            "помогите я тону": "self-rescue-water", "ребёнок тонет в пруду": "person-in-water",
            "я провалилась под лед": "ice-self-rescue", "сын провалился под лёд": "fell-through-ice",
            "меня уносит по реке": "swept-downstream", "друга уносит рекой": "river-rescue",
            "его унесло по реке": "river-rescue", "мальчика сносит в реке": "river-rescue",
            "я вижу как девочка провалилась под лёд": "fell-through-ice", "я провалился под лёд с собакой": "ice-self-rescue",
            "he was swept downstream": "river-rescue", "I saw a boy fall through the ice": "fell-through-ice",
            "I fell through ice with my dog": "ice-self-rescue", "I am drowning with my dog": "self-rescue-water",
            "тянет в море": "rip-current", "ребёнок нырнул и не всплывает": "submerged-person",
            "вдохнул воды и кашляет": "drowning-symptoms", "малыша достали из воды не дышит": "after-drowning",
            "судороги в воде": "water-seizure", "тонет машина в реке": "sinking-car",
            "How to spot drowning?": "spot-drowning", "Как понять, что человек тонет?": "spot-drowning",
            "coughing after swimming": "drowning-symptoms", "thunderstorm while swimming": "storm-on-water",
            "help I'm drowning": "self-rescue-water", "my child is drowning": "person-in-water",
            "I fell through ice": "ice-self-rescue", "dog fell through ice": "pet-in-water",
            "child pulled from pool not breathing": "after-drowning", "he dived but never resurfaced": "submerged-person",
        ]
        let search = GuideSearch(AppLocale(language: .russian, region: "GE"), library: Self.all)
        for (query, id) in queries {
            #expect(search.find(query).first?.id == id, "\(query)")
            #expect(search.near(query).first?.guide.id == id)
            #expect(search.isNearDanger(query))
            #expect(search.urgent(query, certain: [])?.id == id)
        }
    }
}
