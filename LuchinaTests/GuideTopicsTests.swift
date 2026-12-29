import Foundation
@testable import Luchina
import Testing
import UIKit

@Suite struct GuideTopicsTests {
    @Test func everyBundledGuideHasOneSubjectAndAStage() throws {
        let groups = GuideGrouping.allCases.flatMap(\.groups)
        #expect(Set(groups) == Set(GuideGroup.allCases))
        #expect(groups.count == Set(groups).count)
        #expect(Set(GuideTopics.membership.keys) == Set(GuideLibrary.bundledFiles.keys))
        let library = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: GuideLibrary.bundledWithdrawals, showHidden: true)
        let app = AppLocale(language: .russian, region: "GE")
        let catalog = Guide.catalog(app, library: library)
        let index = GuideTopics(catalog)
        let topics = index.groups(in: .topic)
        #expect(topics.count == 13)
        #expect(index[.infant].contains { $0.id == "cpr-child" })
        #expect(!index[.infant].contains { $0.id == "cpr-adult" })
        #expect(index[.noPower].contains { $0.id == "power-cut" })
        #expect(index[.noWater].contains { $0.id == "infant-feeding" })
        #expect(index[.home].contains { $0.id == "home-fire" })
        #expect(!topics.contains(.other))
        let all = topics.flatMap { index[$0].map(\.id) }
        #expect(all.sorted() == GuideLibrary.bundledFiles.keys.sorted())
        let stages = index.groups(in: .stage).flatMap { index[$0].map(\.id) }
        #expect(Set(stages) == Set(all))
        #expect(index[.danger].map(\.id) == catalog.filter { $0.urgency == .immediate && $0.id != SearchTerms.call }.map(\.id))
        for group in groups {
            #expect(UIImage(systemName: group.label(app).symbol) != nil, "\(group)")
            let ids = index[group].map(\.id)
            #expect(ids == catalog.map(\.id).filter { ids.contains($0) })
        }
    }

    @Test(arguments: AppLanguage.allCases)
    func onlyVisibleGuidesContributeToCollections(_ language: AppLanguage) {
        let library = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: GuideLibrary.bundledWithdrawals)
        for region in ["001", "GE", "KZ"] {
            let app = AppLocale(language: language, region: region)
            let index = GuideTopics(Guide.catalog(app, library: library))
            #expect(index.groups(in: .topic) == [.digital, .evacuation])
            #expect(index[.noSignal].map(\.id) == ["meeting-point"])
            #expect(index.groups(in: .person).isEmpty)
            #expect(index[.prepare].count == 2)
            #expect(index[.danger].isEmpty)
            for group in GuideGroup.allCases {
                #expect(!group.label(app).title.isEmpty)
                #expect(Set(index[group].map(\.id)).isSubset(of: GuideLibrary.appGuides))
            }
        }
    }

    @Test func withdrawalRemovesTheLastItemAndUnknownPackagesRemainDiscoverable() {
        let withdrawals = Data(#"{"format":1,"withdrawn":[{"id":"meeting-point","versions":[1]}]}"#.utf8)
        let library = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: withdrawals)
        let app = AppLocale(language: .english, region: "GE")
        let catalog = Guide.catalog(app, library: library)
        let index = GuideTopics(catalog)
        #expect(index.groups(in: .topic) == [.digital])
        #expect(index.groups(in: .resources).isEmpty)
        let callOnly = GuideTopics(catalog.filter { $0.id == SearchTerms.call })
        #expect(GuideGrouping.allCases.allSatisfy { callOnly.groups(in: $0).isEmpty })
        let extra = Guide(id: "new-package", title: "New", icon: "book", keywords: "", steps: [.init(text: "Step")], urgency: .plan)
        let updated = GuideTopics(catalog + [extra])
        #expect(updated.groups(in: .topic) == [.digital, .other])
        #expect(updated[.other].map(\.id) == [extra.id])
        #expect(updated[.prepare].map(\.id) == ["share-status", extra.id])
    }

    @Test(arguments: AppLanguage.allCases)
    func waterLinksStayInsideVisibleCatalog(_ language: AppLanguage) throws {
        let app = AppLocale(language: language, region: "GE")
        let files = GuideLibrary.bundledFiles
        let library = GuideLibrary(files: files, withdrawals: GuideLibrary.bundledWithdrawals, showHidden: true)
        let catalog = Guide.catalog(app, library: library)
        let guides = GuideTopics(catalog)[.wash]
        #expect(guides.count == 30)
        #expect(WaterSection.situations.guides(in: guides).count == 6)
        for section in WaterSection.allCases {
            #expect(!section.title(app).isEmpty)
            #expect(section.guides(in: []).isEmpty)
            #expect(section.guides(in: guides).map(\.id) == section.ids)
        }
        for guide in guides {
            for link in guide.steps.flatMap(\.links) {
                let target = try #require(Guide.destination(link, in: catalog))
                #expect(target.id != guide.id)
                #expect(Guide.destination(link, in: catalog.filter { $0.id != target.id }) == nil)
            }
        }
        #expect(Guide.destination("hygiene-without-water#wash", in: catalog)?.step == 1)
        #expect(Guide.destination("hygiene-without-water#removed", in: catalog) == nil)
        let withdrawn = Data(#"{"format":1,"withdrawn":[{"id":"safer-water","versions":[1]}]}"#.utf8)
        let filtered = GuideLibrary(files: files, withdrawals: withdrawn, showHidden: true)
        #expect(Guide.destination("safer-water", in: Guide.catalog(app, library: filtered)) == nil)
    }

    @Test func utilityNumbersDependOnTheRegionAndSituation() {
        let numbers = WaterSupplier.directory(region: "GE", guide: "tap-water-notice").map(\.number)
        #expect(numbers == ["+995 32 2 93 11 11", "+995 32 2 93 00 00"])
        for region in ["001", "KZ", "RU", "US"] {
            #expect(WaterSupplier.directory(region: region, guide: "tap-water-notice").isEmpty)
        }
        #expect(WaterSupplier.directory(region: "GE", guide: "hygiene-without-water").isEmpty)
    }

    @Test(arguments: AppLanguage.guideLanguages)
    func noticesNeverContinueIntoAnotherRestriction(_ language: AppLanguage) throws {
        let app = AppLocale(language: language, region: "001")
        let library = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: GuideLibrary.bundledWithdrawals, showHidden: true)
        let catalog = Guide.catalog(app, library: library)
        var place = try #require(Guide.destination("tap-water-notice", in: catalog))
        #expect(place.selecting && place.next == nil && place.previous == nil)
        #expect(place.choices == [1, 2, 6, 8])
        place.step = 1
        place.jump(to: 2)
        #expect(place.step == 1)
        place.goBack()
        #expect(place.selecting)
        for branch in [1 ..< 2, 2 ..< 6, 6 ..< 8, 8 ..< 9] {
            let choice = try #require(place.guide.steps[branch.lowerBound].choice)
            for index in branch {
                place.step = index
                #expect(place.path == branch)
                #expect(place.previous == (index == branch.lowerBound ? 0 : index - 1))
                #expect(place.next == (index + 1 == branch.upperBound ? nil : index + 1))
                #expect(place.spoken.contains(choice))
            }
        }
        let treatment = try #require(Guide.destination("safer-water", in: catalog))
        let scope = try #require(treatment.guide.scope)
        let wait = try #require(treatment.guide.steps.first { $0.timer == 1800 })
        #expect(wait.timerEnd?.isEmpty == false)
        let answers = AnswerFinder.steps([treatment.guide], app)
        #expect(answers.count == 1)
        let first = try #require(answers.first)
        #expect(first.text.hasPrefix(scope))
        #expect(!first.isForModel)
        guard case .step(_, 0) = first.target else {
            Issue.record("An answer must open the hazard exclusions before any treatment.")
            return
        }
    }
}

@Suite struct PersonalSafetyTests {
    private let library = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: GuideLibrary.bundledWithdrawals, showHidden: true)

    @Test(arguments: AppLanguage.allCases)
    func sectionsCoverEverySafetyGuideAndOnlyVisibleTargets(_ language: AppLanguage) throws {
        let app = AppLocale(language: language, region: "GE")
        let catalog = Guide.catalog(app, library: library)
        let index = GuideTopics(catalog)
        let ids = Set(SafetySection.allCases.flatMap(\.ids))
        #expect(SafetySection.allCases.count == 7)
        #expect(Set(index[.safety].map(\.id)).isSubset(of: ids))
        #expect(index.count(in: .safety) == ids.count)
        for section in SafetySection.allCases {
            #expect(!section.title(app).isEmpty)
            #expect(index.safetyGuides(in: section).map(\.id) == section.ids)
            #expect(Set(section.ids).count == section.ids.count)
        }
        let limited = GuideTopics(catalog.filter { $0.id == "hidden-tracker" })
        #expect(limited.groups(in: .topic).contains(.safety))
        #expect(limited.count(in: .safety) == 1)
        #expect(limited.safetyGuides(in: .now).isEmpty)
        #expect(GuideTopics([]).groups(in: .topic).isEmpty)
    }

    @Test(arguments: [AppLanguage.english, .russian])
    func regionIsIndependentOfLanguage(_ language: AppLanguage) throws {
        func guide(_ id: String, _ region: String) throws -> Guide {
            try #require(Guide.catalog(AppLocale(language: language, region: region), library: library).first { $0.id == id })
        }
        let uk = try guide("silent-help", "GB")
        let georgia = try guide("silent-help", "GE")
        let other = try guide("silent-help", "001")
        #expect(uk.steps[1].text.contains("55"))
        #expect(georgia.steps[1].text.contains("GPS"))
        #expect(other.steps.count == uk.steps.count && !other.steps[1].isRegional)
        #expect(!other.steps.contains { $0.text.contains("55") || $0.text.contains("GPS") })
        #expect(!georgia.steps.contains { $0.text.contains("55") })
        let law = try guide("self-defence-law", "001")
        for country in ["GE", "RU", "BY", "UA", "AM", "AZ", "KZ", "UZ", "TJ", "TM", "KG", "DE", "FR", "GB"] {
            let local = try guide("self-defence-law", country)
            #expect(local.steps.count == law.steps.count && local.steps[1].isRegional && !law.steps[1].isRegional)
            #expect(local.steps.first?.text == law.steps.first?.text)
        }
    }

    @Test func discreetLinksAndJumpLabels() throws {
        let all = Guide.catalog(AppLocale(language: .russian, region: "GE"), library: library)
        let guide = try #require(all.first { $0.id == "intruder-at-home" })
        #expect(guide.discreet)
        #expect(guide.steps[0].shortcuts.contains { $0.step == 2 })
        #expect(guide.instruction(at: 2).hasPrefix(guide.steps[2].text))
        let scope = try #require(guide.scope)
        #expect(guide.instruction(at: 2).contains(scope))
        #expect(OpenGuide(guide: guide, step: 2).spoken == guide.instruction(at: 2))
        #expect(Guide.destination("silent-help", in: all) == nil)
        let passages = AnswerFinder.steps([guide], AppLocale(language: .russian, region: "GE"))
        #expect(String(passages[2].spoken.characters).contains(scope))
        #expect(guide.destinations(at: 0, in: all).map(\.id) == ["silent-help"])
        #expect(guide.destinations(at: 0, in: [guide]).isEmpty)
    }

    @Test func exactQuestionsRespectVisibilityAndTheRegionalCall() {
        for (language, query, id) in [(AppLanguage.english, "A man is attacking me!", "under-attack"),
                                      (.russian, "Меня тащат к машине!", "abduction-attempt")] {
            let app = AppLocale(language: language, region: "GE")
            let search = GuideSearch(app, library: library)
            #expect(search.find(query).first?.id == id)
            #expect(search.isNearDanger(query))
            #expect(search.urgent(query, certain: []).map(\.id) == id)
            let hidden = GuideLibrary(files: [:], withdrawals: GuideLibrary.bundledWithdrawals)
            #expect(GuideSearch(app, library: hidden).find(query).first?.id == SearchTerms.call)
            #expect(GuideSearch(AppLocale(language: language, region: "001"), library: hidden).find(query).isEmpty)
        }
    }
}

@Suite struct NaturalDisasterTests {
    private let library = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: GuideLibrary.bundledWithdrawals, showHidden: true)

    @Test(arguments: AppLanguage.allCases)
    func disasterGuidesHaveAnActionAndAStage(_ language: AppLanguage) throws {
        let app = AppLocale(language: language, region: "GE")
        let topics = GuideTopics(Guide.catalog(app, library: library))
        let added: Set<String> = [
            "flash-flood", "sinking-car", "avalanche-caught", "debris-flow", "rockfall", "dam-failure", "tornado",
            "wildfire-outdoors", "lightning-strike", "storm-surge", "dust-storm", "blizzard", "hail",
            "volcanic-eruption", "volcanic-ash", "drought",
        ]
        let guides = topics[.disasters].filter { added.contains($0.id) }
        #expect(Set(guides.map(\.id)) == added)
        for guide in guides {
            let scope = try #require(guide.scope)
            #expect(guide.instruction(at: 0).hasPrefix(scope + " "))
            #expect(guide.instruction(at: 1) == (guide.steps[1].speech ?? guide.steps[1].text))
            #expect(GuideLibrary.urgentOrder.contains(guide.id) == (guide.urgency == .immediate))
        }
    }

    @Test(arguments: AppLanguage.guideLanguages)
    func regionalInstructionsUseTheCurrentCountry(_ language: AppLanguage) throws {
        var app = AppLocale(language: .german, region: "KG")
        app.homeRegion = "GE"
        app.guideLanguage = language
        func quake(_ app: AppLocale) throws -> Guide {
            try #require(Guide.catalog(app, library: library).first { $0.id == "earthquake" })
        }
        let local = try quake(app)
        #expect(local.steps[0].text.contains(language == .english ? "Kyrgyzstan" : "Кыргызстан"))
        #expect(local.steps[0].isRegional && local.steps[2].isRegional)
        #expect(local.instruction(at: 0).hasSuffix(local.steps[0].text))
        app.region = "GE"
        let georgia = try quake(app)
        #expect(georgia.steps[0].isRegional && georgia.steps[0].text != local.steps[0].text)
        app.region = AppLocale.worldwide
        let other = try quake(app)
        #expect(!other.steps[0].isRegional && other.steps[0].text != local.steps[0].text)
    }

    @Test func theReaderCanReturnToTheStepWithTheShortcut() throws {
        let app = AppLocale(language: .russian, region: "KG")
        let guide = try #require(Guide.catalog(app, library: library).first { $0.id == "earthquake" })
        let driver = try #require(guide.steps[0].shortcuts.first { $0.label == "За рулём" })
        var place = OpenGuide(guide: guide)
        place.jump(to: driver.step)
        #expect(place.step == 8)
        place.step += 1
        place.goBack()
        #expect(place.step == 8)
        place.goBack()
        #expect(place.step == 0)
    }

    @Test func relatedGuidesUseOnlyTheCurrentVisibleLibrary() throws {
        let app = AppLocale(language: .english, region: "GE")
        let guide = try #require(Guide.catalog(app, library: library).first { $0.id == "car-in-flood" })
        let link = try #require(guide.steps[0].links.first)
        #expect(Guide.destination(link, in: Guide.catalog(app, library: library))?.guide.id == "sinking-car")
        let hidden = GuideLibrary(files: GuideLibrary.bundledFiles, withdrawals: GuideLibrary.bundledWithdrawals)
        #expect(Guide.destination(link, in: Guide.catalog(app, library: hidden)) == nil)
    }
}
